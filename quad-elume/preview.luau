const gfx = require("@elume/gfx")
const window = require("@elume/window")
const time = require("@elume/time")
const Quad = require("./luau_packages/quad_base")
const QuadElume = require("./src")

const quad = Quad.NewModule():UseProvider(QuadElume.QuadElume)

const position = quad.Source(quad.UDim2.fromScale(0.5, 0.5))

const root = quad.Elem "Frame" {
    Size = quad.UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,

    quad.Elem "Frame" {
        Size = quad.UDim2.fromOffset(200, 100),
        Position = position,
        AnchorPoint = quad.Vector2.new(0.5, 0.5),
        BackgroundColor3 = quad.Color3.fromRGB(255, 80, 80),
    },
}

gfx.background(0.1, 0.1, 0.12)

while true do
    position:Set(quad.UDim2.new(0.5, math.sin(time.elapsed()) * 200, 0.5, 0))

    const width, height = window.size()

    QuadElume.QuadElumeDraw(root, width, height)

    time.frame()
end
