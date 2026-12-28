const gfx = require("@elume/gfx")

-- A turn around (cx, cy), clockwise radians
export type Rotation = { cx: number, cy: number, angle: number }

-- A rectangle in pixels, in the unrotated space of whatever it belongs to
export type Rect = { x: number, y: number, w: number, h: number }

-- The area ClipsDescendants leaves: a box in the unrotated space of the frame that set it,
-- turned on the screen with that frame's turns
export type Clip = { rect: Rect, rotations: { Rotation } }

const NO_ROTATIONS: { Rotation } = {}

const PipelineClip = {}

function PipelineClip.intersect(outer: Rect, inner: Rect): Rect
    const x = math.max(outer.x, inner.x)
    const y = math.max(outer.y, inner.y)
    const right = math.min(outer.x + outer.w, inner.x + inner.w)
    const bottom = math.min(outer.y + outer.h, inner.y + inner.h)
    return { x = x, y = y, w = math.max(right - x, 0), h = math.max(bottom - y, 0) }
end

-- The clip left inside an outer one by a box under the given turns. Under the same turns the two
-- intersect; under other turns they would not make one rectangle, so the inner box alone is kept
function PipelineClip.within(outer: Clip?, box: Rect, rotations: { Rotation }): Clip
    if outer and outer.rotations == rotations then
        return { rect = PipelineClip.intersect(outer.rect, box), rotations = rotations }
    end
    return { rect = box, rotations = rotations }
end

-- A screen point in the space under the turns, undoing the outermost turn first
function PipelineClip.unrotate(rotations: { Rotation }, x: number, y: number): (number, number)
    for _, r in rotations do
        const dx, dy = x - r.cx, y - r.cy
        const c, s = math.cos(-r.angle), math.sin(-r.angle)
        x, y = r.cx + dx * c - dy * s, r.cy + dx * s + dy * c
    end
    return x, y
end

-- Applies the turns to the gfx transform, outermost first; the caller pushes and pops
function PipelineClip.turn(rotations: { Rotation })
    for _, r in rotations do
        gfx.translate(r.cx, r.cy)
        gfx.rotate(r.angle)
        gfx.translate(-r.cx, -r.cy)
    end
end

-- Sets gfx.clip to the clip, turned with it, or stops clipping with nil. gfx.clip goes through the
-- transform set when it is called; `under` are the turns already on it, none when not given
function PipelineClip.set(clip: Clip?, under: { Rotation }?)
    if clip == nil then
        gfx.clip()
        return
    end

    const rect = clip.rect
    const applied = under or NO_ROTATIONS
    if clip.rotations == applied or (#clip.rotations == 0 and #applied == 0) then
        gfx.clip(rect.x, rect.y, rect.w, rect.h)
        return
    end

    gfx.push()
    -- undo the turns already on, innermost first, then turn with the clip
    for i = #applied, 1, -1 do
        const r = applied[i]
        gfx.translate(r.cx, r.cy)
        gfx.rotate(-r.angle)
        gfx.translate(-r.cx, -r.cy)
    end
    PipelineClip.turn(clip.rotations)
    gfx.clip(rect.x, rect.y, rect.w, rect.h)
    gfx.pop()
end

function PipelineClip.contains(clip: Clip?, x: number, y: number): boolean
    if clip == nil then
        return true
    end

    const lx, ly = PipelineClip.unrotate(clip.rotations, x, y)
    const rect = clip.rect
    return lx >= rect.x and lx < rect.x + rect.w and ly >= rect.y and ly < rect.y + rect.h
end

return table.freeze(PipelineClip)
