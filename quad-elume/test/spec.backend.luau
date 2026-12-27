--[[
	Backend ops - the twenty ops quad-elume puts into `quad.Backend`, driven the way quad drives them
	(children, Slot CRUD, Effect lifetimes, Tag/AttrKey, Debounce) and called directly where quad has no
	public path. Offsets are 0-based and absolute; a destroyed instance stops being claimed and held.
	Contract: docs/reference/extend/01-backend-provider-contract.md.
]]

const fake = require("./fake")
const quad: any = fake.newQuad()
const backend = quad.Backend

const function names(parent: any): string
    const out = {}
    for _, child in parent._children do
        table.insert(out, child.Name)
    end
    return table.concat(out)
end

const function named(name: string, ...: any): any
    const props: { [any]: any } = { Name = name }
    for i, child in { ... } do
        props[i] = child
    end
    return quad.Elem "Frame"(props)
end

-- A slot between two static children, so slot offsets are never zero
const function slotted(...: string): (any, any)
    const slot = quad.Slot()
    for _, name in { ... } do
        slot:Add(named(name))
    end
    return slot, named("P", named("X"), slot, named("Y"))
end

print("=== 1. nativeInsert - Slot Add는 정적 형제 사이 제자리에 들어간다 ===")
do
    const slot, parent = slotted("a", "b")
    assert(names(parent) == "XabY", names(parent))
    slot:Add(named("c"))
    assert(names(parent) == "XabcY", names(parent))
    assert(parent._children[4].Parent == parent, "inserted child is parented")
    print("PASS")
end

print()
print("=== 2. nativeRemove - 빠진 요소는 자손까지 죽는다 ===")
do
    const leaf = named("leaf")
    const a = named("a", leaf)
    const slot = quad.Slot()
    slot:Add(a)
    slot:Add(named("b"))
    const parent = named("P", slot)

    slot:Remove(1)
    assert(names(parent) == "b", names(parent))
    assert(a.Parent == nil, "unparented")
    assert(not backend.isClaimed(a) and not backend.isClaimed(leaf), "destroyed with its subtree")
    assert(backend.isClaimed(parent._children[1]), "the rest stays")
    print("PASS")
end

print()
print("=== 3. newElements - Slot Replace는 그 자리에서 바꾼다 ===")
do
    const slot, parent = slotted("a", "b")
    const old = parent._children[2]
    slot:Replace(1, named("c"))
    assert(names(parent) == "XcbY", names(parent))
    assert(not backend.isClaimed(old), "the replaced element is destroyed")
    print("PASS")
end

print()
print("=== 4. nativeMove / nativeSwap - 정적 형제 사이에서 ===")
do
    const slot, parent = slotted("a", "b", "c", "d")
    slot:Move(1, 3)
    assert(names(parent) == "XbcadY", names(parent))
    slot:Move(3, 1)
    assert(names(parent) == "XabcdY", names(parent))
    slot:Swap(1, 4)
    assert(names(parent) == "XdbcaY", names(parent))
    slot:Swap(3, 2)
    assert(names(parent) == "XdcbaY", names(parent))
    slot:Swap(2, 2)
    assert(names(parent) == "XdcbaY", "swapping a slot with itself changes nothing")
    print("PASS")
end

print()
print("=== 5. nativeMove / nativeSwap - 크기가 다른 중첩 Slot 블록 ===")
do
    const left, right, outer = quad.Slot(), quad.Slot(), quad.Slot()
    left:Add(named("a"))
    left:Add(named("b"))
    right:Add(named("c"))
    outer:Add(left)
    outer:Add(named("m"))
    outer:Add(right)
    const parent = named("P", outer)
    assert(names(parent) == "abmc", names(parent))

    outer:Swap(1, 3)
    assert(names(parent) == "cmab", names(parent))
    outer:Move(1, 3)
    assert(names(parent) == "mabc", names(parent))
    print("PASS")
end

print()
print("=== 6. nativeDispose / onDestroying - 한 번만 알리고, Disconnect는 몇 번이든 ===")
do
    const leaf = named("leaf")
    const parent = named("P", leaf)
    local fired = 0
    const connection = backend.onDestroying(leaf, function()
        fired += 1
    end)
    local quiet = false
    backend.onDestroying(parent, function()
        quiet = true
    end):Disconnect()

    backend.nativeDispose(parent)
    backend.nativeDispose(parent)
    assert(fired == 1, `fired {fired}`)
    assert(not quiet, "a disconnected callback is not called")
    assert(not connection.Connected, "fired connections end disconnected")
    connection:Disconnect()
    assert(not backend.isClaimed(parent) and not backend.isClaimed(leaf), "no longer claimed")
    print("PASS")
