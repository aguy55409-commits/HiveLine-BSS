local Movement = {}
Movement.__index = Movement

function Movement.new(app)
    local self = setmetatable({
        app = app,
        _conn = nil,
        _charConn = nil,
    }, Movement)
    app.player:rememberDefaults()
    return self
end

function Movement:apply(cfg)
    cfg = cfg or self.app.config.movement
    local hum = self.app.player:humanoid()
    if not hum or hum.Health <= 0 then
        return
    end
    if hum.WalkSpeed ~= cfg.walkSpeed then
        hum.WalkSpeed = cfg.walkSpeed
    end
    if hum.JumpPower ~= cfg.jumpPower then
        hum.JumpPower = cfg.jumpPower
    end
end

function Movement:restore()
    self.app.player:restoreDefaults()
end

function Movement:start()
    self:stop()
    local services = self.app.services
    local player = services.Players.LocalPlayer

    self._conn = services.RunService.Heartbeat:Connect(function()
        self:apply()
    end)

    self._charConn = player.CharacterAdded:Connect(function()
        task.defer(function()
            self.app.player:rememberDefaults()
            self:apply()
        end)
    end)

    if player.Character then
        task.defer(function()
            self:apply()
        end)
    end
end

function Movement:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._charConn then
        self._charConn:Disconnect()
        self._charConn = nil
    end
end

return Movement