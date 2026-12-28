---
title: "팝업 닫기와 레이어"
description: "메뉴와 대화상자를 올릴 레이어를 화면을 다시 만들어도 쓸 수 있게 두고, 바깥을 누르면 닫히게 하고, Escape가 맨 위 하나만 닫게 합니다"
---
# [실전 레시피] 팝업 닫기와 레이어

> **대상 독자**: 메뉴, 콤보 목록, 대화상자처럼 여러 곳에서 열리는 팝업을 만들려는 개발자  
> **다루는 개념**: 팝업을 올리는 레이어, 바깥을 누르면 닫기, Escape로 맨 위 하나만 닫기

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")
```

모달 하나를 열고 닫는 법은 [모달과 토스트 띄우기](./01-open.md)에 있습니다. 여기서는 팝업이 여럿일 때 필요한 세 가지를 만듭니다.

---

## 1. 팝업을 올릴 레이어

메뉴와 툴팁을 여는 컴포넌트가 많아지면, 어디서든 팝업을 올릴 수 있는 레이어 하나를 모듈에 두고 싶어집니다. 이렇게 만들면 안 됩니다.

```luau
-- 틀림: 모듈을 불러올 때 레이어를 만들어 변수에 둔다
const overlaySlot = q.Slot<<Instance>>()
const layer = q.Elem "Frame" {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    overlaySlot,
}
return { Layer = layer, Slot = overlaySlot }
```

앱이 이 `layer`를 `ScreenGui`에 넣었다가 그 화면을 없애고 다시 만들면 문제가 납니다. `layer`는 옛 화면과 같이 파괴됐습니다. 새 화면에 다시 넣으면 [`Quad0219`](../../reference/errors/07-roblox.md#quad0219)가 납니다. 리스폰 때 엔진이 화면을 지우는 경우도 같습니다.

그 사이에 연 팝업은 더 알기 어렵습니다. `overlaySlot:Add(…)`가 에러 없이 지나가고, 팝업은 죽은 Frame 아래에 붙어 화면에 나오지 않습니다.

세 가지를 지킵니다.

1. 모듈을 불러올 때는 아무것도 만들지 않습니다. 처음 달라고 할 때 만듭니다.
2. 내줄 때마다 살아 있는지 봅니다. 죽었으면 새로 만듭니다.
3. 화면을 만드는 함수 안에서 레이어를 받아 붙입니다.

```luau
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/OverlayLayer
const q = require("./Quad")

export type Layer = {
    read Frame: Frame,
    read Slot: q.Slot<Instance>,
    read IsDead: () -> boolean,
}

local function new(): Layer
    const slot = q.Slot<<Instance>>()
    local destroyed = false
    local everMounted = false

    const frame = q.Elem "Frame" {
        Name = "OverlayLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 1000,
        slot,
        q.OnDestroyed(function()
            destroyed = true
        end),
    }
    -- 한 번이라도 화면에 붙었는지 기억한다
    frame:GetPropertyChangedSignal("Parent"):Connect(function()
        if frame.Parent ~= nil then
            everMounted = true
        end
    end)

    local function isDead(): boolean
        if destroyed then
            return true
        end
        if frame.Parent ~= nil then
            everMounted = true
            return false
        end
        -- 붙은 적이 있는데 지금 부모가 없으면 파괴된 것이다
        return everMounted
    end

    return { Frame = frame, Slot = slot, IsDead = isDead }
end

local current: Layer? = nil

-- 처음 부를 때 만들고, 죽었으면 새로 만든다
local function get(): Layer
    const c = current
    if c ~= nil and not c.IsDead() then
        return c
    end
    const fresh = new()
    current = fresh
    return fresh
end

-- 레이어에 하나를 올리고, 닫는 함수를 돌려준다. 닫는 함수는 두 번 불러도 된다
local function open(content: Instance): () -> ()
    const layer = get()
    if layer.Frame.Parent == nil then
        warn("OverlayLayer.open: the layer is not mounted - put OverlayLayer.get().Frame into the ScreenGui that shows popups")
    end
    layer.Slot:Add(content)

    local closed = false
    return function()
        if closed then
            return
        end
        closed = true
        -- 레이어가 죽었거나 이 항목이 이미 떠났으면 슬롯을 건드리지 않는다
        if layer.IsDead() or content.Parent ~= layer.Frame then
            return
        end
        layer.Slot:WhenIdle(function(s)
            const index = s:IndexOf(content)
            if index then
                s:Remove(index)
            end
        end)
    end
