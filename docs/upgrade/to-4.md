---
title: "3.x에서 4.x로 올라오기"
description: "3.x 어느 버전에서 오든 4.x로 올라올 때 고쳐야 하는 것"
---
# 3.x에서 4.x로 올라오기

3.x는 안정화 전 구간이라 마이너 버전에도 깨지는 변경이 실렸습니다. 대부분은 3.3.0과 3.4.0에 있습니다. 이 쪽은 3.1.0부터 4.0.0까지의 것을 한곳에 모읍니다.

각 항목 끝의 괄호는 그 변경이 들어온 버전입니다. 지금 쓰는 버전보다 뒤의 것만 보면 됩니다.

## 1. 설치 줄

`pesde.toml`의 버전 표기를 `^4.0.0` 꼴로 바꿉니다. 4.0.0부터는 동작을 깨는 변경이 메이저 버전에만 실리므로 `^`로 받아도 됩니다. 타입을 더 좁히는 변경과 unstable로 표시한 표면은 마이너 버전에도 실릴 수 있습니다.

```toml
quad_base = { name = "qwreey/quad_base", version = "^4.1.0" }
quad_roblox = { name = "qwreey/quad_roblox", version = "^4.1.0" }
quad_types = { name = "qwreey/quad_types", version = "^4.1.0" }
```

`q:AssertProvider`나 직접 만든 프로바이더에 `3.x` 같은 버전 패턴을 적어 두었다면 `Quad0289`나 `Quad0228`로 막힙니다. `4.0^.0^` 꼴로 바꿉니다. (4.0.0)

## 2. 먼저 볼 것: 흔히 쓰는 자리에서 에러 없이 틀리는 셋

대부분의 변경은 옛 코드를 그대로 두면 에러가 나서 알 수 있습니다. 아래 셋은 흔히 쓰는 자리인데 에러 없이 동작이 달라집니다. 에러 없이 달라지는 것이 이 셋뿐은 아닙니다. 드문 것은 6절에 있습니다. strict 타입 검사를 켜 두었다면 둘째와 셋째는 타입 검사가 잡습니다. 첫째는 타입 검사도 잡지 못합니다.

**`slot:List`와 `slot:Single`의 옵션 `Owned`가 `OwnsElements`가 됐습니다.** 옛 키는 조용히 무시되어 기본값(소유함)으로 돌아갑니다. `q.debug`를 켜면 모르는 키라고 알려 줍니다. (3.3.0)

```luau
-- 전
slot:List(items, update, key, { Owned = false })
-- 후
slot:List(items, update, key, { OwnsElements = false })
```

**`updateFn`이 인자 다섯 대신 테이블 하나를 받습니다.** 옛 모양으로 두면 첫 인자에 테이블이 들어와 `item.label`이 `nil`인 줄이 만들어지고, `prev`를 다시 쓰는 대목이 조용히 사라집니다. (3.3.0)

```luau
-- 전
slot:List(items, function(item, index, offset, prev, ud)
    if item == q.KeyGone then return nil end
    if prev then return prev end
    return Row { Text = item.label }
end, key)

-- 후
slot:List(items, function(ctx)
    if ctx.Item == q.KeyGone then return nil end
    if ctx.Prev then return ctx.Prev end
    return Row { Text = ctx.Item.label }
end, key)
```

필드는 `ctx.Item`, `ctx.Index`, `ctx.Offset`, `ctx.Prev`, `ctx.UserData`입니다. 돌려주는 값은 전과 같습니다. `:Single`의 옛 모양은 `index`가 없는 넷(`item, offset, prev, ud`)이었으니 자리를 헷갈리지 않게 필드 이름으로 옮깁니다.

**`blocker.IsBlocked`와 `blocker:IsOn()`이 `blocker.Blocking`이 됐습니다.** `:IsOn()`은 없는 메서드라 에러가 나지만, `.IsBlocked`는 `nil`이 되어 `if blocker.IsBlocked then`이 늘 거짓이 됩니다. (3.3.0)

## 3. 원소를 만드는 표기

