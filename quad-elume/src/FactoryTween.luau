const QuadTypes = require("../luau_packages/quad_types")
const Tween = require("./Tween")

export type AnimateInfo = {
    read Time: (number | QuadTypes.State<number>)?,
    read Style: (Tween.Style | QuadTypes.State<Tween.Style>)?,
    read Direction: (Tween.Direction | QuadTypes.State<Tween.Direction>)?,
    read RepeatCount: (number | QuadTypes.State<number>)?,
    read Reverses: (boolean | QuadTypes.State<boolean>)?,
    read DelayTime: (number | QuadTypes.State<number>)?,
    read Override: (Tween.Override | QuadTypes.State<Tween.Override>)?,
    read Dedup: (boolean | QuadTypes.State<boolean>)?,
    read CanAnimate: (boolean | QuadTypes.State<boolean>)?,
    read Started: Tween.Callback<any>?,
    read Completed: Tween.Callback<any>?,
    read Cancelled: Tween.Callback<any>?,
}

const FIELDS = { "Time", "Style", "Direction", "RepeatCount", "Reverses", "DelayTime", "Override", "Dedup", "Started", "Completed", "Cancelled" }

return function(quad: QuadTypes.Quad)
    const isState = (quad :: any).isState
    const None = quad.None

    const function resolve(value: any): any
        return if isState(value) then value:Get() else value
    end

    -- For `state:Apply(...)`: every value the State takes is moved to with these options
    const function Animate(info: AnimateInfo): (self: any) -> any
        if type(info) ~= "table" then
            error(`quad-elume: Animate: options must be a table (got {typeof(info)})`, 2)
        end
        const plain = {}
        for _, name in FIELDS do
            const value = (info :: any)[name]
            if value ~= nil and not isState(value) then
                plain[name] = value
            end
        end
        Tween.check(plain, 2)

        return function(self: any): any
            if not isState(self) then
                error(`quad-elume: Animate: Apply target must be a State (got {typeof(self)})`, 2)
            end
            return self:Compute(function(selfH: any): any
                const value = selfH:Get()
                if value == nil or value == None then
                    return value
                end
                const canAnimate = resolve(info.CanAnimate)
                const opts: { [string]: any } = { Value = value }
                for _, name in FIELDS do
                    opts[name] = resolve((info :: any)[name])
                end
                if canAnimate == false then
                    -- no motion, but the callbacks still hear about the value
                    if opts.Started == nil and opts.Completed == nil and opts.Cancelled == nil then
                        return value
                    end
                    opts.Time, opts.DelayTime, opts.RepeatCount, opts.Reverses = 0, 0, 0, false
                end
                return Tween.new(opts :: any)
            end)
        end
    end

    return {
        Tween = function<T>(opts: Tween.Options<T>): Tween.Tween<T>
            return Tween.new(opts, 2)
        end,
        isTween = Tween.is,
        Animate = Animate,
    }
end
