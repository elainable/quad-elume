const gfx = require("@elume/gfx")

const Instance = require("./Instance")

-- gfx.font reads the file and adds a new font on every call, so each path is loaded once.
-- The empty path is the system font.
const fonts: { [string]: gfx.Font } = {}

const function loadFont(path: string): gfx.Font
    const font = fonts[path] or (if path == "" then gfx.font() else gfx.font(path))
    fonts[path] = font
    return font
end

-- Roblox caps TextScaled at 100
const MAX_SCALED_SIZE = 100

const function wrap(font: gfx.Font, text: string, size: number, width: number): { string }
    const lines = {}

    for _, paragraph in string.split(text, "\n") do
        local line = ""

        for _, word in string.split(paragraph, " ") do
            const candidate = if line == "" then word else `{line} {word}`

            if line ~= "" and gfx.measure(font, candidate, size) > width then
                table.insert(lines, line)
                line = word
            else
                line = candidate
            end
        end

        table.insert(lines, line)
    end

    return lines
end

const function layout(label: Instance.Instance<"TextLabel">, font: gfx.Font, size: number, width: number): { string }
    return if label.TextWrapped then wrap(font, label.Text, size, width) else string.split(label.Text, "\n")
end

const function fits(label: Instance.Instance<"TextLabel">, font: gfx.Font, size: number, w: number, h: number): boolean
    const lines = layout(label, font, size, w)
    const _, lineH = gfx.measure(font, "", size)

    if lineH * #lines > h then
        return false
    end

    for _, line in lines do
        if gfx.measure(font, line, size) > w then
            return false
        end
    end

    return true
end

-- The largest whole size that fits the box, by binary search
const function scaledSize(label: Instance.Instance<"TextLabel">, font: gfx.Font, w: number, h: number): number
    local low, high = 1, MAX_SCALED_SIZE

    while low < high do
        const middle = math.ceil((low + high) / 2)

        if fits(label, font, middle, w, h) then
            low = middle
        else
            high = middle - 1
        end
    end

    return low
end

-- A UIStroke on text is drawn as copies of the text around a circle under it, about one pixel apart
const function drawOutline(font: gfx.Font, placed: { { line: string, x: number, y: number } }, size: number, stroke: Instance.Instance<"UIStroke">, alpha: number)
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
        for _, p in placed do
            gfx.text(font, p.line, p.x + dx, p.y + dy, size)
        end
    end
end

return function(label: Instance.Instance<"TextLabel">, x: number, y: number, w: number, h: number, stroke: Instance.Instance<"UIStroke">?)
    if label.Text == "" or label.TextTransparency >= 1 then
        return
    end

    const font = loadFont(label.Font)
    const size = if label.TextScaled then scaledSize(label, font, w, h) else label.TextSize
    const lines = layout(label, font, size, w)
    const _, lineH = gfx.measure(font, "", size)
    const textH = lineH * #lines

    local lineY = if label.TextYAlignment == "Top"
        then y
        elseif label.TextYAlignment == "Bottom" then y + h - textH
        else y + (h - textH) / 2

    const placed = {}
    for _, line in lines do
        const lineW = gfx.measure(font, line, size)
        const lineX = if label.TextXAlignment == "Left"
            then x
            elseif label.TextXAlignment == "Right" then x + w - lineW
            else x + (w - lineW) / 2

        table.insert(placed, { line = line, x = lineX, y = lineY })
        lineY += lineH
    end

    const alpha = 1 - label.TextTransparency
    if stroke then
        drawOutline(font, placed, size, stroke, alpha)
    end

    const color = label.TextColor3
    gfx.color(color.R, color.G, color.B, alpha)
    for _, p in placed do
        gfx.text(font, p.line, p.x, p.y, size)
    end
end
