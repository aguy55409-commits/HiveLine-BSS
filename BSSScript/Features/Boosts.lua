local Boosts = {}
Boosts.__index = Boosts

function Boosts.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
    }, Boosts)
end

function Boosts:start()
    self:stop()
    local toolHooks = self.app.toolHooks
    if toolHooks then
        toolHooks:start()
    end

    local services = self.app.services
    self._conn = services.RunService.Heartbeat:Connect(function()
        local cfg = self.app.config.boosts
        if not cfg.pollenSpeed and not cfg.transferSpeed and not cfg.noSwingCooldown and not cfg.autoSwing then
            return
        end
    end)
end

function Boosts:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self.app.toolHooks then
        self.app.toolHooks:stop()
    end
end

return Boosts