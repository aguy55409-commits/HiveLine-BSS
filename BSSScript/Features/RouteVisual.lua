local RouteVisual = {}
RouteVisual.__index = RouteVisual

local GHOST_FOLDER = "HiveLineRouteGhosts"
local MAX_GHOSTS = 36

function RouteVisual.new(app)
    return setmetatable({
        app = app,
        _folder = nil,
        _parts = {},
        _enabled = true,
        _current = 1,
        _lastKey = "",
        _template = nil,
        _templateKey = "",
    }, RouteVisual)
end

function RouteVisual:_getFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    local existing = workspace:FindFirstChild(GHOST_FOLDER)
    if existing then
        existing:Destroy()
    end
    local f = Instance.new("Folder")
    f.Name = GHOST_FOLDER
    f.Parent = workspace
    self._folder = f
    return f
end

function RouteVisual:setEnabled(on)
    self._enabled = on ~= false
    if not self._enabled then
        self:clear()
    end
end

function RouteVisual:clear()
    for _, p in ipairs(self._parts) do
        pcall(function()
            p:Destroy()
        end)
    end
    self._parts = {}
end

function RouteVisual:_stripClone(model)
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.CanQuery = false
            d.CanTouch = false
            d.CastShadow = false
            d.Massless = true
            d.AssemblyLinearVelocity = Vector3.zero
            d.AssemblyAngularVelocity = Vector3.zero
            if d.Transparency < 1 then
                d.LocalTransparencyModifier = 0
                d.Transparency = 0.62
            end
        elseif d:IsA("Decal") or d:IsA("Texture") then
            d.Transparency = math.max(d.Transparency, 0.55)
        elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
            d:Destroy()
        elseif d:IsA("Humanoid") then
            d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
            d.PlatformStand = true
            d.WalkSpeed = 0
            d.JumpPower = 0
            pcall(function()
                d:ChangeState(Enum.HumanoidStateType.Physics)
            end)
        elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
            d.Enabled = false
        end
    end
    for _, child in ipairs(model:GetChildren()) do
        if child:IsA("Tool") then
            child:Destroy()
        end
    end
end

function RouteVisual:_tintModel(model, color, transparency)
    transparency = transparency or 0.62
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 1 then
            d.Color = color
            d.Transparency = transparency
            d.Material = Enum.Material.SmoothPlastic
        end
    end
end

function RouteVisual:_ensureTemplate()
    local char = self.app.player:character()
    if not char then
        return nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local key = tostring(char) .. ":" .. tostring(hum and hum.RigType)
    if self._template and self._template.Parent == nil and self._templateKey == key then
        return self._template
    end
    if self._template then
        pcall(function()
            self._template:Destroy()
        end)
        self._template = nil
    end
    local ok, clone = pcall(function()
        return char:Clone()
    end)
    if not ok or not clone then
        return nil
    end
    clone.Name = "GhostTemplate"
    self:_stripClone(clone)
    self._template = clone
    self._templateKey = key
    return clone
end

