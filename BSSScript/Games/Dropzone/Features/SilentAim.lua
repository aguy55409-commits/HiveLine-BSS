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
        _fov = nil,
        _fovGlow = nil,
        _vizConn = nil,
        _vizHasTarget = false,
    }, SilentAim)
end

function SilentAim:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function SilentAim:_cfg()
    return self.app.config and self.app.config.combat
end

function SilentAim:_du()
    if self.DrawingUtil then
        return self.DrawingUtil
    end
    if self.app.import then
        self.DrawingUtil = self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return self.DrawingUtil
end

function SilentAim:_destroyVisuals()
    local du = self:_du()
    if self._fovGlow then
        if du then
            du.destroy(self._fovGlow)
        end
        self._fovGlow = nil
    end
    if self._fov then
        if du then
            du.destroy(self._fov)
        end
        self._fov = nil
    end
end

function SilentAim:_ensureFov()
    local du = self:_du()
    if not du or not du.available() then
        return nil
    end
    if self._fov then
        return self._fov
    end
    self._fovGlow = du.circle({
        Radius = 80,
        Thickness = 1,
        Color = SILENT_ACCENT,
        Transparency = 0.78,
    })
    if self._fovGlow then
        self._fovGlow.Filled = true
    end
    self._fov = du.circle({
        Radius = 80,
        Thickness = 3.2,
        Color = SILENT_ACCENT,
        Transparency = 0,
    })
    return self._fov
end

function SilentAim:_drawFovRing()
    local cfg = self:_cfg()
    if not cfg or cfg.silentAim ~= true or cfg.silentShowFov == false then
        if self._fov then
            self._fov.Visible = false
        end
        if self._fovGlow then
            self._fovGlow.Visible = false
        end
        return
    end

    local camera = self.app.services.Workspace.CurrentCamera
    local circle = self:_ensureFov()
    if not circle or not camera then
        return
    end

    local vs = camera.ViewportSize
    local center = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    local radius = tonumber(cfg.silentFov) or 120
    circle.Position = center
    circle.Radius = radius
    circle.Thickness = 3.2
    circle.Transparency = 0

    local color
    if self._vizHasTarget then
        color = Color3.fromRGB(255, 210, 60)
    else
        color = SILENT_ACCENT
    end
    circle.Color = color
    circle.Visible = true

    if self._fovGlow then
        self._fovGlow.Position = center
        self._fovGlow.Radius = radius
        self._fovGlow.Color = color
        self._fovGlow.Transparency = 0.72
        self._fovGlow.Visible = true
    end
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

    local camera = self.app.services.Workspace.CurrentCamera
    local myRoot = self.app.player:root()
    if camera and myRoot then
        local model = self:_pickTarget(cfg, camera, myRoot, self:_myTeamId())
        self._vizHasTarget = model ~= nil
    else
        self._vizHasTarget = false
    end
    self:_drawFovRing()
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

    local result = self.app.services.Workspace:Raycast(origin, delta.Unit * (delta.Magnitude + 1.5), params)
    if not result or not result.Instance then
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

function SilentAim:_pickTarget(cfg, camera, myRoot, myTeam)
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    local lp = self.app.services.Players.LocalPlayer
    if not live or not camera or not myRoot or not lp then
        return nil
    end
    local fov = tonumber(cfg.silentFov) or tonumber(cfg.aimFov) or 120
    local partName = cfg.silentPart or "Head"
    local needVis = cfg.silentVisibleOnly
    if needVis == nil then
        needVis = cfg.aimVisibleOnly == true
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
    local model = self:_resolveTarget(cfgCombat, camera, myRoot, self:_myTeamId())
    if not model then
        return nil, nil
    end
    local partName = cfgCombat.silentPart or "Head"
    local part = self:_aimPart(model, partName)
    if not part then
        return nil, nil
    end
    return part.Position, model
end

function SilentAim:_aimPointAt(origin, cfg)
    local targetPos, model = self:_targetAimPoint(cfg)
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

function SilentAim:_firing()
    local cfg = self:_cfg()
    if cfg and cfg.silentWhileFiring == false then
        return true
    end
    local uis = self.app.services.UserInputService
    if not uis then
        return true
    end
    return uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

function SilentAim:_shouldPatch()
    if not self._active or not self:_alive() then
        return false
    end
    local cfg = self:_cfg()
    if not cfg or cfg.silentAim ~= true then
        return false
    end
    if not self:_firing() then
        return false
    end
    local pos = select(1, self:_targetAimPoint(cfg))
    return pos ~= nil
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

