local MobRadar = {}
MobRadar.__index = MobRadar

function MobRadar.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _gui = nil,
        _arrow = nil,
    }, MobRadar)
end

function MobRadar:_ensure()
    if self._gui then
        return
    end
    local player = self.app.services.Players.LocalPlayer
    local sg = Instance.new("ScreenGui")
    sg.Name = "HiveLineMobRadar"
    sg.ResetOnSpawn = false
    sg.Parent = player:WaitForChild("PlayerGui")

    local arrow = Instance.new("TextLabel")
    arrow.Name = "Arrow"
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Position = UDim2.new(0.5, 0, 0.5, 0)
    arrow.Size = UDim2.fromOffset(40, 40)
    arrow.BackgroundTransparency = 1
    arrow.Text = "▼"
    arrow.TextColor3 = Color3.fromRGB(255, 120, 100)
    arrow.TextStrokeTransparency = 0.15
    arrow.TextStrokeColor3 = Color3.fromRGB(40, 10, 10)
    arrow.TextSize = 30
    arrow.Visible = false
    arrow.Parent = sg

    local glow = Instance.new("Frame")
    glow.Name = "Glow"
    glow.AnchorPoint = Vector2.new(0.5, 0.5)
    glow.Position = UDim2.new(0.5, 0, 0.5, 0)
    glow.Size = UDim2.fromOffset(56, 56)
    glow.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
    glow.BackgroundTransparency = 0.88
    glow.BorderSizePixel = 0
    glow.Visible = false
    glow.ZIndex = 0
    glow.Parent = sg
    local glowCorner = Instance.new("UICorner")
    glowCorner.CornerRadius = UDim.new(1, 0)
    glowCorner.Parent = glow
    self._glow = glow

    self._gui = sg
    self._arrow = arrow
end

function MobRadar:setEnabled(on)
    self._enabled = on
    if not on and self._arrow then
        self._arrow.Visible = false
    end
end

function MobRadar:tick()
    if not self._enabled then
        return
    end
    self:_ensure()
    local cam = self.app.services.Workspace.CurrentCamera
    local root = self.app.player:root()
    if not cam or not root then
        return
    end

    local threat = self.app.gameApi:nearestThreat(
        root.Position,
        self.app.config.tokenFarm.mobRadius or 80,
        self.app.services.Players.LocalPlayer
    )
    if not threat then
        self._arrow.Visible = false
        if self._glow then
            self._glow.Visible = false
        end
        return
    end

    local _, onScreen = cam:WorldToViewportPoint(threat.Position)
    if onScreen then
        self._arrow.Visible = false
        if self._glow then
            self._glow.Visible = false
        end
        return
    end

    local look = cam.CFrame.LookVector
    local toMob = (threat.Position - root.Position)
    local flatMob = Vector3.new(toMob.X, 0, toMob.Z)
    if flatMob.Magnitude < 0.1 then
        self._arrow.Visible = false
        return
    end
    flatMob = flatMob.Unit
    local flatLook = Vector3.new(look.X, 0, look.Z).Unit
    local cross = flatLook:Cross(flatMob)
    local dot = flatLook:Dot(flatMob)
    local angle = math.atan2(cross.Y, dot)

    self._arrow.Rotation = math.deg(angle) + 180
    self._arrow.Visible = true
    if self._glow then
        self._glow.Visible = true
        self._glow.Position = self._arrow.Position
    end
end

function MobRadar:start()
    self:stop()
    self._enabled = true
    self._acc = 0
    self._conn = self.app.services.RunService.RenderStepped:Connect(function(dt)
        self._acc += dt
        if self._acc < 0.08 then
            return
        end
        self._acc = 0
        self:tick()
    end)
end

function MobRadar:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._gui then
        self._gui:Destroy()
        self._gui = nil
        self._arrow = nil
    end
end

return MobRadar