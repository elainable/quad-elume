const gfx = require("@elume/gfx")

const Instance = require("./Instance")
const PipelineLayout = require("./PipelineLayout")
const PipelineRenderText = require("./PipelineRenderText")
const PipelineRenderImage = require("./PipelineRenderImage")

type Placed = PipelineLayout.Placed
type Rect = PipelineLayout.Rect

const function setClip(rect: Rect?)
    if rect then
        gfx.clip(rect.x, rect.y, rect.w, rect.h)
    else
        gfx.clip()
    end
end

const function drawPlaced(p: Placed)
    const inst = p.inst
    const radius = inst.UICorner

    if inst.BackgroundTransparency < 1 then
        const color = inst.BackgroundColor3
        gfx.color(color.R, color.G, color.B, 1 - inst.BackgroundTransparency)
        gfx.rect(p.x, p.y, p.w, p.h, 0, radius)
    end

    if inst.ClassName == "TextLabel" or inst.ClassName == "TextButton" then
        PipelineRenderText(inst :: any, p.x, p.y, p.w, p.h)
    elseif inst.ClassName == "ImageLabel" or inst.ClassName == "ImageButton" then
        PipelineRenderImage(inst :: any, p.x, p.y, p.w, p.h, 0, radius)
    end
end

-- Draws the laid out list in order; each entry sets its own clip and turns
return function(root: Instance.Instance<"Window">, placed: { Placed })
    const background = root.BackgroundColor3
    gfx.background(background.R, background.G, background.B)

    -- clips are shared by reference between siblings, so the same table needs no new gfx.clip
    local clip: Rect? = nil

    for _, p in placed do
        if p.clip ~= clip then
            clip = p.clip
            setClip(clip)
        end

        const turned = #p.rotations > 0
        if turned then
            gfx.push()
            for _, r in p.rotations do
                gfx.translate(r.cx, r.cy)
                gfx.rotate(r.angle)
                gfx.translate(-r.cx, -r.cy)
            end
        end

        drawPlaced(p)

        if turned then
            gfx.pop()
        end
    end

    if clip then
        gfx.clip()
    end
end
