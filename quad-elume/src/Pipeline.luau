const window = require("@elume/window")

const Instance = require("./Instance")
const PipelineLayout = require("./PipelineLayout")
const PipelineRender = require("./PipelineRender")
const PipelineInput = require("./PipelineInput")
const TweenPlayer = require("./TweenPlayer")

-- One frame: the tree is laid out into a list, and that list alone is drawn and hit-tested
return function(root: Instance.Instance<"Window">)
    if root.ClassName ~= "Window" then
        error(`quad-elume: QuadElumeDraw needs a Window (got '{root.ClassName}')`, 2)
    end

    TweenPlayer.step()

    const width, height = window.size()
    const placed = PipelineLayout(root, width, height)

    PipelineRender(root, placed)
    PipelineInput(placed)
end
