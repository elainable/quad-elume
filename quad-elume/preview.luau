const QuadElume = require("./src")
const UDim2 = require("./src/UDim2")
const Color3 = require("./src/Color3")
const Vector2 = require("./src/Vector2")
const Quad = require("./luau_packages/quad_base")

const q = Quad.NewModule():UseProvider(QuadElume.QuadElume)

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

const count = q.Source(0)

const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const card = Frame {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,
    Rotation = 45,

    TextLabel {
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextScaled = true,
        Text = countText,
    },

    TextButton {
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
}

const root = q.Elem "Window" {
    card
}

const time = require("@elume/time")
time.set_limit(60)
while true do
    QuadElume.QuadElumeDraw(root)
    time.frame()
end
