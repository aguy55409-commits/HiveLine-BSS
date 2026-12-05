local HiveHud = {}
HiveHud.__index = HiveHud

function HiveHud.new(app, guiTheme)
    local GuiTheme = guiTheme

    return setmetatable({
        app = app,
        _conn = nil,
        _gui = nil,
        _startHoney = nil,
        _startPollen = nil,
        _enabled = true,
        _theme = GuiTheme,
    }, HiveHud)
end

function HiveHud:_theme()
    return self._theme
end

function HiveHud:_ensureGui()
    local GuiTheme = self:_theme()
    if self._gui then
        return
    end
    local player = self.app.services.Players.LocalPlayer
    local sg = Instance.new("ScreenGui")
    sg.Name = "HiveLineHiveHud"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = player:WaitForChild("PlayerGui")

    local root = Instance.new("Frame")
    root.Name = "Card"
    root.AnchorPoint = Vector2.new(0, 0)
    root.Position = UDim2.new(0, 14, 0, 14)
    root.Size = UDim2.fromOffset(280, 132)
    GuiTheme.applyPanel(root, {
        gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 28, 18)),
            ColorSequenceKeypoint.new(0.45, GuiTheme.Colors.panel),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 16, 28)),
        }),
        strokeColor = GuiTheme.Colors.honey,
        strokeTransparency = 0.2,
        radius = 12,
    })
    root.Parent = sg

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.Parent = root

    local title = GuiTheme.makeLabel(root, {
        text = "HiveLine",
        textSize = 17,
        color = GuiTheme.Colors.honey,
        stroke = true,
    })
    title.Font = Enum.Font.GothamBold

    local mode = GuiTheme.makeLabel(root, {
        text = "Idle",
        textSize = 13,
        color = GuiTheme.Colors.textDim,
        position = UDim2.new(0, 0, 0, 22),
    })
    mode.Name = "Mode"

    local honeyRow = GuiTheme.makeLabel(root, {
        text = "Honey —",
        position = UDim2.new(0, 0, 0, 44),
    })
    honeyRow.Name = "Honey"

    local pollenRow = GuiTheme.makeLabel(root, {
        text = "Pollen —",
        position = UDim2.new(0, 0, 0, 64),
    })
    pollenRow.Name = "Pollen"

    local barBack = Instance.new("Frame")
    barBack.Name = "PollenBarBack"
    barBack.Position = UDim2.new(0, 0, 0, 86)
    barBack.Size = UDim2.new(1, 0, 0, 10)
    barBack.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    barBack.BorderSizePixel = 0
    barBack.Parent = root
    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = barBack

    local barFill = Instance.new("Frame")
    barFill.Name = "Fill"
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = GuiTheme.Colors.pollen
    barFill.BorderSizePixel = 0
    barFill.Parent = barBack
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = barFill

    local session = GuiTheme.makeLabel(root, {
        text = "Session +0 honey",
        textSize = 12,
        color = GuiTheme.Colors.mint,
        position = UDim2.new(0, 0, 0, 102),
    })
    session.Name = "Session"

    self._gui = sg
    self._card = root
    self._labels = {
        mode = mode,
        honey = honeyRow,
        pollen = pollenRow,
        session = session,
        barFill = barFill,
    }
end

function HiveHud:setEnabled(on)
    self._enabled = on == true
    if self._gui then
        self._gui.Enabled = self._enabled
    end
end

function HiveHud:_farmModeLine()
    local cfg = self.app.config
    if self.app.honeyConvert and self.app.honeyConvert:blocksFarming() then
        return "Converting @ hive"
    end
    if cfg.fieldAutofarm and cfg.fieldAutofarm.enabled then
        local f = cfg.fieldAutofarm.field or "Auto"
        return "Smart farm · " .. f
    end
    if cfg.zoneFarm and cfg.zoneFarm.enabled then
        return "Zone · " .. (cfg.zoneFarm.field or "Auto")
    end
    if cfg.tokenFarm and cfg.tokenFarm.enabled then
        return "Token TP farm"
    end
    return "Harvest / idle"
end

function HiveHud:_tick()
    local GuiTheme = self:_theme()
    local vis = self.app.config.hiveHud
    if not vis or vis.enabled == false then
        if self._gui then
            self._gui.Enabled = false
        end
        return
    end
    self:_ensureGui()
    self._gui.Enabled = true

    local snap = self.app.gameApi:readHiveSnapshot()
    if not snap then
        return
    end
    if not self._startHoney then
        self._startHoney = snap.honey or 0
        self._startPollen = snap.pollen or 0
    end

    local cap = snap.capacity or math.max(snap.pollen or 1, 1)
    local ratio = math.clamp((snap.pollen or 0) / cap, 0, 1)

    self._labels.mode.Text = self:_farmModeLine()
    self._labels.honey.Text = string.format(
        "Honey %s  ·  Tickets %s",
        GuiTheme.formatNumber(snap.honey),
        GuiTheme.formatNumber(snap.tickets or 0)
    )
    self._labels.pollen.Text = string.format(
        "Pollen %s / %s",
        GuiTheme.formatNumber(snap.pollen),
        GuiTheme.formatNumber(cap)
    )
    self._labels.barFill.Size = UDim2.new(ratio, 0, 1, 0)

    local dh = (snap.honey or 0) - (self._startHoney or 0)
    self._labels.session.Text = string.format("Session %+s honey", GuiTheme.formatNumber(dh))

    if vis.compact then
        self._card.Size = UDim2.fromOffset(240, 108)
        self._labels.session.Visible = false
    else
        self._card.Size = UDim2.fromOffset(280, 132)
        self._labels.session.Visible = true
    end
end

function HiveHud:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        self._acc = (self._acc or 0) + 1
        if self._acc % 8 ~= 0 then
            return
        end
        pcall(function()
            self:_tick()
        end)
    end)
end

function HiveHud:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._gui then
        self._gui:Destroy()
        self._gui = nil
        self._labels = nil
        self._card = nil
    end
end

return HiveHud