const input = require("@elume/input")
const Instance = require("./Instance")
const InstanceClass = require("./InstanceClass")

const Pointer = {}

Pointer.buttons = {} :: { [any]: Instance.Instance & InstanceClass.GuiObject }

Pointer.pressing = nil :: (Instance.Instance & InstanceClass.GuiObject)?

const function inside(mx: number, my: number, x: number, y: number, w: number, h: number): boolean
    return mx >= x and mx < x + w and my >= y and my < y + h
end

function Pointer.processInput()
    const mx, my = input.mouse()
    local hit = nil
    for i = #Pointer.buttons, 1, -1 do
        const b = Pointer.buttons[i]
        const p, s, clip = b.AbsolutePosition, b.AbsoluteSize, b._clip
        if inside(mx, my, p.X, p.Y, s.X, s.Y) and (clip == nil or inside(mx, my, clip.x, clip.y, clip.w, clip.h)) then
            hit = b
            break
        end
    end

    if input.mouse_pressed("left") then
        Pointer.pressing = hit
    end

    if input.mouse_released("left") then
        if hit and hit == Pointer.pressing and hit.Activated then
            hit.Activated()
        end
        Pointer.pressing = nil
    end

    table.clear(Pointer.buttons)
end

return Pointer
