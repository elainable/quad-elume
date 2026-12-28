---
title: "04. 서버와 입력을 화면에 잇기"
description: "RemoteEvent로 온 값, 키 입력, 마우스 움직임을 Source에 넣어 화면이 따라가게 합니다. 원소가 있는 동안만 듣는 법과, 끌었다 놓으면 제자리로 돌아오는 카드를 다룹니다"
---
# [실전 레시피] 04. 서버와 입력을 화면에 잇기

> **대상 독자**: 서버가 보낸 값이나 키보드, 마우스 입력을 화면에 반영하려는 개발자  
> **다루는 개념**: 바깥 신호를 `Source`에 넣기, `q.Effect`로 연결 끊기, `q.Out`과 `q.Animate`를 같이 쓰기

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 1. 바깥 신호는 `Source`에 넣습니다

서버의 `RemoteEvent`, `UserInputService`의 키 입력, 마우스 움직임은 모두 quad 밖에서 옵니다. 이벤트를 듣는 함수 안에서 라벨의 글자나 Frame의 위치를 직접 바꾸면, 화면을 바꾸는 곳이 여기저기 흩어집니다.

이 장의 예제는 모두 같은 모양입니다. 이벤트를 듣는 함수는 `Source`에 값을 넣기만 합니다. 화면은 그 `Source`를 따라갑니다.

---

## 2. 서버가 보낸 값

서버가 골드와 레벨을 `ProfileUpdated`로 보냅니다. 받는 파일과 그리는 파일을 나눕니다.

```luau
-- PlayerProfileState.luau
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const q = require("@game/ReplicatedStorage/Client/UI/Quad")

const ProfileStore = q.Store({
    Gold = q.Source(0),
    Level = q.Source(1),
})

const ProfileUpdated = ReplicatedStorage:WaitForChild("ProfileUpdated") :: RemoteEvent

ProfileUpdated.OnClientEvent:Connect(function(newData)
    if newData.Gold ~= nil then
        ProfileStore.Gold:Set(newData.Gold)
    end
    if newData.Level ~= nil then
        ProfileStore.Level:Set(newData.Level)
    end
end)

return ProfileStore
```

받는 파일은 [`Store`](../getting-started/17-store.md)를 만들고, 값이 오면 `:Set`으로 넣습니다.

```luau
-- GoldDisplay.luau
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const ProfileStore = require("./PlayerProfileState")

local function withCommas(n: number): string
    local s = tostring(math.floor(n))
    local replaced = 1
    while replaced > 0 do
        s, replaced = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
    end
    return s
end

local function GoldDisplay()
    const goldText: q.State<string> = ProfileStore.Gold:Compute(function(gold)
        return `보유 골드: {withCommas(gold:Get())} G`
    end)

    return q.Elem "TextLabel" {
        Text = goldText,
        TextColor3 = Color3.fromRGB(255, 215, 0),
        FontFace = Font.fromEnum(Enum.Font.GothamBold),
    }
end
```

그리는 파일은 `ProfileStore`만 봅니다. `RemoteEvent`를 직접 듣지 않습니다. 서버가 아무것도 보내지 않아도 `ProfileStore.Gold:Set(1500)`을 부르면 화면을 확인할 수 있습니다.

### 서버가 값을 되돌려 줄 때

