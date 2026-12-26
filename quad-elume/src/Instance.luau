const InstanceClass = require("./InstanceClass")

export type DestroyingConnection = {
    Connected: boolean,
    Disconnect: (self: DestroyingConnection) -> (),
    _fn: () -> (),
}

export type Instance = {
    ClassName: string,
    Name: string,
    Parent: Instance?,

    _children: { Instance },
    _claimed: boolean,
    _held: { [any]: boolean },
    _destroyed: boolean,
    _destroying: { DestroyingConnection },
    _tags: { [string]: true },
    _attrs: { [string]: any },
    _clip: { x: number, y: number, w: number, h: number }?,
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
        _destroying = {},
        _tags = {},
        _attrs = {},
    }

    for key, value in defaults do
        inst[key] = value
    end

    inst.ClassName = className
    inst.Name = className

    return inst
end

return table.freeze(instance)
