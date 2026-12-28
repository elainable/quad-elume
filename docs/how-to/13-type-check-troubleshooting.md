---
title: "13. 타입 검사에서 막힐 때"
description: "--!strict로 quad를 쓸 때 편집기에 뜨는 타입 진단을 하던 일별로 찾아 고칩니다. 진단이 뜨지 않고 지나가는 곳도 다룹니다"
---
# [실전 레시피] 13. 타입 검사에서 막힐 때

> **대상 독자**: `--!strict`로 quad 코드를 쓰다가 편집기의 빨간 줄에 막힌 개발자  
> **다루는 개념**: 타입 진단 읽기, `<<T>>` 타입 인자, 진단이 뜨지 않는 곳

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

진단 문구는 luau-lsp 1.70.1에서 확인한 것입니다. 실행할 때 나는 에러는 [에러가 났을 때](./10-debugging-and-troubleshooting.md)에 있습니다.

---

## 1. 원소를 만들 때

### `Expected this to be 'number', but got '"Bogus"'`

그 클래스에 없는 프로퍼티나 이벤트 이름을 적었습니다. "키가 숫자여야 한다"는 뜻이 아닙니다. 원소의 테이블은 아는 이름과 숫자 키만 받아서, 모르는 이름이 잘못된 숫자 키로 읽힙니다.

```luau no-run
const a = q.Elem "TextLabel" { Bogus = 1 } -- 타입 에러
const b = q.Elem "Frame" { Activated = function() end } -- 타입 에러

-- Activated는 버튼에 있다
const c = q.Elem "TextButton" { Activated = function() end }
```

### `… but got 'number'`

프로퍼티에 다른 타입의 값을 적었습니다. 저절로 바꿔 주지 않습니다.

```luau no-run
const a = q.Elem "TextLabel" { Text = 42 } -- 타입 에러
const b = q.Elem "TextLabel" { Text = tostring(42) }
```

### `` `nil` is not a subtype of … ``

없을 수도 있는 값을 숫자 키 자리에 그대로 놓았습니다. `or q.None`을 붙입니다.

```luau no-run
local function Panel(props: { Modifier: q.ModifierInto<Frame>? })
    const a = q.Elem "Frame" { props.Modifier } -- 타입 에러
    return q.Elem "Frame" { props.Modifier or q.None }
end
```

### 미리 만든 테이블을 넘길 때

`q.Elem "Frame" (props)`처럼 변수에 담아 둔 테이블을 넘기면 긴 진단이 납니다. 원소의 테이블은 그 자리에 중괄호로 바로 적어야 타입이 맞습니다.

```luau no-run
const props = { Name = "Toolbar" }
const a = q.Elem "Frame" (props) -- 타입 에러

const b = q.Elem "Frame" { Name = "Toolbar" }
```

자식을 반복문으로 만들어야 한다면, 자식만 배열에 모아 슬롯의 처음 값으로 넘깁니다. 프로퍼티는 중괄호에 그대로 적습니다.

```luau
const kids: { Instance } = {}
for _, name in { "저장", "열기", "닫기" } do
    table.insert(kids, q.Elem "TextButton" { Text = name })
end

const toolbar = q.Elem "Frame" {
    Name = "Toolbar",
    q.Slot<<Instance>>(kids),
}
```

`kids`에 `{ Instance }`를 적지 않으면 이 줄도 진단이 납니다.

### `Property '"Part"' does not exist on type 'CreatableMap'`

`q.Elem`이 아는 클래스는 GUI 쪽입니다. 다른 클래스는 `q.ForClasses`로 알려 주고 씁니다.

```luau no-run
const a = q.Elem "Part" { Name = "Floor" } -- 타입 에러

const W = q.ForClasses<<{ Part: Part }>>()
const b = W.Elem "Part" { Name = "Floor" }
```

---

## 2. 타입 인자를 적어야 하는 곳

quad는 타입 인자를 `<<T>>`로 적습니다. 화살괄호가 둘입니다. `q.Slot<Instance>()`처럼 하나만 쓰면 문법 에러입니다.

| 적은 것 | 진단 | 고친 것 |
|---|---|---|
| `q.Slot()` | `… but got 'Slot<unknown>'` | `q.Slot<<Instance>>()` |
| `q.Ref(nil)` | `… but got 'Ref<nil>'` | `q.Ref<<Frame?>>(nil)` |
| `q.Context.Provider("Theme")` | `Type 'unknown' does not have key …` | `q.Context.Provider<<Theme>>("Theme")` |
| `q.OnCreated(function(inst: Frame) … end)` | `Type functions do not currently support types of the form '*error-type*'` | `q.OnCreated<<Frame>>(function(inst) … end)` |

`q.OnCreated`와 `q.OnRendered`는 인자에 타입을 적지 않아도 같은 진단이 납니다. 타입은 `<<Frame>>`으로만 줍니다.

```luau no-run
const slot = q.Slot<<Instance>>()
const ref = q.Ref<<Frame?>>(nil)

const frame = q.Elem "Frame" {
    slot,
    ref,
    q.OnCreated<<Frame>>(function(inst)
        print(inst.Name)
    end),
}
```

### `Cannot add property 'Text' to table …`

`q.Store()`로 만든 뒤 `store.Text = …`로 필드를 더했습니다. 필드는 만들 때 `Source`로 적거나, `store:Of`로 꺼냅니다.

