const gfx: any = require("@elume/gfx")
const window: any = require("@elume/window")
const input: any = require("@elume/input")
const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src")
const quad: any = Quad.NewModule():UseProvider(QuadElume.QuadElume)

const calls = {}
gfx.background = function() end
gfx.color = function() end
gfx.rect = function(x, y, w, h, rotation, radius)
    table.insert(calls, `rect {x} {y} {w} {h} {rotation} {radius}`)
end
gfx.push = function()
    table.insert(calls, "push")
end
gfx.pop = function()
    table.insert(calls, "pop")
end
gfx.translate = function(x, y)
    table.insert(calls, `translate {x} {y}`)
end
gfx.rotate = function(angle)
    table.insert(calls, `rotate {angle}`)
end
gfx.clip = function(x, y, w, h)
    table.insert(calls, if x then `clip {x} {y} {w} {h}` else "clip")
end
gfx.font = function()
    return {}
end
-- 10 wide per letter, as tall as the size
gfx.measure = function(_, text, size)
    return #text * 10, size
end
gfx.text = function(_, text, x, y, size)
    table.insert(calls, `text {text} {x} {y} {size}`)
end
gfx.image = function(path)
    return { path = path, width = 100, height = 50 }
end
gfx.region = function(image, x, y, w, h)
    return { path = `{image.path}[{x} {y} {w} {h}]` }
end
gfx.sprite = function(image, x, y, w, h, rotation, radius)
    table.insert(calls, `sprite {image.path} {x} {y} {w} {h} {rotation} {radius}`)
end
window.size = function()
    return 800, 600
end

local mouseX, mouseY, pressed, released = 0, 0, false, false
input.mouse = function()
    return mouseX, mouseY
end
input.mouse_pressed = function()
    return pressed
end
input.mouse_released = function()
    return released
end
local wheel = 0
input.wheel = function()
    return 0, wheel
end

const function draw(root)
    table.clear(calls)
    QuadElume.QuadElumeDraw(root)
    return table.concat(calls, "\n")
end

const function frame(size: number, extra: { [any]: any }?)
    const props: { [any]: any } = { Size = quad.UDim2.fromOffset(size, size) }
    for key, value in extra or {} do
        props[key] = value
    end
    return quad.Elem "Frame"(props)
end

-- Rotation is degrees and turns the node and its children around its center, UICorner is pixels
assert(
    draw(quad.Elem "Window" { frame(10, { Rotation = 180, UICorner = 4, frame(2) }) })
        == table.concat({
            "push",
            "translate 5 5",
            `rotate {math.pi}`,
            "translate -5 -5",
            "rect 0 0 10 10 0 4",
            "rect 0 0 2 2 0 0",
            "pop",
        }, "\n"),
    table.concat(calls, "\n")
)

-- ZIndex sorts siblings, insertion order breaks ties
const z = quad.Source(3)
const zRoot = quad.Elem "Window" {
    frame(1, { ZIndex = z }),
    frame(2, { ZIndex = 2 }),
    frame(3, { ZIndex = 2 }),
}
assert(draw(zRoot) == "rect 0 0 2 2 0 0\nrect 0 0 3 3 0 0\nrect 0 0 1 1 0 0", table.concat(calls, "\n"))
z:Set(1)
assert(draw(zRoot) == "rect 0 0 1 1 0 0\nrect 0 0 2 2 0 0\nrect 0 0 3 3 0 0", table.concat(calls, "\n"))

-- ClipsDescendants nests by intersecting, then restores the outer clip
const clipLeaf = frame(10)
const clipMiddle = frame(50, {
    Position = quad.UDim2.fromOffset(80, 0),
    ClipsDescendants = true,
    clipLeaf,
})
const clipTop = frame(100, {
    ClipsDescendants = true,
    clipMiddle,
})
const clipRoot = quad.Elem "Window" { clipTop }
assert(
    draw(clipRoot)
        == table.concat({
            "rect 0 0 100 100 0 0",
            "clip 0 0 100 100",
            "rect 80 0 50 50 0 0",
            "clip 80 0 20 50",
            "rect 80 0 10 10 0 0",
            "clip 0 0 100 100",
            "clip",
        }, "\n"),
    table.concat(calls, "\n")
)

