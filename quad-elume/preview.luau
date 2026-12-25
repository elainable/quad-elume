const time = require("@elume/time")
const Quad = require("./luau_packages/quad_base")
const QuadElume = require("./src")

const quad = Quad.NewModule():UseProvider(QuadElume.QuadElume)

const position = quad.Source(quad.UDim2.fromScale(0.5, 0.5))

const root = quad.Elem "Window" {
    BackgroundColor3 = quad.Color3.new(0.1, 0.1, 0.12),

    quad.Elem "ScreenGui" {
        quad.Elem "Frame" {
            Size = quad.UDim2.fromOffset(200, 100),
            Position = position,
            AnchorPoint = quad.Vector2.new(0.5, 0.5),
            BackgroundColor3 = quad.Color3.fromRGB(255, 80, 80),
        },
    },
}

while true do
    position:Set(quad.UDim2.new(0.5, math.sin(time.elapsed()) * 200, 0.5, 0))

    QuadElume.QuadElumeDraw(root)

    time.frame()
end
