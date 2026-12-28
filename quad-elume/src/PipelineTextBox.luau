const clipboard = require("@elume/clipboard")
const gfx = require("@elume/gfx")
const input = require("@elume/input")
const time = require("@elume/time")

const Instance = require("./Instance")
const InstanceEvent = require("./InstanceEvent")
const PipelineClip = require("./PipelineClip")
const PipelineLayout = require("./PipelineLayout")
const PipelineRenderText = require("./PipelineRenderText")
const PipelineTextLayout = require("./PipelineTextLayout")

type TextBox = Instance.Instance<"TextBox">
type UIStroke = Instance.Instance<"UIStroke">
type Placed = PipelineLayout.Placed
type Layout = PipelineTextLayout.Layout
type Rect = PipelineLayout.Rect

-- Seconds the caret stays on, then off
const BLINK = 0.5
-- Seconds within which presses on the same letter count as a double or triple click
const MULTI_CLICK = 0.4

-- The focused box and where its caret and selection are, kept between frames.
-- Positions are bytes of Text: the caret sits before `cursor`, the selection runs from `anchor` to it.
local focused: TextBox? = nil
local cursor = 1
local anchor = 1
local dragging = false
local blinkFrom = 0
-- the IME takes keys while it composes, and the key that ends a composition comes a frame later
local composedLastFrame = false
-- the last press, to count double and triple clicks
local lastPress: { box: TextBox?, at: number, index: number, clicks: number } = { box = nil, at = -math.huge, index = 0, clicks = 0 }

-- How far long one-line text in each box is slid left, in pixels
const scrolls: { [TextBox]: number } = setmetatable({}, { __mode = "k" }) :: any

--#region Text positions

const function isContinuation(text: string, i: number): boolean
    const byte = string.byte(text, i)
    return byte ~= nil and byte >= 0x80 and byte < 0xC0
end