```luau no-run
const empty = q.Store()
empty.Text = "a" -- 타입 에러

const store = q.Store({ Text = q.Source("") })
store.Text:Set("a")

const text = empty:Of<<string>>("Text")
```

---

## 3. `State`를 주고받을 때

### `State<Frame>`을 `State<Instance>` 자리에 넘길 때

수천 자짜리 진단 한 줄이 납니다. `q.State<T>`는 `T`가 정확히 같아야 합니다. 받는 쪽의 타입을 `q.StateMarker<Instance>`로 적으면 `Frame`을 담은 것도 받습니다.

```luau no-run
local function watch(target: q.State<Instance>) end
local function watchAny(target: q.StateMarker<Instance>) end

const frame = q.Source(q.Elem "Frame" {})
watch(frame) -- 타입 에러
watchAny(frame)
```

### `Expected this to be 'nil', but got 'TextLabel'`

`:List`에 넘긴 함수가 어떤 줄에서는 `nil`을, 다른 줄에서는 원소를 돌려줍니다. 함수의 인자와 반환 타입을 적습니다. 적는 모양은 [`slot:List`](../reference/core/06-slot.md#slotlistdata-updatefn-keyfn-opts)에 있습니다.

### `None of the overloads for function that accept 2 arguments are compatible`

`q.Operator.Sum` 같은 셈 연산자를 숫자가 아닌 `State`에 붙였습니다. 다른 타입은 `:Compute`로 계산합니다.

---

## 4. 진단이 뜨지 않는 곳

틀렸는데도 빨간 줄이 안 뜨는 자리가 있습니다. 여기서는 손으로 맞춥니다.

### `:Compute` 결과를 받는 줄

받는 줄에 타입을 적지 않으면, 그 변수는 검사를 받지 않습니다. 없는 메서드를 불러도 조용합니다.

```luau no-run
const count = q.Source(0)

const loose = count:Compute(function(c)
    return tostring(c:Get())
end)
loose:NoSuchMethod() -- 진단이 뜨지 않는다

const label: q.State<string> = count:Compute(function(c)
    return tostring(c:Get())
end)
label:NoSuchMethod() -- 타입 에러
```

함수의 인자나 반환 타입을 적는 것으로는 메워지지 않습니다. 받는 줄에 적습니다.

받는 줄의 타입이 함수가 실제로 돌려주는 값과 맞는지는 검사하지 않습니다. `q.State<number>`라고 적고 문자열을 돌려줘도 지나갑니다.

### 프로퍼티 자리에 바로 쓴 `:Compute`

`Position = n:Compute(function(h) return h:Get() end)`는 숫자를 돌려주는데도 지나갑니다. 함수 안쪽은 검사되지만, 돌려주는 값이 프로퍼티의 타입과 맞는지는 보지 않습니다.

### `:Apply`로 붙이는 것

붙이는 것에 따라 다릅니다.

| 붙이는 것 | 받는 줄에 타입을 안 적으면 |
|---|---|
| `q.Operator`의 `Sum`, `Product`, `Min`, `Max`, `Clamp`, `Alternative`와 비트 연산 | 검사됩니다 |
| `q.Operator.Not`, `q.Operator.Indexed`, `q.Animate`, `q.Blocker`, `q.Debounce`, `q.Throttle` | 검사되지 않습니다. 받는 줄에 타입을 적습니다 |

### `State` 안의 `State`

`State`를 담은 `State`를 프로퍼티에 꽂으면 실행은 됩니다. 타입은 한 겹만 받아서 진단이 납니다. 안쪽 값을 꺼내 돌려주는 `:Compute`로 폅니다.

```luau no-run
type Label = q.State<string>
const small: Label = q.Source("small")
const which = q.Source<<Label>>(small)

const a = q.Elem "TextLabel" { Text = which } -- 타입 에러

const flat: q.State<string> = which:Compute(function(w: q.StateData<Label>): string
    return w:Get():Get()
end)
const b = q.Elem "TextLabel" { Text = flat }
```

---

## 이해 점검

```quiz
# 숫자가 아니라는 진단

`q.Elem "Frame" { Activated = function() end }`에 `Expected this to be 'number', but got '"Activated"'`라는 진단이 뜹니다. 무슨 뜻인가요?

- [x] `Frame`에는 `Activated`가 없습니다. 모르는 이름이 숫자 키로 읽혀 이런 문구가 됩니다
- [ ] `Activated`에는 숫자를 적어야 합니다
- [ ] 이벤트는 숫자 키 자리에 놓아야 합니다

없는 프로퍼티 이름을 적어도 같은 문구가 뜹니다. `Activated`는 `TextButton`이나 `ImageButton`에 있습니다.
```

```quiz
# 조용히 지나가는 변수

`const label = count:Compute(function(c) return tostring(c:Get()) end)`로 만든 `label`에 없는 메서드를 불렀는데 진단이 뜨지 않습니다. 어떻게 하면 검사를 받나요?

- [x] 받는 줄에 `const label: q.State<string> = …`처럼 타입을 적습니다
- [ ] 함수의 인자에 `c: q.StateData<number>`를 적습니다
- [ ] 함수의 반환 타입에 `: string`을 적습니다

인자나 반환 타입을 적어도 받는 변수는 검사되지 않습니다. 받는 줄에 적은 타입이 그 변수의 타입이 됩니다.
```
