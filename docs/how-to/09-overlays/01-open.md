---
title: "모달과 토스트 띄우기"
description: "모달을 밖에서 만든 Source로 열고 닫고, 깊은 곳의 버튼이 Context로 모달을 열게 하고, Slot:List로 저절로 사라지는 토스트를 쌓고, 컴포넌트가 낸 에러를 모달에 보입니다"
---
# [실전 레시피] 모달과 토스트 띄우기

> **대상 독자**: 확인 창, 알림, 에러 안내처럼 화면 위에 뜨는 것을 만들려는 개발자  
> **다루는 개념**: 열림을 `Source`로 두기, `q.Context`로 깊은 곳에서 열기, `Slot:List`로 토스트 쌓기, `q.Fallback`으로 에러 받기

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const None = q.None
```

띄운 것을 닫는 방법(바깥 누르기, Escape)과 팝업이 올라갈 레이어는 [팝업 닫기와 레이어](./02-close.md)에 있습니다. 겹쳐 그려지는 순서(`ZIndex`, `DisplayOrder`)는 엔진이 정하는 것이라 다루지 않습니다.

---

## 1. 모달 열고 닫기

지금 열려 있는지는 모달 밖에서 만든 `Source`에 둡니다. 모달 안에서 만들면 바깥에서 열 길이 없습니다.

```luau continue
local function Modal(props: {
    read Open: q.SourceMarker<boolean>,
    read Title: string,
    read OnConfirm: () -> (),
    read OnCancel: () -> (),
    read Children: q.SlotMarker<Instance>?,
}): Frame
    const open = q.Marker.toSource(props.Open)
    return q.Elem "Frame" {
        Size = UDim2.fromOffset(360, 220),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = Color3.fromRGB(30, 30, 35),

        Visible = open,

        q.Elem "TextLabel" {
            Text = props.Title,
            Size = UDim2.new(1, 0, 0, 40),
        },

        props.Children or None,

        q.Elem "TextButton" {
            Text = "확인",
            Position = UDim2.new(0, 20, 1, -48),
            Size = UDim2.fromOffset(140, 36),
            Activated = function()
                open:Set(false)
                props.OnConfirm()
            end,
        },
        q.Elem "TextButton" {
            Text = "취소",
            Position = UDim2.new(1, -160, 1, -48),
            Size = UDim2.fromOffset(140, 36),
            Activated = function()
                open:Set(false)
                props.OnCancel()
            end,
        },
    }
end
```

모달은 `Open`을 `Visible`에 꽂고, 버튼이 눌리면 `false`를 넣은 뒤 결과를 알립니다. 부르는 쪽은 `Source`와 함수 둘을 넘깁니다.

```luau continue
const open = q.Source(false)

const confirmDialog = Modal {
    Open = open,
    Title = "정말 삭제할까요?",
    OnConfirm = function() print("삭제 확정") end,
    OnCancel = function() print("취소함") end,
}
```

`open:Set(true)`를 부르면 뜹니다. 모달의 원소는 닫혀 있는 동안에도 남아 있어서, 다시 열 때 새로 만들지 않습니다.

### 열 때마다 새로 만들기

안에 든 것이 무겁고 좀처럼 열리지 않는 모달이라면, 열 때 만들고 닫을 때 없앱니다. 아래의 `activeModal`을 화면의 숫자 키 자리에 놓고(`q.Elem "ScreenGui" { activeModal }`), 거기에 모달을 넣었다 뺍니다. [시작하기 11장 7절](../../getting-started/11-slot.md#7-하나만-갈아-끼우기--state를-자리에-놓기)의 모양입니다.

```luau continue
const activeModal = q.Source<<Instance?>>(nil)

local function openConfirmDialog()
    -- 떠 있던 모달이 있으면 새 모달을 놓은 뒤 옛 것을 파괴한다
    activeModal:SetAndDispose(Modal {
        Open = q.Source(true),
        Title = "정말 삭제할까요?",
        OnConfirm = function()
            activeModal:SetAndDispose(nil)
        end,
        OnCancel = function()
            activeModal:SetAndDispose(nil)
        end,
    })
end
```

`:Set` 대신 [`:SetAndDispose`](../../reference/core/02-source.md#sourcesetanddisposev)를 씁니다. `:Set`으로 값을 바꾸면 옛 모달은 화면에서 떼어지기만 하고 파괴되지 않아서, 열 때마다 하나씩 남습니다. `:SetAndDispose`는 새 값을 넣은 뒤 옛 값을 파괴합니다.

---

## 2. 깊은 곳의 버튼이 모달 열기

모달은 화면 맨 위에 하나 놓는데, 여는 버튼은 몇 층 아래에 있습니다. `open`을 props로 한 층씩 내리면 중간 컴포넌트가 쓰지도 않는 값을 받아 넘겨야 합니다. [시작하기 16장](../../getting-started/16-context.md)의 `Context`에 담아 내립니다.

```luau
-- 새 파일: ReplicatedStorage/Client/UI/ModalContext
const q = require("./Quad")

