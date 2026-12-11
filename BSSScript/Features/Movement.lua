local Movement = {}
Movement.__index = Movement

function Movement.new(app)
    local self = setmetatable({
        app = app,
        _charConn = nil,
        _hbConn = nil,
        _wsConn = nil,
        _jpConn = nil,
        _hum = nil,
    }, Movement)
    app.player:rememberDefaults()
    return self
end

function Movement:_disconnectHumHooks()
    if self._wsConn then
        self._wsConn:Disconnect()
        self._wsConn = nil
    end
    if self._jpConn then
        self._jpConn:Disconnect()
        self._jpConn = nil
    end
    self._hum = nil
end

function Movement:_bindHum(hum)
    if self._hum == hum then
        return
    end
    self:_disconnectHumHooks()
    self._hum = hum
    if not hum then
        return
    end
    self._wsConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        local cfg = self.app.config.movement
        if cfg and cfg.overrideWalkSpeed and hum.Parent then
            local want = cfg.walkSpeed or 16
            if hum.WalkSpeed ~= want then
                hum.WalkSpeed = want
            end
        end
    end)
    self._jpConn = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
        local cfg = self.app.config.movement
        if cfg and cfg.overrideJumpPower and hum.Parent then
            local want = cfg.jumpPower or 50
            if hum.JumpPower ~= want then
                hum.JumpPower = want
            end
        end
    end)
end

function Movement:apply(cfg)
    cfg = cfg or self.app.config.movement
    local hum = self.app.player:humanoid()
    if not hum or hum.Health <= 0 then
        return
    end
    self:_bindHum(hum)
    if cfg.overrideWalkSpeed then
        hum.WalkSpeed = cfg.walkSpeed
    end
    if cfg.overrideJumpPower then
        hum.JumpPower = cfg.jumpPower
    end
end

function Movement:restore()
    self.app.player:restoreDefaults()
end

function Movement:start()
    self:stop()
    local player = self.app.services.Players.LocalPlayer
    local services = self.app.services

    self._charConn = player.CharacterAdded:Connect(function()
        task.defer(function()
            self.app.player:rememberDefaults()
            self:apply()
        end)
    end)

    -- Keep forcing while overrides are on so bee/field boosts can't change speed.
    self._hbConn = services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.movement
        if not cfg then
            return
        end
        if not cfg.overrideWalkSpeed and not cfg.overrideJumpPower then
            return
        end
        local hum = self.app.player:humanoid()
        if not hum or hum.Health <= 0 then
            return
        end
        self:_bindHum(hum)
        if cfg.overrideWalkSpeed and hum.WalkSpeed ~= cfg.walkSpeed then
            hum.WalkSpeed = cfg.walkSpeed
        end
        if cfg.overrideJumpPower and hum.JumpPower ~= cfg.jumpPower then
            hum.JumpPower = cfg.jumpPower
        end
    end)

    task.defer(function()
        self:apply()
    end)
end

function Movement:stop()
    if self._charConn then
        self._charConn:Disconnect()
        self._charConn = nil
    end
    if self._hbConn then
        self._hbConn:Disconnect()
        self._hbConn = nil
    end
    self:_disconnectHumHooks()
end

return Movement
