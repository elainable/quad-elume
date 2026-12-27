--[[
	Elements - `quad.Elem "Class" { props }` builds an instance from the class defaults, then quad's dispatch
	hands each prop to a handler: Property (keys the class has), Event (callbacks the class fires) and
	InstanceChild (array children, in order).
]]

const fake = require("./fake")
const quad: any = fake.newQuad()

print("=== 1. 생성 - 클래스 기본값, ClassName과 Name ===")
do
    const frame = quad.Elem "Frame" {}
    assert(frame.ClassName == "Frame" and frame.Name == "Frame", "names")
    assert(frame.Visible == true and frame.ZIndex == 1, "GuiObject defaults")
    assert(frame.Size == quad.UDim2.fromOffset(100, 100), "default size")

    const button = quad.Elem "TextButton" {}
    assert(button.Text == "Button" and button.Font == "", "TextButton defaults")
    assert(quad.Backend.isInst(button) and quad.Backend.isClaimed(button), "claimed on creation")
    print("PASS")
end

print()
print("=== 2. Property - 값과 State, State가 바뀌면 따라간다 ===")
do
    const name = quad.Source("A")
    const frame = quad.Elem "Frame" { Name = name, BackgroundTransparency = 0.5 }
    assert(frame.Name == "A" and frame.BackgroundTransparency == 0.5, "initial")
    name:Set("B")
    assert(frame.Name == "B", "follows the State")
    print("PASS")
end

print()
print("=== 3. 없는 프로퍼티와 클래스는 에러 ===")
do
    assert(not pcall(quad.Elem "Frame", { BackgroundColour3 = quad.Color3.new() }), "a typo is refused")
    assert(not pcall(quad.Elem "Frame", { Text = "frames have no text" }), "another class's key is refused")
    assert(not pcall(quad.Elem "Part", {}), "an unknown class is refused")
    print("PASS")
end

print()
print("=== 4. Event - 클래스가 내는 이벤트만 받는다 ===")
do
    const callback = function() end
    const button = quad.Elem "ImageButton" { Activated = callback, MouseEnter = callback }
    assert(button.Activated == callback and button.MouseEnter == callback, "button takes both")
    assert(quad.Elem "Frame" { MouseLeave = callback }.MouseLeave == callback, "any GuiObject takes hover")
    assert(not pcall(quad.Elem "Frame", { Activated = callback }), "a Frame is not a button")
    assert(not pcall(quad.Elem "TextLabel", { MouseButton1Click = callback }), "a TextLabel is not a button")
    assert(not pcall(quad.Elem "TextButton", { Activated = "not a function" }), "events take functions")
    print("PASS")
end

print()
print("=== 5. InstanceChild - 배열 자식이 순서대로 붙는다 ===")
do
    const a = quad.Elem "Frame" { Name = "A" }
    const b = quad.Elem "TextLabel" { Name = "B" }
    const parent = quad.Elem "Frame" { a, b }
    assert(a.Parent == parent and b.Parent == parent, "parented")
    assert(parent._children[1] == a and parent._children[2] == b, "in order")
    print("PASS")
end

print()
print("=== ALL PASS ===")
