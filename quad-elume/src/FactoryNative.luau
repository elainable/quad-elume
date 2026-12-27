const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")
const InstanceBase = require("./InstanceBase")

-- Takes elements out of the tree; newElements, when given, go where the first removed one was
const function extract(parent: Instance.Instance, offset: number, elements: { any }, newElements: { any }?)
    local at: number? = nil

    for _, child in elements do
        const i = table.find(parent._children, child)
        if i then
            table.remove(parent._children, i)
            at = if at == nil then i else math.min(at, i)
        end
        child.Parent = nil
    end

    if newElements then
        const start = at or math.min(offset + 1, #parent._children + 1)
        for i, child in newElements do
            table.insert(parent._children, start + i - 1, child)
            child.Parent = parent
        end
    end
end

-- Destroys the whole subtree like Roblox's Destroy, so Effects bound to descendants clean up too
const function destroy(inst: Instance.Instance)
    if inst._destroyed then
        return
    end
    inst._destroyed = true

    for _, child in inst._children do
        destroy(child)
    end

    for _, connection in table.clone(inst._destroying) do
        if connection.Connected then
            (connection :: any).Connected = false
            connection._fn()
        end
    end
    table.clear(inst._destroying)
end

return function(quad: QuadTypes.Quad)
    function quad.Backend.isClaimed(inst: Instance.Instance): boolean
        return inst._claimed and not inst._destroyed
    end

    function quad.Backend.nativeClaim(inst: Instance.Instance)
        inst._claimed = true
    end

    -- Mappers find children by Name; with a class name, a child of another class is not a match
    function quad.Backend.nativeFindChild(inst: Instance.Instance, key: any, className: string?): Instance.Instance?
        for _, child in inst._children do
            if child.Name == key and (className == nil or child.ClassName == className) then
                return child
            end
        end
        return nil
    end

    function quad.Backend.nativeInsert(parent: Instance.Instance, offset: number, elements: { any })
        for i, child in elements do
            table.insert(parent._children, offset + i, child)
            child.Parent = parent
        end
    end

    function quad.Backend.nativeExtract(parent: Instance.Instance, offset: number, elements: { any }, newElements: { any }?)
        extract(parent, offset, elements, newElements)
    end

    function quad.Backend.nativeRemove(parent: Instance.Instance, offset: number, elements: { any }, newElements: { any }?)
        extract(parent, offset, elements, newElements)
        for _, child in elements do
            destroy(child)
        end
    end

    -- Child order is draw order in elume, so unlike quad-roblox these two really reorder _children
    function quad.Backend.nativeMove(parent: Instance.Instance, fromOffset: number, elements: { any }, toOffset: number)
        extract(parent, fromOffset, elements)

        const start = math.clamp(toOffset + 1, 1, #parent._children + 1)
        for i, child in elements do
            table.insert(parent._children, start + i - 1, child)
            child.Parent = parent
        end
    end

    function quad.Backend.nativeSwap(
        parent: Instance.Instance,
        offsetA: number,
        elementsA: { any },
        offsetB: number,
        elementsB: { any }
    )
        if #elementsA == 0 or #elementsB == 0 then
            return
        end

        local first, second = elementsA, elementsB
        local firstAt = table.find(parent._children, elementsA[1])
        local secondAt = table.find(parent._children, elementsB[1])
        if firstAt == nil or secondAt == nil then
            return
        end
        if secondAt < firstAt then
            first, second = second, first
            firstAt, secondAt = secondAt, firstAt
        end

        -- rebuild as: before, second, between, first, after
        const children = parent._children
        const swapped = table.move(children, 1, firstAt - 1, 1, {})
        table.move(second, 1, #second, #swapped + 1, swapped)
        table.move(children, firstAt + #first, secondAt - 1, #swapped + 1, swapped)
        table.move(first, 1, #first, #swapped + 1, swapped)
        table.move(children, secondAt + #second, #children, #swapped + 1, swapped)

        table.clear(children)
        table.move(swapped, 1, #swapped, 1, children)
    end

    function quad.Backend.nativeDispose(inst: Instance.Instance)
        destroy(inst)
    end

    function quad.Backend.onDestroying(inst: InstanceBase.InstanceBase, fn: () -> ()): InstanceBase.DestroyingConnection
        const connection: InstanceBase.DestroyingConnection = {
            Connected = true,
            Disconnect = function(self: InstanceBase.DestroyingConnection)
                (self :: any).Connected = false
            end,
            _fn = fn,
        }
        table.insert(inst._destroying, connection)
        return connection
    end
end
