local SilentAim = {}
SilentAim.__index = SilentAim

local MAX_DEPTH = 6
local SILENT_ACCENT = Color3.fromRGB(70, 175, 255)

local function keyIsDirection(kn)
    return kn:find("dir", 1, true)
        or kn:find("aim", 1, true)
        or kn:find("look", 1, true)
        or kn == "velocity"
        or kn:find("vel", 1, true)
end

local function keyIsOrigin(kn)
    return kn:find("orig", 1, true)
        or kn:find("muzz", 1, true)
        or kn == "start"
        or kn:find("from", 1, true)
        or kn == "position"
        or kn:find("pos", 1, true)
end

local function keyIsHit(kn)
    return kn:find("hit", 1, true)
        or kn:find("impact", 1, true)
        or kn == "end"
        or kn:find("point", 1, true)
        or kn:find("target", 1, true)
end

local function keyIsCFrame(kn)
    return kn == "cframe" or kn:find("cf", 1, true) or kn:find("rot", 1, true)
end

local function keyIsAimAngle(kn)
    return kn == "yaw" or kn == "pitch" or kn == "y" or kn == "p" or kn == "ry" or kn == "rx"
end

local function yawPitchFromOrigin(origin, targetPos)
    if typeof(origin) ~= "Vector3" or typeof(targetPos) ~= "Vector3" then
        return 0, 0
    end
    local delta = targetPos - origin
    if delta.Magnitude < 0.01 then
        return 0, 0
    end
    local d = delta.Unit
    local pitch = math.asin(math.clamp(d.Y, -1, 1))
    local yaw = math.atan2(-d.X, -d.Z)
    return yaw, pitch
end

function SilentAim.new(app)
    return setmetatable({
        app = app,
        _hooked = false,
        _oldNamecall = nil,
        _weaponFire = nil,
        _stickyTarget = nil,
        _stickyNeedRelease = false,
        _active = false,
        DrawingUtil = nil,
        _fovRing = nil,
        _vizConn = nil,
        _vizHasTarget = false,
        _patchPart = nil,
        _patchModel = nil,
        _directHooked = false,
        _skipRayHook = false,
        _inVizTick = false,
        _inTargetPick = false,
        _hookBusy = false,
        _rayHooks = false,
        _rayOld = {},
        _hookGen = 0,
        _remoteHooked = false,
        _fireOld = nil,
        _lastWeaponFireAt = nil,
        _hookRemote = nil,
        _fireWinConn = nil,
        _gameNcHooked = false,
        _oldGameNamecall = nil,
        _lookRemote = nil,
        _cachePos = nil,
        _cacheModel = nil,
        _cachePart = nil,
    }, SilentAim)
end

function SilentAim:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function SilentAim:_cfg()
    return self.app.config and self.app.config.combat
end

function SilentAim:_ensureFovRing()
    if self._fovRing then
        return self._fovRing
    end
    if not self.app.import then
        return nil
    end
    local FovRing = self.app.import("Games/Dropzone/Core/FovRing.lua")
    self._fovRing = FovRing.new(self.app, "HiveLineDzFovSilent", SILENT_ACCENT)
    return self._fovRing
end

function SilentAim:_destroyVisuals()
    if self._fovRing then
        self._fovRing:destroy()
        self._fovRing = nil
    end
end

function SilentAim:_drawFovRing()
    local cfg = self:_cfg()
    local ring = self:_ensureFovRing()
    if not cfg or cfg.silentAim ~= true or cfg.silentShowFov == false then
        if ring then
            ring:hide()
        end
        return
    end

    local camera = self.app.services.Workspace.CurrentCamera
    if not ring or not camera then
        return
    end

    local color
    if self._vizHasTarget then
        color = Color3.fromRGB(255, 210, 60)
    else
        color = SILENT_ACCENT
    end
    ring:update(camera, tonumber(cfg.silentFov) or 120, color, true)
