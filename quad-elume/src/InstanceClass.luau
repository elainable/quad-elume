const QuadTypes = require("../luau_packages/quad_types")
const UDim = require("./UDim")
const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")
const Color3 = require("./Color3")
const ColorSequence = require("./ColorSequence")
const NumberSequence = require("./NumberSequence")

type UDim = UDim.UDim
type UDim2 = UDim2.UDim2
type Vector2 = Vector2.Vector2
type Color3 = Color3.Color3
type ColorSequence = ColorSequence.ColorSequence
type NumberSequence = NumberSequence.NumberSequence

export type Window = {
    Name: string,
    BackgroundColor3: Color3,
}

export type ScreenGui = {
    Name: string,
    Enabled: boolean,
}

-- Event callbacks get the mouse position in screen pixels
export type PointerEvent = ((x: number, y: number) -> ())?
export type ClickEvent = (() -> ())?

export type GuiObject = {
    Name: string,
    Size: UDim2,
    Position: UDim2,
    Active: boolean,
    AnchorPoint: Vector2,
    BackgroundColor3: Color3,
    BackgroundTransparency: number,
    Visible: boolean,
    ZIndex: number,
    LayoutOrder: number,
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

-- The typed text, given each time the user changes it
export type TextChangedEvent = ((text: string) -> ())?
-- Whether Enter let go of the focus
export type FocusLostEvent = ((enterPressed: boolean) -> ())?

export type TextBox = TextLabel & {
    PlaceholderText: string,
    PlaceholderColor3: Color3,
    ClearTextOnFocus: boolean,
    MultiLine: boolean,
    TextEditable: boolean,
    -- the byte the caret is before, 1 at the start; -1 when not focused
    CursorPosition: number,
    -- the other end of the selection, -1 when nothing is selected
    SelectionStart: number,

    Focused: ClickEvent,
    FocusLost: FocusLostEvent,
    TextChanged: TextChangedEvent,
}

export type ScaleType = "Stretch" | "Fit" | "Crop"

export type ImageLabel = GuiObject & {
    Image: string,
    ImageColor3: Color3,
    ImageTransparency: number,
    ScaleType: ScaleType,
}

export type ImageButton = ImageLabel & GuiButton

export type ScrollingFrame = GuiObject & {
    CanvasSize: UDim2,
    CanvasPosition: Vector2,
    ScrollingEnabled: boolean,
    ScrollBarThickness: number,
    ScrollBarImageColor3: Color3,
    ScrollBarImageTransparency: number,

    read AbsoluteCanvasSize: Vector2,
    read AbsoluteWindowSize: Vector2,
}

-- Modifiers: children that change their parent instead of drawing

export type UIPadding = {
    Name: string,
    PaddingTop: UDim,
    PaddingBottom: UDim,
    PaddingLeft: UDim,
    PaddingRight: UDim,
}

export type FillDirection = "Vertical" | "Horizontal"
export type HorizontalAlignment = "Left" | "Center" | "Right"
export type VerticalAlignment = "Top" | "Center" | "Bottom"

export type UIListLayout = {
    Name: string,
    FillDirection: FillDirection,
    Padding: UDim,
    HorizontalAlignment: HorizontalAlignment,
    VerticalAlignment: VerticalAlignment,
}

export type UIGridLayout = {
    Name: string,
    CellSize: UDim2,
    CellPadding: UDim2,
    FillDirection: FillDirection,
    -- how many cells a row (or column) holds before the next; 0 is as many as fit
    FillDirectionMaxCells: number,
    HorizontalAlignment: HorizontalAlignment,
    VerticalAlignment: VerticalAlignment,
}

export type AspectType = "FitWithinMaxSize" | "ScaleWithParentSize"
export type DominantAxis = "Width" | "Height"

export type UIAspectRatioConstraint = {
    Name: string,
    -- width over height
    AspectRatio: number,
    AspectType: AspectType,
    DominantAxis: DominantAxis,
}

export type UISizeConstraint = {
    Name: string,
    MinSize: Vector2,
    MaxSize: Vector2,
}

-- Only the first and last keypoints are drawn: the engine fades between two colors
export type UIGradient = {
    Name: string,
    Color: ColorSequence,
    Transparency: NumberSequence,
    -- clockwise degrees; 0 runs left to right
    Rotation: number,
    -- moves the middle of the fade, a fraction of the box
    Offset: Vector2,
    Enabled: boolean,
}

export type ApplyStrokeMode = "Contextual" | "Border"

export type UIStroke = {
    Name: string,
    Color: Color3,
    Thickness: number,
    Transparency: number,
    Enabled: boolean,
    ApplyStrokeMode: ApplyStrokeMode,
}

export type InstanceClassMap = {
    Window: Window,
    ScreenGui: ScreenGui,
    Frame: Frame,
    TextLabel: TextLabel,
    TextButton: TextButton,
    TextBox: TextBox,
    ImageLabel: ImageLabel,
    ImageButton: ImageButton,
    ScrollingFrame: ScrollingFrame,
    UIPadding: UIPadding,
    UIListLayout: UIListLayout,
    UIStroke: UIStroke,
    UIGridLayout: UIGridLayout,
    UIAspectRatioConstraint: UIAspectRatioConstraint,
    UISizeConstraint: UISizeConstraint,
    UIGradient: UIGradient,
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
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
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
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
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
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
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

export type TextBoxProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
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
    PlaceholderText: Field<string>,
    PlaceholderColor3: Field<Color3>,
    ClearTextOnFocus: Field<boolean>,
    MultiLine: Field<boolean>,
    TextEditable: Field<boolean>,
    CursorPosition: Field<number>,
    SelectionStart: Field<number>,
    Focused: ClickEvent,
    FocusLost: FocusLostEvent,
    TextChanged: TextChangedEvent,
    [number]: any,
}

export type ImageLabelProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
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
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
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

export type ScrollingFrameProps = {
    Name: Field<string>,
    Size: Field<UDim2>,
    Position: Field<UDim2>,
    Active: Field<boolean>,
    AnchorPoint: Field<Vector2>,
    BackgroundColor3: Field<Color3>,
    BackgroundTransparency: Field<number>,
    Visible: Field<boolean>,
    ZIndex: Field<number>,
    LayoutOrder: Field<number>,
    Rotation: Field<number>,
    UICorner: Field<number>,
    ClipsDescendants: Field<boolean>,
    MouseEnter: PointerEvent,
    MouseLeave: PointerEvent,
    MouseMoved: PointerEvent,
    MouseWheelForward: PointerEvent,
    MouseWheelBackward: PointerEvent,
    CanvasSize: Field<UDim2>,
    CanvasPosition: Field<Vector2>,
    ScrollingEnabled: Field<boolean>,
    ScrollBarThickness: Field<number>,
    ScrollBarImageColor3: Field<Color3>,
    ScrollBarImageTransparency: Field<number>,
    [number]: any,
}

export type UIPaddingProps = {
    Name: Field<string>,
    PaddingTop: Field<UDim>,
    PaddingBottom: Field<UDim>,
    PaddingLeft: Field<UDim>,
    PaddingRight: Field<UDim>,
}

export type UIListLayoutProps = {
    Name: Field<string>,
    FillDirection: Field<FillDirection>,
    Padding: Field<UDim>,
    HorizontalAlignment: Field<HorizontalAlignment>,
    VerticalAlignment: Field<VerticalAlignment>,
}

export type UIGridLayoutProps = {
    Name: Field<string>,
    CellSize: Field<UDim2>,
    CellPadding: Field<UDim2>,
    FillDirection: Field<FillDirection>,
    FillDirectionMaxCells: Field<number>,
    HorizontalAlignment: Field<HorizontalAlignment>,
    VerticalAlignment: Field<VerticalAlignment>,
}

export type UIAspectRatioConstraintProps = {
    Name: Field<string>,
    AspectRatio: Field<number>,
    AspectType: Field<AspectType>,
    DominantAxis: Field<DominantAxis>,
}

export type UISizeConstraintProps = {
    Name: Field<string>,
    MinSize: Field<Vector2>,
    MaxSize: Field<Vector2>,
}

export type UIGradientProps = {
    Name: Field<string>,
    Color: Field<ColorSequence>,
    Transparency: Field<NumberSequence>,
    Rotation: Field<number>,
    Offset: Field<Vector2>,
    Enabled: Field<boolean>,
}

export type UIStrokeProps = {
    Name: Field<string>,
    Color: Field<Color3>,
    Thickness: Field<number>,
    Transparency: Field<number>,
    Enabled: Field<boolean>,
    ApplyStrokeMode: Field<ApplyStrokeMode>,
}

export type InstancePropsMap = {
    Window: WindowProps,
    ScreenGui: ScreenGuiProps,
    Frame: GuiObjectProps,
    TextLabel: TextLabelProps,
    TextButton: TextButtonProps,
    TextBox: TextBoxProps,
    ImageLabel: ImageLabelProps,
    ImageButton: ImageButtonProps,
    ScrollingFrame: ScrollingFrameProps,
    UIPadding: UIPaddingProps,
    UIListLayout: UIListLayoutProps,
    UIStroke: UIStrokeProps,
    UIGridLayout: UIGridLayoutProps,
    UIAspectRatioConstraint: UIAspectRatioConstraintProps,
    UISizeConstraint: UISizeConstraintProps,
    UIGradient: UIGradientProps,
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
    Active = false,
    AnchorPoint = Vector2.zero,
    BackgroundColor3 = Color3.fromRGB(163, 162, 165),
    BackgroundTransparency = 0,
    Visible = true,
    ZIndex = 1,
    LayoutOrder = 0,
    Rotation = 0,
    UICorner = 0,
    ClipsDescendants = false,

    AbsolutePosition = Vector2.zero,
    AbsoluteSize = Vector2.zero,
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
    TextButton = extend(Text, { Active = true, Text = "Button" }),
    TextBox = extend(Text, {
        Active = true,
        Text = "",
        PlaceholderText = "",
        PlaceholderColor3 = Color3.fromRGB(178, 178, 178),
        ClearTextOnFocus = true,
        MultiLine = false,
        TextEditable = true,
        CursorPosition = -1,
        SelectionStart = -1,
    }),
    ImageLabel = Image,
    ImageButton = extend(Image, { Active = true }),
    ScrollingFrame = extend(GuiObject, {
        Active = true,
        ClipsDescendants = true,
        CanvasSize = UDim2.fromScale(0, 2),
        CanvasPosition = Vector2.zero,
        ScrollingEnabled = true,
        ScrollBarThickness = 12,
        ScrollBarImageColor3 = Color3.new(1, 1, 1),
        ScrollBarImageTransparency = 0,
        AbsoluteCanvasSize = Vector2.zero,
        AbsoluteWindowSize = Vector2.zero,
    }),
    UIPadding = {
        Name = "",
        PaddingTop = UDim.new(),
        PaddingBottom = UDim.new(),
        PaddingLeft = UDim.new(),
        PaddingRight = UDim.new(),
    },
    UIListLayout = {
        Name = "",
        FillDirection = "Vertical",
        Padding = UDim.new(),
        HorizontalAlignment = "Left",
        VerticalAlignment = "Top",
    },
    UIStroke = {
        Name = "",
        Color = Color3.new(0, 0, 0),
        Thickness = 1,
        Transparency = 0,
        Enabled = true,
        ApplyStrokeMode = "Contextual",
    },
    UIGridLayout = {
        Name = "",
        CellSize = UDim2.fromOffset(100, 100),
        CellPadding = UDim2.fromOffset(5, 5),
        FillDirection = "Horizontal",
        FillDirectionMaxCells = 0,
        HorizontalAlignment = "Left",
        VerticalAlignment = "Top",
    },
    UIAspectRatioConstraint = {
        Name = "",
        AspectRatio = 1,
        AspectType = "FitWithinMaxSize",
        DominantAxis = "Width",
    },
    UIGradient = {
        Name = "",
        Color = ColorSequence.new(Color3.new(1, 1, 1)),
        Transparency = NumberSequence.new(0),
        Rotation = 0,
        Offset = Vector2.zero,
        Enabled = true,
    },
    UISizeConstraint = {
        Name = "",
        MinSize = Vector2.zero,
        MaxSize = Vector2.new(math.huge, math.huge),
    },
}

return table.freeze(InstanceClass)
