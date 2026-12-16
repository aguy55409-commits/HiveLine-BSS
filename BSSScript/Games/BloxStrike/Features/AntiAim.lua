local AntiAim = {}
AntiAim.__index = AntiAim

function AntiAim.new(app)
    return setmetatable({ app = app, _conn = nil, _t = 0 }, AntiAim)
end

function AntiAim:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function AntiAim:_cfg()
    return self.app.config.antiAim or {}
end

function AntiAim:_root()
    local CharacterUtil = self.app.import("Games/BloxStrike/Core/CharacterUtil.lua")
    local lp = self.app.localPlayer
    local char = lp and CharacterUtil.localCharacter(lp)
    return char and char:FindFirstChild("HumanoidRootPart")
end

function AntiAim:_yawForMode(mode, cam, speed, t)
    local base = 0
    if cam then
        local lv = cam.CFrame.LookVector
        base = math.atan2(-lv.X, -lv.Z)
    end
    mode = tostring(mode or "Spin")
    if mode == "Backward" then
        return base + math.pi
    end
    if mode == "Jitter" then
        local step = math.floor(t * speed * 2) % 4
        local tbl = { -1.1, 1.1, -0.6, 0.6 }
        return base + math.pi + tbl[step + 1]
    end
    return base + t * speed
end

function AntiAim:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function AntiAim:sync()
    if self:_cfg().enabled then
        self:start()
    else
        self:stop()
    end
end

function AntiAim:start()
    self:stop()
    self._conn = self.app.services.RunService.RenderStepped:Connect(function(dt)
        if not self:_alive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg.enabled then
            return
        end
        local root = self:_root()
        if not root then
            return
        end
        self._t += dt
        local cam = workspace.CurrentCamera
        local yaw = self:_yawForMode(cfg.mode, cam, tonumber(cfg.speed) or 8, self._t)
        local pos = root.Position
        root.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
    end)
end

return AntiAim