end

return { new = new, get = get, open = open }
```

화면을 만드는 쪽입니다.

```luau skip
const OverlayLayer = require("@game/ReplicatedStorage/Client/UI/OverlayLayer")

local function buildUi(): ScreenGui
    return q.Elem "ScreenGui" {
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        App(),
        OverlayLayer.get().Frame, -- 만들 때마다 다시 받는다
    }
end
```

팝업을 여는 쪽은 `OverlayLayer.open(content)`를 부르고, 돌려받은 함수로 닫습니다.

코드에서 까닭이 덜 보이는 곳이 넷입니다.

- **살아 있는지를 `Parent`로 봅니다.** `q.OnDestroyed`만으로는 모자랍니다. Roblox의 기본 설정에서는 파괴를 알리는 신호가 `:Destroy()`가 끝난 뒤에 옵니다. 화면을 없애고 바로 다시 만들면 신호가 아직 안 와서 죽은 레이어를 내줍니다. `:Destroy()`는 부모를 바로 떼므로, 붙은 적이 있는데 지금 부모가 없으면 죽은 것으로 봅니다. 그래서 레이어를 일부러 떼었다가 다시 붙이는 쓰임은 안 됩니다.
- **닫을 때 [`slot:WhenIdle`](../../reference/core/06-slot.md#slotwhenidlefn)을 씁니다.** 팝업 안의 원소가 파괴되면서 다른 팝업을 닫는 일이 있습니다. 그때 슬롯이 원소를 떼는 중이면 `:Remove`가 거부됩니다. `WhenIdle`은 그 일이 끝난 뒤로 미룹니다.
- **레이어는 화면 하나에만 붙습니다.** 화면마다 레이어가 필요하면 `new()`로 따로 만들어 [`Context`](../../getting-started/16-context.md)로 넘깁니다.
- **붙지 않은 레이어에 열면 경고합니다.** 레이어를 화면에 붙이지 않으면 팝업이 에러 없이 안 보입니다. 위 코드는 열 때마다 경고하니, 자주 여는 앱이라면 한 번만 내게 줄입니다.

레이어가 죽을 때 열려 있던 팝업은 위 코드가 다루지 않습니다. 팝업이 바깥에 무언가를 남긴다면(열림을 담은 `Source`, 입력 연결), 레이어가 죽을 때 닫힌 것으로 돌려놓아야 합니다.

---

## 2. 바깥을 누르면 닫기

방법이 둘입니다.

### 화면을 덮는 투명 버튼

팝업 뒤에 화면 전체를 덮는 투명 버튼을 깝니다. 그 버튼이 눌리면 닫습니다. 팝업의 내용을 아래 `PopupEntry`로 감싸 1절의 레이어에 올립니다. `OverlayLayer.open(PopupEntry { … })`가 돌려준 닫는 함수를 `OnDismiss`에서 부릅니다.

```luau
local function PopupEntry(props: {
    read Content: Instance,
    read OnDismiss: () -> (),
}): Frame
    return q.Elem "Frame" {
        Name = "PopupEntry",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        q.Elem "TextButton" {
            Name = "Catcher",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            Selectable = false, -- 게임패드로 고를 수 없게
            ZIndex = 0, -- 내용보다 아래에 그려지게
            Activated = function()
                props.OnDismiss()
            end,
        },

        props.Content,
    }
end
```

팝업 안의 빈 곳도 눌림을 막아야 합니다. Roblox에서 눌림을 막는 것은 버튼뿐입니다. 평범한 Frame은 `Active = true`여도 눌림을 아래 버튼으로 흘립니다. 그래서 팝업 안의 빈 곳을 누르면 뒤의 투명 버튼이 눌려 팝업이 닫힙니다. 팝업의 바로 아래 자식으로 투명 `TextButton`을 하나 더 깔아 막습니다. `Size = UDim2.fromScale(1, 1)`, `ZIndex = 0`, `Selectable = false`, `Text = ""`로 둡니다.

팝업이 `UIListLayout`이나 `UIPadding`으로 자식을 늘어놓는다면 이 버튼도 한 줄로 끼어듭니다. 그럴 때는 내용을 안쪽 Frame으로 한 번 감싸고, 버튼은 바깥에 둡니다.

### 누른 자리를 계산하기

화면 어디든 눌리는 것을 듣다가, 누른 자리가 팝업의 사각형 밖이면 닫습니다.

```luau
const UserInputService = game:GetService("UserInputService")