function RouteVisual:_fallbackGhost(cf, color)
    local model = Instance.new("Model")
    model.Name = "RouteGhost"
    local function part(name, size, offset)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Material = Enum.Material.SmoothPlastic
        p.Color = color
        p.Transparency = 0.55
        p.CFrame = cf * offset
        p.Parent = model
        return p
    end
    local torso = part("Torso", Vector3.new(2, 2, 1), CFrame.new())
    model.PrimaryPart = torso
    part("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.5, 0))
    part("Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0))
    part("Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0))
    part("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0))
    part("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0))
    return model
end

function RouteVisual:_placeGhost(cf, color, label, emphasize)
    local template = self:_ensureTemplate()
    local model
    if template then
        local ok, clone = pcall(function()
            return template:Clone()
        end)
        if ok and clone then
            model = clone
            self:_tintModel(model, color, emphasize and 0.4 or 0.65)
            local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
            if root then
                pcall(function()
                    model:PivotTo(cf)
                end)
            else
                model:Destroy()
                model = nil
            end
        end
    end
    if not model then
        model = self:_fallbackGhost(cf, color)
    end
    model.Name = "RouteGhost_" .. tostring(label or "")
    model.Parent = self:_getFolder()
    self._parts[#self._parts + 1] = model

    if emphasize then
        local anchor = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
        if anchor then
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.fromOffset(28, 16)
            bb.StudsOffset = Vector3.new(0, 3.4, 0)
            bb.AlwaysOnTop = true
            bb.Parent = anchor
            local t = Instance.new("TextLabel")
            t.BackgroundTransparency = 1
            t.Size = UDim2.fromScale(1, 1)
            t.Font = Enum.Font.GothamBold
            t.TextSize = 13
            t.TextColor3 = color
            t.TextStrokeTransparency = 0.5
            t.Text = tostring(label or "")
            t.Parent = bb
        end
    end
    return model
end

function RouteVisual:_waypointCFrame(entry, nextEntry)
    if typeof(entry) == "CFrame" then
        return entry
    end
    if type(entry) == "table" and entry.cframe then
        return entry.cframe
    end
    if type(entry) == "table" and entry.position then
        local look = entry.look or Vector3.new(0, 0, -1)
        return CFrame.lookAt(entry.position, entry.position + look)
    end
    local pos
    if typeof(entry) == "Vector3" then
        pos = entry
    elseif typeof(entry) == "Instance" and entry:IsA("BasePart") then
        pos = entry.Position
    end
    if not pos then
        return nil
    end
    local lookTarget = pos + Vector3.new(0, 0, -1)
    if nextEntry then
        local np = typeof(nextEntry) == "CFrame" and nextEntry.Position
            or (type(nextEntry) == "table" and nextEntry.position)
            or (typeof(nextEntry) == "Vector3" and nextEntry)
        if typeof(np) == "Vector3" then
            local flat = Vector3.new(np.X - pos.X, 0, np.Z - pos.Z)
            if flat.Magnitude > 0.2 then
                lookTarget = pos + flat.Unit
            end
        end
    end
    return CFrame.lookAt(pos, lookTarget)
end

function RouteVisual:_shouldShowIndex(i, n, current, stride)
    if i == 1 or i == n or i == current then
        return true
    end
    if math.abs(i - current) <= 1 then
        return true
    end
    return (i % stride) == 0
end

function RouteVisual:show(points, currentIndex)
    self:clear()
    if not self._enabled or type(points) ~= "table" or #points == 0 then
        return
    end
    self._current = tonumber(currentIndex) or 1
    local n = #points
    local stride = 1
    if n > MAX_GHOSTS then
        stride = math.ceil(n / MAX_GHOSTS)
    end

    for i, entry in ipairs(points) do
        if self:_shouldShowIndex(i, n, self._current, stride) then
            local cf = self:_waypointCFrame(entry, points[i + 1])
            if cf then
                local color = Color3.fromRGB(140, 200, 255)
                local emphasize = false
                if i == self._current then
                    color = Color3.fromRGB(255, 215, 80)
                    emphasize = true
                elseif i == 1 then
                    color = Color3.fromRGB(100, 230, 150)
                    emphasize = true
                elseif i == n then
                    color = Color3.fromRGB(255, 110, 120)
                    emphasize = true
                end
                self:_placeGhost(cf, color, i, emphasize)
            end
        end
    end
end

function RouteVisual:refreshFromState()
    if not self._enabled then
        return
    end
    local points = {}
    local idx = 1
    local zf = self.app.zoneFarm
    local rec = self.app.routeRecorder
    local store = self.app.routeStore
    local routes = self.app.config.routes

    if rec and rec:isRecording() then
        points = rec:getPoints()
    elseif zf and zf._route and #zf._route > 0 then
        points = zf._route
        idx = zf._idx or 1
    elseif routes and routes.active ~= "" and routes.active ~= "—" and store then
        points = store:loadWaypoints(routes.active) or store:load(routes.active) or {}
    end

    local p1 = points[1]
    local p1x, p1z = 0, 0
    if typeof(p1) == "CFrame" then
        p1x, p1z = p1.Position.X, p1.Position.Z
    elseif typeof(p1) == "Vector3" then
        p1x, p1z = p1.X, p1.Z
    elseif type(p1) == "table" and p1.position then
        p1x, p1z = p1.position.X, p1.position.Z
    end
    local key = table.concat({
        tostring(#points),
        tostring(idx),
        string.format("%.1f,%.1f", p1x, p1z),
        tostring(routes and routes.active or ""),
        tostring(rec and rec:isRecording()),
    }, "|")
    if key == self._lastKey then
        return
    end
    self._lastKey = key
    self:show(points, idx)
end

function RouteVisual:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        self:refreshFromState()
    end)
end

function RouteVisual:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:clear()
    if self._template then
        pcall(function()
            self._template:Destroy()
        end)
        self._template = nil
        self._templateKey = ""
    end
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
    local leftover = workspace:FindFirstChild(GHOST_FOLDER)
    if leftover then
        pcall(function()
            leftover:Destroy()
        end)
    end
    -- Also clear old disc folder if present
    local old = workspace:FindFirstChild("HiveLineRouteMarkers")
    if old then
        pcall(function()
            old:Destroy()
        end)
    end
end

return RouteVisual
