#!/usr/bin/env python3
"""GitHub Release에 실을 파일을 만든다 — `.rbxmx`, `SHA256SUMS`, 릴리즈 노트.

    python3 scripts/release-assets.py 4.0.0              # quad 본체
    python3 scripts/release-assets.py 4.0.0 --check      # 두 번 지어 해시가 같은지도 본다

재료는 레포 작업 트리가 아니라 **레지스트리에 게시된 패키지**다 — 빈 프로젝트에 `=<버전>`으로 설치하고 그
`roblox_packages/`를 Rojo로 묶는다. 그래서 파일 안의 코드는 pesde 사용자가 받는 코드와 같고, 게시 전 버전으로는 만들 수
없다. 도구 버전은 레포의 `mise.toml`을 따른다(같은 도구면 같은 해시 — `--check`, 다른 환경 대조는 아직 안 했다).

    python3 scripts/release-assets.py 4.0.0 --check --upload   # 서명하고 초안 릴리즈로 올린다

`--upload`는 서명 키와 토큰이 있는 사람의 기계에서 돌린다. `SHA256SUMS`에 서명하고(`gpg`), GitHub에 **초안** 릴리즈를
만들어 파일 셋을 올린 뒤 그 주소를 찍는다. 게시는 웹에서 초안을 보고 사람이 누른다. `gh`는 쓰지 않는다.

토큰은 디스크에 평문으로 두지 않는다. `age`로 암호화한 파일(`--token-file`, 기본 `~/.config/quad/release-token.age`)을
그때 풀고(`age`가 터미널에서 암호를 묻는다), 파일이 없으면 직접 묻는다. 토큰은 `qwreey/quad` 하나에 Contents 쓰기만
가진 fine-grained 토큰이면 된다. 만드는 법은 `HUMAN_TODO.md` 22번.

공식 킷의 파일은 아직 만들지 않는다 — 킷이 타입 패키지만 의존하게 된 뒤에 더한다(`.claude/research/kit-packaging-plan.md`).
"""
import argparse
import getpass
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO_URL = 'https://github.com/qwreey/quad'
REPO_SLUG = 'qwreey/quad'
API_URL = 'https://api.github.com'
UPLOAD_URL = 'https://uploads.github.com'
TOKEN_FILE = '~/.config/quad/release-token.age'
# What a release carries, in upload order: the model, its hash, the hash's signature.
ASSETS = ['quad.rbxmx', 'SHA256SUMS', 'SHA256SUMS.asc']
# The key is served from a host other than the one serving the release files, so one compromised account
# cannot swap both. KEY_MIRROR_URL shows the same active key for a cross-check.
KEY_URL = 'https://git.qwreey.moe/qwreey.gpg'
KEY_MIRROR_URL = 'https://github.com/qwreey.gpg'
KEY_FINGERPRINT = 'EB24 6184 254D 8E79 E7D9  5056 F796 91F6 1AB1 22A7'
# quad_roblox_types is direct too: a library written in Studio can require the types alone,
# the way the official kits depend on it, instead of reaching them only through quad_roblox's re-export.
# Ref: 2026-11-10
DIRECT = ['quad_base', 'quad_roblox', 'quad_types', 'quad_roblox_types']
# Every package in the closure, for the check that nothing went missing from the model.
CLOSURE = DIRECT + ['quad_error', 'type_version_check']


def tool(name):
    """The tool the repo pins (the temp project sits outside mise's config), else whatever is on PATH."""
    try:
        path = subprocess.check_output(['mise', 'which', name], cwd=ROOT, text=True, stderr=subprocess.DEVNULL).strip()
        if path:
            return path
    except (OSError, subprocess.CalledProcessError):
        pass
    path = shutil.which(name)
    if not path:
        sys.exit(f'{name} not found (mise which, PATH)')
    return path


def run(cmd, cwd):
    r = subprocess.run(cmd, cwd=cwd, text=True, capture_output=True)
    if r.returncode != 0:
        sys.exit(f'failed: {" ".join(cmd)}\n{r.stdout}\n{r.stderr}')
    return r.stdout