-- 숫자 키 자리에 놓는다. 그 원소가 있는 동안만 누름을 듣는다
local function closeOnOutsidePress(surface: QuadTypes.RefOut<Frame?>, close: () -> ()): q.Effect
    return q.Effect(function()
        const conn = UserInputService.InputBegan:Connect(function(input: InputObject)
            const kind = input.UserInputType
            if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
                return
            end
            const inst = surface.Value
            if inst == nil then
                return
            end
            const p, s = inst.AbsolutePosition, inst.AbsoluteSize
            const x, y = input.Position.X, input.Position.Y
            if x < p.X or y < p.Y or x >= p.X + s.X or y >= p.Y + s.Y then
                close()
            end
        end)
        return function()
            conn:Disconnect()
        end
    end)
end

local function Menu(props: { read OnDismiss: () -> () }): Frame
    const surface = q.Ref<<Frame?>>(nil)
    return q.Elem "Frame" {
        Size = UDim2.fromOffset(200, 160),
        surface,
        closeOnOutsidePress(surface, props.OnDismiss),
        -- … 메뉴 항목 …
    }
end
```

연결은 [`q.Effect`로 만들어](../04-network-and-input-bridge.md#4-원소가-있는-동안만-듣기) 팝업이 있는 동안에만 둡니다. `InputObject.Position`은 `AbsolutePosition`과 같은 좌표라 그대로 견줍니다.

### 둘의 차이

| | 화면을 덮는 투명 버튼 | 누른 자리 계산 |
|---|---|---|
| 팝업 위에 다른 UI가 겹쳤을 때 | 무엇이 맨 위인지 엔진이 가려냅니다 | 사각형만 봅니다. 겹친 UI, 회전, 둥근 모서리를 모릅니다 |
| 닫으려고 누른 그 눌림 | 투명 버튼이 받습니다. 아래의 버튼은 눌리지 않습니다 | 아래로 그대로 갑니다. 닫히면서 그 자리의 버튼도 눌립니다 |
| 팝업 안의 빈 곳 | 위에 적은 대로 따로 막아야 합니다 | 사각형 안이라 괜찮습니다 |
| 드는 것 | 팝업마다 버튼 하나 | 팝업마다 입력 연결 하나 |

어느 쪽을 써도 마우스를 올렸을 때의 반응(`MouseEnter`)은 막지 못합니다. 엔진은 가려진 원소에도 그 신호를 보냅니다.

---

## 3. Escape는 맨 위 하나만

대화상자 위에 콤보 목록이 열려 있을 때 Escape를 누르면 콤보 목록만 닫혀야 합니다. 팝업마다 Escape를 따로 들으면 열린 것이 한꺼번에 닫힙니다. 듣는 곳을 하나로 모으고, 열린 순서대로 쌓아 둡니다.

```luau
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/EscapeStack
const UserInputService = game:GetService("UserInputService")

type Entry = { Dismiss: () -> () }

const stack: { Entry } = {}
local conn: RBXScriptConnection? = nil

