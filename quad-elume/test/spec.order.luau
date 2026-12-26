const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)

const function names(parent: any): string
    const out = {}
    for _, child in parent._children do
        table.insert(out, child.Name)
    end
    return table.concat(out)
end

-- a static child before the slot keeps the slot's offsets off zero
const function setup(...: string)
    const slot = quad.Slot()
    for _, name in { ... } do
        slot:Add(quad.Elem "Frame" { Name = name })
    end
    const parent = quad.Elem "Frame" { quad.Elem "Frame" { Name = "X" }, slot, quad.Elem "Frame" { Name = "Y" } }
    return slot, parent
end

do
    const slot, parent = setup("a", "b", "c")
    assert(names(parent) == "XabcY", names(parent))

    slot:Move(1, 3)
    assert(names(parent) == "XbcaY", names(parent))

    slot:Move(3, 1)
    assert(names(parent) == "XabcY", names(parent))

    slot:Move(2, 3)
    assert(names(parent) == "XacbY", names(parent))
end

do
    const slot, parent = setup("a", "b", "c", "d")

    slot:Swap(1, 4)
    assert(names(parent) == "XdbcaY", names(parent))

    slot:Swap(3, 2)
    assert(names(parent) == "XdcbaY", names(parent))

    slot:Swap(2, 2)
    assert(names(parent) == "XdcbaY", names(parent))
end

-- nested slots move as blocks of different sizes
do
    const outer = quad.Slot()
    const left = quad.Slot()
    left:Add(quad.Elem "Frame" { Name = "a" })
    left:Add(quad.Elem "Frame" { Name = "b" })
    const right = quad.Slot()
    right:Add(quad.Elem "Frame" { Name = "c" })
    outer:Add(left)
    outer:Add(quad.Elem "Frame" { Name = "m" })
    outer:Add(right)
    const parent = quad.Elem "Frame" { outer }
    assert(names(parent) == "abmc", names(parent))

    outer:Swap(1, 3)
    assert(names(parent) == "cmab", names(parent))

    outer:Move(1, 3)
    assert(names(parent) == "mabc", names(parent))
end
