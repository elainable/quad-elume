const NumberSequenceKeypoint = require("./NumberSequenceKeypoint")

type Keypoint = NumberSequenceKeypoint.NumberSequenceKeypoint

export type NumberSequence = {
    -- in Time order, from 0 to 1
    read Keypoints: { Keypoint },
}

const meta = {
    __eq = function(a: NumberSequence, b: NumberSequence): boolean
        if #a.Keypoints ~= #b.Keypoints then
            return false
        end
        for i, keypoint in a.Keypoints do
            if keypoint ~= b.Keypoints[i] then
                return false
            end
        end
        return true
    end,
    __tostring = function(self: NumberSequence): string
        const parts = {}
        for _, keypoint in self.Keypoints do
            table.insert(parts, tostring(keypoint))
        end
        return table.concat(parts, ", ")
    end,
}

const NumberSequence = {}

-- One number, two numbers from start to end, or keypoints from Time 0 to Time 1, like Roblox
function NumberSequence.new(first: number | { Keypoint }, last: number?): NumberSequence
    local keypoints: { Keypoint }
    if type(first) == "number" then
        keypoints = { NumberSequenceKeypoint.new(0, first), NumberSequenceKeypoint.new(1, last or first) }
    else
        keypoints = table.clone(first)
        if #keypoints < 2 or keypoints[1].Time ~= 0 or keypoints[#keypoints].Time ~= 1 then
            error("quad-elume: NumberSequence keypoints must start at Time 0 and end at Time 1", 2)
        end
        for i = 2, #keypoints do
            if keypoints[i].Time < keypoints[i - 1].Time then
                error("quad-elume: NumberSequence keypoints must be in Time order", 2)
            end
        end
    end
    return table.freeze(setmetatable({ Keypoints = table.freeze(keypoints) }, meta)) :: any
end

return table.freeze(NumberSequence)
