local HoneyConvert = {}
HoneyConvert.__index = HoneyConvert

function HoneyConvert.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _busy = false,
        _runId = 0,
        _lastDestLabel = nil,
    }, HoneyConvert)
end

function HoneyConvert:_alive()
    local app = self.app
    if not app then
        return false
    end
    if type(app.isAlive) == "function" then
        return app:isAlive()
    end
    return app.alive ~= false and getgenv().HiveLineAlive ~= false
end

function HoneyConvert:blocksFarming()
    return self._busy == true and self:_alive()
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
    if not self:_alive() then
        return false
    end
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

function HoneyConvert:_homeCFrame()
    local store = self.app.homeStore
    if store then
        return store:get()
    end
    return nil
end

-- Primary: claimed Honeycombs stand via HRP-oriented CFrame.
-- Secondary: optional manual override from convertStore.
function HoneyConvert:_convertDestination()
    local api = self.app.gameApi
    local cf, ok, hive, stand = api:getHiveStandCFrame(nil)
    if ok and cf then
        local label = string.format(
            "hive %s/%s",
            hive and hive.Name or "?",
            stand and stand.Name or "?"
        )
        return cf, label, stand
    end

    local store = self.app.convertStore
    if store then
        local override = store:get()
        if override then
            return override, "override spot", nil
        end
    end
    return nil, nil, nil
end

function HoneyConvert:_teleportTo(cf)
    if not self:_alive() then
        return false
    end
    local root = self.app.player:root()
    if not root or typeof(cf) ~= "CFrame" then
        return false
    end
    if self.app.pathWalk then
        self.app.pathWalk:releaseInputs()
        self.app.pathWalk:clearPath()
    end
    if self.app.gameApi and self.app.gameApi.teleportHrp then
        return self.app.gameApi:teleportHrp(root, cf)
    end
    return self.app.player:teleportHrp(cf)
end

function HoneyConvert:_pressE()
    if not self:_alive() then
        return
    end
    local vim
    pcall(function()
        vim = game:GetService("VirtualInputManager")
    end)
    if vim then
        pcall(function()
            vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        end)
        task.wait(0.03)
        if not self:_alive() then
            return
        end
        pcall(function()
            vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
        return
    end
    if keypress and keyrelease then
        pcall(keypress, 0x45)
        task.wait(0.03)
        pcall(keyrelease, 0x45)
        return
    end
    pcall(function()
        local vu = self.app.services.VirtualUser
        if vu and vu.TypeKey then
            vu:TypeKey("e")
        end
    end)
end

function HoneyConvert:_waitUntilEmpty(cfg, destCf, runId)
    local api = self.app.gameApi
    local timeout = cfg.maxWait or 90
    local started = os.clock()
    local holdStuds = cfg.holdStuds or 4

    while os.clock() - started < timeout do
        if not self:_alive() or self._runId ~= runId then
            return false
        end
        task.wait(cfg.pollInterval or 0.25)
        if not self:_alive() or self._runId ~= runId then
            return false
        end
        local snap = api:readHiveSnapshot()
        local pollen = snap and snap.pollen or 0
        if pollen <= 0 then
            return true
        end

        local root = self.app.player:root()
        if root and destCf then
            local a = root.Position
            local b = destCf.Position
            local dist = (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
            if dist > holdStuds then
                self:_teleportTo(destCf)
            end
        end
    end
    return false
end

function HoneyConvert:_runConvert(runId)
    local cfg = self.app.config.honeyConvert
    local root = self.app.player:root()
    if not root or not cfg or not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    local zf = self.app.zoneFarm
    local wasZone = self.app.config.zoneFarm and self.app.config.zoneFarm.enabled
    if zf then
        zf:stop()
    end
    if self.app.pathWalk then
        self.app.pathWalk:releaseInputs()
        self.app.pathWalk:clearPath()
    end

    local lib = self.app.ui and self.app.ui.library
    local destCf, destLabel = self:_convertDestination()
    self._lastDestLabel = destLabel
    if not destCf then
        self._busy = false
        if lib and self:_alive() then
            lib:Notify("Claim a hive (Honeycombs) — no convert destination", 5)
        end
        if wasZone and zf and self:_alive() and self.app.config.zoneFarm and self.app.config.zoneFarm.enabled then
            zf:start()
        end
        return
    end

    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib then
        lib:Notify("HRP → " .. tostring(destLabel), 2)
    end

    self:_teleportTo(destCf)
    task.wait(cfg.hiveSettle or 0.35)
    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib then
        lib:Notify("Press E once — convert…", 2)
    end
    self:_pressE()
    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib then
        lib:Notify("Waiting for pollen → 0 (no more E)…", 2)
    end
    local emptied = self:_waitUntilEmpty(cfg, destCf, runId)
    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib and not emptied then
        lib:Notify("Convert timed out — pollen still left", 4)
    end

    root = self.app.player:root()
    if root and cfg.returnToHome ~= false then
        local homeCf = self:_homeCFrame()
        if homeCf then
            if lib then
                lib:Notify("HRP → home", 2)
            end
            self:_teleportTo(homeCf)
        elseif lib then
            lib:Notify("Set home (Hive tab) so farm resumes there", 4)
        end
    end

    self._busy = false
    if wasZone and zf and self:_alive() and self.app.config.zoneFarm and self.app.config.zoneFarm.enabled then
        zf:start()
    end

    if lib and self:_alive() then
        lib:Notify(emptied and "Convert done" or "Convert finished (timeout)", 2)
    end
end

function HoneyConvert:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if not self:_alive() then
            return
        end
        if not self:_shouldConvert() then
            return
        end
        self._busy = true
        local runId = self._runId
        task.spawn(function()
            local ok, err = pcall(function()
                self:_runConvert(runId)
            end)
            if not ok then
                self._busy = false
                warn("[HiveLine] convert failed:", err)
            end
        end)
    end)
end

function HoneyConvert:stop()
    self._runId = (self._runId or 0) + 1
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
    if self.app and self.app.pathWalk then
        pcall(function()
            self.app.pathWalk:releaseInputs()
            self.app.pathWalk:clearPath()
        end)
    end
end

return HoneyConvert
