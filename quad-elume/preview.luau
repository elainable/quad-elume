const QuadElume = require("./src")
const UDim = require("./src/UDim")
const UDim2 = require("./src/UDim2")
const Color3 = require("./src/Color3")
const ColorSequence = require("./src/ColorSequence")
const Quad = require("./luau_packages/quad_base")
const time = require("@elume/time")

const q = Quad.NewModule():UseProvider(QuadElume.QuadElume)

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

const function padding(pixels: number): any
    const size = UDim.new(0, pixels)
    return UIPadding { PaddingTop = size, PaddingBottom = size, PaddingLeft = size, PaddingRight = size }
end

const function title(text: string): any
    return TextLabel {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        TextColor3 = WHITE,
        TextSize = 18,
        TextXAlignment = "Left",
        Text = text,
    }
end

-- A card with a title and its children stacked under it
const function panel(name: string, children: { any }): any
    const props: { [any]: any } = {
        Size = UDim2.fromOffset(240, 360),
        BackgroundColor3 = PANEL,
        UICorner = 12,
        UIStroke { Color = BORDER },
        padding(16),
        UIListLayout { Padding = UDim.new(0, 12) },
        title(name),
    }
    for _, child in children do
        table.insert(props, child)
    end
    return Frame(props)
end

-- Counter: text outlined by a UIStroke, a button with a border, a bar moved by Animate
const count = q.Source(0)
const countText = count:Compute(function(c)
    return tostring(c:Get())
end)

const counter = panel("카운터", {
    TextLabel {
        Size = UDim2.new(1, 0, 0, 120),
        BackgroundTransparency = 1,
        TextColor3 = WHITE,
        TextScaled = true,
        Text = countText,
        UIStroke { Color = ACCENT, Thickness = 3 },
    },
    TextButton {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = ACCENT,
        TextColor3 = WHITE,
        TextSize = 16,
        UICorner = 8,
        Text = "+ 1",
        UIStroke { Color = WHITE, Thickness = 2, Transparency = 0.6, ApplyStrokeMode = "Border" },
        UIGradient { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 120, 255)), Rotation = 30 },
        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
    -- a bar that springs to the last digit of the count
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
})

-- Input: a one-line box that greets, and a MultiLine memo
const name = q.Source("")
const greeting = name:Compute(function(n)
    const value = n:Get()
    return if value == "" then "이름을 입력해 보세요" else `안녕, {value}!`
end)

const function field(height: number, props: { [string]: any }): any
    const all: { [any]: any } = {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = FIELD,
        TextColor3 = WHITE,
        TextSize = 16,
        TextXAlignment = "Left",
        ClearTextOnFocus = false,
        UICorner = 6,
        UIStroke { Color = BORDER, ApplyStrokeMode = "Border" },
        padding(8),
    }
    for key, value in props do
        all[key] = value
    end
    return TextBox(all)
end

const form = panel("입력", {
    field(36, {
        PlaceholderText = "이름",
        Text = name,
        TextChanged = function(text: string)
            name:Set(text)
        end,
    }),
    TextLabel {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        TextColor3 = MUTED,
        TextSize = 14,
        TextXAlignment = "Left",
        Text = greeting,
    },
    field(180, {
        PlaceholderText = "메모 (여러 줄)",
        MultiLine = true,
        TextWrapped = true,
        TextYAlignment = "Top",
    }),
})

-- List: thirty rows in a ScrollingFrame, laid out by UIListLayout; a click puts the row in the name
const rows: { [any]: any } = {
    Size = UDim2.new(1, 0, 1, -36),
    BackgroundColor3 = FIELD,
    CanvasSize = UDim2.fromOffset(0, 30 * 40 + 8),
    ScrollBarThickness = 6,
    ScrollBarImageColor3 = BORDER,
    padding(4),
    UIListLayout { Padding = UDim.new(0, 4) },
}
for i = 1, 30 do
    table.insert(rows, TextButton {
        Size = UDim2.new(1, -10, 0, 36),
        BackgroundColor3 = PANEL,
        TextColor3 = WHITE,
        TextSize = 14,
        TextXAlignment = "Left",
        UICorner = 4,
        Text = `  항목 {i}`,
        Activated = function()
            name:Set(`항목 {i}`)
        end,
    })
end

const list = panel("목록", { ScrollingFrame(rows) })

const root = q.Elem "Window" {
    UIListLayout {
        FillDirection = "Horizontal",
        Padding = UDim.new(0, 16),
        HorizontalAlignment = "Center",
        VerticalAlignment = "Center",
    },
    counter,
    form,
    list,
}

while true do
    QuadElume.QuadElumeDraw(root)
    time.frame()
end
