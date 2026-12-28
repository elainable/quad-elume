const gfx = require("@elume/gfx")

const Instance = require("./Instance")
const PipelineLayout = require("./PipelineLayout")
const PipelineRenderText = require("./PipelineRenderText")
const PipelineTextBox = require("./PipelineTextBox")
const PipelineTextLayout = require("./PipelineTextLayout")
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

-- A ScrollingFrame's bar, drawn over its children
const function drawBar(p: Placed)
    const scrolling: Instance.Instance<"ScrollingFrame"> = p.inst
    if scrolling.ScrollBarImageTransparency < 1 then
        const color = scrolling.ScrollBarImageColor3
        gfx.color(color.R, color.G, color.B, 1 - scrolling.ScrollBarImageTransparency)
        gfx.rect(p.x, p.y, p.w, p.h, 0, 0)
    end
end

-- A UIStroke outlines the box from outside, its corners following UICorner
const function drawStroke(p: Placed, stroke: Instance.Instance<"UIStroke">, radius: number)
    const thickness = stroke.Thickness
    if not stroke.Enabled or thickness <= 0 or stroke.Transparency >= 1 then
        return
    end

    const color = stroke.Color
    gfx.color(color.R, color.G, color.B, 1 - stroke.Transparency)
    gfx.rect(
        p.x - thickness,
        p.y - thickness,
        p.w + thickness * 2,
        p.h + thickness * 2,
        0,
        if radius > 0 then radius + thickness else 0,
        thickness
    )
end

const function drawPlaced(p: Placed)
    if p.bar then
        drawBar(p)
        return
    end

    const inst = p.inst
    const radius = inst.UICorner

    if inst.BackgroundTransparency < 1 then
        const color = inst.BackgroundColor3
        gfx.color(color.R, color.G, color.B, 1 - inst.BackgroundTransparency)
        gfx.rect(p.x, p.y, p.w, p.h, 0, radius)
    end

    const className = inst.ClassName
    const isText = className == "TextLabel" or className == "TextButton" or className == "TextBox"
    -- like Roblox, a Contextual stroke outlines the text of a text object and the box of anything else
    const stroke = p.stroke
    const strokesText = stroke ~= nil and isText and stroke.ApplyStrokeMode == "Contextual"

    if stroke and not strokesText then
        drawStroke(p, stroke, radius)
    end

    const textStroke = if strokesText then stroke else nil

    if className == "TextBox" then
        PipelineTextBox.draw(p, textStroke)
    elseif isText then
        const label: Instance.Instance<"TextLabel"> = inst :: any
        if label.Text ~= "" and label.TextTransparency < 1 then
            -- like Roblox, a UIPadding moves the text in
            const area = p.content or p
            const layout = PipelineTextLayout(label, label.Text, area.x, area.y, area.w, area.h)
            PipelineRenderText(layout, label.TextColor3, label.TextTransparency, textStroke)
        end
    elseif className == "ImageLabel" or className == "ImageButton" then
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