end

function SilentAim:_vizTick()
    if not self:_alive() or not self._active then
        return
    end
    local cfg = self:_cfg()
    if not cfg or cfg.silentAim ~= true then
        self:_destroyVisuals()
        return
    end
    if cfg.silentShowFov == false then
        self._vizHasTarget = false
        return
    end

    self._inVizTick = true
    local okViz, errViz = pcall(function()
        local camera = self.app.services.Workspace.CurrentCamera
        local myRoot = self.app.player:root()
        if camera and myRoot then
            local model = self:_pickTarget(cfg, camera, myRoot, self:_myTeamId(), true)
            self._vizHasTarget = model ~= nil
        else
            self._vizHasTarget = false
        end
        self:_drawFovRing()
    end)
    self._inVizTick = false
    if not okViz then
        error(errViz)
    end
end

function SilentAim:_myTeamId()
    local lp = self.app.services.Players.LocalPlayer
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if not lp or not live then
        return nil
    end
    local me = live:FindFirstChild(lp.Name)
    if me then
        return me:GetAttribute("TeamId")
    end
    return nil
end

function SilentAim:_aimPart(model, partName)
    partName = partName or "Head"
    local part = model:FindFirstChild(partName)
    if part and part:IsA("BasePart") then
        return part
    end
    if partName ~= "Head" then
        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            return head
        end
    end
    return model:FindFirstChild("HumanoidRootPart")
end

