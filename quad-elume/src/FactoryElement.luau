const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")

return function(quad: QuadTypes.Quad)
    return function(className: string)
        return function(props: { [any]: any })
            const inst = Instance.new(className)

            quad.Backend.nativeClaim(inst)
            quad.Dispatch.drive(inst, props)

            return inst
        end
    end
end
