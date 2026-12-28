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

const TextBoxEvents: { [string]: boolean } = {
    Focused = true,
    FocusLost = true,
    TextChanged = true,
}

const GuiObjectClasses: { [string]: boolean } = {
    Frame = true,
    TextLabel = true,
    TextButton = true,
    TextBox = true,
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

    if className == "TextBox" and TextBoxEvents[key] then
        return true
    end

    return InstanceEvent.isGuiObject(className) and GuiObjectEvents[key] == true
end

-- Calls the callback an instance took for the event, unless it is destroyed
function InstanceEvent.fire<T...>(inst: any, event: string, ...: T...)
    -- only the Event handler sets these keys, and only to functions
    const callback: ((T...) -> ())? = inst[event]
    if callback and not inst._destroyed then
        callback(...)
    end
end

return table.freeze(InstanceEvent)
