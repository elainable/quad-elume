const gfx = require("@elume/gfx")

const InstanceClass = require("./InstanceClass")

-- gfx.image decodes the file on every call, so each path is loaded once
const images: { [string]: gfx.Image } = {}

const function loadImage(path: string): gfx.Image
    const image = images[path] or gfx.image(path)
    images[path] = image
    return image
end

return function(
    label: InstanceClass.ImageLabel,
    x: number,
    y: number,
    w: number,
    h: number,
    rotation: number,
    radius: number
)
    if label.Image == "" or label.ImageTransparency >= 1 or w <= 0 or h <= 0 then
        return
    end

    const image = loadImage(label.Image)
    const color = label.ImageColor3
    gfx.color(color.R, color.G, color.B, 1 - label.ImageTransparency)

    if label.ScaleType == "Fit" then
        const scale = math.min(w / image.width, h / image.height)
        const fitW, fitH = image.width * scale, image.height * scale
        gfx.sprite(image, x + (w - fitW) / 2, y + (h - fitH) / 2, fitW, fitH, rotation, radius)
    elseif label.ScaleType == "Crop" then
        const scale = math.max(w / image.width, h / image.height)
        const cropW, cropH = w / scale, h / scale
        const crop = gfx.region(image, (image.width - cropW) / 2, (image.height - cropH) / 2, cropW, cropH)
        gfx.sprite(crop, x, y, w, h, rotation, radius)
    else
        gfx.sprite(image, x, y, w, h, rotation, radius)
    end
end
