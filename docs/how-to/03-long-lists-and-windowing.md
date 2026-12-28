---
title: "03. 수천 줄짜리 목록 만들기"
description: "항목이 수천 개인 스크롤 목록을 보이는 줄만 만들어 그립니다. 스크롤을 q.Throttle로 덜 자주 따라가고, 다 그리는 목록에서는 LayoutOrder를 데이터 순서대로 채웁니다"
---
# [실전 레시피] 03. 수천 줄짜리 목록 만들기

> **대상 독자**: 항목이 수천 개에서 수만 개인 목록을 `ScrollingFrame`에 그리려는 개발자  
> **다루는 개념**: 보이는 구간만 그리기, `Slot:List`의 `UserData`, `q.Throttle`, `LayoutOrder` 채우기  
> **먼저**: `Slot:List`는 [시작하기 15장](../getting-started/15-lists.md)에서 배웁니다.

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 1. 만들 것

항목이 오천 개인 목록을 스크롤해 봅니다. 항목마다 원소를 만들면 오천 개가 한꺼번에 생깁니다. 만드는 데도, 엔진이 배치를 계산하는 데도 오래 걸립니다.

화면에 보이는 줄은 열몇 개뿐입니다. 그래서 보이는 줄과 위아래 여유 몇 줄만 만듭니다. 스크롤하면 새로 보이는 줄을 만들고, 화면 밖으로 나간 줄은 없앱니다. 계속 보이는 줄은 다시 만들지 않습니다.

---

## 2. 보이는 구간만 그리기

```luau collapse={43-48}
const ROW = 50
const BUFFER = 3

local function VirtualList(props: { Items: { { id: string, label: string } } })
    const items = props.Items
    const scrollY = q.Source(0)
    const viewportHeight = q.Source(600)

    -- 스크롤 위치와 화면 높이에서 보이는 구간을 잘라낸다
    const window = scrollY:Compute(function(y, _previous, height)
        const first = math.floor(y:Get() / ROW) + 1
        const count = math.ceil(height:Get() / ROW) + 1
        const startIndex = math.max(1, first - BUFFER)
        const endIndex = math.min(#items, first + count + BUFFER)
        const slice = {}
        for i = startIndex, endIndex do
            table.insert(slice, { item = items[i], absIndex = i })
        end
        return slice
    end, viewportHeight)

    const rows = q.Slot<<Instance>>():List(window, function(ctx: any): (any, any)
        const entry, prev, ud = ctx.Item, ctx.Prev, ctx.UserData
        if entry == q.KeyGone then
            return nil
        end
        if prev then
            -- 화면에 남아 있는 줄: 위치만 고치고 원소는 그대로 쓴다
            if ud.abs:Get() ~= entry.absIndex then
                ud.abs:Set(entry.absIndex)
            end
            return prev, ud
        end
        const abs = q.Source(entry.absIndex)
        const position: q.State<UDim2> = abs:Compute(function(a)
            return UDim2.new(0, 0, 0, (a:Get() - 1) * ROW)
        end)
        const row = q.Elem "Frame" {
            Size = UDim2.new(1, 0, 0, ROW),
            Position = position,
            BackgroundTransparency = 1,

            q.Elem "TextLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = entry.item.label,
            },
        }
        return row, { abs = abs }
    end, function(entry)
        return entry.item.id
    end)

    return q.Elem "ScrollingFrame" {
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(0, 0, 0, #items * ROW),
        ScrollBarThickness = 6,

        q.OnChange "ScrollingFrame" "CanvasPosition" (function(pos: Vector2)
            scrollY:Set(pos.Y)
        end),
        q.OnChange "ScrollingFrame" "AbsoluteWindowSize" (function(size: Vector2)
            viewportHeight:Set(size.Y)
        end),

        rows,
    }
end
```

네 부분입니다.

- **`window`**: 스크롤 위치와 화면 높이로 보이는 구간을 잘라 냅니다. 위아래로 `BUFFER`만큼 더 넣습니다. 항목마다 몇 번째인지(`absIndex`)를 같이 담습니다.
- **`rows`**: `window`를 따라가는 슬롯입니다. 끝의 함수가 항목의 `id`를 키로 돌려줍니다. 스크롤해도 계속 보이는 항목은 키가 같으니 `ctx.Prev`로 다시 옵니다.
- **줄의 위치**: 줄마다 `abs`라는 `Source`를 만들어 `Position`을 계산하고, `abs`를 `UserData`로 돌려줍니다. 다음에 같은 항목이 오면 원소를 새로 만들지 않고 `ud.abs`만 고칩니다.
- **스크롤 듣기**: `q.OnChange`로 `CanvasPosition`과 `AbsoluteWindowSize`를 듣고 두 `Source`에 넣습니다.

줄의 위치를 `UIListLayout`에 맡기지 않고 `Position`으로 직접 정합니다. `UIListLayout`은 있는 줄만 위에서부터 쌓습니다. 줄이 일부만 있으면 제자리에 놓지 못하고, 전체 높이도 알 수 없습니다. 같은 까닭으로 스크롤할 수 있는 전체 높이도 `CanvasSize`에 직접 적습니다.

키를 돌려주는 함수를 빼면 `window` 안에서의 순번이 키가 됩니다. 그러면 첫째 줄의 원소가 스크롤한 뒤에도 첫째 줄로 다시 쓰입니다. 위치는 옮겨 가는데 글자는 처음 항목의 것이 남습니다.

---

## 3. 스크롤을 덜 자주 따라가기

