local RageFarm = {}
RageFarm.__index = RageFarm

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

function RageFarm:_releaseGuard()
    local guard = self.app.positionGuard
    if guard then
        guard:endSession()
    end
    local root = self.app.player:root()
    local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end
end

function RageFarm:_homeCFrame(root)
    if self:getAnchor() then
        return self:getAnchor()
    end
    return root.CFrame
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

        local interval = cfg.perfectMode ~= false and (cfg.actionInterval or 0.05) or (cfg.actionInterval or 0.12)
        self._acc += dt
        if self._acc < interval then
            return
        end
        self._acc = 0

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local gameApi = self.app.gameApi
        local home = self:_homeCFrame(root)

        if cfg.mobAvoid then
            local radius = cfg.mobRadius or 28
            local threat, dist = gameApi:nearestThreat(home.Position, radius, localPlayer)
            if threat and dist < radius then
                if cfg.pauseOnMob then
                    return
                end
                local mk = self.app.config.mobKite or {}
                local orbitCf = gameApi:mobOrbitCFrame(threat, home.Position, mk, os.clock() * (mk.orbitSpeed or 3))
                if orbitCf then
                    root.CFrame = orbitCf
                elseif cfg.autoSafeSnap then
                    root.CFrame = self:getAnchor() or home
                end
                return
            end
        end

        local probe = gameApi:pickTokenNear(
            home.Position,
            cfg.scanRadius or 120,
            cfg.tokenPick or "Priority",
            cfg.tokenCandidates or 48,
            cfg
        )
        if not probe then
            return
        end

        self._busy = true
        task.spawn(function()
            local guard = nil
            if cfg.antiPositionReset == true and self.app.positionGuard then
                guard = self.app.positionGuard
                guard:begin(root)
            end

            local stats = self.app.sessionStats
            local claimed = 0
            pcall(function()
                if gameApi.claimTokenChain then
                    claimed = gameApi:claimTokenChain(home.Position, root, cfg, guard) or 0
                else
                    local ok = gameApi:claimToken(probe, root, cfg.collectHold or 0.14, guard, {
                        retries = cfg.retryCount or 4,
                        pulseRate = cfg.touchPulseRate or 0.025,
                        vacuumRadius = cfg.vacuumRadius or 10,
                    })
                    claimed = ok and 1 or 0
                end
                if stats then
                    for _ = 1, math.max(claimed, 1) do
                        stats:recordCollect(claimed > 0)
                    end
                end

                if cfg.returnToSpot ~= false and root.Parent then
                    local dest = self:_homeCFrame(root)
                    if guard then
                        guard:setTarget(dest)
                    end
                    root.CFrame = dest
                    root.AssemblyLinearVelocity = Vector3.zero
                    if guard then
                        guard:holdSeconds(0.08)
                    end
                end
            end)

            if guard then
                guard:endSession()
            else
                local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.PlatformStand = false
                end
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
    self:_releaseGuard()
end

return RageFarm