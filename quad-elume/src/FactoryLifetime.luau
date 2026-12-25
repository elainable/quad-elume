const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")

return function(quad: QuadTypes.Quad)
    const holder: { [any]: Instance.QuadElumeInstance } = setmetatable({}, { __mode = "k" })

    function quad.Backend.holdLifetime(inst: Instance.QuadElumeInstance, value: any)
        if type(inst) ~= "table" or not inst.claimed then
            error("bindLifetime: not a quad-elume inst", 2)
        end

        inst.held[value] = true
        holder[value] = inst
    end

    function quad.Backend.releaseLifetime(value: any)
        const node = holder[value]

        if node then
            node.held[value] = nil
            holder[value] = nil
        end
    end

    function quad.Backend.isHeld(value: any): boolean
        const node = holder[value]
        return value ~= nil and node and not node.destroyed
    end

    function quad.Backend.isHeldBy(value: any, node: any): boolean
        return value ~= nil and holder[value] == node
    end
end
