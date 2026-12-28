---
paths:
  - "docs/site/**"
  - "docs/**/*.md"
---

# 문서 사이트(`docs/site`, Astro + Starlight) 작업 규칙

사용자가 프록시로 보는 dev 서버(4321)가 늘 떠 있고, 사용자가 실시간으로 CSS를 손보며 같은 서버를 보고 로컬에서도 같은 lock으로 설치한다.

1. dev가 도는 동안 `npm run build`를 하지 않는다(옛 렌더가 굳는다). `npx astro dev stop` → build → `nohup ./dev.sh &`로 다시 띄운다.
2. 플러그인은 `--legacy-peer-deps` 없이 설치한다. lock을 바꾸면 커밋 전에 `npm ci`가 통과하는지 확인한다 — lock 드리프트와 중첩 astro 사본(`z.url is not a function`)으로 사용자 로컬이 깨진 적이 있고, `overrides`로 astro를 하나로 고정해 풀었다.
3. 화면·모바일·다크 모드는 서브에이전트 `quad-site-tester`(`.claude/agents/quad-site-tester.md`)로 실측한다. 코드만 읽고 단정하지 않는다.
4. ```` ```mermaid ```` 블록을 고쳤으면 `node docs/site/check-mermaid.mjs`를 돌린다 — doc-check와 test.sh는 이 검사를 안 하고 배포(`deploy.sh`)에서야 걸린다. 노드 라벨(`"…"`) 안의 큰따옴표는 `#quot;`로 쓴다.
5. `npm run build`에 `prlimit --data`를 걸지 않는다 — 가상 예약 때문에 3 GiB에서 Rust 할당기가 abort한다(실제 최대 RSS 1.6 GB). `choom`만 씌운다.
6. `astro.config.mjs`의 `expressiveCode` 설정(플러그인·`styleOverrides`·테마)을 바꾸면 dev 서버를 내리고 `docs/site/.astro/data-store.json`을 치운 뒤 다시 띄운다 — 코드 블록 스타일시트의 해시가 바뀌는데, 원고를 안 건드린 페이지는 캐시된 옛 렌더가 옛 해시를 가리켜 404가 나고 코드 블록이 색도 틀도 없이 나온다(2026-12-22 실측, 배포 빌드는 무관).
7. 실전 레시피(`how-to`)의 사이드바는 `astro.config.mjs`의 `sidebarItems`가 설정을 읽는 순간의 폴더 내용으로 만든다(하위 폴더는 묶음이 되고, 이름은 그 폴더의 `_group.md` 제목). 그래서 dev 서버가 도는 동안 실전 레시피 파일을 더하거나 지우거나 이름을 바꾸면 사이트 전체가 500을 낸다(없어진 쪽을 사이드바가 가리킨다). `touch docs/site/astro.config.mjs`로 설정을 다시 읽히면 풀린다. 빌드는 무관하다.
8. 사이드바가 옆에 붙는 너비(64rem)와 목차가 옆에 붙는 너비(88rem)는 Starlight 기본값(50rem, 72rem)에서 옮긴 것이다. `docs/site/src/components/PageFrame.astro`는 Starlight 원본을 통째로 복사해 고친 것이라, Starlight 버전을 올리면 원본(`node_modules/@astrojs/starlight/dist/components/PageFrame.astro`)과 견줘 본다(고친 줄은 `quad:` 표시). 딸린 스타일은 `docs/site/src/styles/starlight-breakpoints.css`이고 Starlight의 안쪽 클래스 이름(`.right-sidebar-container`, `.main-pane` 등)에 기댄다. 올린 뒤에는 `quad-site-tester`로 900·1280·1440px에서 사이드바와 목차의 자리, 코드 블록 너비를 잰다.
