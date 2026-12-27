--[[
	Fake elume engine for the quad-elume specs.

	The `@elume/*` modules resolve to the type stubs in `.elume/` under the luau CLI, so this file fills
	their functions with fakes that record what quad-elume asks the engine to do. One spec runs in one
	process, so the stubs are shared by everything the spec requires.

	- gfx: every call is recorded as one line in `fake.calls` (`rect x y w h rotation radius [stroke]`, ...).
	  `measure` is 10 pixels per letter and as tall as the size; images are 100x50.
	- window: 800x600.
	- input: the mouse is read from `fake.mouse`; `fake.frame` clears presses and the wheel after a frame.
	- task: `delay` only queues, `fake.runTimers` fires everything queued.
]]

const gfx: any = require("@elume/gfx")
const window: any = require("@elume/window")
const input: any = require("@elume/input")
const task: any = require("@elume/task")
const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src")

const fake = {}

fake.calls = {} :: { string }

fake.mouse = {
    x = -1,
    y = -1,
    wheel = 0,
    pressed = {} :: { [string]: boolean },
    released = {} :: { [string]: boolean },
}

fake.timers = {} :: { { seconds: number, thread: thread } }

const function record(line: string)
    table.insert(fake.calls, line)
end

gfx.background = function(r: number, g: number, b: number)
    record(`background {r} {g} {b}`)
end
gfx.color = function(r: number, g: number, b: number, a: number?)
    record(`color {r} {g} {b} {a}`)
end
gfx.rect = function(x: number, y: number, w: number, h: number, rotation: number?, radius: number?, stroke: number?)
    record(`rect {x} {y} {w} {h} {rotation} {radius}` .. if stroke then ` {stroke}` else "")
end
gfx.clip = function(x: number?, y: number?, w: number?, h: number?)
    record(if x then `clip {x} {y} {w} {h}` else "clip")
end
gfx.push = function()
    record("push")
end
gfx.pop = function()
    record("pop")
end
gfx.translate = function(x: number, y: number)
    record(`translate {x} {y}`)
end
gfx.rotate = function(angle: number)
    record(`rotate {angle}`)
end
gfx.font = function(path: string?)
    record(`font {path or "system"}`)
    return { path = path or "system" }
end
gfx.measure = function(_: any, text: string, size: number): (number, number)
    return #text * 10, size
end
gfx.text = function(font: any, text: string, x: number, y: number, size: number)
    record(`text {font.path} {text} {x} {y} {size}`)
end
gfx.image = function(path: string)
    record(`image {path}`)
    return { path = path, width = 100, height = 50 }
end
gfx.region = function(image: any, x: number, y: number, w: number, h: number)
    return { path = `{image.path}[{x} {y} {w} {h}]`, width = w, height = h }
end
gfx.sprite = function(image: any, x: number, y: number, w: number?, h: number?, rotation: number?, radius: number?)
    record(`sprite {image.path} {x} {y} {w} {h} {rotation} {radius}`)
end

window.size = function()
    return 800, 600
end

input.mouse = function()
    return fake.mouse.x, fake.mouse.y
end
input.wheel = function()
    return 0, fake.mouse.wheel
end
input.mouse_pressed = function(button: string): boolean
    return fake.mouse.pressed[button] == true
end
input.mouse_released = function(button: string): boolean
    return fake.mouse.released[button] == true
end

task.delay = function(seconds: number, f: any): thread
    const thread = coroutine.create(f)
    table.insert(fake.timers, { seconds = seconds, thread = thread })
    return thread
end
task.cancel = function(thread: thread)
    for i = #fake.timers, 1, -1 do
        if fake.timers[i].thread == thread then
            table.remove(fake.timers, i)
        end
    end
end

-- A quad module with quad-elume installed
function fake.newQuad(): any
    return Quad.NewModule():UseProvider(QuadElume.QuadElume)
end

fake.draw = QuadElume.QuadElumeDraw

-- Draws one frame and returns the recorded calls, only the ones starting with a prefix when given
function fake.render(root: any, ...: string): string
    table.clear(fake.calls)
    fake.draw(root)
    return fake.only(...)
end

-- The recorded calls starting with one of the prefixes, all of them with none
function fake.only(...: string): string
    const prefixes = { ... }
    const lines = {}
    for _, line in fake.calls do
        local keep = #prefixes == 0
        for _, prefix in prefixes do
            if string.sub(line, 1, #prefix) == prefix then
                keep = true
            end
        end
        if keep then
            table.insert(lines, line)
        end
    end
    return table.concat(lines, "\n")
end

-- Draws one frame with the mouse at (x, y), then clears this frame's presses and wheel
function fake.frame(root: any, x: number, y: number)
    fake.mouse.x, fake.mouse.y = x, y
    fake.draw(root)
    table.clear(fake.mouse.pressed)
    table.clear(fake.mouse.released)
    fake.mouse.wheel = 0
end

-- Presses a mouse button at (x, y) in one frame and releases it at (toX, toY) in the next
function fake.click(root: any, x: number, y: number, button: string?, toX: number?, toY: number?)
    const name = button or "left"
    fake.mouse.pressed[name] = true
    fake.frame(root, x, y)
    fake.mouse.released[name] = true
    fake.frame(root, toX or x, toY or y)
end

-- Fires every queued task.delay
function fake.runTimers()
    const due = table.clone(fake.timers)
    table.clear(fake.timers)
    for _, timer in due do
        coroutine.resume(timer.thread)
    end
end

return fake
