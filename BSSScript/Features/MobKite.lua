local MobKite = {}
MobKite.__index = MobKite

function MobKite.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _kiting = false,
        _origin = nil,
        _orbitAngle = 0,
        _tpAcc = 0,
    }, MobKite)
end

function MobKite:_homeCFrame(root)
    return self._origin or (root and root.CFrame)
end

function MobKite:_returnHome(root)
    local dest = self:_homeCFrame(root)
    if dest and root and root.Parent then
        root.CFrame = dest
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
    self._kiting = false
    self._origin = nil
end

function MobKite:_orbitHitbox(root, mobPart, cfg)
    local home = self:_homeCFrame(root)
    local homePos = home and home.Position or root.Position
    self._orbitAngle += (cfg.orbitSpeed or 3) * (1 / 60)
    local cf = self.app.gameApi:mobOrbitCFrame(mobPart, homePos, cfg, self._orbitAngle)
    if not cf then
        return
    end
    root.CFrame = cf
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero

    local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = true
    end
end

function MobKite:start()
    self:stop()
    local services = self.app.services
    local localPlayer = services.Players.LocalPlayer

    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.mobKite
        if not cfg or not cfg.enabled then
            if self._kiting then
                local root = self.app.player:root()
                self:_returnHome(root)
            end
            return
        end

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local gameApi = self.app.gameApi
        local trigger = cfg.triggerRadius or 28
        local clearDist = cfg.clearRadius or 28
        local search = math.max(trigger, clearDist) + 40

        if not self._kiting then
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end

            local threat, dist = gameApi:nearestThreat(root.Position, trigger, localPlayer)
            if threat and dist < trigger then
                self._origin = root.CFrame
                self._kiting = true
                self._orbitAngle = 0
                return
            end
            return
        end

        if not self._origin then
            self._kiting = false
            return
        end

        local home = self:_homeCFrame(root)
        local threat, _ = gameApi:nearestThreat(home.Position, search, localPlayer)
        if not threat then
            self:_returnHome(root)
            return
        end

        local mi = self.app.monsterInfo
        if mi then
            clearDist = math.max(clearDist, mi:aggroDistance(threat) + 4)
        end

        local mobDistFromOrigin = (threat.Position - home.Position).Magnitude
        if mobDistFromOrigin >= clearDist then
            self:_returnHome(root)
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end
            return
        end

        local step = 1 / 120
        self._tpAcc += dt
        local hops = 0
        while self._tpAcc >= step and hops < 3 do
            self._tpAcc -= step
            hops += 1
            self:_orbitHitbox(root, threat, cfg)
        end
        if self._tpAcc > step * 3 then
            self._tpAcc = 0
        end
    end)
end

function MobKite:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    local root = self.app.player:root()
    if self._kiting then
        self:_returnHome(root)
    end
    self._kiting = false
    self._origin = nil
end

return MobKite