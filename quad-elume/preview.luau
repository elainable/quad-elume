const QuadElume = require("./src")
const Quad = require("./luau_packages/quad_base")
const time = require("@elume/time")

const q = Quad.NewModule():UseProvider(QuadElume.QuadElume)
const UDim, UDim2, Color3, ColorSequence = q.UDim, q.UDim2, q.Color3, q.ColorSequence

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"
const TextBox = q.Elem "TextBox"
const ScrollingFrame = q.Elem "ScrollingFrame"
const UIListLayout = q.Elem "UIListLayout"
const UIPadding = q.Elem "UIPadding"
const UIStroke = q.Elem "UIStroke"
const UIGradient = q.Elem "UIGradient"

const WHITE = Color3.fromRGB(240, 240, 245)
const MUTED = Color3.fromRGB(150, 150, 165)
const PANEL = Color3.fromRGB(35, 35, 42)
const FIELD = Color3.fromRGB(24, 24, 30)
const BORDER = Color3.fromRGB(70, 70, 85)
const ACCENT = Color3.fromRGB(90, 140, 255)
const GOLD = Color3.fromRGB(255, 190, 0)

-- Styles: property bundles placed at a numeric key
const Label = q.Modifier "TextLabel" {
    Size = UDim2.new(1, 0, 0, 24),
    BackgroundTransparency = 1,
    TextColor3 = WHITE,
    TextSize = 16,
    TextXAlignment = "Left",
}

const ButtonStyle = q.Modifier "TextButton" {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = ACCENT,
    TextColor3 = WHITE,
    TextSize = 16,
    UICorner = 8,
}

const FieldStyle = q.Modifier "TextBox" {
    BackgroundColor3 = FIELD,
    TextColor3 = WHITE,
    TextSize = 16,
    TextXAlignment = "Left",
    ClearTextOnFocus = false,
    UICorner = 6,
}

const function Padding(pixels: number)
    const size = UDim.new(0, pixels)
    return UIPadding { PaddingTop = size, PaddingBottom = size, PaddingLeft = size, PaddingRight = size }
end

-- A bordered button; what goes inside comes from Children
const function Button(props: { Text: string, Activated: () -> (), Children: any? })
    return TextButton {
        ButtonStyle,
        UIStroke { Color = WHITE, Thickness = 2, Transparency = 0.6, ApplyStrokeMode = "Border" },
        Text = props.Text,
        Activated = props.Activated,
        props.Children or q.None,
    }
end

-- A bordered text box; the caller's Spread says what else the box has
const function Field(props: { Height: number, Box: any })
    return TextBox {
        FieldStyle,
        Size = UDim2.new(1, 0, 0, props.Height),
        UIStroke { Color = BORDER, ApplyStrokeMode = "Border" },
        Padding(8),
        props.Box,
    }
end

-- A card with a title, its children stacked under it
const function Panel(props: { Title: string, Children: any })
    return Frame {
        Size = UDim2.fromOffset(240, 380),
        BackgroundColor3 = PANEL,
        UICorner = 12,
        UIStroke { Color = BORDER },
        Padding(16),
        UIListLayout { Padding = UDim.new(0, 12) },

        TextLabel { Label, TextSize = 18, Text = props.Title },
        props.Children,
    }
end

