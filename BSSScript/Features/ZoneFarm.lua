local ZoneFarm = {}
ZoneFarm.__index = ZoneFarm

function ZoneFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _route = nil,
        _field = nil,
        _idx = 1,
        _dwellUntil = 0,
        _moveCooldown = 0,
        _orbitAngle = 0,
        _lcStarted = false,
    }, ZoneFarm)
end

function ZoneFarm:_ensureLocalCollect()
    local th = self.app.toolHooks
    if not th then
        return
    end
    if not self._lcStarted then
        pcall(function()
            th:applyGatherPatch()
            th:ensureCollectionStarted()
        end)
        self._lcStarted = true
    end
end

function ZoneFarm:_harvestBurst()
    local th = self.app.toolHooks
    if th and th.autoHarvest then
        pcall(function()
            th:autoHarvest()
        end)
    end
end

function ZoneFarm:_rebuildRoute(fieldName)
    local cfg = self.app.config.zoneFarm or {}
    local ff = self.app.fieldFlowers
    if not ff then
        self._route = {}
        return
    end
    self._route = ff:buildVisitRoute(fieldName, {
        spacing = cfg.flowerSpacing or cfg.spacing or 10,
        stride = cfg.flowerStride or 2,
        maxFlowers = cfg.maxFlowers or 900,
    })
    self._field = fieldName
    self._idx = 1
    self._dwellUntil = 0
end

function ZoneFarm:_advance()
    local cfg = self.app.config.zoneFarm or {}
    local route = self._route
    if not route or #route == 0 then
        return
    end
    self._idx += 1
    if self._idx > #route then
        if cfg.loopRoute ~= false then
            self._idx = 1
        else
            self._idx = #route
        end
    end
end

function ZoneFarm:_applyMobOrbit(root, homePos, mobPart, cfg)
    local mi = self.app.monsterInfo
    local stand = mi and mi:standoffDistance(mobPart, cfg.orbitRadius or 4)
        or ((self.app.gameApi:mobHitboxRadius(mobPart) or 4) + (cfg.orbitRadius or 12))
    local mk = self.app.config.mobKite or cfg
    mk = {
        orbitRadius = stand - (self.app.gameApi:mobHitboxRadius(mobPart) or 4),
        lockGroundHeight = mk.lockGroundHeight,
        orbitSpeed = mk.orbitSpeed,
    }
    self._orbitAngle += (mk.orbitSpeed or 3) * (self._stepAcc or 0.03)
    local cf = self.app.gameApi:mobOrbitCFrame(mobPart, homePos, mk, self._orbitAngle)
    if cf then
        root.CFrame = cf
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
end

function ZoneFarm:start()
    self:stop()
    self._lcStarted = false
    local services = self.app.services
    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.zoneFarm
        if not cfg or not cfg.enabled then
            return
        end

        self._stepAcc = dt
        self:_ensureLocalCollect()

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        if cfg.pauseTokenFarm ~= false and self.app.config.tokenFarm then
            self.app.config.tokenFarm.enabled = false
            if self.app.rageFarm then
                self.app.rageFarm:stop()
            end
        end

        local fieldName = self.app.fieldZones:resolveFieldName(cfg.field or "Auto", root.Position)
        if not fieldName or fieldName == "" then
            return
        end
        if self._field ~= fieldName or not self._route or #self._route == 0 then
            self:_rebuildRoute(fieldName)
        end
        if not self._route or #self._route == 0 then
            return
        end

        local homePos = root.Position
        local mi = self.app.monsterInfo
        local trigger = cfg.mobTrigger or 40
        if cfg.mobAvoid ~= false then
            local threat, dist = self.app.gameApi:nearestThreat(root.Position, trigger, services.Players.LocalPlayer)
            if threat then
                local aggro = mi and mi:aggroDistance(threat) or trigger
                if dist < aggro then
                    self:_applyMobOrbit(root, homePos, threat, self.app.config.mobKite or {})
                    return
                end
            end
        end

        local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
        end

        local now = os.clock()
        if now < self._dwellUntil or now < self._moveCooldown then
            if now >= self._dwellUntil - (cfg.dwell or 0.35) + 0.05 then
                self:_harvestBurst()
            end
            return
        end

        local flower = self._route[self._idx]
        if not flower or not flower.Parent then
            self:_advance()
            return
        end

        local hip = cfg.hipHeight or 2
        local target = flower.Position + Vector3.new(0, hip, 0)
        local dist = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude
        local arrive = cfg.arriveStuds or 4

        root.CFrame = CFrame.new(target)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero

        if dist > arrive then
            self._moveCooldown = now + (cfg.stepInterval or 0.06)
            return
        end

        self:_harvestBurst()
        self._dwellUntil = now + (cfg.dwell or 0.35)
        self._moveCooldown = now + (cfg.stepInterval or 0.06)
        self:_advance()
    end)
end

function ZoneFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._route = nil
    self._field = nil
    self._idx = 1
    self._lcStarted = false
    local root = self.app.player:root()
    local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end
end

return ZoneFarm