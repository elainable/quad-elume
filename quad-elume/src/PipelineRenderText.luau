const gfx = require("@elume/gfx")

const Color3 = require("./Color3")
const Instance = require("./Instance")
const PipelineTextLayout = require("./PipelineTextLayout")

-- A UIStroke on text is drawn as copies of the text around a circle under it, about one pixel apart
const function drawOutline(layout: PipelineTextLayout.Layout, stroke: Instance.Instance<"UIStroke">, alpha: number)
    const thickness = stroke.Thickness
    if not stroke.Enabled or thickness <= 0 or stroke.Transparency >= 1 then
        return
    end

    const color = stroke.Color
    gfx.color(color.R, color.G, color.B, alpha * (1 - stroke.Transparency))

    const steps = math.max(8, math.ceil(2 * math.pi * thickness))
    for step = 1, steps do
        const angle = 2 * math.pi * step / steps
        const dx, dy = math.cos(angle) * thickness, math.sin(angle) * thickness
        for _, line in layout.lines do
            if line.text ~= "" then
                gfx.text(layout.font, line.text, line.x + dx, line.y + dy, layout.size)
            end
        end
    end
end

-- Draws laid out text in one color, over its outline when a stroke is given
return function(layout: PipelineTextLayout.Layout, color: Color3.Color3, transparency: number, stroke: Instance.Instance<"UIStroke">?)
    if transparency >= 1 then
        return
    end

    const alpha = 1 - transparency
    if stroke then
        drawOutline(layout, stroke, alpha)
    end

    gfx.color(color.R, color.G, color.B, alpha)
    for _, line in layout.lines do
        if line.text ~= "" then
            gfx.text(layout.font, line.text, line.x, line.y, layout.size)
        end
    end
end
