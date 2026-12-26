const input = require("@elume/input")
const Instance = require("./Instance")
const InstanceClass = require("./InstanceClass")

const Input = {}

Input.buttons = {} :: { [any]: Instance.Instance & InstanceClass.GuiObject }

Input.pressing = nil :: (Instance.Instance & InstanceClass.GuiObject)?

const function inside(mx: number, my: number, x: number, y: number, w: number, h: number): boolean
    return mx >= x and mx < x + w and my >= y and my < y + h
end

function Input.processInput()
    const mx, my = input.mouse()
    local hit = nil
    for i = #Input.buttons, 1, -1 do
        const b = Input.buttons[i]
        const p, s, clip = b.AbsolutePosition, b.AbsoluteSize, b._clip
        if inside(mx, my, p.X, p.Y, s.X, s.Y) and (clip == nil or inside(mx, my, clip.x, clip.y, clip.w, clip.h)) then
            hit = b
            break
        end
    end

    if input.mouse_pressed("left") then
        Input.pressing = hit
    end

    if input.mouse_released("left") then
        if hit and hit == Input.pressing and hit.Activated then
            hit.Activated()
        end
        Input.pressing = nil
    end

    table.clear(Input.buttons)
end

return Input