-- The number turns gold from 10 on, and the bar springs to its last digit
const function Counter(props: { Start: number? })
    const count = q.Source(props.Start or 0)

    return Panel {
        Title = "카운터",
        Children = q.Slot {
            TextLabel {
                Label,
                Size = UDim2.new(1, 0, 0, 120),
                TextScaled = true,
                TextXAlignment = "Center",
                Text = count:Compute(function(c)
                    return tostring(c:Get())
                end),
                TextColor3 = count:Compute(function(c)
                    return if c:Get() >= 10 then GOLD else WHITE
                end):Apply(q.Animate { Time = 0.3 }),
                UIStroke { Color = ACCENT, Thickness = 3 },
            },
            Button {
                Text = "+ 1",
                Activated = function()
                    count:Set(count:Get() + 1)
                end,
                Children = q.Slot {
                    UIGradient { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 120, 255)), Rotation = 30 },
                },
            },
            Frame {
                Size = UDim2.new(1, 0, 0, 8),
                BackgroundColor3 = FIELD,
                UICorner = 4,
                Frame {
                    Size = count:Compute(function(c)
                        return UDim2.fromScale((c:Get() % 10 + 1) / 10, 1)
                    end):Apply(q.Animate { Time = 0.4, Style = "Back" }),
                    BackgroundColor3 = ACCENT,
                    UICorner = 4,
                },
            },
        },
    }
end

-- A name box that greets, and a MultiLine memo
const function Form(props: { Name: any })
    return Panel {
        Title = "입력",
        Children = q.Slot {
            Field {
                Height = 36,
                Box = q.Spread "TextBox" {
                    PlaceholderText = "이름",
                    Text = props.Name,
                    TextChanged = function(text: string)
                        props.Name:Set(text)
                    end,
                },
            },
            TextLabel {
                Label,
                TextColor3 = MUTED,
                TextSize = 14,
                Text = props.Name:Compute(function(n)
                    const name = n:Get()
                    return if name == "" then "이름을 입력해 보세요" else `안녕, {name}!`
                end),
            },
            Field {
                Height = 180,
                Box = q.Spread "TextBox" {
                    PlaceholderText = "메모 (여러 줄)",
                    MultiLine = true,
                    TextWrapped = true,
                    TextYAlignment = "Top",
                },
            },
        },
    }
end

-- Rows made from the Items list; clicking one puts it in the name, the button adds one
const function Items(props: { Items: any, Name: any })
    const rows = q.Slot():List(props.Items, function(ctx)
        if ctx.Item == q.KeyGone then
            return nil
        end
        if ctx.Prev then
            return ctx.Prev
        end
        const item = ctx.Item
        return TextButton {
            Size = UDim2.new(1, -10, 0, 36),
            BackgroundColor3 = PANEL,
            TextColor3 = WHITE,
            TextSize = 14,
            TextXAlignment = "Left",
            UICorner = 4,
            Padding(8),
            Text = item.Label,
            Activated = function()
                props.Name:Set(item.Label)
            end,
        }
    end, function(item)
        return item.Id
    end)

    return Panel {
        Title = "목록",
        Children = q.Slot {
            ScrollingFrame {
                Size = UDim2.new(1, 0, 1, -90),
                BackgroundColor3 = FIELD,
                CanvasSize = props.Items:Compute(function(i)
                    return UDim2.fromOffset(0, #i:Get() * 40 + 8)
                end),
                ScrollBarThickness = 6,
                ScrollBarImageColor3 = BORDER,
                Padding(4),
                UIListLayout { Padding = UDim.new(0, 4) },
                rows,
            },
            Button {
                Text = "항목 추가",
                Activated = function()
                    const items: { any } = props.Items:Get()
                    const list = table.clone(items)
                    const id = #list + 1
                    table.insert(list, { Id = id, Label = `항목 {id}` })
                    props.Items:Set(list)
                end,
            },
        },
    }
end

const starting = {}
for i = 1, 20 do
    table.insert(starting, { Id = i, Label = `항목 {i}` })
end
const app = q.Store({
    Name = q.Source(""),
    Items = q.Source(starting),
})

const root = q.Elem "Window" {
    UIListLayout {
        FillDirection = "Horizontal",
        Padding = UDim.new(0, 16),
        HorizontalAlignment = "Center",
        VerticalAlignment = "Center",
    },
    Counter {},
    Form { Name = app.Name },
    Items { Items = app.Items, Name = app.Name },
}

while true do
    QuadElume.QuadElumeDraw(root)
    time.frame()
end
