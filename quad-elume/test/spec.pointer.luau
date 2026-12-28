--[[
	Pointer - after each frame is drawn, the mouse is tested against every GuiObject drawn in it.
	Hover and wheel events go to every GuiObject under the mouse, top first; button events go to the
	top button only. A hit is tested in the object's own unrotated space and inside its Clip.
	Event names and arguments follow Roblox (x, y in screen pixels).
]]

const fake = require("./fake")
const quad: any = fake.newQuad()
const UDim2 = quad.UDim2

const log = {}

const function record(name: string): (...any) -> ()
    return function(...)
        const args = { ... }
        table.insert(log, if #args > 0 then `{name} {table.concat(args, " ")}` else name)
    end
end

const function take(): string
    const text = table.concat(log, "\n")
    table.clear(log)
    return text
end

const function button(name: string, props: { [any]: any }): any
    const all: { [any]: any } = {
        Activated = record(`{name} activated`),
        MouseButton1Click = record(`{name} click`),
    }
    for key, value in props do
        all[key] = value
    end
    return quad.Elem "TextButton"(all)
end

print("=== 1. hover - Enter, Moved, Leave가 마우스 아래 전부에게, 위에서부터 ===")
do
    const root = quad.Elem "Window" {
        quad.Elem "Frame" {
            Size = UDim2.fromOffset(100, 100),
            MouseEnter = record("outer enter"),
            MouseLeave = record("outer leave"),
            MouseMoved = record("outer moved"),
            quad.Elem "TextButton" {
                Size = UDim2.fromOffset(50, 50),
                MouseEnter = record("inner enter"),
                MouseLeave = record("inner leave"),
            },
        },
    }
    fake.frame(root, 10, 10)
    assert(take() == "inner enter 10 10\nouter enter 10 10", "enter")
    fake.frame(root, 10, 10)
    assert(take() == "", "no move, no event")
    fake.frame(root, 70, 10)
    assert(take() == "inner leave 70 10\nouter moved 70 10", "leave the inner one, move in the outer one")
    fake.frame(root, 200, 10)
    assert(take() == "outer leave 200 10", "leave everything")
    print("PASS")
end

print()
print("=== 2. wheel - 앞으로와 뒤로, 마우스 아래 전부에게 ===")
do
    const root = quad.Elem "Window" {
        quad.Elem "Frame" {
            Size = UDim2.fromOffset(100, 100),
            MouseWheelForward = record("forward"),
            MouseWheelBackward = record("backward"),
        },
    }
    fake.mouse.wheel = 1
    fake.frame(root, 10, 10)
    fake.mouse.wheel = -2
    fake.frame(root, 10, 10)
    fake.mouse.wheel = 1
    fake.frame(root, 200, 10)
    assert(take() == "forward 10 10\nbackward 10 10", "wheel")
    print("PASS")
end

print()
print("=== 3. 버튼 - Down, Up, Click, Activated 순서, 오른쪽은 Activated 없이 ===")
do
    const root = quad.Elem "Window" {
        quad.Elem "ImageButton" {
            Size = UDim2.fromOffset(50, 50),
            Activated = record("activated"),
            MouseButton1Down = record("1 down"),
            MouseButton1Up = record("1 up"),
            MouseButton1Click = record("1 click"),
            MouseButton2Down = record("2 down"),
            MouseButton2Up = record("2 up"),
            MouseButton2Click = record("2 click"),
        },
    }
    fake.click(root, 10, 10)
    assert(take() == "1 down 10 10\n1 up 10 10\n1 click\nactivated", "left")
    fake.click(root, 10, 10, "right")
    assert(take() == "2 down 10 10\n2 up 10 10\n2 click", "right")
    fake.click(root, 10, 10, "left", 80, 10)
    assert(take() == "1 down 10 10", "released outside: no up, no click")
    print("PASS")
end

print()
print("=== 4. 겹친 버튼은 맨 위 하나만, ZIndex가 위아래를 정한다 ===")
do
    const z = quad.Source(1)
    const root = quad.Elem "Window" {
        button("a", { Size = UDim2.fromOffset(50, 50), ZIndex = z }),
        button("b", { Size = UDim2.fromOffset(50, 50) }),
    }
    fake.click(root, 10, 10)
    assert(take() == "b click\nb activated", "the later sibling is on top")
    z:Set(2)
    fake.click(root, 10, 10)
    assert(take() == "a click\na activated", "a higher ZIndex is on top")
    print("PASS")
end

print()
print("=== 5. 다른 버튼 위에서 떼면 어느 쪽도 Click 없음 ===")
do
    const root = quad.Elem "Window" {
        button("a", { Size = UDim2.fromOffset(50, 50) }),
        button("b", { Position = UDim2.fromOffset(60, 0), Size = UDim2.fromOffset(50, 50) }),
    }
    fake.click(root, 10, 10, "left", 70, 10)
    assert(take() == "", "pressed on a, released on b")
    print("PASS")
end

print()
print("=== 6. ClipsDescendants로 가려진 곳은 눌리지 않는다 ===")
do
    const root = quad.Elem "Window" {
        quad.Elem "Frame" {
            Size = UDim2.fromOffset(100, 100),
            ClipsDescendants = true,
            button("half", { Position = UDim2.fromOffset(80, 0), Size = UDim2.fromOffset(40, 40) }),
        },
    }
    fake.click(root, 90, 10)
    assert(take() == "half click\nhalf activated", "the shown part")
    fake.click(root, 110, 10)
    assert(take() == "", "the clipped part")
    print("PASS")
end

print()
print("=== 7. 회전한 부모 안의 버튼은 보이는 자리에서 눌린다 ===")
do
    const root = quad.Elem "Window" {
        quad.Elem "Frame" {
            Size = UDim2.fromOffset(100, 100),
            Rotation = 90,
            button("turned", { Size = UDim2.fromOffset(50, 10) }),
        },
    }
    -- (25, 5) turns 90 degrees clockwise around (50, 50) to (95, 25)
    fake.click(root, 95, 25)
    assert(take() == "turned click\nturned activated", "where it shows")
    fake.click(root, 25, 5)
    assert(take() == "", "where it was")
    print("PASS")
end

print()
print("=== 8. 안 그려진 것은 판정에서 빠진다 ===")
do
    const visible = quad.Source(false)
    const root = quad.Elem "Window" {
        button("hidden", { Size = UDim2.fromOffset(50, 50), Visible = visible }),
    }
    fake.click(root, 10, 10)
    assert(take() == "", "invisible")
    visible:Set(true)
    fake.click(root, 10, 10)
    assert(take() == "hidden click\nhidden activated", "visible again")
    print("PASS")
end

print()
print("=== 9. ScrollingFrame 휠 - 가장 안쪽의 움직일 수 있는 것이, 끝에서 멈춘다, 바는 맞지 않는다 ===")
do
    const Vector2 = quad.Vector2
    const inner = quad.Elem "ScrollingFrame" { Size = UDim2.fromOffset(50, 50), CanvasSize = UDim2.new() }
    const outer = quad.Elem "ScrollingFrame" {
        Size = UDim2.fromOffset(100, 100),
        CanvasSize = UDim2.fromOffset(0, 200),
        MouseMoved = record("moved"),
        inner,
    }
    const root = quad.Elem "Window" { outer }

    fake.mouse.wheel = -1
    fake.frame(root, 10, 10)
    assert(outer.CanvasPosition == Vector2.new(0, 40), `down one line: {outer.CanvasPosition}`)
    fake.mouse.wheel = -2
    fake.frame(root, 10, 10)
    assert(outer.CanvasPosition == Vector2.new(0, 100), "stops at the end")
    fake.mouse.wheel = 1
    fake.frame(root, 95, 10)
    assert(outer.CanvasPosition == Vector2.new(0, 60), "up one line")
    assert(inner.CanvasPosition == Vector2.zero, "the inner one has nothing to scroll")

    fake.frame(root, 96, 11)
    assert(take() == "moved 95 10\nmoved 96 11", "the bar is not a second hit")
    print("PASS")
end

print()
print("=== 10. ScrollingFrame 바 끌기 - 바를 잡고 움직인 만큼, 끝에서 멈춤, 아래 버튼은 안 눌림 ===")
do
    const Vector2 = quad.Vector2
    -- the canvas is four frames tall, so the bar is a quarter of the side and 75 pixels of track
    const scrolling = quad.Elem "ScrollingFrame" {
        Size = UDim2.fromOffset(100, 100),
        CanvasSize = UDim2.fromOffset(200, 400),
        ScrollBarThickness = 10,
        quad.Elem "TextButton" { Size = UDim2.fromOffset(200, 400), Activated = record("button") },
    }
    const root = quad.Elem "Window" { scrolling }

    fake.drag(root, 95, 10, 95, 35)
    assert(scrolling.CanvasPosition == Vector2.new(0, 100), `a third of the track: {scrolling.CanvasPosition}`)
    assert(take() == "", "the button under the bar is not clicked")

    fake.drag(root, 95, 40, 95, 500)
    assert(scrolling.CanvasPosition == Vector2.new(0, 300), "stops at the end")

    fake.drag(root, 10, 95, 60, 95)
    assert(scrolling.CanvasPosition == Vector2.new(100, 300), `the bottom bar scrolls sideways: {scrolling.CanvasPosition}`)

    fake.frame(root, 10, 10)
    fake.frame(root, 10, 80)
    assert(scrolling.CanvasPosition == Vector2.new(100, 300), "it lets go when the button goes up")
    print("PASS")
end

print()
print("=== 11. ScrollingFrame 레일 - 바 위아래를 누르면 한 칸씩, 바 자신은 끌기 ===")
do
    const Vector2 = quad.Vector2
    const scrolling = quad.Elem "ScrollingFrame" {
        Size = UDim2.fromOffset(100, 100),
        CanvasSize = UDim2.fromOffset(0, 400),
        ScrollBarThickness = 10,
        quad.Elem "TextButton" { Size = UDim2.fromOffset(100, 400), Activated = record("button") },
    }
    const root = quad.Elem "Window" { scrolling }

    fake.click(root, 95, 80)
    assert(scrolling.CanvasPosition == Vector2.new(0, 100), `a page down: {scrolling.CanvasPosition}`)
    fake.click(root, 95, 5)
    assert(scrolling.CanvasPosition == Vector2.new(0, 0), "a page up")
    fake.click(root, 95, 10)
    assert(scrolling.CanvasPosition == Vector2.new(0, 0), "a press on the bar does not page")
    assert(take() == "", "the button under the track is not clicked")
    print("PASS")
end

print()
print("=== 12. 돌린 ClipsDescendants - 잘리는 곳도 같이 돈다 ===")
do
    const child = quad.Elem "Frame" { Size = UDim2.fromOffset(100, 100), MouseEnter = record("enter") }
    -- a 100x20 bar turned upright around (50, 10): it covers x 40..60, y -40..60 on the screen
    const root = quad.Elem "Window" {
        quad.Elem "Frame" { Size = UDim2.fromOffset(100, 20), Rotation = 90, ClipsDescendants = true, child },
    }
    fake.frame(root, 20, 5)
    assert(take() == "", "outside the turned clip")
    fake.frame(root, 50, 50)
    assert(take() == "enter 50 50", "inside it")
    print("PASS")
end

print()
print("=== ALL PASS ===")
