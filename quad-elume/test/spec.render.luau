--[[
	Render - `QuadElumeDraw(window)` lays the tree out into a flat list (PipelineLayout) and draws that
	list with `@elume/gfx` (PipelineRender):
	Window background, ScreenGui Enabled, Roblox layout (Size, Position, AnchorPoint), Visible, ZIndex,
	ClipsDescendants (intersected, since gfx.clip does not nest), Rotation (a gfx transform around the
	node's center that turns its children too), UICorner, text and images, the UIPadding, UIListLayout and
	UIStroke modifiers, and ScrollingFrame.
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
print("=== 11. UIPadding과 UIListLayout - 안쪽 여백, LayoutOrder 순서, Position 무시, 숨은 것은 자리 없음 ===")
do
    const UDim = quad.UDim
    const a = frame(20, { LayoutOrder = 2, Position = UDim2.fromOffset(500, 500) })
    const b = frame(40, { LayoutOrder = 1 })
    const parent = quad.Elem "Frame" {
        Size = UDim2.fromOffset(100, 200),
        quad.Elem "UIPadding" {
            PaddingTop = UDim.new(0, 10),
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 10),
            PaddingRight = UDim.new(0, 10),
        },
        quad.Elem "UIListLayout" { Padding = UDim.new(0, 5), HorizontalAlignment = "Center" },
        a,
        b,
        frame(10, { Visible = false }),
    }
    const drawn = fake.render(window(parent), "rect")
    assert(drawn == "rect 0 0 100 200 0 0\nrect 40 55 20 20 0 0\nrect 30 10 40 40 0 0", drawn)
    assert(a.AbsolutePosition == Vector2.new(40, 55), "AbsolutePosition follows the list")

    const sideways = quad.Elem "Frame" {
        Size = UDim2.fromOffset(200, 100),
        quad.Elem "UIListLayout" {
            FillDirection = "Horizontal",
            Padding = UDim.new(0.1, 0),
            HorizontalAlignment = "Right",
            VerticalAlignment = "Bottom",
        },
        frame(30),
        frame(50),
    }
    const across = fake.render(window(sideways), "rect")
    assert(across == "rect 0 0 200 100 0 0\nrect 100 70 30 30 0 0\nrect 150 50 50 50 0 0", across)
    print("PASS")
end

print()
print("=== 12. UIStroke - 바깥쪽 테두리, UICorner를 따라 둥글게, Enabled, 글자에는 외곽선 ===")
do
    const enabled = quad.Source(true)
    const root = window(frame(10, {
        Position = UDim2.fromOffset(10, 10),
        UICorner = 4,
        quad.Elem "UIStroke" { Color = Color3.new(1, 0, 0), Thickness = 2, Transparency = 0.5, Enabled = enabled },
    }))
    const drawn = fake.render(root, "color", "rect")
    assert(drawn == "color 0.6392156862745098 0.6352941176470588 0.6470588235294118 1\nrect 10 10 10 10 0 4\ncolor 1 0 0 0.5\nrect 8 8 14 14 0 6 2", drawn)

    const padded = window(quad.Elem "TextLabel" {
        Text = "ab",
        TextSize = 10,
        TextXAlignment = "Left",
        quad.Elem "UIPadding" { PaddingLeft = quad.UDim.new(0, 7) },
    })
    assert(fake.render(padded, "text") == "text system ab 7 20 10", "UIPadding moves the text in")

    const square = window(frame(10, { quad.Elem "UIStroke" {} }))
    assert(fake.render(square, "rect") == "rect 0 0 10 10 0 0\nrect -1 -1 12 12 0 0 1", fake.only("rect"))

    enabled:Set(false)
    assert(fake.render(root, "rect") == "rect 10 10 10 10 0 4", "a disabled UIStroke draws nothing")

    -- on text, Contextual outlines the letters with copies under the text; Border keeps the box
    const mode = quad.Source("Contextual")
    const label = window(quad.Elem "TextLabel" {
        Text = "ab",
        TextSize = 10,
        BackgroundTransparency = 1,
        quad.Elem "UIStroke" { Color = Color3.new(1, 0, 0), ApplyStrokeMode = mode },
    })
    const texts = string.split(fake.render(label, "text", "color", "rect"), "\n")
    assert(texts[1] == "color 1 0 0 1" and #texts == 1 + 8 + 2, `eight copies around one pixel: {#texts}`)
    assert(texts[#texts - 1] == "color 0 0 0 1" and texts[#texts] == "text system ab 90 20 10", "the text goes on top")
    mode:Set("Border")
    const border = fake.render(label, "text", "rect")
    assert(border == "rect -1 -1 202 52 0 0 1\ntext system ab 90 20 10", border)
    print("PASS")
end

print()
print("=== 13. ScrollingFrame - 캔버스만큼 자식을 밀고, 항상 자르고, 바는 자식 위에 ===")
do
    const position = quad.Source(Vector2.new(0, 150))
    const scrolling = quad.Elem "ScrollingFrame" {
        Size = UDim2.fromOffset(100, 100),
        CanvasSize = UDim2.fromOffset(0, 400),
        CanvasPosition = position,
        ScrollBarThickness = 10,
        frame(50),
    }
    const root = window(scrolling)
    const drawn = fake.render(root, "rect", "clip")
    assert(drawn == "rect 0 0 100 100 0 0\nclip 0 0 100 100\nrect 0 -150 50 50 0 0\nrect 90 37.5 10 25 0 0\nclip", drawn)
    assert(scrolling.AbsoluteCanvasSize == Vector2.new(100, 400), "the canvas is at least as wide as the frame")
    assert(scrolling.AbsoluteWindowSize == Vector2.new(100, 100), "AbsoluteWindowSize")

    position:Set(Vector2.new(0, 1000))
    assert(fake.render(root, "rect") == "rect 0 0 100 100 0 0\nrect 0 -300 50 50 0 0\nrect 90 75 10 25 0 0", fake.only("rect"))
    print("PASS")
end

print()
print("=== 14. 돌린 ClipsDescendants - clip을 그 프레임의 회전 아래에서 건다 ===")
do
    const root = window(frame(40, { Rotation = 90, ClipsDescendants = true, frame(10) }))
    const drawn = fake.render(root, "clip", "push", "pop", "rotate")
    assert(drawn == "push\nrotate 1.5707963267948966\npop\npush\nrotate 1.5707963267948966\nclip 0 0 40 40\npop\npush\nrotate 1.5707963267948966\npop\nclip", drawn)
    print("PASS")
end

print()
print("=== 15. UIGridLayout - 칸 크기로, 줄이 차면 다음 줄, 정렬과 최대 칸 ===")
do
    const grid = quad.Elem "UIGridLayout" { CellSize = UDim2.fromOffset(30, 20), CellPadding = UDim2.fromOffset(10, 5) }
    const parent = quad.Elem "Frame" {
        Size = UDim2.fromOffset(100, 100),
        grid,
        frame(5, { LayoutOrder = 3 }),
        frame(5, { LayoutOrder = 1 }),
        frame(5, { LayoutOrder = 2 }),
    }
    const drawn = fake.render(window(parent), "rect")
    -- 100 wide holds two 30-wide cells with 10 between; the third goes to the next row
    assert(drawn == "rect 0 0 100 100 0 0\nrect 0 25 30 20 0 0\nrect 0 0 30 20 0 0\nrect 40 0 30 20 0 0", drawn)

    const down = quad.Elem "Frame" {
        Size = UDim2.fromOffset(100, 100),
        quad.Elem "UIGridLayout" {
            CellSize = UDim2.fromOffset(20, 20),
            CellPadding = UDim2.fromOffset(0, 0),
            FillDirection = "Vertical",
            FillDirectionMaxCells = 2,
            HorizontalAlignment = "Right",
        },
        frame(5),
        frame(5),
        frame(5),
    }
    const columns = fake.render(window(down), "rect")
    assert(columns == "rect 0 0 100 100 0 0\nrect 60 0 20 20 0 0\nrect 60 20 20 20 0 0\nrect 80 0 20 20 0 0", columns)
    print("PASS")
end

print()
print("=== 16. UIAspectRatioConstraint와 UISizeConstraint ===")
do
    const ratio = quad.Source("FitWithinMaxSize")
    const fit = quad.Elem "Frame" {
        Size = UDim2.fromOffset(100, 40),
        AnchorPoint = quad.Vector2.new(1, 0),
        Position = UDim2.fromOffset(200, 0),
        quad.Elem "UIAspectRatioConstraint" { AspectRatio = 2, AspectType = ratio, DominantAxis = "Width" },
    }
    const root = window(fit)
    assert(fake.render(root, "rect") == "rect 120 0 80 40 0 0", `fits inside, anchored by the new size: {fake.only("rect")}`)
    ratio:Set("ScaleWithParentSize")
    assert(fake.render(root, "rect") == "rect 100 0 100 50 0 0", "the width leads")

    const limited = window(frame(300, {
        quad.Elem "UISizeConstraint" { MinSize = quad.Vector2.new(0, 400), MaxSize = quad.Vector2.new(120, 500) },
    }))
    assert(fake.render(limited, "rect") == "rect 0 0 120 400 0 0", fake.only("rect"))
    print("PASS")
end

print()
print("=== 17. UIGradient - 배경색에 곱한 두 끝 색, 투명도, 회전과 Offset, Enabled ===")
do
    const ColorSequence, ColorSequenceKeypoint = quad.ColorSequence, quad.ColorSequenceKeypoint
    const NumberSequence = quad.NumberSequence
    const enabled = quad.Source(true)
    const root = window(frame(10, {
        BackgroundColor3 = Color3.new(1, 0.5, 1),
        quad.Elem "UIGradient" {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                ColorSequenceKeypoint.new(0.5, Color3.new(0, 1, 0)),
                ColorSequenceKeypoint.new(1, Color3.new(0, 0, 1)),
            }),
            Transparency = NumberSequence.new(0, 0.5),
            Rotation = 90,
            Offset = quad.Vector2.new(0.25, 0),
            Enabled = enabled,
        },
    }))
    const drawn = fake.render(root, "color", "gradient", "rect")
    assert(drawn == "color 1 0 0 1\ngradient 0 0 1 0.5 1.5707963267948966 0.25 0\nrect 0 0 10 10 0 0\ngradient", drawn)
    enabled:Set(false)
    assert(fake.render(root, "gradient") == "", "a disabled gradient draws plain")

    assert(ColorSequence.new(Color3.new(1, 0, 0)) == ColorSequence.new(Color3.new(1, 0, 0), Color3.new(1, 0, 0)), "one color is both ends")
    assert(not pcall(ColorSequence.new, { ColorSequenceKeypoint.new(0.5, Color3.new()) }), "keypoints run from 0 to 1")
    print("PASS")
end

print()
print("=== ALL PASS ===")
