const time = require("@elume/time")

const Tween = require("./Tween")
const TweenEasing = require("./TweenEasing")

-- What a property was last given: `true` for a plain value, else the Tween's target and, while it moves,
-- where it started and when
type Record = {
    Value: any,
    tween: Tween.Tween<any>?,
    inst: any?,
    key: string?,
    from: any,
    start: number,
}
type Slot = true | Record

const slots: { [any]: { [string]: Slot } } = setmetatable({}, { __mode = "k" }) :: any
const running: { [Record]: true } = {}

const function lerp(from: any, to: any, alpha: number): any
    if type(from) == "number" and type(to) == "number" then
        return from + (to - from) * alpha
    end
    if type(from) == "table" and type(to) == "table" and getmetatable(from) == getmetatable(to) then
        const method: any = (from :: any).Lerp
        if method ~= nil then
            return (method :: any)(from, to, alpha)
        end
    end
    return if alpha >= 1 then to else from
end

const function slotsOf(inst: any): { [string]: Slot }
    local found = slots[inst]
    if found == nil then
        found = {}
        slots[inst] = found
    end
    return found
end

const function call(tween: Tween.Tween<any>, name: "Started" | "Completed" | "Cancelled", inst: any, key: string)
    const callback = tween[name]
    if callback ~= nil then
        callback(inst, key, tween.Value)
    end
end

-- Stops a moving record where it is and tells its Tween
const function cancel(record: Record, inst: any, key: string)
    if record.tween ~= nil and running[record] then
        running[record] = nil
        call(record.tween, "Cancelled", inst, key)
    end
end

-- Sets the value now: the first time a property is set, and for a Tween with no time to take
const function snap(inst: any, key: string, tween: Tween.Tween<any>)
    inst[key] = tween.Value
    const record: Record = { Value = tween.Value, from = tween.Value, start = 0 }
    slotsOf(inst)[key] = record
    call(tween, "Started", inst, key)
    if slotsOf(inst)[key] == record then
        call(tween, "Completed", inst, key)
    end
end

const TweenPlayer = {}

-- How long one round takes (the delay, there, and back when it reverses) and how many rounds, -1 for ever
const function rounds(tween: Tween.Tween<any>): (number, number)
    const length = (tween.DelayTime or 0) + (tween.Time or 1) * (if tween.Reverses then 2 else 1)
    const count = tween.RepeatCount or 0
    return length, if count < 0 then -1 else count + 1
end

-- Writes a property, moving it there when the value is a Tween
function TweenPlayer.write(inst: any, key: string, value: any): (any?, boolean) -> ()
    const own = slotsOf(inst)
    const previous = own[key]

    if not Tween.is(value) then
        if previous ~= nil and previous ~= true then
            cancel(previous, inst, key)
        end
        inst[key] = value
        own[key] = true
    elseif previous == nil then
        snap(inst, key, value)
    elseif previous ~= true and value.Dedup ~= false and previous.Value == value.Value then
        -- the same target again: a moving one keeps moving, one already there stays
    else
        const length = rounds(value)
        if previous ~= true and previous.tween ~= nil and running[previous] then
            if value.Override == "Finish" then
                inst[key] = previous.Value
            end
            cancel(previous, inst, key)
        end
        if length == 0 then
            snap(inst, key, value)
        else
            const record: Record = { Value = value.Value, tween = value, inst = inst, key = key, from = inst[key], start = time.elapsed() }
            own[key] = record
            running[record] = true
            call(value, "Started", inst, key)
        end
    end

    return function(_: any?, retracting: boolean)
        const slot = own[key]
        if retracting and slot ~= nil and slot ~= true and running[slot] then
            cancel(slot, inst, key)
            own[key] = true
        end
    end
end

-- Moves every running Tween to where it is at this time, finishing the ones whose time is up. A destroyed
-- element's Tween just stops: nothing is told, like Roblox ignoring a tween on a destroyed Instance
function TweenPlayer.step()
    const now = time.elapsed()
    const finished = {}

    for record in running do
        if record.inst._destroyed then
            running[record] = nil
            continue
        end
        const tween = record.tween :: Tween.Tween<any>
        const length, count = rounds(tween)
        const passed = now - record.start
        const round = math.floor(passed / length)

        if count >= 0 and round >= count then
            record.inst[record.key] = if tween.Reverses then record.from else record.Value
            running[record] = nil
            table.insert(finished, record)
        else
            const duration = tween.Time or 1
            const into = passed - round * length - (tween.DelayTime or 0)
            local along = 0
            if into > 0 then
                along = if into <= duration then into / duration else 2 - into / duration
            end
            const alpha = TweenEasing.ease(tween.Style or "Quad", tween.Direction or "Out", math.clamp(along, 0, 1))
            record.inst[record.key] = lerp(record.from, record.Value, alpha)
        end
    end

    for _, record in finished do
        call(record.tween :: Tween.Tween<any>, "Completed", record.inst, record.key :: string)
    end
end

return table.freeze(TweenPlayer)