function SilentAim:_isVisible(camera, fromPos, targetModel, aimPart)
    if not camera or not aimPart or not targetModel then
        return false
    end
    local origin = fromPos or camera.CFrame.Position
    local target = aimPart.Position
    local delta = target - origin
    if delta.Magnitude < 0.05 then
        return true
    end

    local lp = self.app.services.Players.LocalPlayer
    local myChar = lp and lp.Character
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    local myLive = live and lp and live:FindFirstChild(lp.Name)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = {}
    if myChar then
        filter[#filter + 1] = myChar
    end
    if myLive and myLive ~= myChar then
        filter[#filter + 1] = myLive
    end
    params.FilterDescendantsInstances = filter
    params.IgnoreWater = true

    self._skipRayHook = true
    local okRay, result = pcall(function()
        return self.app.services.Workspace:Raycast(origin, delta.Unit * (delta.Magnitude + 1.5), params)
    end)
    self._skipRayHook = false
    if not okRay or not result or not result.Instance then
        return true
    end
    if result.Instance:IsDescendantOf(targetModel) then
        return true
    end
    return (result.Position - target).Magnitude <= 3.5
end

function SilentAim:_targetAlive(model)
    if not model or not model.Parent then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        return false
    end
    return model:FindFirstChild("HumanoidRootPart") ~= nil
end

function SilentAim:_stickyAllowed(model, cfg, myTeam)
    if not self:_targetAlive(model) then
        return false
    end
    local lp = self.app.services.Players.LocalPlayer
    if lp and model.Name == lp.Name then
        return false
    end
    if cfg.aimTeamCheck ~= false and myTeam ~= nil then
        local tid = model:GetAttribute("TeamId")
        if tid ~= nil and tid == myTeam then
            return false
        end
    end
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if live and model.Parent ~= live then
        return false
    end
    return true
end

function SilentAim:_pickTarget(cfg, camera, myRoot, myTeam, forViz)
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    local lp = self.app.services.Players.LocalPlayer
    if not live or not camera or not myRoot or not lp then
        return nil
    end
    local fov = tonumber(cfg.silentFov) or tonumber(cfg.aimFov) or 120
    local partName = cfg.silentPart or "Head"
    local needVis = false
    if forViz ~= true then
        needVis = cfg.silentVisibleOnly
        if needVis == nil then
            needVis = cfg.aimVisibleOnly == true
        end
    end

    local best, bestScore = nil, fov + 1
    local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
    local camPos = camera.CFrame.Position

    for _, model in ipairs(live:GetChildren()) do
        if model:IsA("Model") and model.Name ~= lp.Name then
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hrp = model:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local teamOk = true
                if cfg.aimTeamCheck ~= false and myTeam ~= nil then
                    local tid = model:GetAttribute("TeamId")
                    if tid ~= nil and tid == myTeam then
                        teamOk = false
                    end
                end
                if teamOk then
                    local part = self:_aimPart(model, partName)
                    if part then
                        local v, onScreen = camera:WorldToViewportPoint(part.Position)
                        if onScreen and v.Z > 0 then
                            local screen = Vector2.new(v.X, v.Y)
                            local dist = (screen - center).Magnitude
                            if dist <= fov and dist < bestScore then
                                if not (needVis and not self:_isVisible(camera, camPos, model, part)) then
                                    bestScore = dist
                                    best = model
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

function SilentAim:_resolveTarget(cfg, camera, myRoot, myTeam)
    local useSticky = cfg.silentSticky == true
    if useSticky then
        if self._stickyNeedRelease and not self:_firing() then
            self._stickyNeedRelease = false
        end
        if self._stickyNeedRelease then
            return nil
        end
        if self._stickyTarget and self:_stickyAllowed(self._stickyTarget, cfg, myTeam) then
            return self._stickyTarget
        end
        if self._stickyTarget then
            self._stickyTarget = nil
            self._stickyNeedRelease = true
            return nil
        end
        local picked = self:_pickTarget(cfg, camera, myRoot, myTeam)
        if picked then
            self._stickyTarget = picked
        end
        return picked
    end
    self._stickyTarget = nil
    self._stickyNeedRelease = false
    return self:_pickTarget(cfg, camera, myRoot, myTeam)
end

function SilentAim:_targetAimPoint(cfg)
    local camera = self.app.services.Workspace.CurrentCamera
    local myRoot = self.app.player:root()
    if not camera or not myRoot then
        return nil, nil
    end
    local cfgCombat = self:_cfg()
    if not cfgCombat then
        return nil, nil
    end
    self._inTargetPick = true
    local okPick, model = pcall(function()
        return self:_resolveTarget(cfgCombat, camera, myRoot, self:_myTeamId())
    end)
    self._inTargetPick = false
    if not okPick or not model then
        return nil, nil
    end
    local partName = cfgCombat.silentPart or "Head"
    local part = self:_aimPart(model, partName)
    if not part then
        return nil, nil
    end
    self._patchModel = model
    self._patchPart = part
    return part.Position, model, part
end

function SilentAim:_aimPointAt(origin, cfg)
    local targetPos, model, part = self:_targetAimPoint(cfg)
    if not targetPos or not model then
        return nil
    end
    if cfg.silentBallistics ~= false and self.app.gameApi and typeof(origin) == "Vector3" then
        local api = self.app.gameApi
        local hrp = model:FindFirstChild("HumanoidRootPart")
        local vel = hrp and hrp.AssemblyLinearVelocity or Vector3.zero
        local predicted = api:predictAimPoint(origin, targetPos, vel, api:getEquippedWeaponId())
        if typeof(predicted) == "Vector3" then
            return predicted
        end
    end
    return targetPos
end

function SilentAim:_mouseHeld()
    local services = self.app and self.app.services
    return services and services.mousePressed and services.mousePressed(Enum.UserInputType.MouseButton1) or false
end

function SilentAim:_firing()
    if self._inVizTick then
        return false
    end
    return self:_mouseHeld()
end

function SilentAim:_markWeaponFire()
    self._lastWeaponFireAt = os.clock()
end

function SilentAim:_inWeaponFireWindow()
    local t = self._lastWeaponFireAt
    if t and (os.clock() - t) < 0.22 then
        return true
    end
    if self:_mouseHeld() and t and (os.clock() - t) < 0.45 then
        return true
    end
    return false
end

function SilentAim:_hasSilentTarget()
    if self:_aimCacheReady() then
        return true
    end
    local cfg = self:_cfg()
    if not cfg or cfg.silentAim ~= true then
        return false
    end
    return select(1, self:_targetAimPoint(cfg)) ~= nil
end

function SilentAim:_aimCacheReady()
    return typeof(self._cachePos) == "Vector3" and self._cachePart ~= nil
end

function SilentAim:_refreshAimCache()
    self._cachePos = nil
    self._cacheModel = nil
    self._cachePart = nil
    if not self._active or not self:_alive() then
        return
    end
    local cfg = self:_cfg()
    if not cfg or cfg.silentAim ~= true then
        return
    end
    local wantCache = cfg.silentWhileFiring == false or self:_mouseHeld()
    if not wantCache then
        return
    end
    self._inTargetPick = true
    local ok, pos, model, part = pcall(function()
        return self:_targetAimPoint(cfg)
    end)
    self._inTargetPick = false
    if ok and typeof(pos) == "Vector3" and part then
        self._cachePos = pos
        self._cacheModel = model
        self._cachePart = part
    end
end

-- WeaponFire remote only (never hijack interact / UI raycasts).
function SilentAim:_shouldPatchFireServer()
    if self._inVizTick or self._inTargetPick or self._hookBusy then
        return false
    end
    if not self._active or not self:_alive() then
        return false
    end
    local cfg = self:_cfg()
    if not cfg or cfg.silentAim ~= true then
        return false
    end
    if cfg.silentWhileFiring ~= false and not self:_mouseHeld() then
        return false
    end
    return self:_aimCacheReady()
end

function SilentAim:_shouldPatch()
    return self:_shouldPatchFireServer()
end

function SilentAim:_findOriginInValue(val, depth)
    if depth > MAX_DEPTH then
        return nil
    end
    if typeof(val) == "Vector3" then
        return val
    end
    if type(val) ~= "table" then
        return nil
    end
    for k, v in pairs(val) do
        local kn = string.lower(tostring(k))
        if typeof(v) == "Vector3" and keyIsOrigin(kn) then
            return v
        end
    end
    for _, v in pairs(val) do
        if type(v) == "table" then
            local inner = self:_findOriginInValue(v, depth + 1)
            if inner then
                return inner
            end
        end
    end
    return nil
end

function SilentAim:_directionTo(origin, targetPos, priorDir)
    local delta = targetPos - origin
    if delta.Magnitude < 0.01 then
        return priorDir
    end
    local unit = delta.Unit
    if typeof(priorDir) == "Vector3" then
        local mag = priorDir.Magnitude
        if mag > 1.5 then
            return unit * mag
        end
    end
    return unit
end

local function keyIsHitPart(kn)
    return kn:find("part", 1, true)
        or kn == "target"
        or kn:find("character", 1, true)
        or kn:find("victim", 1, true)
        or kn:find("player", 1, true)
end

function SilentAim:_patchValue(val, origin, targetPos, targetPart, targetModel, depth)
    if depth > MAX_DEPTH then
        return
    end
    if type(val) ~= "table" then
        return
    end

    local base = origin
    for k, v in pairs(val) do
        if typeof(v) == "Vector3" then
            local kn = string.lower(tostring(k))
            if keyIsOrigin(kn) and not base then
                base = v
            end
        end
    end
    if not base then
        base = origin
    end
    if not base or typeof(targetPos) ~= "Vector3" then
        return
    end

    local unitDir = self:_directionTo(base, targetPos, nil)

    local n = #val
    if n > 0 then
        for i = 1, n do
            self:_patchNode(val[i], base, targetPos, unitDir, targetPart, targetModel, depth + 1)
        end
    end

    for k, v in pairs(val) do
        if type(k) ~= "number" or k < 1 or k > n then
            self:_patchNode(v, base, targetPos, unitDir, targetPart, targetModel, depth + 1, k, val)
        end
    end
end

function SilentAim:_patchNode(v, base, targetPos, unitDir, targetPart, targetModel, depth, key, parent)
    if depth > MAX_DEPTH then
        return
    end
    if typeof(v) == "Vector3" then
        if type(key) == "string" then
            local kn = string.lower(key)
            if keyIsDirection(kn) and parent then
                parent[key] = self:_directionTo(base, targetPos, v)
            elseif keyIsHit(kn) and parent then
                parent[key] = targetPos
            elseif keyIsOrigin(kn) and not base and parent then
                base = v
            end
        end
        return
    end
    if type(v) == "number" and type(key) == "string" and parent and typeof(targetPos) == "Vector3" and typeof(base) == "Vector3" then
        local kn = string.lower(key)
        if keyIsAimAngle(kn) then
            local yaw, pitch = yawPitchFromOrigin(base, targetPos)
            local useDeg = math.abs(v) > 6.5
            if useDeg then
                yaw, pitch = math.deg(yaw), math.deg(pitch)
            end
            if kn == "yaw" or kn == "y" or kn == "ry" then
                parent[key] = yaw
            elseif kn == "pitch" or kn == "p" or kn == "rx" then
                parent[key] = pitch
            end
        end
        return
    end
    if typeof(v) == "CFrame" and type(key) == "string" and parent then
        local kn = string.lower(key)
        if keyIsCFrame(kn) or keyIsDirection(kn) then
            parent[key] = CFrame.lookAt(base, targetPos)
        end
        return
    end
    if typeof(v) == "Instance" and type(key) == "string" and parent then
        local kn = string.lower(key)
        if keyIsHitPart(kn) then
            if targetPart and targetPart:IsA("BasePart") then
                parent[key] = targetPart
            elseif targetModel and targetModel:IsA("Model") then
                parent[key] = targetModel
            end
        end
        return
    end
    if type(v) == "table" then
        self:_patchValue(v, base, targetPos, targetPart, targetModel, depth)
    end
end

function SilentAim:_patchFireArgs(args)
    local cfg = self:_cfg()
    if not cfg then
        return args
    end

    if self:_aimCacheReady() then
        self._patchModel = self._cacheModel
        self._patchPart = self._cachePart
    end

    local camera = self.app.services.Workspace.CurrentCamera
    local api = self.app.gameApi
    local fallbackOrigin = (api and api:muzzleOrigin(camera)) or (camera and camera.CFrame.Position)
    local cachedAim = self._cachePos

    if #args >= 2 and typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
        local origin = args[1]
        local aim = cachedAim or self:_aimPointAt(origin, cfg) or self:_aimPointAt(fallbackOrigin, cfg)
        if aim then
            args[2] = self:_directionTo(origin, aim, args[2])
        end
    end

    for i = 1, #args do
        local a = args[i]
        local origin = self:_findOriginInValue(a, 0) or fallbackOrigin
        local targetPos = cachedAim or self:_aimPointAt(origin, cfg)
        if not targetPos then
            targetPos = self:_aimPointAt(fallbackOrigin, cfg)
            origin = fallbackOrigin
        end
        if targetPos and origin then
            local part = self._patchPart
            local model = self._patchModel
            if type(a) == "table" then
                self:_patchValue(a, origin, targetPos, part, model, 0)
            elseif typeof(a) == "Vector3" and i >= 2 then
                args[i] = self:_directionTo(origin, targetPos, a)
            end
        end
    end
    return args
end

function SilentAim:_rayFromWeapon(origin)
    if typeof(origin) ~= "Vector3" then
        return false
    end
    local camera = self.app.services.Workspace.CurrentCamera
    local api = self.app.gameApi
    local muzzle = api and api:muzzleOrigin(camera)
    if muzzle and (origin - muzzle).Magnitude <= 14 then
        return true
    end
    if camera and (origin - camera.CFrame.Position).Magnitude <= 1.5 and self:_mouseHeld() then
        return true
    end
    return false
end

function SilentAim:_patchRaycastArgs(args)
    if typeof(args[1]) ~= "Vector3" or typeof(args[2]) ~= "Vector3" then
        return args
    end
    local origin = args[1]
    if not self:_rayFromWeapon(origin) then
        return args
    end
    local cfg = self:_cfg()
    if not cfg then
        return args
    end
    local aim = self._cachePos or self:_aimPointAt(origin, cfg)
    if not aim then
        return args
    end
    args[2] = self:_directionTo(origin, aim, args[2])
    return args
end

function SilentAim:_shouldPatchRay()
    if self._skipRayHook or self._inVizTick or self._inTargetPick or self._hookBusy then
        return false
    end
    local cfg = self:_cfg()
    if not cfg or cfg.silentRaycast == false or cfg.silentAim ~= true then
        return false
    end
    if not self._active or not self:_alive() then
        return false
    end
    if not self:_mouseHeld() then
        return false
    end
    if not self:_inWeaponFireWindow() then
        return false
    end
    return self:_aimCacheReady()
end

function SilentAim:_ensureRemote()
    if self._weaponFire and self._weaponFire.Parent then
        return self._weaponFire
    end
    local api = self.app.gameApi
    self._weaponFire = api and api:remote("WeaponFire")
    if not self._weaponFire then
        local rs = self.app.services.ReplicatedStorage
        local rem = rs:FindFirstChild("WeaponFire", true)
        if rem and (rem:IsA("RemoteEvent") or rem:IsA("UnreliableRemoteEvent")) then
            self._weaponFire = rem
        end
    end
    return self._weaponFire
end

function SilentAim:_ensureLookRemote()
    if self._lookRemote and self._lookRemote.Parent then
        return self._lookRemote
    end
    local api = self.app.gameApi
    self._lookRemote = api and api:remote("LookUpdate")
    return self._lookRemote
end

function SilentAim:_patchLookArgs(args)
    if not self:_aimCacheReady() then
        return args
    end
    local camera = self.app.services.Workspace.CurrentCamera
    local origin = camera and camera.CFrame.Position
    if not origin then
        return args
    end
    local targetPos = self._cachePos
    local part = self._cachePart
    local model = self._cacheModel
    for i = 1, #args do
        local a = args[i]
        if type(a) == "table" then
            self:_patchValue(a, origin, targetPos, part, model, 0)
        end
    end
    return args
end

function SilentAim:_isWeaponFireRemote(obj)
    if not obj or typeof(obj) ~= "Instance" then
        return false
    end
    if not (obj:IsA("RemoteEvent") or obj:IsA("UnreliableRemoteEvent")) then
        return false
    end
    if obj.Name == "WeaponFire" then
        return true
    end
    local remote = self:_ensureRemote()
    if remote and obj == remote then
        return true
    end
    local ok, full = pcall(function()
        return obj:GetFullName()
    end)
    return ok and type(full) == "string" and full:find("WeaponFire", 1, true) ~= nil
end

function SilentAim:_namecallIsFire(method)
    local m = string.lower(tostring(method or ""))
    return m == "fireserver"
end

function SilentAim:_patchCastArgs(args)
    return self:_patchRaycastArgs(args)
end

function SilentAim:_unhookRemoteDirect()
    if self._fireOld and type(restorefunction) == "function" then
        pcall(restorefunction, self._fireOld)
    end
    self._fireOld = nil
    self._directHooked = false
end

function SilentAim:_hookRemoteDirect()
    if self._directHooked then
        return
    end
    local remote = self:_ensureRemote()
    if not remote or type(hookfunction) ~= "function" then
        return
    end
    local selfRef = self
    local ok, ref = pcall(function()
        return remote.FireServer
    end)
    if not ok or type(ref) ~= "function" then
        return
    end
    local oldFn
    local hookOk = pcall(function()
        oldFn = hookfunction(ref, function(...)
            if selfRef:_shouldPatchFireServer() then
                selfRef:_markWeaponFire()
                local args = { ... }
                selfRef:_patchFireArgs(args)
                return oldFn(table.unpack(args))
            end
            return oldFn(...)
        end)
    end)
    if hookOk and oldFn then
        self._fireOld = oldFn
        self._directHooked = true
    end
end

function SilentAim:_installGameNamecallHook()
    if self._gameNcHooked or type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        return
    end
    local fireRem = self:_ensureRemote()
    if not fireRem then
        return
    end
    local lookRem = self:_ensureLookRemote()
    local selfRef = self
    local gen = self._hookGen
    local oldFn
    oldFn = hookmetamethod(game, "__namecall", function(obj, ...)
        if gen ~= selfRef._hookGen then
            return oldFn(obj, ...)
        end
        if getnamecallmethod() ~= "FireServer" then
            return oldFn(obj, ...)
        end
        if obj == fireRem then
            if not selfRef._active or not selfRef:_alive() then
                return oldFn(obj, ...)
            end
            if not selfRef:_shouldPatchFireServer() then
                return oldFn(obj, ...)
            end
            selfRef._markWeaponFire()
            local args = { ... }
            selfRef:_patchFireArgs(args)
            return oldFn(obj, table.unpack(args))
        end
        if lookRem and obj == lookRem and selfRef._active and selfRef:_mouseHeld() and selfRef:_aimCacheReady() then
            local args = { ... }
            selfRef:_patchLookArgs(args)
            return oldFn(obj, table.unpack(args))
        end
        return oldFn(obj, ...)
    end)
    self._oldGameNamecall = oldFn
    self._gameNcHooked = true
end

function SilentAim:_installRemoteNamecallHook()
    if self._remoteHooked or type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        return
    end
    local remote = self:_ensureRemote()
    if not remote then
        return
    end
    self._hookRemote = remote
    local selfRef = self
    local gen = self._hookGen
    local oldFn
    oldFn = hookmetamethod(remote, "__namecall", function(obj, ...)
        if gen ~= selfRef._hookGen or not selfRef._active or not selfRef:_alive() then
            return oldFn(obj, ...)
        end
        if not selfRef:_namecallIsFire(getnamecallmethod()) then
            return oldFn(obj, ...)
        end
        if not selfRef:_shouldPatchFireServer() then
            return oldFn(obj, ...)
        end
        selfRef:_markWeaponFire()
        local args = { ... }
        selfRef:_patchFireArgs(args)
        return oldFn(obj, table.unpack(args))
    end)
    self._oldNamecall = oldFn
    self._remoteHooked = true
end

function SilentAim:_syncRayHooks()
    local cfg = self:_cfg()
    if self._active and cfg and cfg.silentRaycast ~= false then
        self:_installRayHooks()
    else
        self:_removeRayHooks()
    end
end

function SilentAim:_bindFireWindowInput()
    if self._fireWinConn then
        return
    end
    local uis = self.app.services and self.app.services.inputService and self.app.services.inputService()
    if not uis then
        return
    end
    self._fireWinConn = uis.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed or not self:_alive() or not self._active then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            self:_markWeaponFire()
        end
    end)
end

function SilentAim:_unbindFireWindowInput()
    if self._fireWinConn then
        self._fireWinConn:Disconnect()
        self._fireWinConn = nil
    end
end

function SilentAim:_installRayHooks()
    if self._rayHooks or type(hookfunction) ~= "function" then
        return
    end
    local ws = self.app.services.Workspace
    local selfRef = self
    local gen = self._hookGen
    for _, methodName in ipairs({ "Raycast", "Blockcast", "Spherecast" }) do
        local ref = ws[methodName]
        if type(ref) == "function" and not self._rayOld[methodName] then
            local oldFn
            local ok = pcall(function()
                oldFn = hookfunction(ref, function(...)
                    if checkcaller and checkcaller() then
                        return oldFn(...)
                    end
                    if gen ~= selfRef._hookGen or not selfRef._active then
                        return oldFn(...)
                    end
                    if selfRef._skipRayHook or selfRef._inVizTick or selfRef._inTargetPick or selfRef._hookBusy then
                        return oldFn(...)
                    end
                    if not selfRef:_shouldPatchRay() then
                        return oldFn(...)
                    end
                    selfRef._hookBusy = true
                    local args = { ... }
                    args = selfRef:_patchCastArgs(args)
                    selfRef._hookBusy = false
                    return oldFn(table.unpack(args))
                end)
            end)
            if ok and oldFn then
                self._rayOld[methodName] = oldFn
            end
        end
    end
    self._rayHooks = next(self._rayOld) ~= nil
end

function SilentAim:_removeRayHooks()
    if type(restorefunction) ~= "function" then
        self._rayOld = {}
        self._rayHooks = false
        return
    end
    for _, old in pairs(self._rayOld) do
        pcall(restorefunction, old)
    end
    self._rayOld = {}
    self._rayHooks = false
end

function SilentAim:_installHook()
    if self._hooked then
        self:_syncRayHooks()
        return true
    end
    local remote = self:_ensureRemote()
    if not remote then
        warn("[HiveLine/Dropzone] SilentAim: WeaponFire remote not found")
        return false
    end

    self._hookGen += 1
    self:_hookRemoteDirect()
    self:_installGameNamecallHook()
    if not self._directHooked then
        self:_installRemoteNamecallHook()
    end
    if not self._directHooked and not self._remoteHooked and not self._gameNcHooked then
        warn("[HiveLine/Dropzone] SilentAim needs hookfunction or hookmetamethod (executor support)")
        return false
    end
    self._hooked = true
    self:_syncRayHooks()
    return true
end

function SilentAim:_removeHook()
    self._hookGen += 1
    if self._gameNcHooked and self._oldGameNamecall and type(hookmetamethod) == "function" then
        pcall(function()
            hookmetamethod(game, "__namecall", self._oldGameNamecall)
        end)
    end
    self._gameNcHooked = false
    self._oldGameNamecall = nil
    if self._remoteHooked and self._oldNamecall and self._hookRemote and type(hookmetamethod) == "function" then
        pcall(function()
            hookmetamethod(self._hookRemote, "__namecall", self._oldNamecall)
        end)
    end
    self._remoteHooked = false
    self._oldNamecall = nil
    self._hookRemote = nil
    self:_unhookRemoteDirect()
    self._hooked = false
    self:_removeRayHooks()
end

function SilentAim:start()
    self._active = true
    if not self._hooked then
        self:_installHook()
    else
        self:_hookRemoteDirect()
    end
    self:_ensureRemote()
    self:_bindFireWindowInput()
    if self._vizConn then
        return
    end
    local rs = self.app.services.RunService
    self._vizConn = rs.RenderStepped:Connect(function()
        local ok, err = pcall(function()
            self:_refreshAimCache()
            self:_vizTick()
        end)
        if not ok and not self._vizWarned then
            self._vizWarned = true
            warn("[HiveLine/Dropzone] SilentAim viz", err)
        end
    end)
end

function SilentAim:stop()
    self._active = false
    self._stickyTarget = nil
    self._stickyNeedRelease = false
    if self._vizConn then
        self._vizConn:Disconnect()
        self._vizConn = nil
    end
    self._vizHasTarget = false
    self:_destroyVisuals()
    self:_unbindFireWindowInput()
    self:_removeHook()
end

function SilentAim:sync()
    local cfg = self:_cfg()
    if cfg and cfg.silentAim == true then
        self:start()
        self:_syncRayHooks()
    else
        self:stop()
    end
end

return SilentAim