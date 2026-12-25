const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")

return function(quad: QuadTypes.Quad)
    function quad.Backend.isInst(value: any)
        return type(value) == "table" and value._claimed ~= nil
    end

    return function(className: string)
        return function(props: { [any]: any })
            const inst = Instance.new(className)

            quad.Backend.nativeClaim(inst)
            quad.Dispatch.drive(inst, props)

            return inst
        end
    end
end
