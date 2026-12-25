const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")

return function(quad: QuadTypes.Quad)
    const holder: { [any]: Instance.QuadElumeInstance } = setmetatable({}, { __mode = "k" })

    function quad.Backend.holdLifetime(inst: Instance.QuadElumeInstance, value: any)
        if type(inst) ~= "table" or not inst._claimed then
            error("bindLifetime: not a quad-elume inst", 2)
        end

        inst._held[value] = true
        holder[value] = inst
    end

    function quad.Backend.releaseLifetime(value: any)
        const node = holder[value]

        if node then
            node._held[value] = nil
            holder[value] = nil
        end
    end

    function quad.Backend.isHeld(value: any): boolean
        if value == nil then
            return false
        end

        return holder[value]._destroyed
    end

    function quad.Backend.isHeldBy(value: any, node: any): boolean
        return value ~= nil and holder[value] == node
    end
end