`q.D`와 `q.Declaration`이 없어졌습니다. 클래스 이름을 문자열로 받는 `q.Elem`으로 만듭니다. (3.2.0에서 `q.D`가 `q.Declaration`으로, 3.4.0에서 `q.Elem`으로)

```luau
-- 전
local D = q.D   -- 3.2부터는 q.Declaration
local card = D.Frame {
    D.Modifier.Frame { BorderSizePixel = 0 },
    D.TextLabel { Text = "안녕" },
}

-- 후
local Frame = q.Elem "Frame"
local TextLabel = q.Elem "TextLabel"
local card = Frame {
    q.Modifier "Frame" { BorderSizePixel = 0 },
    TextLabel { Text = "안녕" },
}
```

| 전 | 후 |
|---|---|
| `D.Frame { … }` | `q.Elem "Frame" { … }` |
| `D.New<<T>>(className)` | `q.Elem`에 클래스 이름을 줍니다. 목록에 없는 클래스는 `q.ForClasses`로 알려 줍니다. |
| `D.Modifier.Frame { … }` | `q.Modifier "Frame" { … }` |
| `D.Mapper.Frame(key) { … }` | `q.Mapper "Frame" (key) { … }` |
| `D.Mapper.Root` | `q.MapperRoot` |
| `q.OnChange(name, fn)` | `q.OnChange "Frame" "Name" (fn)` |
| `q.Out(name, src)` | `q.Out "Frame" "Name" (src)` |

저장소의 `scripts/migrate-3.4.py <폴더>`가 이 표의 대부분을 기계로 옮깁니다. `--check`를 붙이면 고치지 않고 미리 보여 줍니다. 못 옮긴 자리는 따로 알려 줍니다.

이 스크립트는 `local D = q.Declaration` 줄을 찾아서 시작합니다. 아직 `local D = q.D`로 쓰는 코드(3.1 이하)는 그 줄을 먼저 `q.Declaration`으로 바꾼 뒤에 돌립니다. 그대로 돌리면 고칠 것이 없다고 나옵니다.

같은 때 이름이 옮겨진 것이 셋 더 있습니다. (3.4.0)

| 전 | 후 |
|---|---|
| `q.New()` | `q.NewModule()` |
| `q.Modifier(...)` (클래스 없이 만드는 것) | `q.Raw.Modifier(...)` |
| `q.Modifier.Overridden`, `q.Modifier.TypedFactory`, `q.Modifier.DefineSubtype` | `q.Raw.Modifier.Overridden` 등 |
| `q.newMapperClass(name)` | `q.Raw.Mapper(name)` |

클래스 없이 만든 Modifier(`q.Raw.Modifier`)와 `q.Raw.Spread`는 원소의 숫자 키 자리에 놓으면 타입 검사가 받지 않습니다. 놓을 원소의 클래스로 `q.Modifier "Frame" { … }`, `q.Spread "Frame" { … }`처럼 만듭니다. 변환 스크립트는 이런 자리를 고치지 않고 알려 주기만 합니다.

## 4. 이름이나 부르는 모양이 바뀐 것

호출하는 쪽만 고치면 됩니다. 옛 이름은 남아 있지 않아서 그대로 두면 에러가 납니다.

| 전 | 후 | 버전 |
|---|---|---|
| `q.Operator.Index` | `q.Operator.Indexed` | 3.1.0 |
| `state:With(...)` | `state:Depend(...)` | 3.3.0 |
| `for name in tag:Names() do` | `for name in tag do` | 3.3.0 |
| `q.Context({ [P] = v })` | `q.Context()`로 만든 뒤 `ctx:Set(P, v)` | 3.3.0 |

`pairs(tag)`는 이름을 돌지 않습니다. `for name in tag do`로 씁니다.

## 5. 전에는 통과하던 것을 이제 거부합니다

전에는 조용히 받아들이던 것을 이제 그 자리에서 거부합니다. 올라온 뒤 아래 에러를 만나면 이 절을 보면 됩니다. 모두 3.3.0에 들어왔습니다.

