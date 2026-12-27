const input = require("@elume/input")
const Instance = require("./Instance")
const InstanceClass = require("./InstanceClass")

const InputPointer = {}

InputPointer.buttons = {} :: { [any]: Instance.Instance & InstanceClass.GuiObject }

InputPointer.pressing = nil :: (Instance.Instance & InstanceClass.GuiObject)?

const function inside(mx: number, my: number, x: number, y: number, w: number, h: number): boolean
    return mx >= x and mx < x + w and my >= y and my < y + h
end

const function unrotate(b: Instance.Instance<"TextButton">, mx: number, my: number): (number, number)
    for _, r in b.Rotations do
        const dx, dy = mx - r.cx, my - r.cy
        const c, s = math.cos(-r.angle), math.sin(-r.angle)
        mx, my = r.cx + dx * c - dy * s, r.cy + dx * s + dy * c
    end
    return mx, my
end

function InputPointer.processInput()
    const mx, my = input.mouse()
    local hit = nil
    for i = #InputPointer.buttons, 1, -1 do
        const b = InputPointer.buttons[i]
        const p, s, clip = b.AbsolutePosition, b.AbsoluteSize, b.Clip
        const lx, ly = unrotate(b, mx, my)
        if
            inside(lx, ly, p.X, p.Y, s.X, s.Y)
            and (not b.Clipped or inside(mx, my, clip.Position.X, clip.Position.Y, clip.Size.X, clip.Size.Y))
        then
            hit = b
            break
        end
    end

    if input.mouse_pressed("left") then
        InputPointer.pressing = hit
    end

    if input.mouse_released("left") then
        if hit and hit == InputPointer.pressing and hit.Activated then
            hit.Activated()
        end
        InputPointer.pressing = nil
    end

    table.clear(InputPointer.buttons)
end

return InputPointer
