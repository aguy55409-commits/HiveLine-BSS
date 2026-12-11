local AntiAfk = {}
AntiAfk.__index = AntiAfk

function AntiAfk.new(app)
    return setmetatable({
        app = app,
        _idleConn = nil,
        _pulseConn = nil,
        _disabledIdle = {},
    }, AntiAfk)
end

function AntiAfk:_silenceIdleEvent()
    local player = self.app.services.Players.LocalPlayer
    if type(getconnections) ~= "function" then
        return
    end
    pcall(function()
        for _, conn in ipairs(getconnections(player.Idled)) do
            if conn.Disable and not self._disabledIdle[conn] then
                conn:Disable()
                self._disabledIdle[conn] = true
            end
        end
    end)
end

function AntiAfk:_pulse()
    local vu = self.app.services.VirtualUser
    if not vu then
        return
    end
    pcall(function()
        vu:CaptureController()
        vu:ClickButton2(Vector2.new(0, 0))
    end)
end

function AntiAfk:start()
    self:stop()

    local player = self.app.services.Players.LocalPlayer
    local rs = self.app.services.RunService

    self:_silenceIdleEvent()

    self._idleConn = player.Idled:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.qol
        if not cfg or not cfg.antiAfk then
            return
        end
        self:_pulse()
    end)

    local acc = 0
    self._pulseConn = rs.Heartbeat:Connect(function(dt)
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.qol
        if not cfg or not cfg.antiAfk then
            return
        end
        acc += dt
        local interval = cfg.antiAfkInterval or 90
        if acc >= interval then
            acc = 0
            self:_pulse()
        end
    end)
end

function AntiAfk:stop()
    if self._idleConn then
        self._idleConn:Disconnect()
        self._idleConn = nil
    end
    if self._pulseConn then
        self._pulseConn:Disconnect()
        self._pulseConn = nil
    end
    if type(getconnections) == "function" then
        for conn in pairs(self._disabledIdle) do
            pcall(function()
                if conn.Enable then
                    conn:Enable()
                end
            end)
        end
    end
    self._disabledIdle = {}
end

return AntiAfk