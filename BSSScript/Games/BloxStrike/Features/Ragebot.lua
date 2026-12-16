local Ragebot = {}
Ragebot.__index = Ragebot

function Ragebot.new(app)
    return setmetatable({
        app = app,
        _hb = nil,
        _render = nil,
        _fov = nil,
        _camera = nil,
        _lastShot = 0,
        _renderName = "HiveLineBloxStrikeRage",
    }, Ragebot)
end

function Ragebot:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function Ragebot:_cfg()
    return self.app.config.rage or {}
end

function Ragebot:_cameraMod()
    if not self._camera then
        self._camera = self.app.import("Games/BloxStrike/Core/RageCamera.lua").new(self.app)
    end
    return self._camera
end

function Ragebot:_drawFov(cfg)
    if not Drawing or not Drawing.new then
        return
    end
    if not self._fov then
        local c = Drawing.new("Circle")
        c.Thickness = 1.5
        c.Filled = false
        c.NumSides = 48
        c.Color = Color3.fromRGB(44, 120, 224)
        c.Visible = false
        self._fov = c
    end
    local cam = workspace.CurrentCamera
    if not cfg.drawFov or not cam then
        self._fov.Visible = false
        return
    end
    self._fov.Position = cam.ViewportSize * 0.5
    self._fov.Radius = self.app.aimUtil.fovRadiusPx(cfg.fov)
    self._fov.Visible = self._fov.Radius > 2
end

function Ragebot:stop()
    local rs = self.app.services.RunService
    pcall(function()
        rs:UnbindFromRenderStep(self._renderName)
    end)
    self._render = nil
    if self._hb then
        self._hb:Disconnect()
        self._hb = nil
    end
    if self._fov then
        self._fov.Visible = false
    end
    if self._camera then
        self._camera:restore()
    end
end

function Ragebot:sync()
    if self:_cfg().enabled then
        self:start()
    else
        self:stop()
    end
end

function Ragebot:start()
    self:stop()
    local rs = self.app.services.RunService
    local TargetSelect = self.app.targetSelect
    local CombatInput = self.app.combatInput or self.app.inputAssist
    local camMod = self:_cameraMod()
    local cfg0 = self:_cfg()
    if cfg0.thirdPerson ~= false then
        camMod:start(cfg0)
    end

    rs:BindToRenderStep(self._renderName, Enum.RenderPriority.Last.Value - 1, function()
        if not self:_alive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg.enabled then
            return
        end
        self:_drawFov(cfg)

        local _, aimPos, aimPart = TargetSelect.pickBest(self.app, { cfg = cfg })
        if aimPart then
            local AimSolve = self.app.import("Games/BloxStrike/Core/AimSolve.lua")
            aimPos = AimSolve.partWorldPos(aimPart) or aimPos
        end
        if cfg.thirdPerson ~= false then
            camMod:apply(cfg, aimPos)
        elseif aimPos then
            local AimSolve = self.app.import("Games/BloxStrike/Core/AimSolve.lua")
            local CharacterUtil = self.app.import("Games/BloxStrike/Core/CharacterUtil.lua")
            local hrp = CharacterUtil.localCharacter(self.app.localPlayer)
            hrp = hrp and hrp:FindFirstChild("HumanoidRootPart")
            AimSolve.aimWorldPoint(aimPos, AimSolve.eyeFromCharacter(hrp))
        end

        if not aimPos or not CombatInput.shouldRageFire(cfg) then
            return
        end
        if CombatInput.canFireInRound and not CombatInput.canFireInRound() then
            return
        end
        local rate = math.clamp(tonumber(cfg.fireRate) or 12, 4, 24)
        local now = os.clock()
        if now - self._lastShot < 1 / rate then
            return
        end
        self._lastShot = now
        local AimSolve = self.app.import("Games/BloxStrike/Core/AimSolve.lua")
        AimSolve.aimWorldPoint(aimPos)
        CombatInput.requestFire(self.app.gameApi)
    end)
end

return Ragebot