end

print()
print("=== 7. lifetime - hold / release, 죽은 인스턴스는 붙든 것을 놓는다 ===")
do
    const node = named("node")
    const value = {}
    backend.bindLifetime(node, value)
    assert(backend.isHeld(value) and backend.isHeldBy(value, node), "held by the node")
    backend.unbindLifetime(value)
    assert(not backend.isHeld(value), "released")

    backend.bindLifetime(node, value)
    backend.nativeDispose(node)
    assert(not backend.isHeld(value), "a destroyed node holds nothing")

    local cleanups = 0
    const effect = quad.Effect(function()
        return function()
            cleanups += 1
        end
    end)
    const owner = named("owner", named("child"))
    backend.bindLifetime(owner._children[1], effect)
    backend.nativeDispose(owner)
    assert(cleanups == 1, `an Effect on a descendant cleans up once: {cleanups}`)
    print("PASS")
end

print()
print("=== 8. nativeClaim / isInst - quad가 만든 것만 ===")
do
    assert(backend.isInst(named("a")), "an element is an instance")
    assert(not backend.isInst({}) and not backend.isInst("Frame"), "plain values are not")
    print("PASS")
end

print()
print("=== 9. nativeFindChild - Name, 주면 ClassName까지 ===")
do
    const title = quad.Elem "TextLabel" { Name = "Title" }
    const parent = named("P", title, quad.Elem "ImageLabel" { Name = "Icon" })
    assert(backend.nativeFindChild(parent, "Title") == title, "by name")
    assert(backend.nativeFindChild(parent, "Title", "TextLabel") == title, "by name and class")
    assert(backend.nativeFindChild(parent, "Title", "Frame") == nil, "wrong class")
    assert(backend.nativeFindChild(parent, "Nope") == nil, "missing")
    print("PASS")
end

print()
print("=== 10. addTag / removeTag / setAttr - Tag와 AttrKey가 State를 따라간다 ===")
do
    const hp = quad.Source(10)
    const frame = quad.Elem "Frame" {
        quad.Tag("enemy", "boss"),
        [quad.AttrKey("hp")] = hp,
    }
    assert(frame._tags.enemy and frame._tags.boss, "tags")
    assert(frame._attrs.hp == 10, "attribute")
    hp:Set(3)
    assert(frame._attrs.hp == 3, "attribute follows the State")

    backend.removeTag(frame, { "boss" })
    assert(frame._tags.enemy and not frame._tags.boss, "removeTag")
    backend.setAttr(frame, "hp", nil)
    assert(frame._attrs.hp == nil, "nil clears an attribute")
    print("PASS")
end

print()
print("=== 11. setTimeout / clearTimeout - task.delay 위에서, 인자 검사 ===")
do
    local fired = 0
    const timeout = backend.setTimeout(function()
        fired += 1
    end, 0.5)
    assert(timeout.__quadTimeout == true, "a quad timeout")
    assert(fake.timers[1].seconds == 0.5, "the delay goes to task.delay")
    fake.runTimers()
    assert(fired == 1, "fired")
    backend.clearTimeout(timeout)

    const cancelled = backend.setTimeout(function()
        fired += 1
    end, 1)
    backend.clearTimeout(cancelled)
    fake.runTimers()
    assert(fired == 1, "a cleared timeout does not fire")

    assert(not pcall(backend.setTimeout, function() end, -1), "negative delay")
    assert(not pcall(backend.setTimeout, "nope", 1), "not a function")
    assert(not pcall(backend.clearTimeout, {}), "not a timeout")
    print("PASS")
end

print()
print("=== 12. q.Debounce - 위 두 op로 창이 닫힌 뒤 마지막 값 하나 ===")
do
    const source = quad.Source(0)
    const settled = source:Apply(quad.Debounce { Time = 0.2 })
    const seen = {}
    const observer = settled:Observer(function(state)
        table.insert(seen, state:Get())
    end)
    backend.bindLifetime(named("host"), observer)
    table.clear(seen)

    source:Set(1)
    source:Set(2)
    assert(#seen == 0, "nothing before the window closes")
    fake.runTimers()
    assert(#seen == 1 and seen[1] == 2, table.concat(seen, ","))
    print("PASS")
end

print()
print("=== ALL PASS ===")
