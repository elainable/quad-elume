const QuadTypes = require("../luau_packages/quad_types")
const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")
const Color3 = require("./Color3")

type UDim2 = UDim2.UDim2
type Vector2 = Vector2.Vector2
type Color3 = Color3.Color3

export type Window = {
    Name: string,
    BackgroundColor3: Color3,
}

export type ScreenGui = {
    Name: string,
    Enabled: boolean,
}

-- The screen area a GuiObject can show in, from its ClipsDescendants ancestors
export type ClipRect = {
    read Position: Vector2,
    read Size: Vector2,
}

-- Event callbacks get the mouse position in screen pixels
export type PointerEvent = ((x: number, y: number) -> ())?
export type ClickEvent = (() -> ())?

export type GuiObject = {
    Name: string,
    Size: UDim2,
    Position: UDim2,
    AnchorPoint: Vector2,
    BackgroundColor3: Color3,
    BackgroundTransparency: number,
    Visible: boolean,
    ZIndex: number,
    Rotation: number,
    UICorner: number,
    ClipsDescendants: boolean,

    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,

    read AbsolutePosition: Vector2,
    read AbsoluteSize: Vector2,
    read Clipped: boolean,
    read Clip: ClipRect,
    read Rotations: {
        { cx: number, cy: number, angle: number }
    },
}

export type Frame = GuiObject

export type TextXAlignment = "Left" | "Center" | "Right"
export type TextYAlignment = "Top" | "Center" | "Bottom"

export type TextLabel = GuiObject & {
    Text: string,
    TextColor3: Color3,
    TextSize: number,
    TextTransparency: number,
    TextXAlignment: TextXAlignment,
    TextYAlignment: TextYAlignment,
    TextWrapped: boolean,
    TextScaled: boolean,
    Font: string,
}

export type GuiButton = {
    Activated: ClickEvent,
    MouseButton1Click: ClickEvent,
    MouseButton1Down: PointerEvent,
    MouseButton1Up: PointerEvent,
    MouseButton2Click: ClickEvent,
    MouseButton2Down: PointerEvent,
    MouseButton2Up: PointerEvent,
}

export type TextButton = TextLabel & GuiButton

export type ScaleType = "Stretch" | "Fit" | "Crop"

export type ImageLabel = GuiObject & {
    Image: string,
    ImageColor3: Color3,
    ImageTransparency: number,
    ScaleType: ScaleType,
}

export type ImageButton = ImageLabel & GuiButton

export type InstanceClassMap = {
    Window: Window,
    ScreenGui: ScreenGui,
    Frame: Frame,
    TextLabel: TextLabel,
    TextButton: TextButton,
    ImageLabel: ImageLabel,
    ImageButton: ImageButton,
}

export type InstanceClassName = keyof<InstanceClassMap>

type Field<T> = (T | QuadTypes.StateMarker<T>)?

export type WindowProps = {
    Name: Field<string>,
    BackgroundColor3: Field<Color3>,
    [number]: any,
}

export type ScreenGuiProps = {
    Name: Field<string>,
    Enabled: Field<boolean>,
    [number]: any,
}

export type GuiObjectProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    Rotation: Field<number>,
    UICorner: Field<number>,
    ClipsDescendants: Field<boolean>,
    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,
    [number]: any,
}

export type TextLabelProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    Rotation: Field<number>,
    UICorner: Field<number>,
    ClipsDescendants: Field<boolean>,
    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,
    Text: Field<string>,
    TextColor3: Field<Color3>,
    TextSize: Field<number>,
    TextTransparency: Field<number>,
    TextXAlignment: Field<TextXAlignment>,
    TextYAlignment: Field<TextYAlignment>,
    TextWrapped: Field<boolean>,
    TextScaled: Field<boolean>,
    Font: Field<string>,
    [number]: any,
}

