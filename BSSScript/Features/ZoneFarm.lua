local ZoneFarm = {}
ZoneFarm.__index = ZoneFarm

function ZoneFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _route = nil,
        _routeKey = "",
        _field = nil,
        _idx = 1,
        _dwellUntil = 0,
        _lcStarted = false,
        _walkGoal = nil,
        _lastMoveIssue = 0,
        _stuckSince = nil,
        _stuckBest = nil,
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

function ZoneFarm:_routeCacheKey(fieldName, cfg)
    local custom = (self.app.config.routes and self.app.config.routes.active) or ""
    return table.concat({
        fieldName,
        cfg.routeMode or "Custom",
        custom,
        cfg.pattern or "",
        tostring(cfg.spacing or ""),
    }, "|")
end

function ZoneFarm:_pointsFromParts(parts)
    local out = {}
    for _, part in ipairs(parts or {}) do
        if typeof(part) == "Vector3" then
            out[#out + 1] = part
        elseif typeof(part) == "Instance" and part:IsA("BasePart") and part.Parent then
            out[#out + 1] = part.Position
        end
    end
    return out
end

function ZoneFarm:_rebuildRoute(fieldName)
    local cfg = self.app.config.zoneFarm or {}
    local mode = cfg.routeMode or "Custom"
    self._route = {}

    if mode == "Custom" then
        local name = self.app.config.routes and self.app.config.routes.active
        local store = self.app.routeStore
        if store and type(name) == "string" and name ~= "" and name ~= "—" then
            local pts = store:load(name)
            if type(pts) == "table" then
                self._route = pts
            end
        end
    elseif mode == "Grid" then
        local fz = self.app.fieldZones
        if fz then
            local points = fz:buildRoute(fieldName, {
                pattern = cfg.pattern or "ZigZag",
                spacing = cfg.spacing or 12,
                margin = cfg.margin or 8,
            })
            self._route = self:_pointsFromParts(points)
        end
    else
        local ff = self.app.fieldFlowers
        if ff then
            local parts = ff:buildVisitRoute(fieldName, {
                spacing = cfg.flowerSpacing or cfg.spacing or 10,
                stride = cfg.flowerStride or 2,
                maxFlowers = cfg.maxFlowers or 900,
            })
            self._route = self:_pointsFromParts(parts)
        end
    end

    self._field = fieldName
    self._idx = 1
    self._dwellUntil = 0
    self._walkGoal = nil
    self._stuckSince = nil
    self._stuckBest = nil
    self._routeKey = self:_routeCacheKey(fieldName, cfg)
    if self.app.pathWalk then
        self.app.pathWalk:clearPath()
    end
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
    self._walkGoal = nil
    self._stuckSince = nil
    self._stuckBest = nil
    if self.app.pathWalk then
        self.app.pathWalk:clearPath()
    end
end

function ZoneFarm:_goalPos(target)
    local raw
    if typeof(target) == "Vector3" then
        raw = target
    elseif typeof(target) == "CFrame" then
        raw = target.Position
    elseif type(target) == "table" and target.position then
        raw = target.position
    elseif typeof(target) == "Instance" and target:IsA("BasePart") then
        raw = target.Position
    end
    if not raw then
        return nil
    end
    return Vector3.new(raw.X, raw.Y, raw.Z)
end

function ZoneFarm:_horizontalDist(a, b)
    return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

function ZoneFarm:_steerToward(root, hum, goal)
    local pw = self.app.pathWalk
    local cfg = self.app.config.zoneFarm or {}
    if pw then
        return pw:tickToward(root, hum, goal, cfg)
    end
    if hum and hum.Health > 0 then
        hum:MoveTo(goal)
    end
    return false
end

function ZoneFarm:_checkStuck(dist, now, cfg)
    if self._stuckBest == nil or dist < self._stuckBest - 0.5 then
        self._stuckBest = dist
        self._stuckSince = now
        return false
    end
    local stuckFor = now - (self._stuckSince or now)
    if stuckFor > (cfg.stuckSkipSeconds or 2.5) and dist > (cfg.arriveStuds or 6) then
        return true
    end
    return false
end

function ZoneFarm:start()
    self:stop()
    self._lcStarted = false
    local services = self.app.services
    self._conn = services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.zoneFarm
        if not cfg or not cfg.enabled then
            return
        end

        self:_ensureLocalCollect()

        local root = self.app.player:root()
        local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then
            return
        end

        if self.app.honeyConvert and self.app.honeyConvert:blocksFarming() then
            if self.app.pathWalk then
                self.app.pathWalk:releaseInputs()
            else
                hum:MoveTo(root.Position)
            end
            return
        end

        local fieldName = self.app.fieldZones:resolveFieldName(cfg.field or "Auto", root.Position)
        if not fieldName or fieldName == "" then
            return
        end

        local key = self:_routeCacheKey(fieldName, cfg)
        if self._routeKey ~= key or not self._route or #self._route == 0 then
            self:_rebuildRoute(fieldName)
        end
        if not self._route or #self._route == 0 then
            return
        end

        local now = os.clock()
        if now < self._dwellUntil then
            if self.app.pathWalk then
                self.app.pathWalk:releaseInputs()
            else
                hum:MoveTo(root.Position)
            end
            if now >= self._dwellUntil - (cfg.dwell or 0.35) + 0.05 then
                self:_harvestBurst()
            end
            return
        end

        local target = self._route[self._idx]
        local goal = self:_goalPos(target)
        if not goal then
            self:_advance()
            return
        end

        local arrive = cfg.arriveStuds or 6
        local dist = self:_horizontalDist(root.Position, goal)

        if dist > arrive then
            self._walkGoal = goal
            self:_steerToward(root, hum, goal)
            if self:_checkStuck(dist, now, cfg) then
                self:_advance()
            end
            return
        end

        if self.app.pathWalk then
            self.app.pathWalk:releaseInputs()
        else
            hum:MoveTo(root.Position)
        end
        self:_harvestBurst()
        self._dwellUntil = now + (cfg.dwell or 0.35)
        self:_advance()
    end)
end

function ZoneFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    local root = self.app.player:root()
    local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if self.app.pathWalk then
        self.app.pathWalk:releaseInputs()
        self.app.pathWalk:clearPath()
    elseif hum then
        hum.PlatformStand = false
        pcall(function()
            hum:MoveTo(root.Position)
        end)
    end
    self._route = nil
    self._routeKey = ""
    self._field = nil
    self._idx = 1
    self._lcStarted = false
    self._walkGoal = nil
end

function ZoneFarm:invalidateRoute()
    self._routeKey = ""
end

return ZoneFarm