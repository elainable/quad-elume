--[[
	Tween - `quad.Tween { Value = ... }` put where a property value goes moves the property there, one step
	each `QuadElumeDraw` frame by `time.elapsed`. The first value a property gets is set at once; a Tween to
	the target already set or moving does nothing (Dedup); a new one starts from where the value is.
	`quad.Animate { ... }` is for `state:Apply`, every value of the State becomes a Tween with its options.
	Number, UDim, UDim2, Vector2 and Color3 move; other values change when the time is up.
]]

const fake = require("./fake")
const quad: any = fake.newQuad()
const UDim2, Color3 = quad.UDim2, quad.Color3

const function near(a: number, b: number): boolean
    return math.abs(a - b) < 1e-6
end

const function at(root: any, now: number)
    fake.now = now
    fake.draw(root)
end

print("=== 1. 첫 값은 바로, 그다음부터 움직인다 ===")
do
    fake.now = 0
    const target = quad.Source(quad.Tween { Value = 0, Time = 1, Style = "Linear" })
    const box = quad.Elem "Frame" { BackgroundTransparency = target }
    const root = quad.Elem "Window" { box }
    assert(box.BackgroundTransparency == 0, "the first Tween snaps")

    target:Set(quad.Tween { Value = 1, Time = 1, Style = "Linear" })
    at(root, 0.25)
    assert(near(box.BackgroundTransparency, 0.25), tostring(box.BackgroundTransparency))
    at(root, 0.5)
    assert(near(box.BackgroundTransparency, 0.5), tostring(box.BackgroundTransparency))
    at(root, 2)
    assert(box.BackgroundTransparency == 1, "the end lands on the target")
    print("PASS")
end

print()
print("=== 2. UDim2와 Color3도 움직이고, easing이 걸린다 ===")
do
    fake.now = 0
    const position = quad.Source(UDim2.fromOffset(0, 0))
    const color = quad.Source(Color3.new(0, 0, 0))
    const box = quad.Elem "Frame" { Position = position, BackgroundColor3 = color }
    const root = quad.Elem "Window" { box }

    position:Set(quad.Tween { Value = UDim2.new(1, 100, 0, 0), Time = 1, Style = "Linear" })
    color:Set(quad.Tween { Value = Color3.new(1, 1, 1), Time = 1, Style = "Quad", Direction = "In" })
    at(root, 0.5)
    assert(box.Position == UDim2.new(0.5, 50, 0, 0), tostring(box.Position))
    assert(near(box.BackgroundColor3.R, 0.25), "Quad In is a quarter at half time")
    print("PASS")
end

print()
print("=== 3. 같은 목표는 다시 시작하지 않고, 새 목표는 지금 값에서 시작한다 ===")
do
    fake.now = 0
    const target = quad.Source(0)
    const box = quad.Elem "Frame" { BackgroundTransparency = target }
    const root = quad.Elem "Window" { box }

    target:Set(quad.Tween { Value = 1, Time = 1, Style = "Linear" })
    at(root, 0.5)
    target:Set(quad.Tween { Value = 1, Time = 1, Style = "Linear" })
    at(root, 0.75)
    assert(near(box.BackgroundTransparency, 0.75), "Dedup keeps the running one")

    target:Set(quad.Tween { Value = 0, Time = 1, Style = "Linear" })
    at(root, 1.25)
    assert(near(box.BackgroundTransparency, 0.375), tostring(box.BackgroundTransparency))

    target:Set(quad.Tween { Value = 1, Time = 1, Override = "Finish" })
    assert(box.BackgroundTransparency == 0, "Finish puts the old target in first")
    target:Set(0.5)
    at(root, 3)
    assert(box.BackgroundTransparency == 0.5, "a plain value stops the Tween")
    print("PASS")
end

print()
print("=== 4. DelayTime, Reverses, RepeatCount ===")
do
    fake.now = 0
    const target = quad.Source(0)
    const box = quad.Elem "Frame" { BackgroundTransparency = target }
    const root = quad.Elem "Window" { box }

    target:Set(quad.Tween { Value = 1, Time = 1, Style = "Linear", DelayTime = 1, Reverses = true, RepeatCount = 1 })
    at(root, 0.5)
    assert(box.BackgroundTransparency == 0, "waits through the delay")
    at(root, 1.5)
    assert(near(box.BackgroundTransparency, 0.5), "going")
    at(root, 2.75)
    assert(near(box.BackgroundTransparency, 0.25), "coming back")
    at(root, 4.5)
    assert(near(box.BackgroundTransparency, 0.5), "the second round")
    at(root, 10)
    assert(box.BackgroundTransparency == 0, "a reversing Tween ends where it started")
    print("PASS")
end

print()
print("=== 5. Started, Completed, Cancelled ===")
do
    fake.now = 0
    const heard = {}
    const function listen(name: string)
        return function(_, prop: string, value: number)
            table.insert(heard, `{name} {prop} {value}`)
        end
    end
    const target = quad.Source(0)
    const box = quad.Elem "Frame" { BackgroundTransparency = target }
    const root = quad.Elem "Window" { box }

    target:Set(quad.Tween { Value = 1, Time = 1, Started = listen("started"), Cancelled = listen("cancelled") })
    target:Set(quad.Tween { Value = 0.5, Time = 1, Completed = listen("completed") })
    at(root, 0.5)
    at(root, 1.5)
    at(root, 2)
    const lines = table.concat(heard, "\n")
    assert(lines == "started BackgroundTransparency 1\ncancelled BackgroundTransparency 1\ncompleted BackgroundTransparency 0.5", lines)
    print("PASS")
end

print()
print("=== 6. Animate - State의 값마다 Tween, CanAnimate = false면 바로 ===")
do
    fake.now = 0
    const value = quad.Source(0)
    const can = quad.Source(true)
    const box = quad.Elem "Frame" {
        BackgroundTransparency = value:Apply(quad.Animate { Time = 2, Style = "Linear", CanAnimate = can }),
    }
    const root = quad.Elem "Window" { box }
    value:Set(1)
    at(root, 1)
    assert(near(box.BackgroundTransparency, 0.5), tostring(box.BackgroundTransparency))
    can:Set(false)
    value:Set(0)
    assert(box.BackgroundTransparency == 0, "CanAnimate = false sets the value now")
    print("PASS")
end

print()
print("=== 7. 없어진 요소의 Tween은 조용히 멈춘다, 잘못된 옵션은 에러 ===")
do
    fake.now = 0
    local cancelled = false
    const target = quad.Source(0)
    const box = quad.Elem "Frame" { BackgroundTransparency = target }
    const root = quad.Elem "Window" { box }
    target:Set(quad.Tween { Value = 1, Cancelled = function()
        cancelled = true
    end })
    quad.Backend.nativeDispose(box)
    at(root, 0.5)
    assert(not cancelled and box.BackgroundTransparency == 0, "a destroyed element stops quietly")

    assert(not pcall(quad.Tween, { Time = 1 }), "Value is required")
    assert(not pcall(quad.Tween, { Value = 1, Style = "Wobbly" }), "an unknown style")
    assert(not pcall(quad.Tween, { Value = 1, Tme = 1 }), "an unknown option")
    assert(quad.isTween(quad.Tween { Value = 1 }) and not quad.isTween({ Value = 1 }), "isTween")
    assert(quad.Tween({ Value = 1, Time = 3 }):Mapped(function(v)
        return v * 2
    end).Value == 2, "Mapped")
    print("PASS")
end

print()
print("=== ALL PASS ===")