export type ModalBag = { Open: q.Source<boolean> }

return {
    Provider = q.Context.Provider<<ModalBag>>("Modal"),
}
```

진입점에서 `open`을 `Context`에 담고, 화면과 모달을 같이 놓습니다.

```luau skip
const ModalContext = require("@game/ReplicatedStorage/Client/UI/ModalContext")

const open = q.Source(false)
const ctx = q.Context():Set(ModalContext.Provider, { Open = open })

const screen = q.Elem "ScreenGui" {
    DeepPanel { Ctx = ctx }, -- 이 안 몇 층 아래에 삭제 버튼이 있다

    Modal {
        Open = open,
        Title = "정말 삭제할까요?",
        OnConfirm = function() print("삭제 확정") end,
        OnCancel = function() print("취소함") end,
    },
}
```

`DeepPanel`은 `Ctx`를 아래로 넘기기만 합니다. 맨 끝의 버튼이 꺼내 씁니다.

```luau
const ModalContext = require("@game/ReplicatedStorage/Client/UI/ModalContext")

local function DeleteButton(props: { read Ctx: q.Context }): TextButton
    const modal = props.Ctx:Get(ModalContext.Provider)

    return q.Elem "TextButton" {
        Text = "삭제",
        Activated = function()
            modal.Open:Set(true)
        end,
    }
end
```

모달이 여러 종류라면 `ModalBag`에 여는 함수를 여럿 담습니다.

---

## 3. 토스트

토스트는 여러 개가 같이 떠 있다가 저마다 시간이 지나면 사라집니다. 배열을 `Source`에 두고 [`Slot:List`](../../getting-started/15-lists.md)로 그립니다.

```luau
type Toast = { Id: number, Text: string }

const toasts = q.Source<<{ Toast }>>({})

const toastList = q.Slot<<Instance>>()
toastList:List(toasts, function(ctx): (any, nil)
    if ctx.Item == q.KeyGone then
        return nil -- 사라진 토스트는 파괴한다
    end
    if ctx.Prev then
        return ctx.Prev, ctx.UserData -- 이미 있는 토스트는 그대로 둔다
    end
    const toast = ctx.Item :: Toast
    return q.Elem "TextLabel" {
        Text = toast.Text,
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Color3.fromRGB(40, 40, 48),
    }, ctx.UserData
end, function(item)
    return item.Id
end)

local nextToastId = 0

local function pushToast(text: string)
    nextToastId += 1
    const id = nextToastId

    -- 배열을 고치지 않고 새 배열을 만들어 넣는다
    const next = table.clone(toasts:Get())
    table.insert(next, { Id = id, Text = text })
    toasts:Set(next)

    task.delay(3, function()
        const kept = {}
        for _, item in toasts:Get() do
            if item.Id ~= id then
                table.insert(kept, item)
            end
        end
        toasts:Set(kept)
    end)
end

const toastHost = q.Elem "Frame" {
    q.Elem "UIListLayout" { Padding = UDim.new(0, 4) },
    toastList,
}
```

`pushToast("저장했습니다")`를 부르면 토스트가 하나 뜨고 3초 뒤에 사라집니다.

- `Id`는 늘어나기만 하는 숫자로 둡니다. 배열 길이나 시각처럼 겹칠 수 있는 값을 쓰면 같은 `Id`가 다시 생겨 [`Quad0145`](../../reference/errors/03-slot.md#quad0145)로 막힙니다.
- 함수의 반환 타입 `(any, nil)`은 `--!strict`에서 필요합니다([타입 검사에서 막힐 때](../13-type-check-troubleshooting.md#expected-this-to-be-nil-but-got-textlabel)).
- `toastList`는 처음 놓인 `toastHost`에 묶입니다. 화면을 다시 만드는 앱이라면 `toastList`도 화면과 같이 새로 만듭니다. `toastHost`가 파괴된 뒤의 `pushToast`는 에러 없이 아무것도 띄우지 않습니다. 같은 슬롯을 다른 곳에 놓을 수도 없습니다([`Quad0156`](../../reference/errors/03-slot.md#quad0156)).

---

## 4. 에러를 모달로 보이기

컴포넌트가 낸 에러를 화면의 에러 모달에 보이고 싶을 때는 [`q.Fallback`](../../reference/sugar/05-fallback-traceback.md)으로 감쌉니다. 에러가 나면 `onError`가 불리고, 그 함수가 돌려준 값이 컴포넌트 자리에 대신 놓입니다.

할 일이 둘입니다. 자리는 빈 원소로 채우고, 에러는 `Source`에 적어 둡니다.

```luau
-- Text가 비어 있으면 에러를 내는 컴포넌트
local function Card(props: { read Text: string }): Frame
    if props.Text == "" then
        error("Card: Text must not be empty")
    end
    return q.Elem "Frame" {
        q.Elem "TextLabel" { Text = props.Text },
    }
