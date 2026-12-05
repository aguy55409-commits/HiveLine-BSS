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

        local returnSpot = root.CFrame

        if cfg.fieldOnly and self.app.fieldZones then
            local onField = self.app.fieldZones:isInAnyField(root.Position)
            if not onField then
                return
            end
        end

        if cfg.mobAvoid then
            local threat, dist = self.app.gameApi:nearestThreat(
                root.Position,
                cfg.mobRadius or 28,
                localPlayer
            )
            if threat and dist < (cfg.mobRadius or 28) then
                if cfg.autoSafeSnap and not self:getAnchor() then
                    self:setAnchor(returnSpot)
                end
                local safe = self:getAnchor()
                if safe then
                    root.CFrame = safe
                end
                if cfg.pauseOnMob ~= false then
                    return
                end
            end
        end

        local gameApi = self.app.gameApi
        local hold = cfg.collectHold or TOKEN_HOLD
        local chainMax = math.clamp(cfg.chainCount or 3, 1, 12)
        self._busy = true

        task.spawn(function()
            local guard = nil
            if cfg.antiPositionReset and self.app.positionGuard then
                guard = self.app.positionGuard
                guard:begin(root)
            end

            local stats = self.app.sessionStats
            local collected = 0
            local failures = 0

            pcall(function()
                while collected < chainMax do
                    if not root.Parent or not self.app.player:alive() then
                        break
                    end

                    local target = gameApi:pickTokenNear(
                        root.Position,
                        cfg.scanRadius or 50,
                        cfg.tokenPick or "Priority",
                        cfg.tokenCandidates or 16,
                        cfg
                    )
                    if not target then
                        break
                    end

                    root.CFrame = gameApi:_tokenSnapCFrame(target)
                    root.AssemblyLinearVelocity = Vector3.zero

                    local ok = gameApi:claimToken(target, root, hold, guard, cfg)
                    if stats then
                        stats:recordCollect(ok)
                    end

                    if ok then
                        collected += 1
                        failures = 0
                    else
                        gameApi:markTokenFailed(target, cfg.failCooldown or 8)
                        failures += 1
                        if failures >= 3 then
                            break
                        end
                    end
                end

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