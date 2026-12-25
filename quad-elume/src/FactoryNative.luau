const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")

return function(quad: QuadTypes.Quad)
    function quad.Backend.isClaimed(inst: Instance.Instance): boolean
        return inst._claimed and not inst._destroyed
    end

    function quad.Backend.nativeClaim(inst: Instance.Instance)
        inst._claimed = true
    end

    function quad.Backend.nativeInsert(parent: Instance.Instance, offset: number, elements: { any })
        for i, child in elements do
            table.insert(parent._children, offset + i, child)
            child.Parent = parent
        end
    end

    function quad.Backend.nativeExtract(parent: Instance.Instance, offset: number, elements: { any })
        for _, child in elements do
            const i = table.find(parent._children, child)
            if i then
                table.remove(parent._children, i)
            end
            child.Parent = nil
        end
    end
end
