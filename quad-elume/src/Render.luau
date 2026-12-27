const gfx = require("@elume/gfx")
const window = require("@elume/window")

const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")

const Instance = require("./Instance")

const InputPointer = require("./InputPointer")
const RenderText = require("./RenderText")
const RenderImage = require("./RenderImage")

type Rect = { x: number, y: number, w: number, h: number }

-- gfx.clip does not nest, so the clip of the nearest ClipsDescendants ancestor is kept here
local clip: any = nil
local rotations: { { cx: number, cy: number, angle: number } } = {}

const function setClip(rect: Rect?)
    if rect then
        gfx.clip(rect.x, rect.y, rect.w, rect.h)
    else
        gfx.clip()
    end
end

const function intersect(outer: Rect?, inner: Rect): Rect
    if outer == nil then
        return inner
    end

    const x = math.max(outer.x, inner.x)
    const y = math.max(outer.y, inner.y)
    const right = math.min(outer.x + outer.w, inner.x + inner.w)
    const bottom = math.min(outer.y + outer.h, inner.y + inner.h)
    return { x = x, y = y, w = math.max(right - x, 0), h = math.max(bottom - y, 0) }
end

const function zIndexOf(inst: any): number
    return inst.ZIndex or 1
end

-- Siblings draw from the lowest ZIndex up, in insertion order within one ZIndex
const function byZIndex(children: { any }): { any }
    local ordered = true
    for i = 2, #children do
        if zIndexOf(children[i]) < zIndexOf(children[i - 1]) then
            ordered = false
            break
        end
    end

    if ordered then
        return children
    end

    const index = {}
    for i, child in children do
        index[child] = i
    end

    const sorted = table.clone(children)
    table.sort(sorted, function(a, b)
        const za, zb = zIndexOf(a), zIndexOf(b)
        if za ~= zb then
            return za < zb
        end
        return index[a] < index[b]
    end)
    return sorted
end

local drawInst: (inst: any, parentX: number, parentY: number, parentW: number, parentH: number) -> ()

const function drawChildren(inst: Instance.Instance, x: number, y: number, w: number, h: number)
    for _, child in byZIndex(inst._children) do
        drawInst(child, x, y, w, h)
    end
end

function drawInst(inst: Instance.Instance, parentX: number, parentY: number, parentW: number, parentH: number)
    if inst.ClassName == "ScreenGui" then
        const screenGui: Instance.Instance<"ScreenGui"> = inst

        if screenGui.Enabled then
            drawChildren(inst, parentX, parentY, parentW, parentH)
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

    const cx, cy = x + w / 2, y + h / 2
    const rotation = math.rad(inst.Rotation)
    const rotated = rotation ~= 0
    if rotated then
        gfx.push()
        gfx.translate(cx, cy)
        gfx.rotate(rotation)
        gfx.translate(-cx, -cy)

        table.insert(rotations, { cx = cx, cy = cy, angle = rotation })
    end

    const transparency = inst.BackgroundTransparency
    const color = inst.BackgroundColor3
    const radius = inst.UICorner
    if transparency < 1 then
        gfx.color(color.R, color.G, color.B, 1 - transparency)
        gfx.rect(x, y, w, h, 0, radius)
    end

    if inst.ClassName == "TextLabel" or inst.ClassName == "TextButton" then
        RenderText(inst :: any, x, y, w, h)
    elseif inst.ClassName == "ImageLabel" or inst.ClassName == "ImageButton" then
        RenderImage(inst :: any, x, y, w, h, 0, radius)
    end

    if inst.ClassName == "TextButton" or inst.ClassName == "ImageButton" then
        tar.Clip = clip
        tar.Rotations = table.clone(rotations)
        table.insert(InputPointer.buttons, inst)
    end

    if inst.ClipsDescendants then
        const outer = clip
        -- FIXME
        clip = intersect(outer, { x = x, y = y, w = w, h = h })
        setClip(clip)
        drawChildren(inst, x, y, w, h)
        clip = outer
        setClip(outer)
    else
        drawChildren(inst, x, y, w, h)
    end

    if rotated then
        gfx.pop()
        table.remove(rotations)
    end
end

return function(root: Instance.Instance<"ScreenGui">)
    if root.ClassName ~= "Window" then
        error(`quad-elume: QuadElumeDraw needs a Window (got '{root.ClassName}')`, 2)
    end

    const width, height = window.size()
    const color = root.BackgroundColor3
    gfx.background(color.R, color.G, color.B)

    drawChildren(root, 0, 0, width, height)

    InputPointer.processInput()
end
