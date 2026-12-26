const gfx = require("@elume/gfx")
const window = require("@elume/window")

const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")
const Color3 = require("./Color3")

const Instance = require("./Instance")
const InstanceClass = require("./InstanceClass")

const Input = require("./Input")

-- gfx.font reads the file and adds a new font on every call, so each path is loaded once
const fonts: { [string]: gfx.Font } = {}
local default_font: gfx.Font

const function loadFont(path: string): gfx.Font
    if path == "" then
        if not default_font then
            default_font = gfx.font()
        end

        return default_font
    end

	const font = fonts[path] or gfx.font(path)
	fonts[path] = font
	return font
end

-- gfx.image decodes the file on every call, so each path is loaded once
const images: { [string]: gfx.Image } = {}

const function loadImage(path: string): gfx.Image
	const image = images[path] or gfx.image(path)
	images[path] = image
	return image
end

const function drawImage(label: InstanceClass.ImageLabel, x: number, y: number, w: number, h: number)
	if label.Image == "" or label.ImageTransparency >= 1 then
		return
	end

	const color = label.ImageColor3
	gfx.color(color.R, color.G, color.B, 1 - label.ImageTransparency)
	gfx.sprite(loadImage(label.Image), x, y, w, h)
end

const function drawText(label: InstanceClass.TextLabel, x: number, y: number, w: number, h: number)
	if label.Text == "" or label.TextTransparency >= 1 then
		return
	end

	const font = loadFont(label.Font)
	const textW, textH = gfx.measure(font, label.Text, label.TextSize)

	const textX = if label.TextXAlignment == "Left"
		then x
		elseif label.TextXAlignment == "Right" then x + w - textW
		else x + (w - textW) / 2
	const textY = if label.TextYAlignment == "Top"
		then y
		elseif label.TextYAlignment == "Bottom" then y + h - textH
		else y + (h - textH) / 2

	const color = label.TextColor3
	gfx.color(color.R, color.G, color.B, 1 - label.TextTransparency)
	gfx.text(font, label.Text, textX, textY, label.TextSize)
end

const function drawInst(inst: Instance.Instance & InstanceClass.GuiObject, parentX: number, parentY: number, parentW: number, parentH: number)
	if inst.ClassName == "ScreenGui" then
		const screenGui: InstanceClass.ScreenGui = inst :: any
		if screenGui.Enabled then
			for _, child in inst._children do
				drawInst(child :: any, parentX, parentY, parentW, parentH)
			end
		end
		return
	end

	if not inst.Visible then
		return
	end

	const size = inst.Size or UDim2.new()
	const position = inst.Position or UDim2.new()
	const anchor = inst.AnchorPoint or Vector2.zero

	const w = parentW * size.X.Scale + size.X.Offset
	const h = parentH * size.Y.Scale + size.Y.Offset
	const x = parentX + parentW * position.X.Scale + position.X.Offset - w * anchor.X
	const y = parentY + parentH * position.Y.Scale + position.Y.Offset - h * anchor.Y

    const tar: any = inst
    tar.AbsolutePosition = Vector2.new(x, y)
    tar.AbsoluteSize = Vector2.new(w, h)

	const color = inst.BackgroundColor3 or Color3.new(1, 1, 1)
	const transparency = inst.BackgroundTransparency or 0
	if transparency < 1 then
		gfx.color(color.R, color.G, color.B, 1 - transparency)
		gfx.rect(x, y, w, h)
	end

	if inst.ClassName == "TextLabel" or inst.ClassName == "TextButton" then
		drawText(inst :: any, x, y, w, h)
	elseif inst.ClassName == "ImageLabel" or inst.ClassName == "ImageButton" then
		drawImage(inst :: any, x, y, w, h)
	end

    if inst.ClassName == "TextButton" or inst.ClassName == "ImageButton" then
        table.insert(Input.buttons, inst)
    end

	for _, child in inst._children do
		drawInst(child :: any, x, y, w, h)
	end
end

return function(root: Instance.Instance & InstanceClass.Window)
	if root.ClassName ~= "Window" then
		error(`quad-elume: QuadElumeDraw needs a Window (got '{root.ClassName}')`, 2)
	end

	const width, height = window.size()
	const color = root.BackgroundColor3
	gfx.background(color.R, color.G, color.B)

	for _, child in root._children do
		drawInst(child :: any, 0, 0, width, height)
	end

    Input.processInput()
end
