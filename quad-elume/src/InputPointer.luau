const input = require("@elume/input")
const Instance = require("./Instance")
const InstanceEvent = require("./InstanceEvent")

type GuiObject = Instance.Instance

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

const InputPointer = {}

-- Every GuiObject drawn this frame, bottom first; Render fills it
InputPointer.objects = {} :: { GuiObject }

-- The button each mouse button went down on
InputPointer.pressing = {} :: { [string]: GuiObject? }

-- GuiObjects the mouse was over last frame
const hovered: { [GuiObject]: true } = setmetatable({}, { __mode = "k" }) :: any
local lastX, lastY = 0, 0

const function inside(mx: number, my: number, x: number, y: number, w: number, h: number): boolean
    return mx >= x and mx < x + w and my >= y and my < y + h
end

const function unrotate(o: GuiObject, mx: number, my: number): (number, number)
    for _, r in o.Rotations do
        const dx, dy = mx - r.cx, my - r.cy
        const c, s = math.cos(-r.angle), math.sin(-r.angle)
        mx, my = r.cx + dx * c - dy * s, r.cy + dx * s + dy * c
    end
    return mx, my
end

-- The box is checked in the object's own unrotated space, the clip on the screen
const function hits(o: GuiObject, mx: number, my: number): boolean
    const p, s, clip = o.AbsolutePosition, o.AbsoluteSize, o.Clip
    const lx, ly = unrotate(o, mx, my)

    return inside(lx, ly, p.X, p.Y, s.X, s.Y)
        and (not o.Clipped or inside(mx, my, clip.Position.X, clip.Position.Y, clip.Size.X, clip.Size.Y))
end

const function fire(o: GuiObject, event: string, ...: any)
    -- only the Event handler sets these keys, and only to functions
    const callback = (o :: any)[event] :: ((...any) -> ())?
    if callback and not o._destroyed then
        callback(...)
    end
end

function InputPointer.processInput()
    const mx, my = input.mouse()
    const moved = mx ~= lastX or my ~= lastY
    lastX, lastY = mx, my

    -- top first, so the first button found is the one on top
    const over: { GuiObject } = {}
    const isOver: { [GuiObject]: true } = {}
    local button: GuiObject? = nil
    for i = #InputPointer.objects, 1, -1 do
        const o = InputPointer.objects[i]
        if hits(o, mx, my) then
            table.insert(over, o)
            isOver[o] = true
            if button == nil and InstanceEvent.isButton(o.ClassName) then
                button = o
            end
        end
    end

    for o in hovered do
        if not isOver[o] then
            hovered[o] = nil
            fire(o, "MouseLeave", mx, my)
        end
    end

    for _, o in over do
        if not hovered[o] then
            hovered[o] = true
            fire(o, "MouseEnter", mx, my)
        elseif moved then
            fire(o, "MouseMoved", mx, my)
        end
    end

    const _, wheel = input.wheel()
    if wheel ~= 0 then
        const event = if wheel > 0 then "MouseWheelForward" else "MouseWheelBackward"
        for _, o in over do
            fire(o, event, mx, my)
        end
    end

    for _, mouse in MOUSE_BUTTONS do
        if input.mouse_pressed(mouse.name) then
            InputPointer.pressing[mouse.name] = button
            if button then
                fire(button, mouse.down, mx, my)
            end
        end

        if input.mouse_released(mouse.name) then
            if button then
                fire(button, mouse.up, mx, my)

                if button == InputPointer.pressing[mouse.name] then
                    fire(button, mouse.click)
                    if mouse.name == "left" then
                        fire(button, "Activated")
                    end
                end
            end

            InputPointer.pressing[mouse.name] = nil
        end
    end

    table.clear(InputPointer.objects)
end

return InputPointer