화면에서 바꾼 값을 서버로 보내고, 서버가 고친 값을 다시 돌려주는 흐름이 있습니다. 이때 돌아온 값은 [`:SetIfChanged`](../reference/core/02-source.md#sourcesetifchangedv)로 넣습니다.

`:Set`은 같은 값을 넣어도 따라가는 쪽에 알립니다. 값이 바뀌면 서버로 보내게 해 두었다면, 돌아온 값이 다시 서버로 나가고 그것이 또 돌아옵니다. 이것이 끝없이 되풀이됩니다. `:SetIfChanged`는 같은 값이면 아무것도 하지 않습니다.

테이블은 내용이 같아도 받을 때마다 새 테이블이라 `:SetIfChanged`로 걸러지지 않습니다. 그런 값은 사용자가 화면에서 바꿨을 때만 서버로 보내게 합니다.

---

## 3. 키 입력

`Tab` 키로 인벤토리를 여닫습니다.

```luau
const UserInputService = game:GetService("UserInputService")

const isInventoryOpen = q.Source(false)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end
    if input.KeyCode == Enum.KeyCode.Tab then
        isInventoryOpen:Set(not isInventoryOpen:Get())
    end
end)

local function InventoryModal()
    return q.Elem "Frame" {
        Size = UDim2.fromOffset(500, 400),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),

        Visible = isInventoryOpen,

        q.Elem "TextButton" {
            Text = "X",
            Activated = function()
                isInventoryOpen:Set(false)
            end,
        },
    }
end
```

키를 듣는 함수는 `isInventoryOpen`을 뒤집기만 합니다. 창의 `Visible`이 그 값을 따라갑니다. 닫기 버튼도 같은 `Source`에 `false`를 넣습니다. 값을 넣는 곳이 둘이어도 화면을 바꾸는 곳은 하나입니다.

---

## 4. 원소가 있는 동안만 듣기

2절과 3절에는 연결을 끊는 코드가 없습니다. 화면에 조준점이 떠 있는 동안에만 마우스를 듣고 싶다면, 연결을 [`q.Effect`](../getting-started/08-observer-effect.md) 안에서 만들고 끊는 함수를 돌려줍니다.

```luau continue
local function CrosshairOverlay()
    const mousePos = q.Source(Vector2.zero)
    const dotPosition: q.State<UDim2> = mousePos:Compute(function(pos)
        const p = pos:Get()
        return UDim2.fromOffset(p.X, p.Y)
    end)

    return q.Elem "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        -- 여기서 연결하고, 원소가 파괴될 때 끊는다
        q.Effect(function()
            const conn = UserInputService.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement then
                    mousePos:Set(Vector2.new(input.Position.X, input.Position.Y))
                end
            end)
            return function()
                conn:Disconnect()
            end
        end),

        q.Elem "Frame" {
            Size = UDim2.fromOffset(8, 8),
            Position = dotPosition,
            BackgroundColor3 = Color3.fromRGB(255, 0, 0),
        },
    }
end
```

`q.Effect`를 Frame의 숫자 키 자리에 놓았습니다. Frame이 파괴되면 quad가 돌려받은 함수를 불러 연결을 끊습니다.

끊는 일만 필요하면 [`q.OnDestroyed`](../getting-started/09-lifecycle-hooks.md)가 더 짧습니다. 연결은 컴포넌트 함수 안에서 만들고, `q.OnDestroyed(function() conn:Disconnect() end)`를 숫자 키 자리에 놓습니다.

---

## 5. 끌었다 놓으면 돌아오는 카드

카드를 끌다가 놓으면 제자리로 미끄러져 돌아옵니다. 끄는 동안에는 엔진의 `UIDragDetector`가 `Position`을 직접 바꾸고, 놓은 뒤에는 `q.Animate`가 `Position`을 움직입니다. 한 프로퍼티를 둘이 건드립니다.

```luau continue
const HOME = UDim2.fromScale(0.5, 0.5)
const home = q.Source(HOME) -- 놓으면 돌아갈 자리
const dragged = q.Source(HOME) -- 끄는 동안의 위치

const card = q.Elem "Frame" {
    Size = UDim2.fromOffset(120, 160),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = home:Apply(q.Animate { Time = 0.25, Dedup = false }),
    q.Out "Frame" "Position" (dragged),

    q.Elem "UIDragDetector" {
        DragEnd = function()
            home:Set(HOME)
        end,
    },
}
```

`Source`를 둘로 나눕니다.

- `home`은 돌아갈 자리입니다. `q.Animate`를 붙여 `Position`에 꽂습니다.
- `dragged`는 끄는 동안의 위치입니다. [`q.Out`](../getting-started/06-flowing-back.md)으로 받아 둡니다. 카드가 돌아오는 데는 쓰이지 않습니다. 끄는 동안의 위치를 다른 곳에서 쓰고 싶을 때 읽습니다.

끄는 동안의 위치가 필요하다고 `home` 하나에 `q.Out`까지 걸면 안 됩니다. 돌아오는 도중의 위치가 `q.Out`으로 같은 `Source`에 다시 들어가서, 움직임이 첫 프레임에서 멈춥니다.

`Dedup = false`도 필요합니다. `home`에는 늘 같은 `HOME`이 들어 있습니다. 놓을 때 `home:Set(HOME)`을 불러도 quad가 보기에는 목표가 그대로입니다. quad는 목표가 같으면 움직이지 않는데, 이때 보는 것은 지난번에 넘긴 목표이지 지금 화면의 위치가 아닙니다. `Dedup = false`를 주면 목표가 같아도 다시 움직입니다([레퍼런스: Tween과 Animate](../reference/roblox/06-tween-animate.md)).

이 예제는 엔진이 `Position`을 바꾸는 것을 흉내 내어 확인했습니다. 실제 기기에서 끌어서 확인하지는 않았습니다.

---

## 이해 점검

```quiz
# 서버에서 온 값을 그리는 파일

2절의 `GoldDisplay.luau`를 서버가 값을 보내지 않는 상태에서 확인하려면 무엇을 하면 되나요?

- [x] `ProfileStore.Gold:Set(1500)`을 부릅니다. 그리는 파일은 `ProfileStore`만 봅니다
- [ ] `ProfileUpdated`를 클라이언트에서 직접 발사합니다
- [ ] `GoldDisplay` 안에 `OnClientEvent` 연결을 하나 더 만듭니다

이벤트를 듣는 곳과 그리는 곳을 나눠 두었기 때문에, 그리는 쪽은 `Source`에 값만 들어오면 됩니다.
```

```quiz
# 놓아도 돌아오지 않는 카드

5절에서 `Dedup = false`를 빼면 카드를 놓아도 제자리로 돌아오지 않습니다. 까닭은 무엇인가요?

- [x] `home`의 값이 늘 `HOME`이라, quad가 목표가 그대로라고 보고 움직이지 않습니다. 화면의 실제 위치는 보지 않습니다
- [ ] `q.Out`이 `home`의 값을 끄는 동안의 위치로 바꿔 놓았기 때문입니다
- [ ] `UIDragDetector`가 놓은 뒤에도 `Position`을 붙잡고 있기 때문입니다

quad는 지난번에 넘긴 목표와 새 목표를 견줍니다. 엔진이 그사이에 프로퍼티를 옮겨 놓은 것은 알지 못합니다.
```