-- Clip is the area a GuiObject shows in, set from its ClipsDescendants ancestors
const function clipOf(inst): string
    return `{inst.Clipped} {inst.Clip.Position.X} {inst.Clip.Position.Y} {inst.Clip.Size.X} {inst.Clip.Size.Y}`
end
assert(not clipTop.Clipped)
assert(clipOf(clipMiddle) == "true 0 0 100 100", clipOf(clipMiddle))
assert(clipOf(clipLeaf) == "true 80 0 20 50", clipOf(clipLeaf))

-- TextWrapped breaks at spaces, TextScaled picks the largest size that fits
const text = quad.Source("aa bb cc")
const wrapped = quad.Source(true)
const scaled = quad.Source(false)
const textRoot = quad.Elem "Window" {
    quad.Elem "TextLabel" {
        Size = quad.UDim2.fromOffset(50, 60),
        BackgroundTransparency = 1,
        Text = text,
        TextSize = 10,
        TextWrapped = wrapped,
        TextScaled = scaled,
        TextXAlignment = "Left",
    },
}
assert(draw(textRoot) == "text aa bb 0 20 10\ntext cc 0 30 10", table.concat(calls, "\n"))
wrapped:Set(false)
assert(draw(textRoot) == "text aa bb cc 0 25 10", table.concat(calls, "\n"))
text:Set("a\nb")
assert(draw(textRoot) == "text a 0 20 10\ntext b 0 30 10", table.concat(calls, "\n"))
scaled:Set(true)
assert(draw(textRoot) == "text a 0 0 30\ntext b 0 30 30", table.concat(calls, "\n"))

-- ScaleType keeps the 100x50 image's ratio in a 40x40 box
const scaleType = quad.Source("Fit")
const imageRoot = quad.Elem "Window" {
    quad.Elem "ImageLabel" {
        Size = quad.UDim2.fromOffset(40, 40),
        BackgroundTransparency = 1,
        Image = "a.png",
        ScaleType = scaleType,
    },
}
assert(draw(imageRoot) == "sprite a.png 0 10 40 20 0 0", table.concat(calls, "\n"))
scaleType:Set("Crop")
assert(draw(imageRoot) == "sprite a.png[25 0 50 50] 0 0 40 40 0 0", table.concat(calls, "\n"))
scaleType:Set("Stretch")
assert(draw(imageRoot) == "sprite a.png 0 0 40 40 0 0", table.concat(calls, "\n"))

-- a press and release on a button fires Activated, not where its clip hides it
local activated = 0
const buttonRoot = quad.Elem "Window" {
    frame(100, {
        ClipsDescendants = true,
        quad.Elem "ImageButton" {
            Position = quad.UDim2.fromOffset(80, 0),
            Size = quad.UDim2.fromOffset(40, 40),
            Activated = function()
                activated += 1
            end,
        },
    }),
}
const function click(x: number, y: number)
    mouseX, mouseY = x, y
    pressed, released = true, false
    draw(buttonRoot)
    pressed, released = false, true
    draw(buttonRoot)
    released = false
end
click(90, 10)
assert(activated == 1, `activated {activated}`)
click(110, 10)
assert(activated == 1, `activated {activated}`)
click(90, 50)
assert(activated == 1, `activated {activated}`)

-- a button inside a node turned 90 degrees is hit where it shows, not where it was
local turned = 0
const turnedRoot = quad.Elem "Window" {
    frame(100, {
        Rotation = 90,
        quad.Elem "ImageButton" {
            Size = quad.UDim2.fromOffset(50, 10),
            Activated = function()
                turned += 1
            end,
        },
    }),
}
const function clickTurned(x: number, y: number)
    mouseX, mouseY = x, y
    pressed, released = true, false
    draw(turnedRoot)
    pressed, released = false, true
    draw(turnedRoot)
    released = false
end
clickTurned(95, 25)
assert(turned == 1, `turned {turned}`)
clickTurned(25, 5)
assert(turned == 1, `turned {turned}`)
