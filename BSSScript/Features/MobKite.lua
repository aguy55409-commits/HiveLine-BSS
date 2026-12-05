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
        _flip = 1,
    }, MobKite)
end

function MobKite:_returnHome(root)
    if self._origin and root and root.Parent then
        root.CFrame = self._origin
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
    self._kiting = false
    self._origin = nil
end

function MobKite:_orbitAroundMob(root, mobPart, cfg, dt)
    local mobPos = mobPart.Position
    self._orbitAngle += dt * (cfg.orbitSpeed or 3) * self._flip
    if self._orbitAngle > math.pi * 2 then
        self._orbitAngle -= math.pi * 2
        self._flip *= -1
    end

    local r = cfg.orbitRadius or 16
    local offset = Vector3.new(math.cos(self._orbitAngle) * r, 3.2, math.sin(self._orbitAngle) * r)
    local target = mobPos + offset
    root.CFrame = CFrame.new(target)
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
                self._flip = 1
            end
            return
        end

        if not self._origin then
            self._kiting = false
            return
        end

        local threat, _ = gameApi:nearestThreat(root.Position, search, localPlayer)
        if not threat then
            self:_returnHome(root)
            return
        end

        local mobDistFromOrigin = (threat.Position - self._origin.Position).Magnitude
        if mobDistFromOrigin >= clearDist then
            self:_returnHome(root)
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end
            return
        end

        self._tpAcc += dt
        local interval = cfg.teleportInterval or 0.07
        if self._tpAcc >= interval then
            self._tpAcc = 0
            self:_orbitAroundMob(root, threat, cfg, interval)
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