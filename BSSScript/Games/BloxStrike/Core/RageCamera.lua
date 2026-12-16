local AimSolve = nil
local CharacterUtil = nil

local RageCamera = {}
RageCamera.__index = RageCamera

function RageCamera.new(app)
    return setmetatable({
        app = app,
        _active = false,
        _aimPos = nil,
        _cfg = nil,
        _origUpdate = nil,
        _cc = nil,
        _renderName = "HiveLineBloxStrikeCam",
    }, RageCamera)
end

local function charUtil(app)
    if not CharacterUtil then
        CharacterUtil = app.import("Games/BloxStrike/Core/CharacterUtil.lua")
    end
    return CharacterUtil
end

local function aimSolve(app)
    if not AimSolve then
        AimSolve = app.import("Games/BloxStrike/Core/AimSolve.lua")
    end
    return AimSolve
end

function RageCamera:_cameraController()
    if self._cc ~= nil then
        return self._cc or nil
    end
    local ok, mod = pcall(function()
        return require(self.app.services.ReplicatedStorage.Controllers.CameraController)
    end)
    self._cc = ok and mod or false
    return self._cc ~= false and self._cc or nil
end

function RageCamera:_applyAim()
    local aim = self._aimPos
    local lp = self.app.localPlayer
    local char = lp and charUtil(self.app).localCharacter(lp)
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not aim or not hrp then
        return
    end
    local AS = aimSolve(self.app)
    local eye = AS.eyeFromCharacter(hrp)
    AS.aimWorldPoint(aim, eye)
end

function RageCamera:setAim(cfg, aimWorldPos)
    self._cfg = cfg
    self._aimPos = aimWorldPos
end

function RageCamera:start(cfg)
    self:stop()
    self._cfg = cfg
    self._active = true

    local CC = self:_cameraController()
    local rs = self.app.services.RunService
    if CC then
        pcall(function()
            CC.setPerspective("ThirdPerson")
        end)
        if CC.updateCamera and not self._origUpdate then
            local inst = self
            self._origUpdate = CC.updateCamera
            CC.updateCamera = function(dt)
                if inst._active then
                    inst:_applyAim()
                end
                return inst._origUpdate(dt)
            end
        end
    end

    rs:BindToRenderStep(self._renderName, Enum.RenderPriority.Last.Value, function(dt)
        if not self._active then
            return
        end
        local CC2 = self:_cameraController()
        if CC2 and self._origUpdate then
            return
        end
        self:_applyScriptable(self._cfg or cfg, dt)
    end)
end

function RageCamera:_applyScriptable(cfg, _dt)
    local aim = self._aimPos
    local cam = workspace.CurrentCamera
    local lp = self.app.localPlayer
    local char = lp and charUtil(self.app).localCharacter(lp)
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not cam or not hrp or not aim then
        return
    end
    local AS = aimSolve(self.app)
    local eye = AS.fireOrigin(AS.eyeFromCharacter(hrp)) or AS.eyeFromCharacter(hrp)
    local dist = tonumber(cfg.thirdPersonDistance) or 5.75
    local shoulder = tonumber(cfg.thirdPersonShoulder) or 1.35
    local lookDir = (aim - eye)
    if lookDir.Magnitude < 0.05 then
        return
    end
    lookDir = lookDir.Unit
    local right = lookDir:Cross(Vector3.yAxis).Unit
    local camPos = eye - lookDir * dist + right * shoulder
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = CFrame.lookAt(camPos, aim)
    cam.FieldOfView = tonumber(cfg.thirdPersonFov) or 90
    AS.aimWorldPoint(aim, eye)
end

function RageCamera:stop()
    self._active = false
    self._aimPos = nil
    self._cfg = nil

    local rs = self.app.services.RunService
    pcall(function()
        rs:UnbindFromRenderStep(self._renderName)
    end)

    aimSolve(self.app).releaseLock()

    local CC = self:_cameraController()
    if CC and self._origUpdate then
        CC.updateCamera = self._origUpdate
        self._origUpdate = nil
    end
    if CC then
        pcall(function()
            CC.SetEnabled(true)
            CC.setPerspective("FirstPerson")
            CC.restoreGameplayAim()
            CC.resetForceLockOverride()
        end)
    end
end

function RageCamera:apply(cfg, aimWorldPos)
    if not self._active then
        self:start(cfg)
    end
    self:setAim(cfg, aimWorldPos)
    self:_applyAim()
end

function RageCamera:restore()
    self:stop()
end

return RageCamera