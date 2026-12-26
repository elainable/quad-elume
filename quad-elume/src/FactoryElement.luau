const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")
const InstanceClass = require("./InstanceClass")

return function(quad: QuadTypes.Quad)
    function quad.Backend.isInst(value: any)
        return type(value) == "table" and value._claimed ~= nil
    end

    return function<K>(className: InstanceClass.InstanceClassName & K)
        return function(props: index<InstanceClass.InstancePropsMap, K>)
            const inst = Instance.new(className)

            quad.Backend.nativeClaim(inst)
            quad.Dispatch.drive(inst, props)

            return inst
        end
    end
end