export type TextButtonProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    Rotation: Field<number>,
    UICorner: Field<number>,
    ClipsDescendants: Field<boolean>,
    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,
    Text: Field<string>,
    TextColor3: Field<Color3>,
    TextSize: Field<number>,
    TextTransparency: Field<number>,
    TextXAlignment: Field<TextXAlignment>,
    TextYAlignment: Field<TextYAlignment>,
    TextWrapped: Field<boolean>,
    TextScaled: Field<boolean>,
    Font: Field<string>,
    Activated: ClickEvent,
    MouseButton1Click: ClickEvent,
    MouseButton1Down: PointerEvent,
    MouseButton1Up: PointerEvent,
    MouseButton2Click: ClickEvent,
    MouseButton2Down: PointerEvent,
    MouseButton2Up: PointerEvent,
    [number]: any,
}

export type ImageLabelProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    Rotation: Field<number>,
    UICorner: Field<number>,
    ClipsDescendants: Field<boolean>,
    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,
    Image: Field<string>,
    ImageColor3: Field<Color3>,
    ImageTransparency: Field<number>,
    ScaleType: Field<ScaleType>,
    [number]: any,
}

export type ImageButtonProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    Rotation: Field<number>,
    UICorner: Field<number>,
    ClipsDescendants: Field<boolean>,
    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,
    Image: Field<string>,
    ImageColor3: Field<Color3>,
    ImageTransparency: Field<number>,
    ScaleType: Field<ScaleType>,
    Activated: ClickEvent,
    MouseButton1Click: ClickEvent,
    MouseButton1Down: PointerEvent,
    MouseButton1Up: PointerEvent,
    MouseButton2Click: ClickEvent,
    MouseButton2Down: PointerEvent,
    MouseButton2Up: PointerEvent,
    [number]: any,
}

export type InstancePropsMap = {
    Window: WindowProps,
    ScreenGui: ScreenGuiProps,
    Frame: GuiObjectProps,
    TextLabel: TextLabelProps,
    TextButton: TextButtonProps,
    ImageLabel: ImageLabelProps,
    ImageButton: ImageButtonProps,
}

local function extend(base: any, extra: { [string]: any }): any
    const merged = table.clone(base)
    for key, value in extra do
        merged[key] = value
    end
    return merged
end

const GuiObject: GuiObject = {
    Name = "",
    Size = UDim2.fromOffset(100, 100),
    Position = UDim2.new(),
    AnchorPoint = Vector2.zero,
    BackgroundColor3 = Color3.fromRGB(163, 162, 165),
    BackgroundTransparency = 0,
    Visible = true,
    ZIndex = 1,
    Rotation = 0,
    UICorner = 0,
    ClipsDescendants = false,

    AbsolutePosition = Vector2.zero,
    AbsoluteSize = Vector2.zero,
    Clipped = false,
    Clip = {
        Position = Vector2.zero,
        Size = Vector2.zero,
    },
    Rotations = {},
}

const Text: TextLabel = extend(GuiObject, {
    Size = UDim2.fromOffset(200, 50),
    Text = "Label",
    TextColor3 = Color3.new(0, 0, 0),
    TextSize = 14,
    TextTransparency = 0,
    TextXAlignment = "Center",
    TextYAlignment = "Center",
    TextWrapped = false,
    TextScaled = false,
    Font = "",
})

const Image: ImageLabel = extend(GuiObject, {
    Image = "",
    ImageColor3 = Color3.new(1, 1, 1),
    ImageTransparency = 0,
    ScaleType = "Stretch",
})

const InstanceClass: InstanceClassMap = {
    Window = { Name = "", BackgroundColor3 = Color3.new(0.1, 0.1, 0.12) },
    ScreenGui = { Name = "", Enabled = true },
    Frame = GuiObject,
    TextLabel = Text,
    TextButton = extend(Text, { Text = "Button" }),
    ImageLabel = Image,
    ImageButton = extend(Image, {}),
}

return table.freeze(InstanceClass)