**quad가 만들지 않은 Instance를 자식으로 놓을 수 없습니다.** `Instance.new`로 만든 것을 `Slot`에 넣거나 숫자 키 자리에 놓으면 `not claimed by quad`라는 에러가 납니다. `q.Elem`으로 만들거나, 이미 있는 Instance라면 먼저 `q.Claim`으로 넘겨받습니다. `Clone()`한 템플릿을 그대로 꽂던 코드가 여기에 걸립니다.

**한 Instance를 두 자리에 놓을 수 없습니다.** 같은 Instance를 두 부모에 놓거나 `{ c, c }`처럼 두 번 놓으면 `already mounted elsewhere`라는 에러가 납니다. 자리에 앉아 있는 자식을 `q.dispose`하는 것도 막힙니다. 옮기려면 먼저 원래 자리에서 내립니다. 두 곳에 같은 모양이 필요하면 둘을 만듭니다.

**`Slot`이 붙거나 떼는 도중에는 그 `Slot`과 조상 `Slot`을 고칠 수 없습니다.** 안쪽 `Slot`의 첫 `updateFn`이나 그때 도는 `Observer`가 바깥 `Slot`에 `Add`나 `Remove`를 하면 `Quad0167`이 납니다. 원소가 붙거나 떼어지는 순간에 바로 불린 신호 콜백(`SignalBehavior`가 Immediate일 때의 `Parent` 변경 콜백 등)이 그렇게 해도 같습니다. 그 작업을 `slot:WhenIdle(fn)`에 넘기면 진행 중인 일이 끝난 뒤에 돕니다.

**`:Compute`의 계산 함수가 자기 값을 읽을 수 없습니다.** 돌고 도는 의존성은 전에는 스택 오버플로였고, 이제 읽는 줄에서 `Compute fn is already running for this value`로 알려 줍니다. 계산 함수가 에러를 던진 뒤 같은 값을 다시 읽어도 이 에러입니다. 다시 계산하게 하려면 위쪽 값을 고쳐 `:Set`한 뒤 읽습니다.

**`q.Effect`의 함수는 뒤처리 함수나 `nil`만 돌려줄 수 있습니다.** 연결 객체를 그대로 돌려주던 코드는 `return function() conn:Disconnect() end`로 감쌉니다.

**`q.Claim`이 맞지 않는 트리를 거부합니다.** 이름은 맞는데 클래스가 다른 자식(`TextLabel`로 적었는데 실제로는 `ImageLabel`)은 전에는 통과할 수 있었습니다. 이미 quad가 가진 Instance가 섞인 트리도 거부합니다.

**옵션과 인자의 타입을 그 자리에서 검사합니다.**

- `q.Animate`의 `CanAnimate`는 불리언이나 불리언을 담은 State만 받습니다(`Quad0253`). `"no"`나 `0`은 전에는 참으로 취급됐습니다.
- `q.Animate`의 콜백(`Started`, `Completed`, `Cancelled`)에는 State를 줄 수 없습니다(`Quad0246`). 함수를 넘기고 그 안에서 State를 읽습니다.
- `OwnsElements`에는 `true`나 `false`만 넘깁니다(`Quad0259`).
- `:List`에 넘기는 데이터 안에 `q.KeyGone`이 있으면 거부합니다(`Quad0260`). 배열이 아닌 테이블(키로 찾는 맵)을 넘겨도 거부합니다. 전에는 목록이 통째로 비워졌습니다.
- `q.Debounce`와 `q.Throttle`의 `Time`, `MaxTime`에 `math.huge`를 줄 수 없습니다(`Quad0041`).
- `q.Attr(store)`에 넘기는 Store의 필드에는 함수나 테이블을 둘 수 없습니다.
- `mod:Field(fn)`의 변환 함수는 함수를 돌려줄 수 없습니다. 이벤트 핸들러는 Modifier가 아니라 원소의 키로 넘깁니다.
- `q.Store`의 필드 이름은 `__`(밑줄 둘)로 시작할 수 없습니다.
- `q.Operator`의 `Sum`, `Product`, `Min`, `Max`, `Band`, `Bor`, `Bxor`는 값이 `nil`인 State를 받으면 에러를 냅니다. 전에는 그 인자를 조용히 건너뛰었습니다.

