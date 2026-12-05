local MobEsp = {}
MobEsp.__index = MobEsp

local MOB_ROOTS = { "Monsters", "FieldBosses", "Vicious" }

function MobEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _tracked = {},
    }, MobEsp)
end

local function ensureHighlight(model)
    local h = model:FindFirstChild("HiveLineMobEsp")
    if h and h:IsA("Highlight") then
        return h
    end
    h = Instance.new("Highlight")
    h.Name = "HiveLineMobEsp"
    h.Adornee = model
    h.FillColor = Color3.fromRGB(220, 60, 60)
    h.FillTransparency = 0.65
    h.OutlineColor = Color3.fromRGB(255, 120, 120)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = model
    return h
end

function MobEsp:clear(model)
    if not model then
        return
    end
    self._tracked[model] = nil
    local h = model:FindFirstChild("HiveLineMobEsp")
    if h then
        h:Destroy()
    end
end

function MobEsp:sync()
    local ws = self.app.services.Workspace
    local alive = {}
    for _, rootName in ipairs(MOB_ROOTS) do
        local folder = ws:FindFirstChild(rootName)
        if folder then
            for _, mob in ipairs(folder:GetChildren()) do
                if mob:IsA("Model") then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        alive[mob] = true
                        if not self._tracked[mob] then
                            ensureHighlight(mob)
                            self._tracked[mob] = true
                        end
                    end
                end
            end
        end
    end
    for model in pairs(self._tracked) do
        if not alive[model] or not model.Parent then
            self:clear(model)
        end
    end
end

function MobEsp:setEnabled(on)
    self._enabled = on
    if not on then
        for model in pairs(self._tracked) do
            self:clear(model)
        end
    end
end

function MobEsp:start()
    self:stop()
    self._enabled = true
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if self._enabled then
            self:sync()
        end
    end)
end

function MobEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for model in pairs(self._tracked) do
        self:clear(model)
    end
    self._tracked = {}
end

return MobEsp