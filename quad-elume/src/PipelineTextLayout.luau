const gfx = require("@elume/gfx")

const Instance = require("./Instance")

-- One drawn line: its text, the byte in the whole text it starts at, and where it goes on the screen
export type Line = { text: string, start: number, x: number, y: number }

-- Where every line of one text goes inside a box
export type Layout = {
    font: gfx.Font,
    size: number,
    lineH: number,
    lines: { Line },
}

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

-- Each line is a piece of the text; one space or newline between two lines is dropped
const function wrap(font: gfx.Font, text: string, size: number, width: number): { string }
    const lines = {}

    for _, paragraph in string.split(text, "\n") do
        local line = ""

        for i, word in string.split(paragraph, " ") do
            const candidate = if i == 1 then word else `{line} {word}`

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

const function split(label: Instance.Instance<"TextLabel">, text: string, font: gfx.Font, size: number, width: number): { string }
    return if label.TextWrapped then wrap(font, text, size, width) else string.split(text, "\n")
end

const function fits(label: Instance.Instance<"TextLabel">, text: string, font: gfx.Font, size: number, w: number, h: number): boolean
    const lines = split(label, text, font, size, w)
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
const function scaledSize(label: Instance.Instance<"TextLabel">, text: string, font: gfx.Font, w: number, h: number): number
    local low, high = 1, MAX_SCALED_SIZE

    while low < high do
        const middle = math.ceil((low + high) / 2)

        if fits(label, text, font, middle, w, h) then
            low = middle
        else
            high = middle - 1
        end
    end

    return low
end

-- Lays text out in the box with the label's font, size, wrapping and alignment
return function(label: Instance.Instance<"TextLabel">, text: string, x: number, y: number, w: number, h: number): Layout
    const font = loadFont(label.Font)
    const size = if label.TextScaled then scaledSize(label, text, font, w, h) else label.TextSize
    const texts = split(label, text, font, size, w)
    const _, lineH = gfx.measure(font, "", size)
    const textH = lineH * #texts

    local lineY = if label.TextYAlignment == "Top"
        then y
        elseif label.TextYAlignment == "Bottom" then y + h - textH
        else y + (h - textH) / 2

    const lines: { Line } = {}
    local start = 1
    for _, line in texts do
        const lineW = gfx.measure(font, line, size)
        const lineX = if label.TextXAlignment == "Left"
            then x
            elseif label.TextXAlignment == "Right" then x + w - lineW
            else x + (w - lineW) / 2

        table.insert(lines, { text = line, start = start, x = lineX, y = lineY })
        start += #line + 1
        lineY += lineH
    end

    return { font = font, size = size, lineH = lineH, lines = lines }
end
