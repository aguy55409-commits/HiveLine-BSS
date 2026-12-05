local ZoneFarm = {}
ZoneFarm.__index = ZoneFarm

local BURST_OFFSETS = {
    Vector3.new(2.2, 0, 0),
    Vector3.new(-2.2, 0, 0),
    Vector3.new(0, 0, 2.2),
    Vector3.new(0, 0, -2.2),
}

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

function ZoneFarm:_hip(cfg)
    return cfg.hipHeight or 2.25
end

function ZoneFarm:_snap(root, worldPos, cfg)
    local gameApi = self.app.gameApi
    local hip = self:_hip(cfg)
    local cf = gameApi:snapToFieldSurface(self._fieldPart, worldPos, { hip = hip })
    root.CFrame = cf
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
        hum.Sit = false
    end
    return cf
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

-- Small horizontal nudges on the same flower surface (no vertical hover).
function ZoneFarm:_stepBurst(root, center, cfg)
    if (cfg.burstHops or 0) <= 0 then
        return
    end
    local gameApi = self.app.gameApi
    local hops = cfg.burstHops or 4
    local hip = self:_hip(cfg)
    for i = 1, math.min(hops, #BURST_OFFSETS) do
        local off = BURST_OFFSETS[i]
        if cfg.burstJitter then
            off = off + Vector3.new((math.random() - 0.5) * 0.6, 0, (math.random() - 0.5) * 0.6)
        end
        local target = center + off
        root.CFrame = gameApi:snapToFieldSurface(self._fieldPart, target, { hip = hip })
        root.AssemblyLinearVelocity = Vector3.zero
        task.wait(cfg.burstGap or 0.02)
    end
    self:_snap(root, center, cfg)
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
        6,
        tf
    )
    if token then
        self.app.gameApi:claimToken(token, root, tf.collectHold or 0.12, nil, tf)
        self:_snap(root, root.Position, cfg)
    end
end

function ZoneFarm:_visitPoint(root, point, cfg)
    self:_snap(root, point, cfg)

    local grounded = cfg.groundedFarm ~= false
    local useBurst = cfg.pattern == "BreakBurst" or cfg.breakBurst
    if useBurst and grounded then
        self:_stepBurst(root, point, cfg)
    elseif useBurst then
        self:_stepBurst(root, point, cfg)
    end

    local dwell = cfg.dwell or 0.3
    local lock = cfg.lockPosition == true and not grounded
    if grounded and cfg.lockPosition == nil then
        lock = false
    end

    local ends = os.clock() + dwell
    local nextResnap = 0
    while os.clock() < ends do
        if lock then
            self:_snap(root, point, cfg)
        elseif grounded and os.clock() >= nextResnap then
            nextResnap = os.clock() + 0.2
            self:_snap(root, root.Position, cfg)
        end
        task.wait()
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
        if self._acc < (cfg.stepInterval or 0.06) then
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