const input = require("@elume/input")
const InstanceClass = require("./InstanceClass")

const Input = {}

Input.buttons = {} :: { [any]: InstanceClass.GuiObject }

Input.pressing = nil :: any

function Input.processInput()
    const mx, my = input.mouse()
    local hit = nil
    for i = #Input.buttons, 1, -1 do
        const b = Input.buttons[i]
        if mx >= b.AbsolutePosition.X and mx < b.AbsolutePosition.X + b.AbsoluteSize.X
            and my >= b.AbsoluteSize.Y and my < b.AbsolutePosition.Y + b.AbsoluteSize.Y then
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
