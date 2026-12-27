const gfx: any = require("@elume/gfx")
const window: any = require("@elume/window")
const input: any = require("@elume/input")
const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src")
const quad: any = Quad.NewModule():UseProvider(QuadElume.QuadElume)

const calls = {}
local loads = 0
gfx.background = function() end
gfx.rect = function() end
gfx.color = function(r, g, b, a)
    table.insert(calls, `color {r} {g} {b} {a}`)
end
gfx.image = function(path)
    loads += 1
    return { path = path }
end
gfx.sprite = function(image, x, y, w, h)
    table.insert(calls, `sprite {image.path} {x} {y} {w} {h}`)
end
input.mouse = function()
    return -1, -1
end
input.wheel = function()
    return 0, 0
end
window.size = function()
    return 800, 600
end

const image = quad.Source("a.png")
const root = quad.Elem "Window" {
    quad.Elem "ImageLabel" {
        Position = quad.UDim2.fromOffset(10, 20),
        Size = quad.UDim2.fromOffset(64, 32),
        BackgroundTransparency = 1,
        Image = image,
        ImageColor3 = quad.Color3.new(1, 0, 0),
        ImageTransparency = 0.5,
    },
}

QuadElume.QuadElumeDraw(root)
QuadElume.QuadElumeDraw(root)
assert(calls[1] == "color 1 0 0 0.5", calls[1])
assert(calls[2] == "sprite a.png 10 20 64 32", calls[2])
assert(loads == 1, `image loaded {loads} times`)

table.clear(calls)
image:Set("b.png")
QuadElume.QuadElumeDraw(root)
assert(calls[2] == "sprite b.png 10 20 64 32", calls[2])
assert(loads == 2, `image loaded {loads} times`)

-- an empty Image draws only the background, like Roblox
table.clear(calls)
image:Set("")
QuadElume.QuadElumeDraw(root)
assert(#calls == 0, table.concat(calls, "\n"))
