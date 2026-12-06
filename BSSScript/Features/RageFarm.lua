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

function RageFarm:_wantPresence()
    local avatar = self.app.farmAvatar
    if not avatar then
        return false
    end
    local fp = self.app.config.farmPresence
    -- Missing config still means ON (autoload may omit the table).
    if fp and fp.enabled == false then
        return false
    end
    return true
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
        local token = gameApi:pickTokenNear(
            root.Position,
            cfg.scanRadius or 50,
            cfg.tokenPick or "Priority",
            cfg.tokenCandidates or 16,
            cfg
        )

        if not token then
            return
        end

        local returnSpot = root.CFrame
        local hold = math.max(cfg.collectHold or TOKEN_HOLD, 0.12)
        self._busy = true

        task.spawn(function()
            local guard = nil
            if cfg.antiPositionReset == true and self.app.positionGuard then
                guard = self.app.positionGuard
                guard:begin(root)
            end

            local avatar = self.app.farmAvatar
            local presenceOn = false
            if self:_wantPresence() then
                -- Hide + camera lock BEFORE claimToken moves HRP.
                presenceOn = avatar:acquire("tokenFarm", returnSpot) == true
                -- Give one frame for RenderStepped hide to stick.
                task.wait()
                if avatar and avatar._forceHideLocal then
                    avatar:_forceHideLocal(self.app.player:character())
                    avatar:_lockCameraToAnchor()
                end
            end

            local stats = self.app.sessionStats
            local ok = false

            local function endPresence()
                if presenceOn and avatar then
                    avatar:release("tokenFarm")
                    presenceOn = false
                end
            end

            pcall(function()
                ok = gameApi:claimToken(token, root, hold, guard)
                if stats then
                    stats:recordCollect(ok)
                end
                if not ok and gameApi.markTokenFailed then
                    gameApi:markTokenFailed(token, cfg.failCooldown or 8)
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

            endPresence()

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
    if self.app.farmAvatar then
        self.app.farmAvatar:release("tokenFarm")
    end
end

return RageFarm