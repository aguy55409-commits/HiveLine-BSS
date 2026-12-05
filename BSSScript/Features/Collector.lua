local Collector = {}
Collector.__index = Collector

function Collector.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, Collector)
end

local function distance(a, b)
    return (a - b).Magnitude
end

function Collector:start()
    self:stop()
    local services = self.app.services
    self._acc = 0
    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.farm
        if not cfg.autoCollect then
            return
        end
        self._acc += dt
        if self._acc < cfg.scanInterval then
            return
        end
        self._acc = 0

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local nearest = nil
        local nearestDist = cfg.collectRadius
        for token in self.app.gameApi:iterTokens() do
            if self.app.gameApi:isUncollectedToken(token) then
                local d = distance(root.Position, token.Position)
                if d < nearestDist then
                    nearestDist = d
                    nearest = token
                end
            end
        end

        if nearest then
            local offset = (nearest.Position - root.Position).Unit * math.min(nearestDist - 2, 12)
            local target = root.Position + offset
            root.CFrame = CFrame.new(target, nearest.Position)
        end
    end)
end

function Collector:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

return Collector