def build_model(version, pesde, rojo, out_path):
    with tempfile.TemporaryDirectory(prefix='quad-release-') as work:
        deps = '\n'.join(f'{n} = {{ name = "qwreey/{n}", version = "={version}" }}' for n in DIRECT)
        with open(os.path.join(work, 'pesde.toml'), 'w', encoding='utf-8') as f:
            f.write(
                'name = "release/quad_bundle"\nversion = "0.0.0"\nlicense = "MIT"\n'
                '[target]\nenvironment = "roblox"\nlib = "x.luau"\nbuild_files = ["."]\n'
                '[indices]\ndefault = "https://github.com/pesde-pkg/index"\n'
                f'[dependencies]\n{deps}\n'
            )
        with open(os.path.join(work, 'x.luau'), 'w', encoding='utf-8') as f:
            f.write('return nil\n')
        run([pesde, 'install'], work)
        packages = os.path.join(work, 'roblox_packages')
        # Rojo drops an extensionless LICENSE but turns `.txt` into a StringValue; MIT wants the notice in every copy.
        shutil.copyfile(os.path.join(ROOT, 'LICENSE'), os.path.join(packages, 'LICENSE.txt'))
        project = {'name': 'quad', 'globIgnorePaths': ['**/pesde.toml'], 'tree': {'$path': 'roblox_packages'}}
        with open(os.path.join(work, 'model.project.json'), 'w', encoding='utf-8') as f:
            json.dump(project, f)
        run([rojo, 'build', 'model.project.json', '-o', out_path], work)


def check_model(path, version):
    with open(path, encoding='utf-8') as f:
        text = f.read()
    names = set(re.findall(r'<string name="Name">([^<]*)</string>', text))
    missing = [n for n in DIRECT + ['LICENSE'] if n not in names]
    missing += [n for n in CLOSURE if f'qwreey+{n}' not in names]
    if missing:
        sys.exit(f'{path}: missing from the model: {missing}')
    if 'pesde' in names:
        sys.exit(f'{path}: a package manifest was built into the model')
    if f'"{version}"' not in text:
        sys.exit(f'{path}: no "{version}" literal in the model')


def release_notes(version):
    with open(os.path.join(ROOT, 'CHANGELOG.md'), encoding='utf-8') as f:
        text = f.read()
    m = re.search(rf'^## \[{re.escape(version)}\][^\n]*\n(.*?)(?=^## \[|\Z)', text, re.M | re.S)
    if not m:
        sys.exit(f'CHANGELOG.md has no [{version}] section')
    # Release pages have no base path, so repo-relative links must point at the tag.
    body = re.sub(r'\]\(\./', f']({REPO_URL}/blob/{version}/', m.group(1)).strip()
    return f"""{body}

## 내려받기

`quad.rbxmx`는 Studio에서 CLI 도구 없이 쓰는 경로입니다. quad 패키지 전부가 한 모델에 들어 있고, 코드는 pesde로 받는 {version}과 같습니다. 업데이트를 받으려면 새 파일로 교체해야 하니, 도구를 쓸 수 있다면 [pesde 설치]({REPO_URL}/blob/{version}/docs/getting-started/00-installation.md)를 권합니다.

## 검증

```sh
curl -fsSL {KEY_URL} | gpg --import
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum -c SHA256SUMS
```

`gpg --verify`가 `Good signature`를 내고, 그 아래 `Primary key fingerprint`가 아래 지문과 같으면 됩니다.

주 키 지문: `{KEY_FINGERPRINT}`

- 같은 키를 <{KEY_MIRROR_URL}>에서도 볼 수 있습니다. 두 곳의 지문이 같은지 견줘 볼 수 있습니다.
- 서명에 쓰는 보조 키는 주기적으로 바뀝니다. 릴리즈가 오래되면 `Note: This key has expired!`가 함께 나오는데, 서명한 뒤에 보조 키의 기한이 지났다는 뜻이고 서명은 유효합니다. 볼 것은 주 키 지문입니다.
- `WARNING: This key is not certified with a trusted signature!`는 받은 키를 직접 신뢰한다고 표시하지 않았다는 뜻입니다. 지문을 견줘 본 것으로 충분합니다.
"""


def sign(out):
    """Writes SHA256SUMS.asc beside SHA256SUMS and checks that it verifies."""
    signature = os.path.join(out, 'SHA256SUMS.asc')
    if os.path.exists(signature):
        os.remove(signature)
    # gpg keeps the terminal: it may ask for the key's passphrase, and its verdict is worth reading
    for cmd in (['gpg', '--detach-sign', '--armor', 'SHA256SUMS'], ['gpg', '--verify', 'SHA256SUMS.asc', 'SHA256SUMS']):
        if subprocess.run(cmd, cwd=out).returncode != 0:
            sys.exit(f'failed: {" ".join(cmd)}')


