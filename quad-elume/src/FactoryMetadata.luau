const QuadTypes = require("../luau_packages/quad_types")
const InstanceBase = require("./InstanceBase")

return function(quad: QuadTypes.Quad)
    function quad.Backend.addTag(inst: InstanceBase.InstanceBase, names: { string })
        for _, name in names do
            inst._tags[name] = true
        end
    end

    function quad.Backend.removeTag(inst: InstanceBase.InstanceBase, names: { string })
        for _, name in names do
            inst._tags[name] = nil
        end
    end

    -- nil deletes, like Roblox's SetAttribute
    function quad.Backend.setAttr(inst: InstanceBase.InstanceBase, name: string, value: any)
        inst._attrs[name] = value
    end
end
