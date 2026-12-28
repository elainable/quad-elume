const Color3 = require("./Color3")
const ColorSequenceKeypoint = require("./ColorSequenceKeypoint")

type Keypoint = ColorSequenceKeypoint.ColorSequenceKeypoint

export type ColorSequence = {
    -- in Time order, from 0 to 1
    read Keypoints: { Keypoint },
}

const meta = {
    __eq = function(a: ColorSequence, b: ColorSequence): boolean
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
    __tostring = function(self: ColorSequence): string
        const parts = {}
        for _, keypoint in self.Keypoints do
            table.insert(parts, tostring(keypoint))
        end
        return table.concat(parts, ", ")
    end,
}

const ColorSequence = {}

-- One color, two colors from start to end, or keypoints from Time 0 to Time 1, like Roblox
function ColorSequence.new(first: Color3.Color3 | { Keypoint }, last: Color3.Color3?): ColorSequence
    local keypoints: { Keypoint }
    if last ~= nil then
        keypoints = { ColorSequenceKeypoint.new(0, first :: Color3.Color3), ColorSequenceKeypoint.new(1, last) }
    elseif (first :: any).R ~= nil then
        keypoints = { ColorSequenceKeypoint.new(0, first :: Color3.Color3), ColorSequenceKeypoint.new(1, first :: Color3.Color3) }
    else
        keypoints = table.clone(first :: { Keypoint })
        if #keypoints < 2 or keypoints[1].Time ~= 0 or keypoints[#keypoints].Time ~= 1 then
            error("quad-elume: ColorSequence keypoints must start at Time 0 and end at Time 1", 2)
        end
        for i = 2, #keypoints do
            if keypoints[i].Time < keypoints[i - 1].Time then
                error("quad-elume: ColorSequence keypoints must be in Time order", 2)
            end
        end
    end
    return table.freeze(setmetatable({ Keypoints = table.freeze(keypoints) }, meta)) :: any
end

return table.freeze(ColorSequence)