local function onInput(input: InputObject, processed: boolean)
    if input.KeyCode ~= Enum.KeyCode.Escape then
        return
    end
    -- 엔진이 이미 처리한 키와 글자를 치는 중의 Escape는 넘긴다
    if processed or UserInputService:GetFocusedTextBox() ~= nil then
        return
    end
    const top = stack[#stack]
    if top ~= nil then
        top.Dismiss()
    end
end

-- 맨 위에 올리고, 내리는 함수를 돌려준다. 내리는 함수는 두 번 불러도 된다
local function push(dismiss: () -> ()): () -> ()
    const entry: Entry = { Dismiss = dismiss }
    table.insert(stack, entry)
    if conn == nil then
        conn = UserInputService.InputBegan:Connect(onInput)
    end
    local released = false
    return function()
        if released then
            return
        end
        released = true
        const index = table.find(stack, entry)
        if index ~= nil then
            table.remove(stack, index)
        end
        -- 열린 것이 없으면 연결도 끊는다
        if #stack == 0 then
            const c = conn
            if c ~= nil then
                conn = nil
                c:Disconnect()
            end
        end
    end
end

return { push = push }
```

팝업은 열릴 때 `push`로 올리고, 파괴될 때 내립니다.

```luau
const OverlayLayer = require("@game/ReplicatedStorage/Client/UI/OverlayLayer")
const EscapeStack = require("@game/ReplicatedStorage/Client/UI/EscapeStack")

local function openConfirm()
    local close: () -> () = function() end
    close = OverlayLayer.open(q.Elem "Frame" {
        Size = UDim2.fromOffset(320, 160),
        -- 여기서 올리고, 이 Frame이 파괴될 때 내린다
        q.Effect(function()
            const release = EscapeStack.push(function()
                close()
            end)
            return function()
                release()
            end
        end),
        -- … 내용 …
    })
end
```

`push`가 돌려준 함수를 `function() release() end`로 한 번 감쌌습니다. 그대로 돌려주면 `--!strict`에서 타입이 맞지 않습니다.

- **Escape로 닫히면 안 되는 모달**은 아무것도 하지 않는 함수를 올립니다. `EscapeStack.push(function() end)`입니다. 맨 위에 있는 동안 Escape가 아래 팝업으로 내려가지 않습니다.
- **닫히는 움직임이 있는 팝업**은 `push`가 돌려준 함수를 바깥 변수에 받아 두었다가, 닫기 시작할 때 직접 부릅니다. 움직임이 끝날 때까지 맨 위에 남아 다음 Escape를 받는 일을 막습니다. 두 번 불러도 됩니다.
- **게임패드**의 B 버튼으로도 닫으려면 `onInput`에서 `Enum.KeyCode.ButtonB`도 받습니다. B 버튼은 `processed`를 보지 않고 받습니다.

Studio에서 Escape를 누르면 Roblox 메뉴도 같이 열립니다.

---

## 이해 점검

```quiz
# 다시 만든 화면에 팝업이 안 뜬다

레이어를 모듈을 불러올 때 만들어 변수에 두었습니다. 화면을 없애고 다시 만든 뒤로 팝업이 에러 없이 안 보입니다. 무슨 일인가요?

- [x] 레이어가 옛 화면과 같이 파괴됐습니다. 죽은 레이어의 슬롯에 넣은 팝업은 화면에 나오지 않습니다
- [ ] 화면을 다시 만들면 `ZIndex`가 처음 값으로 돌아갑니다
- [ ] 슬롯은 한 번에 팝업 하나만 받습니다

처음 달라고 할 때 만들고, 내줄 때마다 살아 있는지 보고, 화면을 만드는 함수 안에서 받아 붙입니다.
```

```quiz
# 팝업 안의 빈 곳을 누르면 닫힌다

화면을 덮는 투명 버튼으로 "바깥을 누르면 닫기"를 만들었더니, 팝업 안의 빈 곳을 눌러도 닫힙니다. 까닭은 무엇인가요?

- [x] 평범한 Frame은 눌림을 막지 못합니다. 눌림이 뒤의 투명 버튼까지 내려갑니다
- [ ] 투명 버튼의 `ZIndex`가 팝업보다 높습니다
- [ ] `Activated`는 화면 어디를 눌러도 불립니다

Roblox에서 눌림을 막는 것은 버튼뿐입니다. 팝업의 바로 아래 자식으로 투명 `TextButton`을 깔아 막습니다.
```

```quiz
# 한꺼번에 닫히는 팝업

대화상자와 그 위의 콤보 목록이 Escape 한 번에 같이 닫힙니다. 어떻게 고치나요?

- [x] Escape를 듣는 곳을 하나로 모으고, 열린 순서대로 쌓아 맨 위 것만 닫습니다
- [ ] 팝업마다 `InputBegan` 연결에서 `gameProcessed`를 봅니다
- [ ] 콤보 목록의 `ZIndex`를 대화상자보다 높입니다

팝업마다 따로 들으면 같은 키를 모두가 받습니다. 누가 맨 위인지는 쌓아 둔 순서로 압니다.
```