function SilentAim:_patchValue(val, origin, targetPos, depth)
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
            self:_patchNode(val[i], base, targetPos, unitDir, depth + 1)
        end
    end

    for k, v in pairs(val) do
        if type(k) ~= "number" or k < 1 or k > n then
            self:_patchNode(v, base, targetPos, unitDir, depth + 1, k, val)
        end
    end
end

function SilentAim:_patchNode(v, base, targetPos, unitDir, depth, key, parent)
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
    if typeof(v) == "CFrame" and type(key) == "string" and parent then
        local kn = string.lower(key)
        if keyIsCFrame(kn) or keyIsDirection(kn) then
            parent[key] = CFrame.lookAt(base, targetPos)
        end
        return
    end
    if type(v) == "table" then
        self:_patchValue(v, base, targetPos, depth)
    end
end

function SilentAim:_patchFireArgs(args)
    local cfg = self:_cfg()
    if not cfg then
        return args
    end

    local camera = self.app.services.Workspace.CurrentCamera
    local api = self.app.gameApi
    local fallbackOrigin = (api and api:muzzleOrigin(camera)) or (camera and camera.CFrame.Position)

    if #args >= 2 and typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
        local origin = args[1]
        local aim = self:_aimPointAt(origin, cfg) or self:_aimPointAt(fallbackOrigin, cfg)
        if aim then
            args[2] = self:_directionTo(origin, aim, args[2])
        end
    end

    for i = 1, #args do
        local a = args[i]
        local origin = self:_findOriginInValue(a, 0) or fallbackOrigin
        local targetPos = self:_aimPointAt(origin, cfg)
        if not targetPos then
            targetPos = self:_aimPointAt(fallbackOrigin, cfg)
            origin = fallbackOrigin
        end
        if targetPos and origin then
            if type(a) == "table" then
                self:_patchValue(a, origin, targetPos, 0)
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
    if not camera then
        return false
    end
    local api = self.app.gameApi
    local muzzle = api and api:muzzleOrigin(camera)
    if muzzle and (origin - muzzle).Magnitude <= 40 then
        return true
    end
    if (origin - camera.CFrame.Position).Magnitude <= 40 then
        return true
    end
    local root = self.app.player:root()
    if root and (origin - root.Position).Magnitude <= 45 then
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
    local aim = self:_aimPointAt(origin, cfg)
    if not aim then
        return args
    end
    args[2] = self:_directionTo(origin, aim, args[2])
    return args
end

function SilentAim:_shouldPatchRay()
    local cfg = self:_cfg()
    if not cfg or cfg.silentRaycast == false then
        return false
    end
    return self:_shouldPatch()
end

function SilentAim:_ensureRemote()
    if self._weaponFire and self._weaponFire.Parent then
        return self._weaponFire
    end
    local api = self.app.gameApi
    self._weaponFire = api and api:remote("WeaponFire")
    return self._weaponFire
end

function SilentAim:_installHook()
    if self._hooked then
        return true
    end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        warn("[HiveLine/Dropzone] SilentAim needs hookmetamethod (executor support)")
        return false
    end
    local remote = self:_ensureRemote()
    if not remote then
        warn("[HiveLine/Dropzone] SilentAim: WeaponFire remote not found")
        return false
    end

    local selfRef = self
    local workspace = self.app.services.Workspace
    local old
    old = hookmetamethod(game, "__namecall", function(obj, ...)
        local method = getnamecallmethod()
        if selfRef._active and selfRef:_alive() then
            if method == "FireServer" and obj == remote and selfRef:_shouldPatch() then
                local args = { ... }
                selfRef:_patchFireArgs(args)
                return old(obj, table.unpack(args))
            end
            if method == "Raycast" and obj == workspace and selfRef:_shouldPatchRay() then
                local args = { ... }
                selfRef:_patchRaycastArgs(args)
                return old(obj, table.unpack(args))
            end
        end
        return old(obj, ...)
    end)
    self._oldNamecall = old
    self._hooked = true
    return true
end

function SilentAim:start()
    self._active = true
    if not self._hooked then
        self:_installHook()
    end
    if self._vizConn then
        return
    end
    local rs = self.app.services.RunService
    self._vizConn = rs.RenderStepped:Connect(function()
        local ok, err = pcall(function()
            self:_vizTick()
        end)
        if not ok then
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
end

function SilentAim:sync()
    local cfg = self:_cfg()
    if cfg and cfg.silentAim == true then
        self:start()
    else
        self:stop()
    end
end

return SilentAim