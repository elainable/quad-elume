const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")

const UDim = require("./UDim")
const Instance = require("./Instance")
const InstanceEvent = require("./InstanceEvent")
const PipelineClip = require("./PipelineClip")

export type Rotation = PipelineClip.Rotation
export type Rect = PipelineClip.Rect
export type Clip = PipelineClip.Clip

-- One GuiObject as it shows this frame
export type Placed = {
    inst: Instance.Instance,
    -- the unrotated box, screen pixels
    x: number,
    y: number,
    w: number,
    h: number,
    -- the area its ClipsDescendants ancestors leave, nil when none
    clip: Clip?,
    -- the turns of its ancestors and itself, root first; shared, never changed
    rotations: { Rotation },
    -- its UIStroke child, if any
    stroke: Instance.Instance<"UIStroke">?,
    -- the box inside its UIPadding, where text goes; nil without one
    content: Rect?,
    -- set on the entry that draws a ScrollingFrame's bar over its children, to the way it scrolls;
    -- input grabs it instead of hovering it
    bar: ("Vertical" | "Horizontal")?,
    -- true when that entry is the whole side the bar runs along, drawn as nothing; a press on it pages
    track: boolean?,
}

-- The modifier children of one instance, the first of each class
type Modifiers = {
    padding: Instance.Instance<"UIPadding">?,
    list: Instance.Instance<"UIListLayout">?,
    stroke: Instance.Instance<"UIStroke">?,
}

-- A top left that a UIListLayout picked, replacing Position and AnchorPoint
type At = { x: number, y: number }

const NO_ROTATIONS: { Rotation } = {}


const function zIndexOf(inst: Instance.Instance): number
    return inst.ZIndex or 1
end

-- Siblings draw from the lowest ZIndex up, in insertion order within one ZIndex
const function byZIndex(children: { Instance.Instance }): { Instance.Instance }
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

const function modifiersOf(inst: Instance.Instance): Modifiers
    const found: Modifiers = {}
    for _, child in inst._children do
        const className = child.ClassName
        if className == "UIPadding" and found.padding == nil then
            found.padding = child
        elseif className == "UIListLayout" and found.list == nil then
            found.list = child
        elseif className == "UIStroke" and found.stroke == nil then
            found.stroke = child
        end
    end
    return found
end

const function udim(value: UDim.UDim, length: number): number
    return length * value.Scale + value.Offset
end

const function sizeOf(inst: Instance.Instance, parent: Rect): (number, number)
    const size = inst.Size or UDim2.new()
    return udim(size.X, parent.w), udim(size.Y, parent.h)
end

const function pad(box: Rect, padding: Instance.Instance<"UIPadding">): Rect
    const left = udim(padding.PaddingLeft, box.w)
    const right = udim(padding.PaddingRight, box.w)
    const top = udim(padding.PaddingTop, box.h)
    const bottom = udim(padding.PaddingBottom, box.h)
    return { x = box.x + left, y = box.y + top, w = box.w - left - right, h = box.h - top - bottom }
end

