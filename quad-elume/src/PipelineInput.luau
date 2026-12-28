const input = require("@elume/input")

const Vector2 = require("./Vector2")

const Instance = require("./Instance")
const InstanceEvent = require("./InstanceEvent")
const PipelineClip = require("./PipelineClip")
const PipelineLayout = require("./PipelineLayout")
const PipelineTextBox = require("./PipelineTextBox")

type Placed = PipelineLayout.Placed

-- One mouse button and the events it fires on buttons
type MouseButton = {
    name: "left" | "right",
    down: string,
    up: string,
    click: string,
}

const MOUSE_BUTTONS: { MouseButton } = {
    { name = "left", down = "MouseButton1Down", up = "MouseButton1Up", click = "MouseButton1Click" },
    { name = "right", down = "MouseButton2Down", up = "MouseButton2Up", click = "MouseButton2Click" },
}

-- Pixels one wheel line scrolls a ScrollingFrame
const SCROLL_STEP = 40

-- A ScrollingFrame bar held by the left button: the bar as it was grabbed, and the mouse and
-- CanvasPosition along its way at that moment
type Grab = { bar: Placed, from: number, start: number }

-- Kept between frames: the button each mouse button went down on, what the mouse was over, where it was
const pressing: { [string]: Instance.Instance? } = {}
const hovered: { [Instance.Instance]: true } = setmetatable({}, { __mode = "k" }) :: any
local lastX, lastY = 0, 0
local grab: Grab? = nil

const function inside(mx: number, my: number, x: number, y: number, w: number, h: number): boolean
    return mx >= x and mx < x + w and my >= y and my < y + h
end

-- The mouse in the entry's own unrotated space
const function unrotate(p: Placed, mx: number, my: number): (number, number)
    return PipelineClip.unrotate(p.rotations, mx, my)
end

-- The box is checked in its own unrotated space, the clip in the space of the frame that set it
const function hits(p: Placed, mx: number, my: number): boolean
    const lx, ly = unrotate(p, mx, my)
    return inside(lx, ly, p.x, p.y, p.w, p.h) and PipelineClip.contains(p.clip, mx, my)
end

const fire = InstanceEvent.fire

-- The innermost ScrollingFrame under the mouse that can move scrolls; forward is up
const function scroll(over: { Instance.Instance }, wheel: number)
    for _, inst in over do
        if inst.ClassName == "ScrollingFrame" then
            const scrolling: Instance.Instance<"ScrollingFrame"> = inst
            const room = scrolling.AbsoluteCanvasSize.Y - scrolling.AbsoluteWindowSize.Y
            if scrolling.ScrollingEnabled and room > 0 then
                const position = scrolling.CanvasPosition
                const y = math.clamp(position.Y, 0, room)
                scrolling.CanvasPosition = Vector2.new(position.X, math.clamp(y - wheel * SCROLL_STEP, 0, room))
                return
            end
        end
    end
end

-- Along the bar's way, in the frame's own unrotated space
const function along(bar: Placed, mx: number, my: number): number
    const x, y = unrotate(bar, mx, my)
    return if bar.bar == "Vertical" then y else x
end

-- Moves the grabbed bar with the mouse: the track is the frame's side, minus the bar itself
const function drag(held: Grab, mx: number, my: number)
    const bar = held.bar
    const scrolling: Instance.Instance<"ScrollingFrame"> = bar.inst :: any
    const vertical = bar.bar == "Vertical"
    const canvas, window = scrolling.AbsoluteCanvasSize, scrolling.AbsoluteWindowSize
    const room = if vertical then canvas.Y - window.Y else canvas.X - window.X
    const track = (if vertical then window.Y - bar.h else window.X - bar.w)
    if room <= 0 or track <= 0 then
        return
    end

    const start = math.clamp(held.start, 0, room)
    const value = math.clamp(start + (along(bar, mx, my) - held.from) * room / track, 0, room)
    const position = scrolling.CanvasPosition
    scrolling.CanvasPosition = if vertical then Vector2.new(position.X, value) else Vector2.new(value, position.Y)
end

