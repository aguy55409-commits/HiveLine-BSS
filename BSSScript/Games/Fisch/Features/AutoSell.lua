local AutoSell = {}
AutoSell.__index = AutoSell

function AutoSell.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, AutoSell)
end

function AutoSell:_cfg()
    return self.app.config.economy or {}
end

function AutoSell:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function AutoSell:sync()
    if self:_cfg().autoSellAll then
        self:start()
    else
        self:stop()
    end
end

function AutoSell:start()
    self:stop()
    local rs = self.app.services.RunService
    local api = self.app.gameApi
    self._conn = rs.Heartbeat:Connect(function(dt)
        if not self.app.isAlive or not self.app:isAlive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg.autoSellAll or not api then
            return
        end
        self._acc += dt
        local interval = math.clamp(tonumber(cfg.sellInterval) or 12, 4, 120)
        if self._acc < interval then
            return
        end
        self._acc = 0
        api:sellAll()
    end)
end

return AutoSell