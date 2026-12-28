--[[
	TextBox - a left press on a TextBox focuses it with the caret at the clicked letter; a press anywhere
	else, Enter on one line, or Escape lets it go. While focused it takes typed text and the IME's
	composition, edit and move keys (with Ctrl for words and Shift to select), Ctrl+A/C/X/V, and drag
	selection. Positions are bytes, moved a whole UTF-8 character at a time. Events follow Roblox (Focused,
	FocusLost(enterPressed)), plus TextChanged(text) since there is no OnChange here. One line wider than
	the box slides to keep the caret in view and is cut at the box.
	The fake font is 10 pixels per byte and as tall as its size.
]]

const fake = require("./fake")
const quad: any = fake.newQuad()
const UDim2 = quad.UDim2

const log = {}

const function record(name: string): (...any) -> ()
    return function(...)
        const args = { ... }
        for i, arg in args do
            args[i] = tostring(arg)
        end
        table.insert(log, if #args > 0 then `{name} {table.concat(args, " ")}` else name)
    end
end

const function take(): string
    const text = table.concat(log, "\n")
    table.clear(log)
    return text
end

-- A 200x50 box at the top left, text from x = 0 and y = 20 at size 10
const function box(props: { [string]: any }?): any
    const all: { [string]: any } = {
        Size = UDim2.fromOffset(200, 50),
        TextSize = 10,
        TextXAlignment = "Left",
        ClearTextOnFocus = false,
        Focused = record("focused"),
        FocusLost = record("lost"),
        TextChanged = record("changed"),
    }
    for key, value in props or {} do
        all[key] = value
    end
    return quad.Elem "TextBox"(all)
end

const function window(...: any): any
    return quad.Elem "Window"({ ... })
end

-- Lets go of any focus so the next section starts clean
const function blur(root: any)
    fake.click(root, 700, 500)
    take()
end

print("=== 1. 포커스 - 누른 글자 앞에 캐럿, 바깥을 누르면 놓음, ClearTextOnFocus ===")
do
    const input = box({ Text = "hello" })
    const root = window(input)
    assert(input.CursorPosition == -1, "not focused yet")

    fake.click(root, 21, 25)
    assert(take() == "focused", "Focused once")
    assert(input.CursorPosition == 3, `the caret goes before the nearest letter: {input.CursorPosition}`)

    fake.click(root, 700, 500)
    assert(take() == "lost false", "a press elsewhere lets go")
    assert(input.CursorPosition == -1, "-1 again")

    const clearing = box({ Text = "old", ClearTextOnFocus = true })
    const second = window(clearing)
    fake.click(second, 10, 25)
    const events = take()
    assert(events == "changed \nfocused" and clearing.Text == "", `ClearTextOnFocus empties it: {events} / {clearing.Text}`)
    blur(second)
    print("PASS")
end

print()
print("=== 2. 입력과 편집 키 - 글자, Backspace, Delete, 화살표, Home/End, Ctrl로 낱말 ===")
do
    const input = box({ Text = "hello" })
    const root = window(input)
    fake.click(root, 199, 25)
    take()
    assert(input.CursorPosition == 6, "the end")

    fake.type(root, "!")
    assert(input.Text == "hello!" and take() == "changed hello!", "typed")
    fake.key(root, "backspace")
    assert(input.Text == "hello", "backspace")
    fake.key(root, "left")
    fake.key(root, "left")
    fake.key(root, "delete")
    assert(input.Text == "helo" and input.CursorPosition == 4, `delete: {input.Text}`)
    fake.key(root, "home")
    assert(input.CursorPosition == 1, "home")
    fake.key(root, "end")
    assert(input.CursorPosition == 5, "end")

    input.Text = "hi there"
    fake.key(root, "end")
    fake.key(root, "lctrl", "backspace")
    assert(input.Text == "hi ", `ctrl+backspace takes a word: '{input.Text}'`)
    fake.key(root, "lctrl", "left")
    assert(input.CursorPosition == 1, "ctrl+left jumps a word")
    fake.keys.repeated.right = true
    fake.frame(root, 700, 500)
    assert(input.CursorPosition == 2, "a held key repeats")
    blur(root)
    print("PASS")
end

print()
print("=== 3. 선택 - Shift, 끌기, Ctrl+A/C/X/V, 선택 위에 치면 바꿈 ===")
do
    const input = box({ Text = "hello world" })
    const root = window(input)

    fake.drag(root, 1, 25, 49, 25)
    assert(input.SelectionStart == 1 and input.CursorPosition == 6, `drag: {input.SelectionStart} {input.CursorPosition}`)
    fake.key(root, "lctrl", "c")
    assert(fake.clipboard == "hello", "copy")
    fake.type(root, "bye")
    assert(input.Text == "bye world" and input.SelectionStart == -1, "typing replaces the selection")

    fake.key(root, "lshift", "left")
    fake.key(root, "lshift", "left")
    assert(input.SelectionStart == 4 and input.CursorPosition == 2, "shift extends")
    fake.key(root, "lctrl", "x")
    assert(input.Text == "b world" and fake.clipboard == "ye", "cut")

    fake.key(root, "lctrl", "a")
    fake.clipboard = "one\r\ntwo\tthree"
    fake.key(root, "lctrl", "v")
    assert(input.Text == "one twothree", `paste fits one line: '{input.Text}'`)
    blur(root)
    print("PASS")
end

print()
print("=== 4. Enter와 Escape, MultiLine에서 줄 넘기기와 위아래 ===")
do
    const single = box({ Text = "a" })
    const root = window(single)
    fake.click(root, 10, 25)
    take()
    fake.key(root, "enter")
    assert(take() == "lost true", "Enter lets go on one line")
    fake.click(root, 10, 25)
    fake.key(root, "escape")
    assert(take() == "focused\nlost false", "Escape lets go")

    const multi = box({ Text = "ab", MultiLine = true, TextYAlignment = "Top" })
    const second = window(multi)
    fake.click(second, 199, 5)
    fake.key(second, "enter")
    fake.type(second, "cd")
    assert(multi.Text == "ab\ncd" and multi.CursorPosition == 6, `newline: {multi.CursorPosition}`)
    fake.key(second, "up")
    assert(multi.CursorPosition == 3, `up keeps the column: {multi.CursorPosition}`)
    fake.key(second, "down")
    assert(multi.CursorPosition == 6, "down")
    fake.key(second, "up")
    fake.key(second, "up")
    assert(multi.CursorPosition == 1, "up on the first line goes to the start")
    blur(second)
    print("PASS")
end

print()
print("=== 5. 한글 - UTF-8 한 글자씩, IME 조합 중엔 키를 안 받음, 확정은 text로, IME 자리 ===")
do
    const input = box({ Text = "가나" })
    const root = window(input)
    fake.click(root, 199, 25)
    assert(input.CursorPosition == 7, "after two 3-byte letters")
    assert(fake.keys.ime == "60 20 1 10", `the IME sits at the caret: {fake.keys.ime}`)
    fake.key(root, "left")
    assert(input.CursorPosition == 4, "left moves one letter")
    fake.key(root, "end")
    fake.key(root, "backspace")
    assert(input.Text == "가", "backspace takes one letter")

    fake.keys.composition = "다"
    assert(string.find(fake.render(root, "text"), "text system 가다 0 20 10", 1, true) ~= nil, "composition shows at the caret")
    fake.key(root, "backspace")
    assert(input.Text == "가", "keys go to the IME while it composes")

    fake.keys.composition = ""
    fake.keys.pressed.enter = true
    fake.type(root, "다")
    const events = take()
    assert(input.Text == "가다" and events == "focused\nchanged 가\nchanged 가다", `the commit is typed, its Enter skipped: {events}`)
    blur(root)
    assert(fake.keys.ime == nil, "the IME is off without focus")
    print("PASS")
end

print()
print("=== 6. 그리기 - PlaceholderText, 깜빡이는 캐럿, 선택 영역 ===")
do
    const input = box({ Text = "", PlaceholderText = "type" })
    const root = window(input)
    assert(fake.render(root, "text") == "text system type 0 20 10", "the placeholder when empty")

    fake.now = 0
    fake.click(root, 10, 25)
    fake.type(root, "ab")
    assert(fake.render(root, "text", "rect") == "rect 0 0 200 50 0 0\ntext system ab 0 20 10\nrect 20 20 1 10 0 0", fake.only("text", "rect"))
    fake.now = 0.6
    assert(not string.find(fake.render(root, "rect"), "rect 20 20 1 10", 1, true), "the caret blinks off")

    fake.key(root, "lctrl", "a")
    fake.now = 0.6
    assert(string.find(fake.render(root, "rect"), "rect 0 20 20 10 0 0", 1, true) ~= nil, "the selection is drawn")
    fake.now = 0
    blur(root)
    print("PASS")
end

print()
print("=== 7. TextEditable, 아래 버튼보다 먼저 맞음, 숨으면 포커스를 놓음 ===")
do
    const visible = quad.Source(true)
    const input = box({ Text = "read", TextEditable = false, Visible = visible })
    const behind = quad.Elem "TextButton" { Size = UDim2.fromOffset(200, 50), Activated = record("button") }
    const root = window(behind, input)

    fake.click(root, 1, 25)
    fake.type(root, "x")
    fake.key(root, "backspace")
    assert(input.Text == "read", "not editable")
    fake.key(root, "lctrl", "a")
    fake.key(root, "lctrl", "c")
    assert(fake.clipboard == "read", "still copies")
    assert(take() == "focused", "the button under it is not clicked")

    visible:Set(false)
    fake.frame(root, 700, 500)
    assert(take() == "lost false", "hiding the box lets go")
    print("PASS")
end

print()
print("=== 8. 가로 스크롤 - 칸보다 긴 한 줄은 캐럿이 보이게 밀리고, 칸에서 잘림 ===")
do
    const alphabet = "abcdefghijklmnopqrstuvwxyz"
    const input = box({ Text = alphabet })
    const root = window(input)
    assert(fake.render(root, "text", "clip") == `clip 0 0 200 50\ntext system {alphabet} 0 20 10\nclip`, "cut at the box")

    fake.now = 0
    fake.click(root, 199, 25)
    fake.key(root, "end")
    const atEnd = fake.render(root, "text", "clip", "rect 199")
    assert(atEnd == `clip 0 0 200 50\ntext system {alphabet} -61 20 10\nrect 199 20 1 10 0 0\nclip`, atEnd)

    fake.click(root, 100, 25)
    assert(input.CursorPosition == 17, `a click lands on what is shown: {input.CursorPosition}`)
    fake.key(root, "home")
    assert(string.find(fake.render(root, "text"), `{alphabet} 0 20`, 1, true) ~= nil, "home slides back")

    const multi = box({ Text = alphabet, MultiLine = true })
    const second = window(multi)
    assert(fake.render(second, "clip") == "", "MultiLine does not slide or cut")
    blur(root)
    print("PASS")
end

print()
print("=== 9. 여러 번 누르기 - 두 번은 낱말, 세 번은 전부, 늦으면 다시 한 번 ===")
do
    const input = box({ Text = "hello big world" })
    const root = window(input)
    fake.now = 10
    fake.click(root, 81, 25)
    fake.click(root, 81, 25)
    assert(input.SelectionStart == 7 and input.CursorPosition == 10, `the word: {input.SelectionStart} {input.CursorPosition}`)
    fake.click(root, 81, 25)
    assert(input.SelectionStart == 1 and input.CursorPosition == 16, "everything")

    fake.now = 11
    fake.click(root, 81, 25)
    assert(input.SelectionStart == -1 and input.CursorPosition == 9, "too late counts as one click")
    fake.now = 0
    blur(root)
    print("PASS")
end

print()
print("=== 10. 돌린 TextBox - 밀린 글자도 돌린 칸에서 잘림 ===")
do
    const input = box({ Text = "abcdefghijklmnopqrstuvwxyz", Rotation = 90 })
    const root = window(input)
    const drawn = fake.render(root, "clip", "push", "pop")
    assert(drawn == "push\nclip 0 0 200 50\nclip\npop", drawn)
    print("PASS")
end

print()
print("=== ALL PASS ===")
