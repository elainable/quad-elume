const InstanceBase = require("./InstanceBase")
const InstanceClass = require("./InstanceClass")

const Instance = {}

export type Instance<K="Frame"> = InstanceBase.InstanceBase & index<InstanceClass.InstanceClassMap, K>

function Instance.new<K>(className: K & InstanceClass.InstanceClassName): Instance<K>
    const defaults = (InstanceClass :: any)[className]
    if defaults == nil then
        error(`quad-elume: cannot create a '{className}'`, 2)
    end

    const inst = InstanceBase.new<<Instance<K>>>(className)

    for key, value in defaults do
        inst[key] = value
    end
    -- like Roblox, a new instance is named after its class
    inst.Name = className

    return inst
end

return table.freeze(Instance)
