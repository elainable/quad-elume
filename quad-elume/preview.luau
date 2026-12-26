const time = require("@elume/time")
const Quad = require("./luau_packages/quad_base")
const QuadElume = require("./src")

const quad = Quad.NewModule():UseProvider(QuadElume.QuadElume)

-- elume ships no font; point this at any .ttf/.otf (relative paths start at this folder)
const FONT = "C:/Windows/Fonts/segoeui.ttf"

const position = quad.Source(quad.UDim2.fromScale(0.5, 0.5))

const root = quad.Elem "Window" {
    BackgroundColor3 = quad.Color3.new(0.1, 0.1, 0.12),

    quad.Elem "ScreenGui" {
        quad.Elem "Frame" {
            Size = quad.UDim2.fromOffset(200, 100),
            Position = position,
            AnchorPoint = quad.Vector2.new(0.5, 0.5),
            BackgroundColor3 = quad.Color3.fromRGB(255, 80, 80),

            quad.Elem "TextLabel" {
                Size = quad.UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "quad-elume",
                TextSize = 24,
                TextColor3 = quad.Color3.new(1, 1, 1),
                Font = FONT,
            },
        },
    },
}

while true do
    position:Set(quad.UDim2.new(0.5, math.sin(time.elapsed()) * 200, 0.5, 0))

    QuadElume.QuadElumeDraw(root)

    time.frame()
end