-- The nearest character start at or before i
const function snap(text: string, i: number): number
    i = math.clamp(i, 1, #text + 1)
    while isContinuation(text, i) do
        i -= 1
    end
    return i
end

const function before(text: string, i: number): number
    if i <= 1 then
        return 1
    end
    i -= 1
    while isContinuation(text, i) do
        i -= 1
    end
    return i
end

const function after(text: string, i: number): number
    if i > #text then
        return #text + 1
    end
    i += 1
    while isContinuation(text, i) do
        i += 1
    end
    return i
end

const function isSpace(text: string, i: number): boolean
    return string.find(string.sub(text, i, i), "^%s") ~= nil
end

const function wordBefore(text: string, i: number): number
    while i > 1 and isSpace(text, before(text, i)) do
        i = before(text, i)
    end
    while i > 1 and not isSpace(text, before(text, i)) do
        i = before(text, i)
    end
    return i
end

-- The run of letters, or of spaces, around the position
const function wordAround(text: string, i: number): (number, number)
    const spaces = isSpace(text, i) or (i > #text and i > 1 and isSpace(text, before(text, i)))
    local from, to = i, i
    while from > 1 and isSpace(text, before(text, from)) == spaces do
        from = before(text, from)
    end
    while to <= #text and isSpace(text, to) == spaces do
        to = after(text, to)
    end
    return from, to
end

const function wordAfter(text: string, i: number): number
    while i <= #text and isSpace(text, i) do
        i = after(text, i)
    end
    while i <= #text and not isSpace(text, i) do
        i = after(text, i)
    end
    return i
end

--#endregion Text positions

--#region Layout

-- One line of text wider than the box slides left, as far as keeps the caret inside when one is
-- given; every position then shifts with it, so clicks and the caret agree with what is drawn
-- The box text goes in: inside its UIPadding when it has one, like Roblox
const function areaOf(p: Placed): Rect
    return p.content or { x = p.x, y = p.y, w = p.w, h = p.h }
end

const function layoutOf(box: TextBox, text: string, p: Placed, caret: number?): Layout
    const area = areaOf(p)
    const layout = PipelineTextLayout(box, text, area.x, area.y, area.w, area.h)
    if box.MultiLine or box.TextWrapped or #layout.lines ~= 1 or area.w < 1 then
        return layout
    end

    const line = layout.lines[1]
    const width = gfx.measure(layout.font, line.text, layout.size)
    if width <= area.w then
        scrolls[box] = nil
        return layout
    end

    local scroll = scrolls[box] or 0
    if caret then
        const at = gfx.measure(layout.font, string.sub(line.text, 1, caret - line.start), layout.size)
        scroll = math.clamp(scroll, at - area.w + 1, at)
    end
    scroll = math.clamp(scroll, 0, width - area.w + 1)
    scrolls[box] = scroll
    line.x = area.x - scroll
    return layout
end

-- The line the position is on; a position at the end of a line stays on it
const function lineOf(layout: Layout, i: number): number
    local found = 1
    for n, line in layout.lines do
        if i >= line.start then
            found = n
        end
    end
    return found
end

const function caretAt(layout: Layout, i: number): (number, number)
    const line = layout.lines[lineOf(layout, i)]
    const prefix = string.sub(line.text, 1, i - line.start)
    return line.x + gfx.measure(layout.font, prefix, layout.size), line.y
end

-- The position nearest to a point in the box's own unrotated space
const function indexAt(layout: Layout, x: number, y: number): number
    const lines = layout.lines
    const line = lines[math.clamp(math.floor((y - lines[1].y) / layout.lineH) + 1, 1, #lines)]

    local best, bestDistance = line.start, math.huge
    local i = 1
    while true do
        const width = gfx.measure(layout.font, string.sub(line.text, 1, i - 1), layout.size)
        const distance = math.abs(line.x + width - x)
        if distance < bestDistance then
            best, bestDistance = line.start + i - 1, distance
        end
        if i > #line.text then
            break
        end
        i = after(line.text, i)
    end
    return best
end

-- Calls draw(x, y, w) for the part of every line between two positions
const function eachSpan(layout: Layout, from: number, to: number, draw: (x: number, y: number, w: number) -> ())
    for _, line in layout.lines do
        const first = math.max(from, line.start)
        const last = math.min(to, line.start + #line.text)
        if first < last then
            const x1 = caretAt(layout, first)
            const x2 = caretAt(layout, last)
            draw(x1, line.y, x2 - x1)
        end
    end
end

--#endregion Layout

--#region Editing

const function setText(box: TextBox, text: string)
    if box.Text ~= text then
        box.Text = text
        InstanceEvent.fire(box, "TextChanged", text)
    end
end

const function selection(): (number, number)
    return math.min(cursor, anchor), math.max(cursor, anchor)
end

-- Puts text in place of the selection, or at the caret when nothing is selected
const function replace(box: TextBox, inserted: string)
    const from, to = selection()
    const text = box.Text
    setText(box, string.sub(text, 1, from - 1) .. inserted .. string.sub(text, to))
    cursor = from + #inserted
    anchor = cursor
end

const function moveTo(i: number, extend: boolean)
    cursor = i
    if not extend then
        anchor = i
    end
end

-- Clipboard text that fits the box: no control characters, and no newlines on one line
const function clean(text: string, multiLine: boolean): string
    text = string.gsub(text, "\r\n", "\n")
    if not multiLine then
        text = string.gsub(text, "\n", " ")
    end
    return (string.gsub(text, "%c", function(c: string): string
        return if c == "\n" then c else ""
    end))
end

const function release(enterPressed: boolean)
    const box = focused
    if box == nil then
        return
    end

    focused = nil
    dragging = false
    scrolls[box] = nil
    input.ime()
    box.CursorPosition = -1
    box.SelectionStart = -1
    InstanceEvent.fire(box, "FocusLost", enterPressed)
end

const function keys(box: TextBox, p: Placed)
    const ctrl = input.down("lctrl") or input.down("rctrl")
    const shift = input.down("lshift") or input.down("rshift")
    const editable = box.TextEditable

    if ctrl and input.pressed("a") then
        anchor, cursor = 1, #box.Text + 1
    end

    if ctrl and (input.pressed("c") or input.pressed("x")) and cursor ~= anchor then
        const from, to = selection()
        clipboard.set(string.sub(box.Text, from, to - 1))
        if input.pressed("x") and editable then
            replace(box, "")
        end
    end

    if ctrl and input.repeated("v") and editable then
        const pasted = clipboard.get()
        if pasted then
            replace(box, clean(pasted, box.MultiLine))
        end
    end

    if input.repeated("backspace") and editable then
        if cursor == anchor then
            anchor = if ctrl then wordBefore(box.Text, cursor) else before(box.Text, cursor)
        end
        replace(box, "")
    end

    if input.repeated("delete") and editable then
        if cursor == anchor then
            anchor = if ctrl then wordAfter(box.Text, cursor) else after(box.Text, cursor)
        end
        replace(box, "")
    end

    if input.repeated("left") then
        if cursor ~= anchor and not shift then
            moveTo(math.min(cursor, anchor), false)
        else
            moveTo(if ctrl then wordBefore(box.Text, cursor) else before(box.Text, cursor), shift)
        end
    end

    if input.repeated("right") then
        if cursor ~= anchor and not shift then
            moveTo(math.max(cursor, anchor), false)
        else
            moveTo(if ctrl then wordAfter(box.Text, cursor) else after(box.Text, cursor), shift)
        end
    end

    const homeOrEnd = input.repeated("home") or input.repeated("end")
    const upOrDown = input.repeated("up") or input.repeated("down")
    if homeOrEnd or upOrDown then
        const layout = layoutOf(box, box.Text, p)
        const n = lineOf(layout, cursor)
        const line = layout.lines[n]

        if input.repeated("home") then
            moveTo(if ctrl then 1 else line.start, shift)
        elseif input.repeated("end") then
            moveTo(if ctrl then #box.Text + 1 else line.start + #line.text, shift)
        elseif upOrDown then
            const target = layout.lines[if input.repeated("up") then n - 1 else n + 1]
            if target then
                const x = caretAt(layout, cursor)
                moveTo(indexAt(layout, x, target.y + layout.lineH / 2), shift)
            else
                moveTo(if input.repeated("up") then 1 else #box.Text + 1, shift)
            end
        end
    end

    if input.repeated("enter") then
        if box.MultiLine and editable then
            replace(box, "\n")
        else
            release(true)
        end
    elseif input.pressed("escape") then
        release(false)
    end
end

--#endregion Editing

const PipelineTextBox = {}

function PipelineTextBox.focused(): TextBox?
    return focused
end

-- A left press: the box under the mouse takes the focus with the caret at the clicked letter,
-- or, with no box under it, the focused box lets go. x, y are in the box's own unrotated space.
function PipelineTextBox.press(p: Placed?, x: number, y: number)
    if p == nil then
        release(false)
        return
    end

    const box: TextBox = p.inst :: any
    const shift = input.down("lshift") or input.down("rshift")
    const extend = focused == box and shift

    if focused ~= box then
        release(false)
        focused = box
        cursor, anchor = 1, 1
        if box.ClearTextOnFocus then
            setText(box, "")
        end
        InstanceEvent.fire(box, "Focused")
    end

    const index = indexAt(layoutOf(box, box.Text, p), x, y)
    const now = time.elapsed()
    const again = lastPress.box == box and now - lastPress.at <= MULTI_CLICK and index == lastPress.index and not extend
    lastPress.box, lastPress.at, lastPress.index = box, now, index
    lastPress.clicks = if again then lastPress.clicks % 3 + 1 else 1

    -- one click puts the caret and can drag, two select the word, three select everything
    if lastPress.clicks == 2 then
        anchor, cursor = wordAround(box.Text, index)
    elseif lastPress.clicks == 3 then
        anchor, cursor = 1, #box.Text + 1
    else
        moveTo(index, extend)
    end
    dragging = lastPress.clicks == 1
    blinkFrom = now
end

-- Every frame after the mouse: drags the selection, types and handles keys in the focused box.
-- p is the focused box as it was drawn this frame, nil when it was not drawn.
function PipelineTextBox.frame(p: Placed?, x: number, y: number)
    const box = focused
    if box == nil then
        return
    end

    if p == nil then
        release(false)
        return
    end

    cursor = snap(box.Text, cursor)
    anchor = snap(box.Text, anchor)
    const was = cursor

    if dragging then
        if input.mouse_down("left") then
            moveTo(indexAt(layoutOf(box, box.Text, p), x, y), true)
        else
            dragging = false
        end
    end

    const typed = input.text()
    if typed ~= "" and box.TextEditable then
        replace(box, if box.MultiLine then typed else string.gsub(typed, "\n", " "))
    end

    const composing = input.composition() ~= ""
    if not composing and not composedLastFrame then
        keys(box, p)
    end
    composedLastFrame = composing

    if focused ~= box then
        return
    end

    if cursor ~= was then
        blinkFrom = time.elapsed()
    end

    box.CursorPosition = cursor
    box.SelectionStart = if anchor ~= cursor then anchor else -1

    const caretX, caretY = caretAt(layoutOf(box, box.Text, p, cursor), cursor)
    input.ime(caretX, caretY, 1, layoutOf(box, "", p).lineH)
end

-- Draws a TextBox's text, or its placeholder when empty, with the selection, IME composition and caret when focused
function PipelineTextBox.draw(p: Placed, stroke: UIStroke?)
    const box: TextBox = p.inst :: any
    const isFocused = focused == box

    local text = box.Text
    local caret = 1
    local composition = ""
    if isFocused then
        caret = snap(text, cursor)
        composition = input.composition()
        text = string.sub(text, 1, caret - 1) .. composition .. string.sub(text, caret)
    end

    if text == "" then
        if box.PlaceholderText ~= "" then
            const area = areaOf(p)
            const layout = PipelineTextLayout(box, box.PlaceholderText, area.x, area.y, area.w, area.h)
            PipelineRenderText(layout, box.PlaceholderColor3, box.TextTransparency, stroke)
        end
    end

    if not isFocused and text == "" then
        return
    end

    const layout = layoutOf(box, text, p, if isFocused then caret + #composition else nil)
    const color = box.TextColor3
    const alpha = 1 - box.TextTransparency

    -- slid text is cut at the box, turned with it
    const clipped = scrolls[box] ~= nil
    if clipped then
        -- the render has turned the transform with the box already
        PipelineClip.set(PipelineClip.within(p.clip, areaOf(p), p.rotations), p.rotations)
    end

    if isFocused and composition == "" and cursor ~= anchor then
        const from, to = selection()
        gfx.color(0, 0.47, 0.84, 0.4)
        eachSpan(layout, from, to, function(x, y, w)
            gfx.rect(x, y, w, layout.lineH, 0, 0)
        end)
    end

    if text ~= "" then
        PipelineRenderText(layout, color, box.TextTransparency, stroke)
    end

    if isFocused then
        gfx.color(color.R, color.G, color.B, alpha)

        if composition ~= "" then
            eachSpan(layout, caret, caret + #composition, function(x, y, w)
                gfx.rect(x, y + layout.lineH - 1, w, 1, 0, 0)
            end)
        end

        if math.floor((time.elapsed() - blinkFrom) / BLINK) % 2 == 0 then
            const x, y = caretAt(layout, caret + #composition)
            gfx.rect(x, y, 1, layout.lineH, 0, 0)
        end
    end

    if clipped then
        PipelineClip.set(p.clip, p.rotations)
    end
end

return table.freeze(PipelineTextBox)