## 6. 동작이 조금 달라진 것

에러 없이 달라지는 것들입니다. 기대고 있던 코드는 드뭅니다.

- **`slot:List`가 한 번 맞추는 동안 `updateFn`을 부르는 순서를 약속하지 않습니다.** 자기 항목만 보고 원소를 돌려주는 `updateFn`은 영향이 없습니다. 다른 키의 `updateFn`이 먼저 불렸다고 가정하거나, 다른 키의 원소를 돌려주던 코드만 고칩니다. (3.3.0)
- **`state:Observer(fn)`의 첫 호출 도중 그 State가 바뀌면 콜백이 한 번 더 돕니다.** 전에는 그 변경이 버려졌습니다. 첫 호출에서 자기 State를 되쓰던 콜백은 `q.Effect`로 옮깁니다. (3.3.0)
- **`Time = 0`이고 다른 옵션이 없는 `q.Tween`은 값을 그 자리에서 씁니다.** 전에는 다음 프레임에 썼습니다. (3.3.0)
- **자리에서 뺀 `q.OnDestroyed`는 불리지 않습니다.** State에 담아 두었다가 `q.None`으로 빼면 전에는 Instance가 살아 있는데도 불렸습니다. 이제 놓여 있는 채로 죽을 때 한 번만 불립니다. (3.3.0)
- **인자 없는 `q.Operator.Band()`, `Bor()`, `Bxor()`가 값을 `bit32` 규칙으로 바꿉니다.** `-1`은 `4294967295`가 됩니다. (3.3.0)
- **끝나기 직전의 Tween을 다른 값으로 바꾸면 `Completed`가 아니라 `Cancelled`가 불립니다.** `Completed`가 나오기 전에 바뀌거나 없어지면 언제나 `Cancelled`입니다. (4.0.0)
- **`q.debug`가 찍는 줄이 모두 `[quad debug] `로 시작합니다.** 진단 문구를 통째로 비교하던 테스트는 부분 일치로 바꿉니다. (3.5.0)

## 7. 에러 번호

4.0.0에서 에러 번호를 "어떤 실수인가" 단위로 합쳤습니다. 같은 실수는 어느 경로에서 나든 같은 번호입니다. 이제 어떤 실수가 어느 번호로 나오는지는 약속이고, 메시지의 글자는 약속이 아닙니다.

번호를 보고 갈라지는 코드나 테스트가 있다면 옛 번호를 새 번호로 바꿉니다. 옛 번호와 새 번호의 표는 [4.0.0 변경 이력](/changelog-versions/version/4-0-0/)에 있습니다. 없어진 번호는 다른 뜻으로 다시 쓰이지 않습니다.

## 8. 타입 주석을 직접 적어 둔 곳

런타임 동작은 같고 strict 타입 검사에서만 걸리는 것들입니다. 대부분은 타입 이름을 주석이나 `export type`으로 직접 적어 둔 곳에서 만납니다.

| 전 | 후 | 버전 |
|---|---|---|
| `EffectHandle`, `EffectHandleMarker` | `Effect`, `EffectMarker` | 3.3.0 |
| `FrameModifier`, `IntoFrame` 같은 클래스별 이름 | `Modifier<Frame>`, `ModifierInto<Frame>` | 3.4.0 |
| `Field<T>`, `FieldOut<T>` | `ModifierField<T>`, `ModifierFieldOut<T>` | 3.4.0 |
| `NewChild` | `PropsArrayItem<Frame>` | 3.4.0 |
| `OnChangeDescriptor` | `OnChangeDescriptor<K>` (이름을 모르면 `OnChangeDescriptor<string>`) | 3.4.0 |
| `slot:Single<<UD>>(…)` | `slot:Single<<Item, UD>>(…)` | 3.1.0 |

생성 모듈의 이름 `Declaration`, `DeclarationMapper`, `PropTypes`, `OnChangeFn`, `OutFn`은 없어졌습니다. (3.4.0)

