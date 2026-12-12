-- Crosshair FOV ring: executor Drawing API or ScreenGui + UIStroke fallback.
local FovRing = {}
FovRing.__index = FovRing

function FovRing.new(app, guiName, defaultColor)
    return setmetatable({
        app = app,
        _guiName = guiName or "HiveLineFovRing",
        _defaultColor = defaultColor or Color3.fromRGB(90, 225, 115),
        _draw = nil,
        _gui = nil,
        _frame = nil,
        _stroke = nil,
        _mode = nil,
    }, FovRing)
end

function FovRing:_drawingUtil()
    if self.app.import then
        return self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return nil
end

function FovRing:_ensure()
    if self._mode then
        return true
    end
    local du = self:_drawingUtil()
    if du and du.available() then
        self._draw = du.circle({
            Radius = 80,
            Thickness = 3.2,
            Color = self._defaultColor,
            Transparency = 0,
        })
        if self._draw then
            if self._draw.Filled ~= nil then
                self._draw.Filled = false
            end
            self._mode = "drawing"
            return true
        end
    end
    self:_ensureGui()
    self._mode = self._frame and "gui" or nil
    return self._mode ~= nil
end

function FovRing:_ensureGui()
    if self._gui and self._gui.Parent then
        return
    end
    local lp = self.app.services.Players.LocalPlayer
    local pg = lp and lp:FindFirstChild("PlayerGui")
    if not pg then
        return
    end
    local old = pg:FindFirstChild(self._guiName)
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = self._guiName
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 220
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = pg

    local frame = Instance.new("Frame")
    frame.Name = "Ring"
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 3
    stroke.Color = self._defaultColor
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = frame

    self._gui = gui
    self._frame = frame
    self._stroke = stroke
end

function FovRing:update(camera, radius, color, visible)
    if not self:_ensure() then
        return
    end
    if not camera then
        self:hide()
        return
    end

    local vs = camera.ViewportSize
    local center = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    local r = math.max(10, tonumber(radius) or 80)

    if not visible then
        self:hide()
        return
    end

    if self._mode == "drawing" and self._draw then
        self._draw.Position = center
        self._draw.Radius = r
        self._draw.Color = color or self._defaultColor
        self._draw.Thickness = 3.2
        self._draw.Transparency = 0
        if self._draw.Filled ~= nil then
            self._draw.Filled = false
        end
        self._draw.Visible = true
        return
    end

    if self._frame and self._stroke then
        self._frame.Position = UDim2.fromOffset(center.X, center.Y)
        self._frame.Size = UDim2.fromOffset(r * 2, r * 2)
        self._stroke.Color = color or self._defaultColor
        self._stroke.Thickness = 3
        self._frame.Visible = true
    end
end

function FovRing:hide()
    if self._draw then
        self._draw.Visible = false
    end
    if self._frame then
        self._frame.Visible = false
    end
end

function FovRing:destroy()
    local du = self:_drawingUtil()
    if self._draw and du then
        du.destroy(self._draw)
    end
    self._draw = nil
    if self._gui then
        pcall(function()
            self._gui:Destroy()
        end)
    end
    self._gui = nil
    self._frame = nil
    self._stroke = nil
    self._mode = nil
end

return FovRing