`CanvasPosition`은 스크롤하는 동안 아주 자주 바뀝니다. 그때마다 `window`를 다시 자르고 목록을 맞출 필요는 없습니다. [`q.Throttle`](./12-search-and-debounce.md#5-연타와-스크롤에는-qthrottle)을 붙여 0.1초에 한 번만 따라가게 합니다.

```luau skip
-- VirtualList 안에서 바뀌는 두 곳
const scrollY = q.Source(0) -- OnChange는 그대로 이것을 :Set 한다
const gatedScrollY: q.State<number> = scrollY:Apply(q.Throttle { Time = 0.1 })

const window = gatedScrollY:Compute(function(y, _previous, height)
    -- … 본문은 그대로 …
end, viewportHeight)
```

`window`가 `scrollY` 대신 `gatedScrollY`를 봅니다. 막히는 것은 알림뿐이라 `gatedScrollY:Get()`은 늘 마지막 스크롤 위치입니다.

`q.Debounce`는 여기에 맞지 않습니다. 스크롤이 멈출 때까지 새 줄이 그려지지 않아 빈 화면이 지나갑니다.

---

## 4. 확인하기와 한계

스크롤하면서 `ScrollingFrame`의 자식 수(`#scroll:GetChildren()`)를 찍어 봅니다. 목록 길이가 아니라 화면에 보이는 줄 수에 맞춰 머물러야 합니다. `rows`의 함수에서 새 줄을 만드는 쪽에 `print`를 넣으면, 계속 보이는 줄이 다시 만들어지지 않는 것도 볼 수 있습니다.

이 방식의 한계는 둘입니다.

- 모든 줄의 높이가 `ROW`로 같아야 합니다. 높이가 줄마다 다르면 줄마다의 위치를 직접 더해 가며 구해야 합니다.
- 화면 밖으로 나간 줄은 파괴됩니다. 다시 보이면 새로 만듭니다.

---

## 5. 다 그리는 목록에서 순서 채우기

다 그려도 느리지 않은 목록이면 다 그립니다. 이때는 `UIListLayout`에 배치를 맡깁니다. 항목이 중간에 끼어들거나 순서가 바뀌는 목록이라면 `LayoutOrder`를 데이터 순서대로 채워야 합니다. `:List`는 원소를 넣기만 하고 화면의 순서는 정하지 않습니다.

```luau
local function updateFn(ctx: {
    Item: any,
    Index: number,
    Offset: q.State<number>, -- 이 슬롯 앞에 놓인 자식 수
    Prev: any,
    UserData: any,
}): (any, any)
    if ctx.Item == q.KeyGone then
        return nil
    end

    if not ctx.Prev then
        -- 새 항목: 순서를 담을 Source를 만들어 UserData로 돌려준다
        const layoutOrder = q.Source(ctx.Index)
        const order: q.State<number> = layoutOrder:Depend(ctx.Offset):Compute(function(i)
            return i:Get() + ctx.Offset:Get()
        end)
        return q.Elem "Frame" {
            LayoutOrder = order,
            -- ...
        }, { layoutOrder = layoutOrder }
    end

    -- 이미 있는 항목: 순서가 바뀌었을 때만 고친다
    const layoutOrder = ctx.UserData.layoutOrder
    if layoutOrder:Get() ~= ctx.Index then
        layoutOrder:Set(ctx.Index)
    end
    return ctx.Prev, ctx.UserData
end
```

`ctx.Index`는 이 항목이 이 슬롯 안에서 몇 번째 자리인지입니다. `ctx.Offset`은 이 슬롯 앞에 놓인 자식 수를 담은 `State`입니다. 둘을 더하면 부모 안에서의 순서가 됩니다. 슬롯 앞에 제목 줄 같은 다른 자식이 있어도 밀리지 않습니다.

Roblox에서는 자식이 놓인 순서가 아니라 `LayoutOrder`가 화면의 순서를 정합니다. 그래서 데이터의 순서를 바꾸는 것만으로는 화면이 따라오지 않고, 위처럼 `LayoutOrder`를 채워야 합니다.

---

## 이해 점검

```quiz
# 스크롤해도 글자가 그대로다

2절의 목록에서 스크롤하면 줄은 따라 움직이는데 글자가 처음 항목들의 것 그대로입니다. 무엇을 빠뜨렸나요?

- [x] `:List`의 끝에 넘기는, 항목의 키를 돌려주는 함수입니다. 없으면 보이는 구간 안의 순번이 키가 되어, 같은 원소가 다른 항목에 다시 쓰입니다
- [ ] `q.Throttle`입니다. 붙이지 않으면 글자가 바뀌기 전에 다음 스크롤이 옵니다
- [ ] `CanvasSize`입니다. 전체 높이를 적지 않으면 글자가 다시 그려지지 않습니다

`ctx.Prev`는 키가 같을 때 옵니다. 키가 항목의 `id`여야 같은 항목일 때만 원소를 다시 씁니다.
```

```quiz
# 줄의 위치

보이는 줄만 만드는 목록에서 줄의 위치를 `UIListLayout`에 맡기지 않는 까닭은 무엇인가요?

- [x] 줄이 일부만 있어서 `UIListLayout`이 전체 높이와 줄의 자리를 알 수 없습니다. 몇 번째 줄인지로 `Position`을 계산하고 `CanvasSize`에 전체 높이를 적습니다
- [ ] `UIListLayout`은 `ScrollingFrame` 안에서 쓸 수 없습니다
- [ ] quad가 줄의 높이를 재서 `Position`을 대신 넣어 주기 때문입니다

quad는 줄의 높이를 재지 않습니다. 그래서 이 방식은 모든 줄의 높이가 같다고 둡니다.
```
