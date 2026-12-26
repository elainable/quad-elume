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

return function(label: Instance.Instance<"TextLabel">, x: number, y: number, w: number, h: number)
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

    const color = label.TextColor3
    gfx.color(color.R, color.G, color.B, 1 - label.TextTransparency)

    for _, line in lines do
        const lineW = gfx.measure(font, line, size)
        const lineX = if label.TextXAlignment == "Left"
            then x
            elseif label.TextXAlignment == "Right" then x + w - lineW
            else x + (w - lineW) / 2

        gfx.text(font, line, lineX, lineY, size)
        lineY += lineH
    end
end
