local CombatHooks = {}
CombatHooks.__index = CombatHooks

function CombatHooks.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _restore = nil,
        _desyncAcc = 0,
        _memFault = false,
    }, CombatHooks)
end

function CombatHooks:_cfg()
    return self.app.config
end

function CombatHooks:_desyncOn()
    return self:_cfg().desync and self:_cfg().desync.enabled
end

function CombatHooks:_antiAimOn()
    return self:_cfg().antiAim and self:_cfg().antiAim.enabled
end

function CombatHooks:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._restore then
        pcall(self._restore)
        self._restore = nil
    end
end

function CombatHooks:sync()
    if self:_desyncOn() or self:_antiAimOn() then
        self:start()
    else
        self:stop()
    end
end

function CombatHooks:_tickDesync(dt)
    if self._memFault or not self:_desyncOn() then
        return
    end
    local cfg = self:_cfg().desync
    local api = self.app.gameApi
    if not api then
        return
    end
    self._desyncAcc += dt
    local interval = cfg.mode == "Freeze" and 0.35 or 0.12
    if self._desyncAcc < interval then
        return
    end
    self._desyncAcc = 0

    local rt = api:findMovementRuntime()
    if not rt or not rt._channels or not rt._channels.Control then
        return
    end
    local codec = api:controlCodec()
    local mapping = rt._mapping
    if not codec or not mapping or not mapping.Generation then
        return
    end

    if cfg.mode == "Freeze" then
        local hrp = self.app.localPlayer.Character and self.app.localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp and sethiddenproperty then
            pcall(sethiddenproperty, hrp, "NetworkIsSleeping", true)
        end
        return
    end

    pcall(function()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end
        local strength = tonumber(cfg.strength) or 2.5
        local right = cam.CFrame.RightVector
        local offset = right * math.sin(os.clock() * 6) * strength
        if cfg.mode == "Random" then
            offset = right * (math.random() * 2 - 1) * strength
        end
        local snap = rt._state
        if type(snap) ~= "table" then
            return
        end
        local clone = table.clone(snap)
        if typeof(clone.Position) == "Vector3" then
            clone.Position = clone.Position + Vector3.new(offset.X, 0, offset.Z)
        end
        local buf = codec.encodeDiscontinuity(clone)
        if buf then
            rt._channels.Control:FireServer(buf)
            return
        end
        local hrp = self.app.localPlayer.Character and self.app.localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local pos = hrp.Position
            hrp.CFrame = CFrame.new(pos + Vector3.new(offset.X, 0, offset.Z), pos + cam.CFrame.LookVector)
        end
    end)
end

function CombatHooks:start()
    self:stop()
    local rs = self.app.services.RunService
    self._conn = rs.Heartbeat:Connect(function(dt)
        local ok, err = pcall(function()
            self:_tickDesync(dt)
        end)
        if not ok then
            local msg = tostring(err)
            if msg:find("memory", 1, true) then
                self._memFault = true
                self:stop()
            end
        end
    end)
end

return CombatHooks