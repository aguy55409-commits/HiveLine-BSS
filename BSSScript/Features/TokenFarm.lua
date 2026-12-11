local TokenFarm = {}
TokenFarm.__index = TokenFarm

function TokenFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, TokenFarm)
end

function TokenFarm:blocksFarming()
    return false
end

function TokenFarm:setAnchor(_cf)
end

function TokenFarm:getAnchor()
    return nil
end

function TokenFarm:start()
    self:stop()
    local services = self.app.services
    self._acc = 0
    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.tokenFarm
        if not cfg or cfg.enabled ~= true then
            return
        end

        self._acc += dt
        local interval = cfg.pulseInterval or 0.08
        if self._acc < interval then
            return
        end
        self._acc = 0

        -- Never touch pathing / movement — route farm keeps full control.
        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local api = self.app.gameApi
        local radius = cfg.vacuumRadius or 32
        local maxCount = cfg.maxPerPulse or 45
        pcall(function()
            api:pulseTouchTokensInRadius(root.Position, radius, root, maxCount)
        end)
    end)
end

function TokenFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._acc = 0
    -- Do not touch pathWalk / zoneFarm — toggling tokens must not break routes.
end

return TokenFarm