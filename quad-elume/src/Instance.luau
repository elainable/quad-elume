const InstanceClass = require("./InstanceClass")

export type Instance = {
    ClassName: string,
    Name: string,
    Parent: Instance?,

    _children: { Instance },
    _claimed: boolean,
    _held: { [any]: boolean },
    _destroyed: boolean,
}

const instance = {}

function instance.new<K>(className: K & InstanceClass.InstanceClassName): Instance & index<InstanceClass.InstanceClassMap, K>
    const defaults = (InstanceClass :: any)[className]
    if defaults == nil then
        error(`quad-elume: cannot create a '{className}'`, 2)
    end

    const inst: any = {
        Parent = nil,
        _children = {},
        _claimed = false,
        _held = {},
        _destroyed = false,
    }

    for key, value in defaults do
        inst[key] = value
    end

    inst.ClassName = className
    inst.Name = className

    return inst
end

return table.freeze(instance)