end

const errorState = q.Source<<any>>(nil)

local function onError(err: any): Instance
    errorState:Set(err)
    return q.Elem "Frame" {} -- Card가 있어야 할 자리를 채울 빈 원소
end

const SafeCard = q.Fallback(Card, onError)
```

`errorState`를 받아 뜨는 모달입니다.

```luau continue
local function ErrorModal(props: {
    read Error: q.StateMarker<any>,
    read OnReport: (err: any) -> (),
    read OnConfirm: () -> (),
}): Frame
    const errState = q.Marker.toState(props.Error)
    const visible: q.State<boolean> = errState:Compute(function(e)
        return e:Get() ~= nil
    end)
    const text: q.State<string> = errState:Compute(function(e)
        const value = e:Get()
        return if value == nil then "" else tostring(value)
    end)

    return q.Elem "Frame" {
        Visible = visible,

        q.Elem "TextLabel" {
            Text = text,
        },

        q.Elem "TextButton" {
            Text = "신고",
            Activated = function()
                props.OnReport(errState:Get())
            end,
        },
        q.Elem "TextButton" {
            Text = "확인",
            Activated = function()
                props.OnConfirm()
            end,
        },
    }
end
```

둘을 같은 화면에 놓습니다. "확인"을 누르면 `errorState`를 비워 모달을 닫습니다.

```luau skip
const screen = q.Elem "ScreenGui" {
    SafeCard { Text = someUnsafeText }, -- 에러가 나면 빈 원소가 대신 놓인다

    ErrorModal {
        Error = errorState,
        OnReport = function(err) print("신고:", err) end,
        OnConfirm = function() errorState:Set(nil) end,
    },
}
```

quad가 낸 에러라면 `err`에 `QuadNNNN` 번호가 들어 있습니다([에러가 났을 때](../10-debugging-and-troubleshooting.md)). traceback도 받으려면 `q.Fallback` 대신 `q.Traceback`을 씁니다. `onError`가 `(err, trace)` 둘을 받습니다.

에러가 나기 전에 이미 만들어진 원소는 `q.Fallback`이 치워 주지 않습니다. 대신 놓을 원소는 늘 새로 만듭니다. 에러가 난 컴포넌트에 넘겼던 슬롯이나 `Ref`도 다시 쓰지 않습니다.

---

## 이해 점검

```quiz
# 열 때마다 하나씩 남는 모달

"열 때마다 새로 만들기"의 `activeModal`에 `:SetAndDispose` 대신 `:Set`을 썼더니, 모달을 열고 닫을 때마다 메모리가 늘어납니다. 까닭은 무엇인가요?

- [x] `:Set`으로 값을 바꾸면 옛 모달은 화면에서 떼어지기만 하고 파괴되지 않습니다
- [ ] `:Set`은 같은 모달을 화면에 두 번 놓습니다
- [ ] `q.Source<<Instance?>>`에는 `nil`을 넣을 수 없어서 닫히지 않습니다

`:SetAndDispose`는 새 값을 넣은 뒤 옛 값을 파괴합니다. 다시 쓸 일이 없는 원소를 갈아 끼울 때 씁니다.
```

```quiz
# 에러가 난 자리

`q.Fallback(Card, onError)`에서 `onError`가 돌려주는 값은 어디에 쓰이나요?

- [x] `Card`가 놓였어야 할 자리에 대신 놓입니다. 에러를 보이는 일은 `errorState`에 적는 것으로 따로 합니다
- [ ] 에러 모달의 글자가 됩니다
- [ ] 버려집니다. `onError`는 아무것도 돌려주지 않아도 됩니다

`onError`는 대신 놓을 값을 꼭 돌려줘야 합니다. 예제는 빈 Frame으로 자리를 채우고, 에러는 `Source`에 넣어 모달이 보게 했습니다.
```
