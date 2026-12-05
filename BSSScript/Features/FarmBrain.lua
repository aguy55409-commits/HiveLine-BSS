local FarmBrain = {}
FarmBrain.__index = FarmBrain

function FarmBrain.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
        _alerted = {},
        _gui = nil,
        _label = nil,
    }, FarmBrain)
end

function FarmBrain:_ensureGui()
    if self._gui then
        return
    end
    local player = self.app.services.Players.LocalPlayer
    local sg = Instance.new("ScreenGui")
    sg.Name = "HiveLineOverlay"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.Parent = player:WaitForChild("PlayerGui")

    local label = Instance.new("TextLabel")
    label.Name = "DebugStrip"
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 8)
    label.Size = UDim2.fromOffset(520, 26)
    label.BackgroundColor3 = Color3.fromRGB(22, 18, 30)
    label.BackgroundTransparency = 0.15
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(255, 232, 200)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = label
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 186, 72)
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.Parent = label
    label.Text = ""
    label.Visible = false
    label.Parent = sg

    self._gui = sg
    self._label = label
end

function FarmBrain:_tickAlerts()
    local vis = self.app.config.visual
    if not vis.farmAlerts then
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local cfg = self.app.config.tokenFarm
    local pool = self.app.gameApi:queryTokens(root.Position, cfg.scanRadius or 200, cfg, 40)
    local now = os.clock()
    for _, entry in ipairs(pool) do
        local token = entry.part
        local score = self.app.gameApi:tokenPriorityScore(token)
        if score >= (cfg.alertMinScore or 88) then
            local key = self.app.gameApi:_positionKey(token.Position)
            if not self._alerted[key] then
                self._alerted[key] = now
                local name = self.app.gameApi:tokenDisplayName(token)
                local lib = self.app.ui and self.app.ui.library
                if lib then
                    lib:Notify("High token: " .. name, 4)
                end
                pcall(function()
                    local s = Instance.new("Sound")
                    s.SoundId = "rbxassetid://9125402735"
                    s.Volume = 0.35
                    s.Parent = self.app.services.Workspace
                    s:Play()
                    task.delay(2, function()
                        s:Destroy()
                    end)
                end)
            end
        end
    end

    for key, t in pairs(self._alerted) do
        if now - t > 45 then
            self._alerted[key] = nil
        end
    end
end

function FarmBrain:_tickOverlay()
    local vis = self.app.config.visual
    self:_ensureGui()
    if not vis.debugOverlay then
        self._label.Visible = false
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local fieldName = self.app.fieldZones:nearestField(root.Position)
    local cfg = self.app.config.tokenFarm
    local token = self.app.gameApi:pickTokenNear(
        root.Position,
        math.min(cfg.scanRadius or 120, 600),
        cfg.tokenPick or "Priority",
        12,
        cfg
    )
    local tokenLine = "none"
    if token then
        tokenLine = string.format(
            "%s (%.0f, p%d)",
            self.app.gameApi:tokenDisplayName(token),
            (token.Position - root.Position).Magnitude,
            self.app.gameApi:tokenPriorityScore(token)
        )
    end

    self._label.Text = string.format(
        "Field: %s | Next: %s | Cache: %d",
        fieldName or "?",
        tokenLine,
        #(self.app.gameApi._tokenCache or {})
    )
    self._label.Visible = true
end

function FarmBrain:start()
    self:stop()
    self._acc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        self._acc += dt
        if self._acc < 0.25 then
            return
        end
        self._acc = 0
        self:_tickAlerts()
        self:_tickOverlay()
    end)
end

function FarmBrain:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._gui then
        self._gui:Destroy()
        self._gui = nil
        self._label = nil
    end
end

return FarmBrain