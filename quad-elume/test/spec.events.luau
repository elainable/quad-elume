const gfx: any = require("@elume/gfx")
const window: any = require("@elume/window")
const input: any = require("@elume/input")
const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src")
const quad: any = Quad.NewModule():UseProvider(QuadElume.QuadElume)

gfx.background = function() end
gfx.color = function() end
gfx.rect = function() end
gfx.font = function()
    return {}
end
gfx.measure = function()
    return 0, 0
end
gfx.text = function() end
window.size = function()
    return 800, 600
end

local mouseX, mouseY, wheel = -1, -1, 0
local down: { [string]: boolean } = {}
local up: { [string]: boolean } = {}
input.mouse = function()
    return mouseX, mouseY
end
input.wheel = function()
    return 0, wheel
end
input.mouse_pressed = function(button)
    return down[button] == true
end
input.mouse_released = function(button)
    return up[button] == true
end

local root: any
const log = {}
const function record(name: string)
    return function(...)
        const args = { ... }
        table.insert(log, if #args > 0 then `{name} {table.concat(args, " ")}` else name)
    end
end
const function frame(x: number, y: number)
    mouseX, mouseY = x, y
    QuadElume.QuadElumeDraw(root)
    table.clear(down)
    table.clear(up)
    wheel = 0
end
const function take(): string
    const text = table.concat(log, "\n")
    table.clear(log)
    return text
end

root = quad.Elem "Window" {
    quad.Elem "Frame" {
        Size = quad.UDim2.fromOffset(100, 100),
        MouseEnter = record("outer enter"),
        MouseLeave = record("outer leave"),
        MouseMoved = record("outer moved"),
        MouseWheelForward = record("outer forward"),
        MouseWheelBackward = record("outer backward"),

        quad.Elem "TextButton" {
            Size = quad.UDim2.fromOffset(50, 50),
            MouseEnter = record("button enter"),
            MouseLeave = record("button leave"),
            Activated = record("activated"),
            MouseButton1Down = record("1 down"),
            MouseButton1Up = record("1 up"),
            MouseButton1Click = record("1 click"),
            MouseButton2Down = record("2 down"),
            MouseButton2Up = record("2 up"),
            MouseButton2Click = record("2 click"),
        },
    },
}

-- hover goes to everything under the mouse, top first
frame(10, 10)
assert(take() == "button enter 10 10\nouter enter 10 10", table.concat(log, "\n"))
frame(10, 10)
assert(take() == "")
frame(70, 10)
assert(take() == "button leave 70 10\nouter moved 70 10", table.concat(log, "\n"))
frame(200, 10)
assert(take() == "outer leave 200 10", table.concat(log, "\n"))

-- the wheel goes to everything under the mouse
frame(70, 10)
take()
wheel = 1
frame(70, 10)
assert(take() == "outer forward 70 10", table.concat(log, "\n"))
wheel = -2
frame(70, 10)
assert(take() == "outer backward 70 10", table.concat(log, "\n"))

-- a left press and release on the button: down, then up, click and Activated
frame(10, 10)
take()
down.left = true
frame(10, 10)
assert(take() == "1 down 10 10", table.concat(log, "\n"))
up.left = true
frame(10, 10)
assert(take() == "1 up 10 10\n1 click\nactivated", table.concat(log, "\n"))

-- the right button clicks too, without Activated
down.right = true
frame(10, 10)
up.right = true
frame(10, 10)
assert(take() == "2 down 10 10\n2 up 10 10\n2 click", table.concat(log, "\n"))

-- released somewhere else: no click
down.left = true
frame(10, 10)
take()
up.left = true
frame(70, 10)
assert(take() == "button leave 70 10\nouter moved 70 10", table.concat(log, "\n"))

-- only buttons take button events
assert(not pcall(quad.Elem "Frame", { Activated = function() end }))
assert(not pcall(quad.Elem "TextLabel", { MouseButton1Click = function() end }))
