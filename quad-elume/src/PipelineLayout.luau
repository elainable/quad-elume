const UDim2 = require("./UDim2")
const Vector2 = require("./Vector2")

const Instance = require("./Instance")

-- A turn around (cx, cy), clockwise radians
export type Rotation = { cx: number, cy: number, angle: number }

-- A screen rectangle in pixels
export type Rect = { x: number, y: number, w: number, h: number }

-- One GuiObject as it shows this frame
export type Placed = {
    inst: Instance.Instance,
    -- the unrotated box, screen pixels
    x: number,
    y: number,
    w: number,
    h: number,
    -- the area its ClipsDescendants ancestors leave, nil when none
    clip: Rect?,
    -- the turns of its ancestors and itself, root first; shared, never changed
    rotations: { Rotation },
}

const NO_ROTATIONS: { Rotation } = {}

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

local place: (inst: Instance.Instance, parent: Rect, clip: Rect?, rotations: { Rotation }, out: { Placed }) -> ()

const function placeChildren(inst: Instance.Instance, parent: Rect, clip: Rect?, rotations: { Rotation }, out: { Placed })
    for _, child in byZIndex(inst._children) do
        place(child, parent, clip, rotations, out)
    end
end

function place(inst: Instance.Instance, parent: Rect, clip: Rect?, rotations: { Rotation }, out: { Placed })
    if inst.ClassName == "ScreenGui" then
        const screenGui: Instance.Instance<"ScreenGui"> = inst
        if screenGui.Enabled then
            placeChildren(inst, parent, clip, rotations, out)
        end
        return
    end

    if not inst.Visible then
        return
    end

    const size = inst.Size or UDim2.new()
    const position = inst.Position or UDim2.new()
    const anchor = inst.AnchorPoint or Vector2.zero

    const w = parent.w * size.X.Scale + size.X.Offset
    const h = parent.h * size.Y.Scale + size.Y.Offset
    const x = parent.x + parent.w * position.X.Scale + position.X.Offset - w * anchor.X
    const y = parent.y + parent.h * position.Y.Scale + position.Y.Offset - h * anchor.Y
    const box: Rect = { x = x, y = y, w = w, h = h }

    -- the Roblox read-only properties, for user code
    const target = inst
    target.AbsolutePosition = Vector2.new(x, y)
    target.AbsoluteSize = Vector2.new(w, h)

    if inst.Rotation ~= 0 then
        rotations = table.clone(rotations)
        table.insert(rotations, { cx = x + w / 2, cy = y + h / 2, angle = math.rad(inst.Rotation) })
    end

    table.insert(out, { inst = inst, x = x, y = y, w = w, h = h, clip = clip, rotations = rotations })

    placeChildren(inst, box, if inst.ClipsDescendants then intersect(clip, box) else clip, rotations, out)
end

-- Lays the tree under a Window of the given size out into a list in draw order, bottom first
return function(root: Instance.Instance<"Window">, width: number, height: number): { Placed }
    const out: { Placed } = {}
    placeChildren(root, { x = 0, y = 0, w = width, h = height }, nil, NO_ROTATIONS, out)
    return out
end
