local RageFarm = {}
RageFarm.__index = RageFarm

local TOKEN_HOLD = 0.1

function RageFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _anchor = nil,
        _busy = false,
        _acc = 0,
    }, RageFarm)
end

function RageFarm:setAnchor(cf)
    self._anchor = cf
end

function RageFarm:getAnchor()
    return self._anchor
end

function RageFarm:clearAnchor()
    self._anchor = nil
end

function RageFarm:start()
    self:stop()
    local services = self.app.services
    local localPlayer = services.Players.LocalPlayer

    self._acc = 0
    self._busy = false

    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.tokenFarm
        if not cfg or not cfg.enabled then
            return
        end
        if self._busy then
            return
        end

        self._acc += dt
        if self._acc < (cfg.actionInterval or 0.12) then
            return
        end
        self._acc = 0

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        if cfg.mobAvoid then
            local threat, dist = self.app.gameApi:nearestThreat(
                root.Position,
                cfg.mobRadius or 28,
                localPlayer
            )
            if threat and dist < (cfg.mobRadius or 28) then
                local safe = self:getAnchor()
                if safe then
                    root.CFrame = safe
                end
                return
            end
        end

        local gameApi = self.app.gameApi
        local tokens = gameApi:collectTokensNear(
            root.Position,
            cfg.scanRadius or 50,
            1
        )

        local token = nil
        for _, candidate in ipairs(tokens) do
            if gameApi:isUncollectedToken(candidate) then
                token = candidate
                break
            end
        end

        if not token then
            return
        end

        local returnSpot = root.CFrame
        local hold = cfg.collectHold or TOKEN_HOLD
        self._busy = true

        task.spawn(function()
            local guard = nil
            if cfg.antiPositionReset and self.app.positionGuard then
                guard = self.app.positionGuard
                guard:begin(root)
            end

            pcall(function()
                gameApi:claimToken(token, root, hold, guard)
                if cfg.returnToSpot ~= false and root.Parent then
                    if guard then
                        guard:setTarget(returnSpot)
                    end
                    root.CFrame = returnSpot
                    if guard then
                        guard:holdSeconds(0.12)
                    end
                end
            end)

            if guard then
                guard:endSession()
            end
            self._busy = false
        end)
    end)
end

function RageFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
    self._acc = 0
end

return RageFarm