--[[
	Render - `QuadElumeDraw(window)` lays the tree out into a flat list (PipelineLayout) and draws that
	list with `@elume/gfx` (PipelineRender):
	Window background, ScreenGui Enabled, Roblox layout (Size, Position, AnchorPoint), Visible, ZIndex,
	ClipsDescendants (intersected, since gfx.clip does not nest), Rotation (a gfx transform around the
	node's center that turns its children too), UICorner, text and images.
]]

const fake = require("./fake")
const PipelineLayout = require("../src/PipelineLayout")
const quad: any = fake.newQuad()
const UDim2, Vector2, Color3 = quad.UDim2, quad.Vector2, quad.Color3

const function frame(size: number, props: { [any]: any }?): any
    const all: { [any]: any } = { Size = UDim2.fromOffset(size, size) }
    for key, value in props or {} do
        all[key] = value
    end
    return quad.Elem "Frame"(all)
end

const function window(...: any): any
    return quad.Elem "Window"({ ... })
end

print("=== 1. Window와 ScreenGui - 배경색, Enabled, 루트는 Window만 ===")
do
    const enabled = quad.Source(true)
    const root = quad.Elem "Window" {
        BackgroundColor3 = Color3.new(0, 0, 1),
        quad.Elem "ScreenGui" {
            Enabled = enabled,
            frame(10, { BackgroundColor3 = Color3.new(1, 0, 0) }),
        },
    }
    const drawn = fake.render(root, "background", "color", "rect")
    assert(drawn == "background 0 0 1\ncolor 1 0 0 1\nrect 0 0 10 10 0 0", drawn)
    enabled:Set(false)
    assert(fake.render(root, "background", "rect") == "background 0 0 1", "a disabled ScreenGui draws nothing")
    assert(not pcall(fake.draw, frame(10)), "the root must be a Window")
    print("PASS")
end

print()
print("=== 2. 레이아웃 - Scale과 Offset, AnchorPoint, 부모 기준, Absolute 값 ===")
do
    const child = quad.Elem "Frame" {
        Size = UDim2.fromScale(0.5, 1),
        Position = UDim2.fromScale(1, 0),
        AnchorPoint = Vector2.new(1, 0),
    }
    const parent = quad.Elem "Frame" {
        Size = UDim2.new(0.5, 0, 0, 40),
        Position = UDim2.new(0.5, 10, 0, 20),
        child,
    }
    const drawn = fake.render(window(parent), "rect")
    assert(drawn == "rect 410 20 400 40 0 0\nrect 610 20 200 40 0 0", drawn)
    assert(parent.AbsolutePosition == Vector2.new(410, 20) and parent.AbsoluteSize == Vector2.new(400, 40), "parent")
    assert(child.AbsolutePosition == Vector2.new(610, 20) and child.AbsoluteSize == Vector2.new(200, 40), "child")
    print("PASS")
end

print()
print("=== 3. Visible과 BackgroundTransparency ===")
do
    const visible = quad.Source(false)
    const root = window(frame(10, { Visible = visible, frame(5) }), frame(20, { BackgroundTransparency = 1 }))
    assert(fake.render(root, "rect") == "", "an invisible subtree and a clear background draw no rect")
    visible:Set(true)
    assert(fake.render(root, "rect") == "rect 0 0 10 10 0 0\nrect 0 0 5 5 0 0", fake.only("rect"))
    const tinted = frame(4, { BackgroundTransparency = 0.25, BackgroundColor3 = Color3.new(0, 0.5, 1) })
    assert(fake.render(window(tinted), "color") == "color 0 0.5 1 0.75", fake.only("color"))
    print("PASS")
end

print()
print("=== 4. ZIndex - 낮은 것부터, 같으면 넣은 순서, State를 따라간다 ===")
do
    const z = quad.Source(3)
    const root = window(frame(1, { ZIndex = z }), frame(2, { ZIndex = 2 }), frame(3, { ZIndex = 2 }))
    assert(fake.render(root, "rect") == "rect 0 0 2 2 0 0\nrect 0 0 3 3 0 0\nrect 0 0 1 1 0 0", fake.only("rect"))
    z:Set(1)
    assert(fake.render(root, "rect") == "rect 0 0 1 1 0 0\nrect 0 0 2 2 0 0\nrect 0 0 3 3 0 0", fake.only("rect"))
    print("PASS")
end

print()
print("=== 5. ClipsDescendants - 겹치면 교집합, 같은 clip은 한 번만, 끝나면 푼다 ===")
do
    const leaf = frame(10)
    const middle = frame(50, { Position = UDim2.fromOffset(80, 0), ClipsDescendants = true, leaf })
    const top = frame(100, { ClipsDescendants = true, middle, frame(5) })
    const drawn = fake.render(window(top), "rect", "clip")
    assert(
        drawn
            == table.concat({
                "rect 0 0 100 100 0 0",
                "clip 0 0 100 100",
                "rect 80 0 50 50 0 0",
                "clip 80 0 20 50",
                "rect 80 0 10 10 0 0",
                "clip 0 0 100 100",
                "rect 0 0 5 5 0 0",
                "clip",
            }, "\n"),
        drawn
    )
    print("PASS")
end

print()
print("=== 6. Rotation과 UICorner - 각자 조상부터 자기까지의 회전을 걸고 그린다 ===")
do
    const root = window(frame(10, { Rotation = 180, UICorner = 4, frame(2) }))
    const drawn = fake.render(root, "push", "pop", "translate", "rotate", "rect")
    const turn = `push\ntranslate 5 5\nrotate {math.pi}\ntranslate -5 -5`
    assert(drawn == `{turn}\nrect 0 0 10 10 0 4\npop\n{turn}\nrect 0 0 2 2 0 0\npop`, drawn)
    assert(fake.render(window(frame(10)), "push") == "", "no transform without a Rotation")
    print("PASS")
end

print()
print("=== 7. 텍스트 - 정렬, 색, 폰트는 경로마다 한 번, 빈 Font는 시스템 폰트 ===")
do
    const x, y = quad.Source("Center"), quad.Source("Center")
    const label = quad.Elem "TextLabel" {
        Size = UDim2.fromOffset(200, 50),
        BackgroundTransparency = 1,
        Text = "hello",
        TextSize = 20,
        TextColor3 = Color3.new(0, 1, 0),
        TextXAlignment = x,
        TextYAlignment = y,
        Font = "font.ttf",
    }
    const root = window(label)
    assert(fake.render(root, "font", "color", "text") == "font font.ttf\ncolor 0 1 0 1\ntext font.ttf hello 75 15 20", fake.only())
    assert(fake.render(root, "font") == "", "the font is loaded once")

    for _, case in {
        { "Left", "Top", "0 0" },
        { "Right", "Bottom", "150 30" },
    } do
        x:Set(case[1])
        y:Set(case[2])
        assert(fake.render(root, "text") == `text font.ttf hello {case[3]} 20`, fake.only("text"))
    end

    const system = window(quad.Elem "TextLabel" { BackgroundTransparency = 1 })
    assert(fake.render(system, "font", "text") == "font system\ntext system Label 75 18 14", fake.only())
    assert(fake.render(window(quad.Elem "TextLabel" { Text = "", BackgroundTransparency = 1 }), "text") == "", "empty text")
    print("PASS")
end

print()
print("=== 8. TextWrapped와 TextScaled ===")
do
    const text, wrapped, scaled = quad.Source("aa bb cc"), quad.Source(true), quad.Source(false)
    const root = window(quad.Elem "TextLabel" {
        Size = UDim2.fromOffset(50, 60),
        BackgroundTransparency = 1,
        Text = text,
        TextSize = 10,
        TextWrapped = wrapped,
        TextScaled = scaled,
        TextXAlignment = "Left",
        Font = "font.ttf",
    })
    assert(fake.render(root, "text") == "text font.ttf aa bb 0 20 10\ntext font.ttf cc 0 30 10", fake.only("text"))
    wrapped:Set(false)
    assert(fake.render(root, "text") == "text font.ttf aa bb cc 0 25 10", fake.only("text"))
    text:Set("a\nb")
    assert(fake.render(root, "text") == "text font.ttf a 0 20 10\ntext font.ttf b 0 30 10", fake.only("text"))
    scaled:Set(true)
    assert(fake.render(root, "text") == "text font.ttf a 0 0 30\ntext font.ttf b 0 30 30", fake.only("text"))
    print("PASS")
end

print()
print("=== 9. 이미지 - 색과 투명도, 경로마다 한 번, ScaleType, 빈 Image ===")
do
    const image, scaleType = quad.Source("a.png"), quad.Source("Stretch")
    const root = window(quad.Elem "ImageLabel" {
        Position = UDim2.fromOffset(10, 20),
        Size = UDim2.fromOffset(40, 40),
        BackgroundTransparency = 1,
        Image = image,
        ImageColor3 = Color3.new(1, 0, 0),
        ImageTransparency = 0.5,
        ScaleType = scaleType,
    })
    assert(
        fake.render(root, "image", "color", "sprite") == "image a.png\ncolor 1 0 0 0.5\nsprite a.png 10 20 40 40 0 0",
        fake.only()
    )
    assert(fake.render(root, "image") == "", "the image is loaded once")

    scaleType:Set("Fit")
    assert(fake.render(root, "sprite") == "sprite a.png 10 30 40 20 0 0", fake.only("sprite"))
    scaleType:Set("Crop")
    assert(fake.render(root, "sprite") == "sprite a.png[25 0 50 50] 10 20 40 40 0 0", fake.only("sprite"))

    image:Set("")
    assert(fake.render(root, "sprite") == "", "an empty Image draws nothing")
    print("PASS")
end

print()
print("=== 10. Layout만 - 그리는 순서의 납작한 리스트, clip과 회전은 자손이 같은 테이블을 쓴다 ===")
do
    const inner = frame(10)
    const turned = frame(40, { Rotation = 90, ClipsDescendants = true, inner, frame(20) })
    const root = window(
        quad.Elem "ScreenGui" { Enabled = false, frame(1) },
        quad.Elem "ScreenGui" { turned }
    )
    const placed = PipelineLayout(root, 800, 600)
    assert(#placed == 3, `three drawn GuiObjects: {#placed}`)
    assert(placed[1].inst == turned and placed[2].inst == inner, "draw order")
    assert(placed[1].clip == nil and placed[2].clip == placed[3].clip, "siblings share their clip")
    assert(#placed[1].rotations == 1 and placed[2].rotations == placed[1].rotations, "children share the turns")
    assert(placed[1].rotations[1].cx == 20 and placed[1].rotations[1].angle == math.rad(90), "turn around the center")
    assert(turned.AbsoluteSize == Vector2.new(40, 40), "AbsoluteSize is written for user code")
    print("PASS")
end

print()
print("=== ALL PASS ===")
