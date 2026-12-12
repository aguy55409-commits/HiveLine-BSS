local Lunge = {}
Lunge.__index = Lunge

local GUI_NAME = "HiveLineDzLunge"
local ACCENT = Color3.fromRGB(80, 180, 90)

local function resolveKeyCode(name)
    if not name or name == "" or name == "None" then
        return nil
    end
    local ok, key = pcall(function()
        return Enum.KeyCode[name]
    end)
    if ok and key then
        return key
    end
    return nil
end

local function inputMatchesKey(input, name)
    if not name or name == "None" then
        return false
    end
    if name == "MouseButton1" and input.UserInputType == Enum.UserInputType.MouseButton1 then
        return true
    end
    if name == "MouseButton2" and input.UserInputType == Enum.UserInputType.MouseButton2 then
        return true
    end
    if name == "MouseButton3" and input.UserInputType == Enum.UserInputType.MouseButton3 then
        return true
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        local key = resolveKeyCode(name)
        return key ~= nil and input.KeyCode == key
    end
    return false
end

function Lunge.new(app)
    return setmetatable({
        app = app,
        _conns = {},
        _tickConn = nil,
        _cooldownUntil = 0,
        _burstConn = nil,
        _gui = nil,
        _label = nil,
        _barFill = nil,
    }, Lunge)
end

function Lunge:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function Lunge:_cfg()
    return self.app.config and self.app.config.lunge
end

function Lunge:_myRoot()
    local lp = self.app.services.Players.LocalPlayer
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if live and lp then
        local me = live:FindFirstChild(lp.Name)
        if me and me:IsA("Model") then
            local hrp = me:FindFirstChild("HumanoidRootPart")
            if hrp then
                return hrp
            end
        end
    end
    return self.app.player:root()
end

function Lunge:_cooldownSec()
    local cfg = self:_cfg()
    return math.max(0.1, tonumber(cfg and cfg.cooldownSec) or 5)
end

function Lunge:_ready()
    return tick() >= (self._cooldownUntil or 0)
end

function Lunge:_remaining()
    return math.max(0, (self._cooldownUntil or 0) - tick())
end

function Lunge:_destroyGui()
    if self._gui then
        pcall(function()
            self._gui:Destroy()
        end)
    end
    self._gui = nil
    self._label = nil
    self._barFill = nil
end

function Lunge:_ensureGui()
    if self._gui and self._gui.Parent then
        return
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return
    end
    local old = pg:FindFirstChild(GUI_NAME)
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = GUI_NAME
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 210
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = pg

    local frame = Instance.new("Frame")
    frame.Name = "Cooldown"
    frame.AnchorPoint = Vector2.new(0.5, 1)
    frame.Position = UDim2.new(0.5, 0, 1, -120)
    frame.Size = UDim2.fromOffset(200, 44)
    frame.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
    frame.BackgroundTransparency = 0.25
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel")
    label.Name = "Text"
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 0, 22)
    label.Position = UDim2.fromOffset(0, 4)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Text = "Lunge"
    label.Parent = frame

    local barBack = Instance.new("Frame")
    barBack.Name = "BarBack"
    barBack.BackgroundColor3 = Color3.fromRGB(40, 44, 52)
    barBack.BorderSizePixel = 0
    barBack.Position = UDim2.new(0, 10, 1, -14)
    barBack.Size = UDim2.new(1, -20, 0, 6)
    barBack.Parent = frame
    Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)

    local barFill = Instance.new("Frame")
    barFill.Name = "Fill"
    barFill.BackgroundColor3 = ACCENT
    barFill.BorderSizePixel = 0
    barFill.Size = UDim2.new(1, 0, 1, 0)
    barFill.Parent = barBack
    Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

    self._gui = gui
    self._frame = frame
    self._label = label
    self._barFill = barFill
end

function Lunge:_updateHud()
    local cfg = self:_cfg()
    if not cfg or cfg.enabled == false or cfg.showCooldown == false then
        if self._frame then
            self._frame.Visible = false
        end
        return
    end
    self:_ensureGui()
    if not self._frame or not self._label then
        return
    end

    local cd = self:_cooldownSec()
    local rem = self:_remaining()
    local ready = rem <= 0.05

    self._frame.Visible = true
    if ready then
        self._label.Text = "Lunge — Ready"
        if self._barFill then
            self._barFill.BackgroundColor3 = ACCENT
            self._barFill.Size = UDim2.new(1, 0, 1, 0)
        end
    else
        self._label.Text = string.format("Lunge  %.1fs", rem)
        if self._barFill then
            self._barFill.BackgroundColor3 = Color3.fromRGB(200, 90, 90)
            self._barFill.Size = UDim2.new(math.clamp(rem / cd, 0, 1), 0, 1, 0)
        end
    end
end

function Lunge:_cancelBurst()
    if self._burstConn then
        self._burstConn:Disconnect()
        self._burstConn = nil
    end
end

function Lunge:_stopBurst(root)
    if not root or not root.Parent then
        return
    end
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
    end)
end

function Lunge:_runBurst(dir, speed, durationMs)
    self:_cancelBurst()
    local rs = self.app.services.RunService
    local vel = dir * speed
    local endAt = tick() + math.max(0.05, (tonumber(durationMs) or 100) / 1000)

    self._burstConn = rs.Heartbeat:Connect(function()
        if not self:_alive() or tick() >= endAt then
            self:_cancelBurst()
            local r = self:_myRoot()
            self:_stopBurst(r)
            return
        end
        local root = self:_myRoot()
        if root then
            pcall(function()
                root.AssemblyLinearVelocity = vel
            end)
        end
    end)
end

function Lunge:_tryLunge()
    local cfg = self:_cfg()
    if not cfg or cfg.enabled == false or not self:_ready() then
        return
    end
    if not self.app.player:alive() then
        return
    end

    local root = self:_myRoot()
    local camera = self.app.services.Workspace.CurrentCamera
    if not root or not camera then
        return
    end

    local dir = camera.CFrame.LookVector
    if dir.Magnitude < 0.001 then
        return
    end
    dir = dir.Unit

    local speed = tonumber(cfg.speed) or 100
    self:_runBurst(dir, speed, cfg.durationMs or 100)

    self._cooldownUntil = tick() + self:_cooldownSec()
    self:_updateHud()
end

function Lunge:_bindInput()
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}

    local uis = self.app.services.inputService and self.app.services.inputService()
    if not uis then
        return
    end

    self._conns[#self._conns + 1] = uis.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed or not self:_alive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg or cfg.enabled ~= true then
            return
        end
        if inputMatchesKey(input, cfg.key or "V") then
            self:_tryLunge()
        end
    end)
end

function Lunge:start()
    self:stop()
    local cfg = self:_cfg()
    if not cfg or cfg.enabled == false then
        return
    end
    self:_bindInput()
    self:_ensureGui()
    self:_updateHud()
    local rs = self.app.services.RunService
    self._tickConn = rs.RenderStepped:Connect(function()
        if not self:_alive() then
            return
        end
        self:_updateHud()
    end)
end

function Lunge:stop()
    self:_cancelBurst()
    if self._tickConn then
        self._tickConn:Disconnect()
        self._tickConn = nil
    end
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}
    self:_destroyGui()
end

function Lunge:sync()
    local cfg = self:_cfg()
    if cfg and cfg.enabled ~= false then
        if not self._tickConn then
            self:start()
        else
            self:_bindInput()
        end
    else
        self:stop()
    end
end

return Lunge