-- Lines the visible GuiObject children up by LayoutOrder, then by insertion order
const function arrange(children: { Instance.Instance }, box: Rect, list: Instance.Instance<"UIListLayout">): { [Instance.Instance]: At }
    const items: { Instance.Instance } = {}
    const index: { [Instance.Instance]: number } = {}
    for i, child in children do
        if InstanceEvent.isGuiObject(child.ClassName) and child.Visible then
            table.insert(items, child)
            index[child] = i
        end
    end
    table.sort(items, function(a: Instance.Instance, b: Instance.Instance): boolean
        if a.LayoutOrder ~= b.LayoutOrder then
            return a.LayoutOrder < b.LayoutOrder
        end
        return index[a] < index[b]
    end)

    const vertical = list.FillDirection == "Vertical"
    const gap = udim(list.Padding, if vertical then box.h else box.w)

    const widths: { number } = {}
    const heights: { number } = {}
    local total = 0
    for i, child in items do
        widths[i], heights[i] = sizeOf(child, box)
        total += if vertical then heights[i] else widths[i]
    end
    total += gap * math.max(#items - 1, 0)

    -- where the stack starts along its direction, and where one item sits across it
    const function along(alignment: string, room: number): number
        if alignment == "Center" then
            return room / 2
        elseif alignment == "Right" or alignment == "Bottom" then
            return room
        end
        return 0
    end

    const at: { [Instance.Instance]: At } = {}
    if vertical then
        local y = box.y + along(list.VerticalAlignment, box.h - total)
        for i, child in items do
            at[child] = { x = box.x + along(list.HorizontalAlignment, box.w - widths[i]), y = y }
            y += heights[i] + gap
        end
    else
        local x = box.x + along(list.HorizontalAlignment, box.w - total)
        for i, child in items do
            at[child] = { x = x, y = box.y + along(list.VerticalAlignment, box.h - heights[i]) }
            x += widths[i] + gap
        end
    end
    return at
end

local place: (inst: Instance.Instance, parent: Rect, clip: Clip?, rotations: { Rotation }, out: { Placed }, at: At?) -> ()

const function placeChildren(inst: Instance.Instance, box: Rect, clip: Clip?, rotations: { Rotation }, out: { Placed }, modifiers: Modifiers)
    if modifiers.padding then
        box = pad(box, modifiers.padding)
    end
    const at = if modifiers.list then arrange(inst._children, box, modifiers.list) else nil

    for _, child in byZIndex(inst._children) do
        place(child, box, clip, rotations, out, if at then at[child] else nil)
    end
end

-- The bars of a ScrollingFrame, as entries drawn over its children
const function placeBars(inst: Instance.Instance<"ScrollingFrame">, box: Rect, canvas: Rect, clip: Clip?, rotations: { Rotation }, out: { Placed })
    const thickness = inst.ScrollBarThickness
    if thickness <= 0 then
        return
    end

    -- the tracks go under the bars, so a bar is hit first where they meet
    if canvas.h > box.h then
        table.insert(out, { inst = inst, x = box.x + box.w - thickness, y = box.y, w = thickness, h = box.h, clip = clip, rotations = rotations, bar = "Vertical" :: "Vertical", track = true })
    end
    if canvas.w > box.w then
        table.insert(out, { inst = inst, x = box.x, y = box.y + box.h - thickness, w = box.w, h = thickness, clip = clip, rotations = rotations, bar = "Horizontal" :: "Horizontal", track = true })
    end

    if canvas.h > box.h then
        const h = box.h * box.h / canvas.h
        const y = box.y + (box.h - h) * (box.y - canvas.y) / (canvas.h - box.h)
        table.insert(out, { inst = inst, x = box.x + box.w - thickness, y = y, w = thickness, h = h, clip = clip, rotations = rotations, bar = "Vertical" :: "Vertical" })
    end

    if canvas.w > box.w then
        const w = box.w * box.w / canvas.w
        const x = box.x + (box.w - w) * (box.x - canvas.x) / (canvas.w - box.w)
        table.insert(out, { inst = inst, x = x, y = box.y + box.h - thickness, w = w, h = thickness, clip = clip, rotations = rotations, bar = "Horizontal" :: "Horizontal" })
    end
end

function place(inst: Instance.Instance, parent: Rect, clip: Clip?, rotations: { Rotation }, out: { Placed }, at: At?)
    if inst.ClassName == "ScreenGui" then
        const screenGui: Instance.Instance<"ScreenGui"> = inst
        if screenGui.Enabled then
            placeChildren(inst, parent, clip, rotations, out, modifiersOf(inst))
        end
        return
    end

    if not InstanceEvent.isGuiObject(inst.ClassName) or not inst.Visible then
        return
    end

    const w, h = sizeOf(inst, parent)
    local x, y
    if at then
        x, y = at.x, at.y
    else
        const position = inst.Position or UDim2.new()
        const anchor = inst.AnchorPoint or Vector2.zero
        x = parent.x + udim(position.X, parent.w) - w * anchor.X
        y = parent.y + udim(position.Y, parent.h) - h * anchor.Y
    end
    const box: Rect = { x = x, y = y, w = w, h = h }

    -- the Roblox read-only properties, for user code
    const target = inst
    target.AbsolutePosition = Vector2.new(x, y)
    target.AbsoluteSize = Vector2.new(w, h)

    if inst.Rotation ~= 0 then
        rotations = table.clone(rotations)
        table.insert(rotations, { cx = x + w / 2, cy = y + h / 2, angle = math.rad(inst.Rotation) })
    end

    const modifiers = modifiersOf(inst)
    const content = if modifiers.padding then pad(box, modifiers.padding) else nil
    table.insert(out, { inst = inst, x = x, y = y, w = w, h = h, clip = clip, rotations = rotations, stroke = modifiers.stroke, content = content })

    if inst.ClassName ~= "ScrollingFrame" then
        placeChildren(inst, box, if inst.ClipsDescendants then PipelineClip.within(clip, box, rotations) else clip, rotations, out, modifiers)
        return
    end

    -- a ScrollingFrame always clips, and its children sit on a canvas at least as big as itself, moved by CanvasPosition
    const scrolling: Instance.Instance<"ScrollingFrame"> = inst
    const canvasW = math.max(udim(scrolling.CanvasSize.X, w), w)
    const canvasH = math.max(udim(scrolling.CanvasSize.Y, h), h)
    const scrollX = math.clamp(scrolling.CanvasPosition.X, 0, canvasW - w)
    const scrollY = math.clamp(scrolling.CanvasPosition.Y, 0, canvasH - h)
    const canvas: Rect = { x = x - scrollX, y = y - scrollY, w = canvasW, h = canvasH }
    const inner = PipelineClip.within(clip, box, rotations)

    target.AbsoluteCanvasSize = Vector2.new(canvasW, canvasH)
    target.AbsoluteWindowSize = Vector2.new(w, h)

    placeChildren(inst, canvas, inner, rotations, out, modifiers)
    placeBars(scrolling, box, canvas, inner, rotations, out)
end

-- Lays the tree under a Window of the given size out into a list in draw order, bottom first
return function(root: Instance.Instance<"Window">, width: number, height: number): { Placed }
    const out: { Placed } = {}
    placeChildren(root, { x = 0, y = 0, w = width, h = height }, nil, NO_ROTATIONS, out, modifiersOf(root))
    return out
end
