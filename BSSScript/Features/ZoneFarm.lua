local ZoneFarm = {}
ZoneFarm.__index = ZoneFarm

function ZoneFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _route = nil,
        _routeField = nil,
        _fieldPart = nil,
        _index = 1,
        _acc = 0,
        _busy = false,
    }, ZoneFarm)
end

function ZoneFarm:_inFarmField(root)
    if not self._routeField or not root then
        return false
    end
    return self.app.fieldZones:isInField(self._routeField, root.Position)
end

function ZoneFarm:_flatDist(a, b)
    return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

function ZoneFarm:_prepHumanoid(root)
    local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
        hum.Sit = false
        hum.AutoRotate = true
    end
end

-- XZ only while already standing on the field.
function ZoneFarm:_horizontalStep(root, point)
    self:_prepHumanoid(root)
    local rot = root.CFrame - root.CFrame.Position
    root.CFrame = CFrame.new(point.X, root.Position.Y, point.Z) * rot
    root.AssemblyLinearVelocity = Vector3.new(
        root.AssemblyLinearVelocity.X * 0.2,
        root.AssemblyLinearVelocity.Y,
        root.AssemblyLinearVelocity.Z * 0.2
    )
end

-- Place above the patch and let Roblox gravity land the player.
function ZoneFarm:_dropOnto(root, point, cfg)
    self:_prepHumanoid(root)
    local gameApi = self.app.gameApi
    local drop = cfg.dropHeight or 10
    local stand = gameApi:snapToFieldSurface(self._fieldPart, point, { hip = 2.25 })
    local dropPos = stand.Position + Vector3.new(0, drop, 0)
    local rot = root.CFrame - root.CFrame.Position
    root.CFrame = CFrame.new(dropPos) * rot
    root.AssemblyAngularVelocity = Vector3.zero
    root.AssemblyLinearVelocity = Vector3.zero
end

function ZoneFarm:_waitGroundedInZone(root, cfg)
    local timeout = cfg.groundTimeout or 6
    local deadline = os.clock() + timeout
    while os.clock() < deadline do
        if self.app.player:isGrounded(root) and self:_inFarmField(root) then
            return true
        end
        task.wait(0.04)
    end
    return self.app.player:isGrounded(root) and self:_inFarmField(root)
end

function ZoneFarm:_rebuildRoute(cfg, root)
    local fieldName = self.app.fieldZones:resolveFieldName(cfg.field, root.Position)
    if not fieldName then
        return false
    end
    local points, part = self.app.fieldZones:buildRoute(fieldName, {
        spacing = cfg.spacing,
        margin = cfg.margin,
        pattern = cfg.pattern,
    })
    if #points == 0 or not part then
        return false
    end
    self._route = points
    self._routeField = fieldName
    self._fieldPart = part
    self._index = 1
    return true
end

function ZoneFarm:_pulseNearbyTokens(root, cfg)
    if not cfg.pulseTokensOnStep then
        return
    end
    local tf = self.app.config.tokenFarm
    local token = self.app.gameApi:pickTokenNear(
        root.Position,
        cfg.tokenPulseRadius or 25,
        "Nearest",
        8,
        tf
    )
    if token then
        self.app.gameApi:claimToken(token, root, tf.collectHold or 0.1, nil, tf)
    end
end

function ZoneFarm:_visitPoint(root, point, cfg)
    local fallStep = cfg.fallStep ~= false
    local maxH = cfg.maxHorizontalStep or 14

    if not fallStep then
        local gameApi = self.app.gameApi
        root.CFrame = gameApi:snapToFieldSurface(self._fieldPart, point, { hip = cfg.hipHeight or 2.25 })
        task.wait(cfg.dwell or 0.28)
        self:_pulseNearbyTokens(root, cfg)
        return
    end

    local flat = self:_flatDist(root.Position, point)
    local grounded = self.app.player:isGrounded(root) and self:_inFarmField(root)

    if grounded and flat <= maxH then
        self:_horizontalStep(root, point)
        self.app.player:waitForGrounded(root, 0.8)
    else
        self:_dropOnto(root, point, cfg)
        if not self:_waitGroundedInZone(root, cfg) then
            return
        end
    end

    local dwell = cfg.dwell or 0.32
    local ends = os.clock() + dwell
    while os.clock() < ends do
        if self.app.player:isGrounded(root) then
            -- light horizontal correction only if we slid off the cell
            if self:_flatDist(root.Position, point) > maxH * 0.6 then
                self:_horizontalStep(root, point)
            end
        end
        task.wait(0.08)
    end

    self:_pulseNearbyTokens(root, cfg)
end

function ZoneFarm:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.zoneFarm
        if not cfg or not cfg.enabled then
            return
        end
        if self._busy then
            return
        end
        if self.app.honeyConvert and self.app.honeyConvert:blocksFarming() then
            return
        end

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        self._acc += dt
        if self._acc < (cfg.stepInterval or 0.08) then
            return
        end
        self._acc = 0

        if not self._route or self._routeField ~= self.app.fieldZones:resolveFieldName(cfg.field, root.Position) then
            if not self:_rebuildRoute(cfg, root) then
                return
            end
        end

        if self._index > #self._route then
            self._index = 1
            if cfg.loopRoute == false then
                cfg.enabled = false
                return
            end
        end

        local point = self._route[self._index]
        self._index += 1
        self._busy = true

        task.spawn(function()
            pcall(function()
                self:_visitPoint(root, point, cfg)
            end)
            self._busy = false
        end)
    end)
end

function ZoneFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
    self._route = nil
    self._fieldPart = nil
    self._index = 1
end

function ZoneFarm:rebuildNow()
    self._route = nil
    self._fieldPart = nil
end

return ZoneFarm