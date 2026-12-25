const gfx = require("@elume/gfx")
const window = require("@elume/window")

const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")
const Color3 = require("./Color3")

const Instance = require("./Instance")
const InstanceClass = require("./InstanceClass")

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

	const color = inst.BackgroundColor3 or Color3.new(1, 1, 1)
	const transparency = inst.BackgroundTransparency or 0
	if transparency < 1 then
		gfx.color(color.R, color.G, color.B, 1 - transparency)
		gfx.rect(x, y, w, h)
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
end
