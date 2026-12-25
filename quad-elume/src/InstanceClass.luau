const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")
const Color3 = require("./Color3")

type UDim2 = UDim2.UDim2
type Vector2 = Vector2.Vector2
type Color3 = Color3.Color3

export type ScreenGui = {
    Name: string,
    Enabled: boolean,
}

export type GuiObject = {
    Name: string,
    Size: UDim2,
    Position: UDim2,
    AnchorPoint: Vector2,
    BackgroundColor3: Color3,
    BackgroundTransparency: number,
    Visible: boolean,
    ZIndex: number,
}

export type Frame = GuiObject

export type TextLabel = GuiObject & {
    Text: string,
    TextColor3: Color3,
    TextSize: number,
    Font: string,
}

export type TextButton = TextLabel

export type ImageLabel = GuiObject & {
    Image: string,
    ImageColor3: Color3,
    ImageTransparency: number,
}

export type ImageButton = ImageLabel

export type InstanceClassMap = {
    ScreenGui: ScreenGui,
    Frame: Frame,
    TextLabel: TextLabel,
    TextButton: TextButton,
    ImageLabel: ImageLabel,
    ImageButton: ImageButton,
}

export type InstanceClassName = keyof<InstanceClassMap>

type function Partial(target: type)
    const out = types.newtable()
    const parts = if target:is("intersection") then target:components()
                    else { target }

    for _, part in parts do
        for key, property in part:properties() do
            if property.read then
                out:setproperty(key, types.optional(property.read))
            end
        end
    end

    out:setindexer(types.number, types.any)

    return out
end

export type Props<K> = Partial<index<InstanceClassMap, K>>
export type Elem = <K>(name: K & InstanceClassName) -> (props: Props<K>) -> index<InstanceClassMap, K>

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
}

const Text: TextLabel = extend(GuiObject, {
    Size = UDim2.fromOffset(200, 50),
    Text = "Label",
    TextColor3 = Color3.new(0, 0, 0),
    TextSize = 14,
    Font = "",
})

const Image: ImageLabel = extend(GuiObject, {
    Image = "",
    ImageColor3 = Color3.new(1, 1, 1),
    ImageTransparency = 0,
})

const InstanceClass: InstanceClassMap = {
    ScreenGui = { Name = "", Enabled = true },
    Frame = GuiObject,
    TextLabel = Text,
    TextButton = extend(Text, { Text = "Button" }),
    ImageLabel = Image,
    ImageButton = Image,
}

return table.freeze(InstanceClass)

