-- Event callbacks an instance takes as props, by the classes that fire them
const GuiObjectEvents: { [string]: boolean } = {
    MouseEnter = true,
    MouseLeave = true,
    MouseMoved = true,
    MouseWheelForward = true,
    MouseWheelBackward = true,
}

const ButtonEvents: { [string]: boolean } = {
    Activated = true,
    MouseButton1Click = true,
    MouseButton1Down = true,
    MouseButton1Up = true,
    MouseButton2Click = true,
    MouseButton2Down = true,
    MouseButton2Up = true,
}

const GuiObjectClasses: { [string]: boolean } = {
    Frame = true,
    TextLabel = true,
    TextButton = true,
    ImageLabel = true,
    ImageButton = true,
    ScrollingFrame = true,
}

const InstanceEvent = {}

function InstanceEvent.isButton(className: string): boolean
    return className == "TextButton" or className == "ImageButton"
end

function InstanceEvent.isGuiObject(className: string): boolean
    return GuiObjectClasses[className] == true
end

function InstanceEvent.has(className: string, key: string): boolean
    if InstanceEvent.isButton(className) and ButtonEvents[key] then
        return true
    end

    return InstanceEvent.isGuiObject(className) and GuiObjectEvents[key] == true
end

return table.freeze(InstanceEvent)
