local AutoFish = {}
AutoFish.__index = AutoFish

function AutoFish.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, AutoFish)
end

function AutoFish:_cfg()
    return self.app.config.fishing or {}
end

function AutoFish:_anyOn()
    local c = self:_cfg()
    return c.autoLoop or c.instantCast or c.instantShake or c.instantReel
end

function AutoFish:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function AutoFish:sync()
    if self:_anyOn() then
        self:start()
    else
        self:stop()
    end
end

function AutoFish:start()
    self:stop()
    local rs = self.app.services.RunService
    local api = self.app.gameApi
    self._conn = rs.Heartbeat:Connect(function(dt)
        if not self.app.isAlive or not self.app:isAlive() then
            return
        end
        local cfg = self:_cfg()
        if not self:_anyOn() then
            return
        end
        if not api then
            return
        end
        self._acc += dt
        local tick = cfg.autoLoop and 0.08 or 0.15
        if self._acc < tick then
            return
        end
        self._acc = 0

        if cfg.instantReel and api:hasActiveReel() then
            api:tryCompleteReel()
            return
        end
        if cfg.instantShake then
            api:tryShake()
        end
        if cfg.instantCast or cfg.autoLoop then
            if not api:hasActiveReel() then
                api:tryCast()
            end
        end
    end)
end

return AutoFish