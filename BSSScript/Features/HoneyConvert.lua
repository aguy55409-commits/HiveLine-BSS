local HoneyConvert = {}
HoneyConvert.__index = HoneyConvert

function HoneyConvert.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _busy = false,
        _returnCf = nil,
        _returnField = nil,
    }, HoneyConvert)
end

function HoneyConvert:blocksFarming()
    return self._busy == true
end

function HoneyConvert:_pollenRatio(snap)
    if not snap or not snap.pollen then
        return 0
    end
    local cap = snap.capacity
    if not cap or cap <= 0 then
        cap = math.max(snap.pollen, 1)
    end
    return snap.pollen / cap
end

function HoneyConvert:_shouldConvert()
    local cfg = self.app.config.honeyConvert
    if not cfg or not cfg.enabled then
        return false
    end
    if self._busy then
        return false
    end
    local snap = self.app.gameApi:readHiveSnapshot()
    if not snap or (snap.pollen or 0) <= 0 then
        return false
    end
    return self:_pollenRatio(snap) >= (cfg.minFillRatio or 0.92)
end

function HoneyConvert:_runConvert()
    local cfg = self.app.config.honeyConvert
    local root = self.app.player:root()
    if not root or not cfg then
        return
    end

    self._busy = true
    self._returnCf = root.CFrame
    self._returnField = self.app.fieldZones:nearestField(root.Position)

    local wasZone = self.app.config.zoneFarm and self.app.config.zoneFarm.enabled
    local wasToken = self.app.config.tokenFarm and self.app.config.tokenFarm.enabled
    if self.app.zoneFarm then
        self.app.zoneFarm:stop()
    end
    if self.app.rageFarm then
        self.app.rageFarm:stop()
    end

    local lib = self.app.ui and self.app.ui.library
    if lib then
        lib:Notify("HiveLine — converting at hive…", 3)
    end

    local startPollen = self.app.gameApi:readHiveSnapshot().pollen or 0
    self.app.gameApi:teleportToHive(nil, root)
    task.wait(cfg.hiveSettle or 0.35)

    local timeout = cfg.maxWait or 28
    local started = os.clock()
    local lastPollen = startPollen

    while os.clock() - started < timeout do
        task.wait(cfg.pollInterval or 0.2)
        local snap = self.app.gameApi:readHiveSnapshot()
        local pollen = snap and snap.pollen or 0
        if pollen <= (cfg.minPollenLeft or 12) then
            break
        end
        if lastPollen - pollen >= (cfg.minDrop or 50) and pollen < startPollen * 0.85 then
            break
        end
        lastPollen = pollen
        root = self.app.player:root()
        if root then
            self.app.gameApi:teleportToHive(nil, root)
        end
    end

    root = self.app.player:root()
    if root then
        if cfg.returnToField ~= false and self._returnField then
            self.app.gameApi:teleportToField(self._returnField, root, self.app.fieldZones)
        elseif self._returnCf then
            root.CFrame = self._returnCf
        end
    end

    self._busy = false

    if wasZone and self.app.config.zoneFarm then
        self.app.config.zoneFarm.enabled = true
        if self.app.zoneFarm then
            self.app.zoneFarm:rebuildNow()
            self.app.zoneFarm:start()
        end
    end
    if wasToken and self.app.config.tokenFarm and self.app.config.tokenFarm.enabled then
        if self.app.rageFarm then
            self.app.rageFarm:start()
        end
    end

    if lib then
        lib:Notify("HiveLine — back to field", 2)
    end
end

function HoneyConvert:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if not self:_shouldConvert() then
            return
        end
        task.spawn(function()
            pcall(function()
                self:_runConvert()
            end)
        end)
    end)
end

function HoneyConvert:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
end

return HoneyConvert