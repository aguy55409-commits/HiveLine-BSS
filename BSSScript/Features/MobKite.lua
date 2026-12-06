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

function MobKite:_wantPresence()
    local avatar = self.app.farmAvatar
    if not avatar then
        return false
    end
    local fp = self.app.config.farmPresence
    if fp and fp.enabled == false then
        return false
    end
    return true
end

function MobKite:_homeCFrame(root)
    local avatar = self.app.farmAvatar
    if avatar then
        local home = avatar:getHome()
        if home then
            return home
        end
    end
    return self._origin or (root and root.CFrame)
end

function MobKite:_returnHome(root)
    local dest = self:_homeCFrame(root)
    if dest and root and root.Parent then
        root.CFrame = dest
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
    if self.app.farmAvatar then
        self.app.farmAvatar:setBusy(false)
        self.app.farmAvatar:release("mobKite")
    end
    self._kiting = false
    self._origin = nil
end

function MobKite:_hopRandom(root, mobPart, cfg)
    local mobPos = mobPart.Position
    local angle = math.random() * math.pi * 2
    local r = cfg.orbitRadius or 16
    local flat = Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
    local home = self:_homeCFrame(root)
    local groundY = home and home.Position.Y or mobPos.Y
    if cfg.lockGroundHeight == false then
        groundY = mobPos.Y
    end
    local target = Vector3.new(mobPos.X + flat.X, groundY, mobPos.Z + flat.Z)
    root.CFrame = CFrame.lookAt(target, Vector3.new(mobPos.X, groundY, mobPos.Z))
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
        local avatar = self.app.farmAvatar

        if not self._kiting then
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end

            local probe = root.Position
            if avatar and avatar:getHome() then
                probe = avatar:getHome().Position
            end

            local threat, dist = gameApi:nearestThreat(probe, trigger, localPlayer)
            if threat and dist < trigger then
                local home = (avatar and avatar:getHome()) or root.CFrame
                self._origin = home
                self._kiting = true
                self._orbitAngle = 0
                self._flip = 1
                if self:_wantPresence() and avatar then
                    avatar:acquire("mobKite", home)
                    avatar:setBusy(true)
                end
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

        local mobDistFromOrigin = (threat.Position - home.Position).Magnitude
        if mobDistFromOrigin >= clearDist then
            self:_returnHome(root)
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end
            return
        end

        if avatar then
            avatar:setBusy(true)
        end

        -- 120 hops/sec. Heartbeat is often 60fps, so allow up to 2 hops per frame.
        local step = 1 / 120
        self._tpAcc += dt
        local hops = 0
        while self._tpAcc >= step and hops < 3 do
            self._tpAcc -= step
            hops += 1
            self:_hopRandom(root, threat, cfg)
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