def read_token(path):
    """Returns the GitHub token: decrypted from the age file at `path`, or typed in when there is none."""
    path = os.path.expanduser(path)
    if os.path.exists(path):
        # age asks for the passphrase on the terminal itself; only the decrypted token comes back on stdout.
        done = subprocess.run(['age', '--decrypt', path], stdout=subprocess.PIPE, text=True)
        if done.returncode != 0:
            sys.exit(f'age could not decrypt {path}')
        token = done.stdout.strip()
    else:
        token = getpass.getpass(f'{path} not found. GitHub token: ').strip()
    if not token:
        sys.exit('empty GitHub token')
    return token


def github(method, url, token, body=None, content_type='application/json'):
    """Sends one GitHub API request and returns the decoded JSON reply.

    Exits with GitHub's own message when the request fails.
    """
    request = urllib.request.Request(url, data=body, method=method)
    request.add_header('Authorization', f'Bearer {token}')
    request.add_header('Accept', 'application/vnd.github+json')
    request.add_header('X-GitHub-Api-Version', '2022-11-28')
    if body is not None:
        request.add_header('Content-Type', content_type)
    try:
        with urllib.request.urlopen(request) as reply:
            return json.load(reply)
    except urllib.error.HTTPError as err:
        detail = err.read().decode('utf-8', 'replace')[:400]
        sys.exit(f'GitHub {method} {url.split("?")[0]}: {err.code} {detail}')


def upload(out, version, token, api=API_URL, uploads=UPLOAD_URL):
    """Creates a draft release for `version` from the files in `out` and returns its page URL."""
    # A release made for a missing tag would create the tag at the default branch's head
    github('GET', f'{api}/repos/{REPO_SLUG}/git/ref/tags/{version}', token)

    with open(os.path.join(out, 'RELEASE_NOTES.md'), encoding='utf-8') as f:
        notes = f.read()
    fields = {'tag_name': version, 'name': f'quad {version}', 'body': notes, 'draft': True}
    release = github('POST', f'{api}/repos/{REPO_SLUG}/releases', token, json.dumps(fields).encode('utf-8'))

    for name in ASSETS:
        with open(os.path.join(out, name), 'rb') as f:
            data = f.read()
        url = f'{uploads}/repos/{REPO_SLUG}/releases/{release["id"]}/assets?name={name}'
        github('POST', url, token, data, 'application/octet-stream')
        print(f'uploaded {name} ({len(data)} bytes)')
    return release['html_url']


def main():
    ap = argparse.ArgumentParser(description='Build the GitHub Release files for a published quad version.')
    ap.add_argument('version')
    ap.add_argument('--out', help='output directory (default: a new temp directory)')
    ap.add_argument('--check', action='store_true', help='build twice and require the same hash')
    ap.add_argument('--upload', action='store_true', help='sign SHA256SUMS and upload everything as a draft release')
    ap.add_argument('--token-file', default=TOKEN_FILE, help=f'age-encrypted GitHub token (default: {TOKEN_FILE})')
    args = ap.parse_args()

    out = os.path.abspath(args.out) if args.out else tempfile.mkdtemp(prefix=f'quad-release-{args.version}-')
    os.makedirs(out, exist_ok=True)
    pesde, rojo = tool('pesde'), tool('rojo')
    model = os.path.join(out, 'quad.rbxmx')
    build_model(args.version, pesde, rojo, model)
    check_model(model, args.version)
    with open(model, 'rb') as f:
        digest = hashlib.sha256(f.read()).hexdigest()

    if args.check:
        again = os.path.join(out, 'again.rbxmx')
        build_model(args.version, pesde, rojo, again)
        with open(again, 'rb') as f:
            second = hashlib.sha256(f.read()).hexdigest()
        os.remove(again)
        if second != digest:
            sys.exit(f'not reproducible: {digest} vs {second}')
        print('reproducible: two fresh installs gave the same hash')

    # LF endings on every platform, so `sha256sum -c` reads the file wherever it was made.
    with open(os.path.join(out, 'SHA256SUMS'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(f'{digest}  quad.rbxmx\n')
    with open(os.path.join(out, 'RELEASE_NOTES.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(release_notes(args.version))

    print(f'{digest}  quad.rbxmx ({os.path.getsize(model)} bytes)')

    if not args.upload:
        print(f'\nfiles are in {out}')
        print('to sign and upload them as a draft release, run again with --upload where the signing key is')
        return

    sign(out)
    page = upload(out, args.version, read_token(args.token_file))
    print(f'\ndraft release: {page}')
    print('review it there and press "Publish release"')


if __name__ == '__main__':
    main()