const function page(track: Placed, mx: number, my: number)
    const scrolling: Instance.Instance<"ScrollingFrame"> = track.inst :: any
    if not scrolling.ScrollingEnabled then
        return
    end

    const vertical = track.bar == "Vertical"
    const canvas, window = scrolling.AbsoluteCanvasSize, scrolling.AbsoluteWindowSize
    const length = if vertical then window.Y else window.X
    const room = (if vertical then canvas.Y else canvas.X) - length
    if room <= 0 then
        return
    end

    -- where the bar is along the track, as layout drew it
    const position = scrolling.CanvasPosition
    const scroll = math.clamp(if vertical then position.Y else position.X, 0, room)
    const barLength = length * length / (length + room)
    const barStart = (length - barLength) * scroll / room
    const at = along(track, mx, my) - (if vertical then track.y else track.x)

    local value = scroll
    if at < barStart then
        value = math.max(scroll - length, 0)
    elseif at >= barStart + barLength then
        value = math.min(scroll + length, room)
    end
    scrolling.CanvasPosition = if vertical then Vector2.new(position.X, value) else Vector2.new(value, position.Y)
end

-- Fires this frame's mouse events on the laid out list
return function(placed: { Placed })
    const mx, my = input.mouse()
    const moved = mx ~= lastX or my ~= lastY
    lastX, lastY = mx, my

    -- top first, so the first button found is the one on top
    const over: { Instance.Instance } = {}
    const isOver: { [Instance.Instance]: true } = {}
    local button: Instance.Instance? = nil
    local textBox: Placed? = nil
    local bar: Placed? = nil
    local track: Placed? = nil
    local blocked = false
    for i = #placed, 1, -1 do
        const p = placed[i]
        if p.bar then
            -- a bar is drawn over the frame's children, so it is hit before them
            if button == nil and not blocked and hits(p, mx, my) then
                if p.track then
                    track = p
                else
                    bar = p
                end
                blocked = true
            end
        elseif hits(p, mx, my) then
            table.insert(over, p.inst)
            isOver[p.inst] = true
            if button == nil and not blocked then
                if InstanceEvent.isButton(p.inst.ClassName) then
                    button = p.inst
                elseif p.inst.ClassName == "TextBox" then
                    textBox = p
                    blocked = true
                elseif p.inst.Active then
                    blocked = true
                end
            end
        end
    end

    for inst in hovered do
        if not isOver[inst] then
            hovered[inst] = nil
            fire(inst, "MouseLeave", mx, my)
        end
    end

    for _, inst in over do
        if not hovered[inst] then
            hovered[inst] = true
            fire(inst, "MouseEnter", mx, my)
        elseif moved then
            fire(inst, "MouseMoved", mx, my)
        end
    end

    const _, wheel = input.wheel()
    if wheel ~= 0 then
        const event = if wheel > 0 then "MouseWheelForward" else "MouseWheelBackward"
        for _, inst in over do
            fire(inst, event, mx, my)
        end
        scroll(over, wheel)
    end

    for _, mouse in MOUSE_BUTTONS do
        if input.mouse_pressed(mouse.name) then
            pressing[mouse.name] = button
            if button then
                fire(button, mouse.down, mx, my)
            end
        end

        if input.mouse_released(mouse.name) then
            if button then
                fire(button, mouse.up, mx, my)

                if button == pressing[mouse.name] then
                    fire(button, mouse.click)
                    if mouse.name == "left" then
                        fire(button, "Activated")
                    end
                end
            end

            pressing[mouse.name] = nil
        end
    end

    -- a left press on a track beside the bar moves one frame's length toward the press
    if input.mouse_pressed("left") and track then
        page(track, mx, my)
    end

    -- a left press on a bar grabs it; it follows the mouse until the button goes up
    if input.mouse_pressed("left") and bar then
        const scrolling: Instance.Instance<"ScrollingFrame"> = bar.inst :: any
        if scrolling.ScrollingEnabled then
            const position = scrolling.CanvasPosition
            grab = {
                bar = bar,
                from = along(bar, mx, my),
                start = if bar.bar == "Vertical" then position.Y else position.X,
            }
        end
    end
    if grab then
        if input.mouse_down("left") and not grab.bar.inst._destroyed then
            drag(grab, mx, my)
        else
            grab = nil
        end
    end

    -- the text box under the mouse takes the focus on a left press; anywhere else lets it go
    if input.mouse_pressed("left") then
        if textBox then
            PipelineTextBox.press(textBox, unrotate(textBox, mx, my))
        else
            PipelineTextBox.press(nil, mx, my)
        end
    end

    const focused = PipelineTextBox.focused()
    local focusedPlaced: Placed? = nil
    for _, p in placed do
        if p.inst == focused and not p.bar then
            focusedPlaced = p
        end
    end
    if focusedPlaced then
        PipelineTextBox.frame(focusedPlaced, unrotate(focusedPlaced, mx, my))
    else
        PipelineTextBox.frame(nil, mx, my)
    end
end
