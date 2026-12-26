const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)

-- Slot:Remove goes through nativeRemove: the element leaves the tree and dies with its subtree
do
    const leaf = quad.Elem "Frame" { Name = "Leaf" }
    const a = quad.Elem "Frame" { Name = "A", leaf }
    const b = quad.Elem "Frame" { Name = "B" }
    const slot = quad.Slot()
    slot:Add(a)
    slot:Add(b)
    const parent = quad.Elem "Frame" { slot }

    slot:Remove(1)

    assert(#parent._children == 1 and parent._children[1] == b)
    assert(a.Parent == nil)
    assert(not quad.Backend.isClaimed(a))
    assert(not quad.Backend.isClaimed(leaf))
    assert(quad.Backend.isClaimed(b))
end

-- Slot:Replace swaps in place through newElements
do
    const a = quad.Elem "Frame" { Name = "A" }
    const b = quad.Elem "Frame" { Name = "B" }
    const c = quad.Elem "Frame" { Name = "C" }
    const slot = quad.Slot()
    slot:Add(a)
    slot:Add(b)
    const parent = quad.Elem "Frame" { slot }

    slot:Replace(1, c)

    assert(parent._children[1] == c and parent._children[2] == b)
    assert(c.Parent == parent)
    assert(not quad.Backend.isClaimed(a))
end

-- an Effect bound to a descendant cleans up exactly once when an ancestor is removed
do
    const leaf = quad.Elem "Frame" {}
    const parent = quad.Elem "Frame" { leaf }
    local cleanups = 0
    const effect = quad.Effect(function()
        return function()
            cleanups += 1
        end
    end)
    quad.Backend.bindLifetime(leaf, effect)

    quad.Backend.nativeDispose(parent)
    quad.Backend.nativeDispose(parent)

    assert(cleanups == 1, `cleanups {cleanups}`)
end

-- a disconnected callback is not called
do
    const frame = quad.Elem "Frame" {}
    local called = false
    const connection = quad.Backend.onDestroying(frame, function()
        called = true
    end)
    connection:Disconnect()
    connection:Disconnect()

    quad.Backend.nativeDispose(frame)

    assert(not called)
    assert(not connection.Connected)
end
