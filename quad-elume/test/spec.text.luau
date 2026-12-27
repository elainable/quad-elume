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
gfx.font = function(path)
    loads += 1
    return { path = path }
end
gfx.measure = function(font, text, size)
    return #text * 10, size
end
gfx.text = function(font, text, x, y, size)
    table.insert(calls, `text {font.path} {text} {x} {y} {size}`)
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

const align = quad.Source("Center")
const root = quad.Elem "Window" {
    quad.Elem "TextLabel" {
        Size = quad.UDim2.fromOffset(200, 50),
        BackgroundTransparency = 1,
        Text = "hello",
        TextSize = 20,
        TextColor3 = quad.Color3.new(0, 1, 0),
        TextXAlignment = align,
        Font = "font.ttf",
    },
}

-- "hello" is 50 wide and 20 tall in a 200x50 box
QuadElume.QuadElumeDraw(root)
assert(table.concat(calls, "\n") == "color 0 1 0 1\ntext font.ttf hello 75 15 20", table.concat(calls, "\n"))

table.clear(calls)
align:Set("Left")
QuadElume.QuadElumeDraw(root)
assert(calls[2] == "text font.ttf hello 0 15 20", calls[2])

table.clear(calls)
align:Set("Right")
QuadElume.QuadElumeDraw(root)
assert(calls[2] == "text font.ttf hello 150 15 20", calls[2])

assert(loads == 1, `font loaded {loads} times`)

-- an empty Font loads the system font once
table.clear(calls)
const systemFont = quad.Elem "Window" {
    quad.Elem "TextLabel" { BackgroundTransparency = 1 },
    quad.Elem "TextLabel" { BackgroundTransparency = 1 },
}
QuadElume.QuadElumeDraw(systemFont)
QuadElume.QuadElumeDraw(systemFont)
assert(calls[2] == "text nil Label 75 18 14", calls[2])
assert(loads == 2, `font loaded {loads} times`)