`ModifierInto<Frame>`은 옛 `IntoFrame`과 달리 메서드가 없는 표시입니다. 받은 쪽에서 메서드를 부르려면 `Modifier<Frame>`으로 받습니다. 직접 만든 클래스의 Modifier는 넘기는 쪽에서 `:AsTextButton()`처럼 내려서 넘깁니다. (3.4.0)

그 밖에 주석을 고쳐야 할 수 있는 자리입니다.

- `q.OnChange "Frame" "Parent"`의 콜백 인자와 `AncestryChanged`의 `parent` 인자는 `Instance?`입니다. 트리에서 빠질 때 `nil`이 옵니다. (3.3.0)
- `slot.Length`, `slot.Offset`, `ctx.Offset`은 읽기 전용 `State<number>`입니다. (3.3.0)
- `Effect`의 뒤처리 함수 타입은 `(dying: boolean) -> ()`입니다. 인자를 받지 않는 함수를 그대로 넘기는 것은 됩니다. (3.3.0)
- `Provider<T>`는 넣는 값의 타입이 열쇠의 타입과 정확히 같아야 합니다. (3.3.0)
- `ref.Value`나 `observer.Subscribed`처럼 읽기만 하는 필드에는 직접 대입할 수 없습니다. `ref:Set(v)` 같은 메서드를 씁니다. (3.3.0)
- 옵션 타입을 주석으로 단 테이블은 만든 뒤에 필드를 고칠 수 없습니다. 필드가 읽기 전용입니다. (3.3.0)
- Modifier의 변환 함수가 받는 `old`와 `mod:Peek`의 결과는 읽기만 되는 모양입니다. State라면 `:Get`만 됩니다. (3.4.0)
- `Draggable` 같은 옛 프로퍼티 몇 개가 타입에서 빠졌습니다. 남은 것은 `Font`, `Transparency`, `FontSize`, `TextWrap`입니다. (3.3.0)

## 9. 백엔드나 핸들러를 직접 만든 경우

앱 코드만 쓴다면 이 절은 건너뛰어도 됩니다.

- 백엔드가 심는 함수들이 `q.Backend`로, 길이와 위치를 관리하는 함수들이 `q.Bookkeeping`으로 옮겨졌습니다. `quad.nativeInsert = …`는 `quad.Backend.nativeInsert = …`가 됩니다. (3.3.0)
- **수명을 다루는 함수 넷(`bindLifetime`, `unbindLifetime`, `canBound`, `canExecute`)은 옮기지 말고 지웁니다.** 이제 quad-base가 직접 맡습니다. `quad.Backend.bindLifetime = …`으로 옮기면 quad-base의 것을 덮어쓴 채 에러 없이 돌아갑니다. 대신 `holdLifetime`, `releaseLifetime`, `isHeld`, `isHeldBy` 넷과 `isClaimed(inst)`를 심습니다. (3.3.0)
- `nativeFindChild(inst, key, className?)`에 셋째 인자가 생겼습니다. 무시해도 에러는 나지 않지만 클래스가 다른 자식을 걸러 내지 못합니다. (3.3.0)
- `getBlocker`는 공개 표면에서 빠졌습니다. (3.3.0)
- 내장 핸들러의 이름 `StoreBind`가 `StateHandler`가 됐습니다. `q.Dispatch.listHandlers()`의 이름을 비교하던 코드만 해당합니다. (3.3.0)
- `q.Backend.bindLifetime`은 숫자나 문자열 같은 원시값을 받지 않습니다(`Quad0265`). (3.3.0)
- `quad_types`의 `Brand()`가 돌려주는 객체의 메서드가 `:register`, `:is`에서 `:Register`, `:Is`가 됐습니다. (3.3.0)
- `quad_error`와 `type_version_check`는 4.0.0부터 quad와 따로 버전이 올라갑니다. 의존성으로 따라 들어오므로 직접 적을 일은 없습니다. `type_version_check`의 버전 패턴을 직접 쓰는 경우에는 그 패키지의 변경 이력을 봅니다.

자세한 것은 [3.3.0 변경 이력](/changelog-versions/version/3-3-0/)에 있습니다.
