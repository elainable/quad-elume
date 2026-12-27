const gfx: any = require("@elume/gfx")
const window: any = require("@elume/window")
const input: any = require("@elume/input")
const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src")
const quad: any = Quad.NewModule():UseProvider(QuadElume.QuadElume)

const calls = {}
gfx.background = function(r, g, b)
    table.insert(calls, `background {r} {g} {b}`)
end
gfx.color = function(r, g, b, a)
    table.insert(calls, `color {r} {g} {b} {a}`)
end
gfx.rect = function(x, y, w, h)
    table.insert(calls, `rect {x} {y} {w} {h}`)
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

const enabled = quad.Source(true)
const root = quad.Elem "Window" {
    BackgroundColor3 = quad.Color3.new(0, 0, 1),

    quad.Elem "ScreenGui" {
        Enabled = enabled,

        quad.Elem "Frame" {
            Size = quad.UDim2.fromOffset(200, 100),
            Position = quad.UDim2.fromScale(0.5, 0.5),
            AnchorPoint = quad.Vector2.new(0.5, 0.5),
            BackgroundColor3 = quad.Color3.new(1, 0, 0),
        },
    },
}

QuadElume.QuadElumeDraw(root)
assert(table.concat(calls, "\n") == "background 0 0 1\ncolor 1 0 0 1\nrect 300 250 200 100", table.concat(calls, "\n"))

table.clear(calls)
enabled:Set(false)
QuadElume.QuadElumeDraw(root)
assert(table.concat(calls, "\n") == "background 0 0 1", table.concat(calls, "\n"))

assert(not pcall(QuadElume.QuadElumeDraw, quad.Elem "Frame" {}))
