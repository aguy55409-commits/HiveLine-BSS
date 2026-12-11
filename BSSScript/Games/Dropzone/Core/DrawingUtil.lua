-- Thin Drawing API wrapper (executor). Falls back to no-ops if missing.
local DrawingUtil = {}

local function getDrawing()
    local d = rawget(getfenv and getfenv() or {}, "Drawing") or rawget(_G, "Drawing") or Drawing
    if type(d) == "table" and type(d.new) == "function" then
        return d
    end
    return nil
end

function DrawingUtil.available()
    return getDrawing() ~= nil
end

function DrawingUtil.line(props)
    local D = getDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Line")
    end)
    if not ok or not obj then
        return nil
    end
    obj.Visible = false
    obj.From = Vector2.zero
    obj.To = Vector2.zero
    obj.Color = (props and props.Color) or Color3.new(1, 1, 1)
    obj.Thickness = (props and props.Thickness) or 1
    obj.Transparency = (props and props.Transparency) or 0
    if obj.ZIndex ~= nil then
        obj.ZIndex = (props and props.ZIndex) or 2
    end
    return obj
end

function DrawingUtil.circle(props)
    local D = getDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Circle")
    end)
    if not ok or not obj then
        return nil
    end
    obj.Visible = false
    obj.Filled = false
    obj.NumSides = 48
    obj.Radius = (props and props.Radius) or 80
    obj.Thickness = (props and props.Thickness) or 1.5
    obj.Color = (props and props.Color) or Color3.fromRGB(80, 180, 90)
    obj.Transparency = (props and props.Transparency) or 0.2
    obj.Position = Vector2.zero
    return obj
end

function DrawingUtil.square(props)
    local D = getDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Square")
    end)
    if not ok or not obj then
        return nil
    end
    obj.Visible = false
    obj.Filled = (props and props.Filled) == true
    obj.Thickness = (props and props.Thickness) or 1
    obj.Color = (props and props.Color) or Color3.new(1, 1, 1)
    obj.Transparency = (props and props.Transparency) or 0
    obj.Size = Vector2.new(0, 0)
    obj.Position = Vector2.zero
    if obj.ZIndex ~= nil then
        obj.ZIndex = (props and props.ZIndex) or 2
    end
    return obj
end

function DrawingUtil.destroy(obj)
    if not obj then
        return
    end
    pcall(function()
        obj.Visible = false
        if obj.Remove then
            obj:Remove()
        elseif obj.Destroy then
            obj:Destroy()
        end
    end)
end

function DrawingUtil.worldToScreen(camera, worldPos)
    if not camera then
        return nil, false
    end
    local v, onScreen = camera:WorldToViewportPoint(worldPos)
    if v.Z < 0 then
        return nil, false
    end
    return Vector2.new(v.X, v.Y), onScreen == true, v.Z
end

return DrawingUtil
