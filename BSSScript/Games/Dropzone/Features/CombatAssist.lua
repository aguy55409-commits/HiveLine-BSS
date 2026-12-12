local CombatAssist = {}
CombatAssist.__index = CombatAssist

local ACCENT = Color3.fromRGB(80, 180, 90)
local BIND_NAME = "HiveLineDzAim"

local function mouseMoveRel(dx, dy)
    if typeof(mousemoverel) == "function" then
        pcall(mousemoverel, dx, dy)
        return true
    end
    if typeof(MouseMoveRel) == "function" then
        pcall(MouseMoveRel, dx, dy)
        return true
    end
    return false
end

local function resolveKeyCode(name)
    if not name or name == "" or name == "None" then
        return nil
    end
    local ok, key = pcall(function()
        return Enum.KeyCode[name]
    end)
    if ok and key then
        return key
    end
    return nil
end

function CombatAssist.new(app)
    return setmetatable({
        app = app,
        DrawingUtil = nil,
        _conn = nil,
        _bound = false,
        _inputConns = {},
        _fov = nil,
        _targetModel = nil,
        _stickyTarget = nil,
        _stickyNeedRelease = false,
        _aimToggleOn = false,
    }, CombatAssist)
end

function CombatAssist:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function CombatAssist:_du()
    if self.DrawingUtil then
        return self.DrawingUtil
    end
    if self.app.import then
        self.DrawingUtil = self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return self.DrawingUtil
end

function CombatAssist:_ensureFov()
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
        Color = ACCENT,
        Transparency = 0.78,
    })
    if self._fovGlow then
        self._fovGlow.Filled = true
    end
    self._fov = du.circle({
        Radius = 80,
        Thickness = 3.2,
        Color = ACCENT,
        Transparency = 0,
    })
    return self._fov
end

function CombatAssist:_destroyVisuals()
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

function CombatAssist:_myTeamId()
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

function CombatAssist:_aimPart(model, partName)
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

function CombatAssist:_isVisible(camera, fromPos, targetModel, aimPart)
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

function CombatAssist:_pickTarget(cfg, camera, myRoot, myTeam)
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    local lp = self.app.services.Players.LocalPlayer
    if not live or not camera or not myRoot or not lp then
        return nil
    end
    local fov = cfg.aimFov or 120
    local best, bestScore = nil, fov + 1
    local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
    local camPos = camera.CFrame.Position
    local needVis = cfg.aimVisibleOnly == true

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
                    local part = self:_aimPart(model, cfg.aimPart)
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

function CombatAssist:_targetAlive(model)
    if not model or not model.Parent then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        return false
    end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    return hrp ~= nil
end

function CombatAssist:_stickyAllowed(model, cfg, myTeam)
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

function CombatAssist:_resolveTarget(cfg, camera, myRoot, myTeam)
    if cfg.aimSticky == true then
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

function CombatAssist:_keyIsDown(cfg)
    local name = cfg.aimKey
    if not name or name == "None" then
        return true
    end
    local uis = self.app.services.UserInputService
    if not uis then
        return true
    end
    if name == "MouseButton2" then
        return uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end
    if name == "MouseButton1" then
        return uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    end
    if name == "MouseButton3" then
        return uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)
    end
    local key = resolveKeyCode(name)
    if key then
        return uis:IsKeyDown(key)
    end
    return true
end

function CombatAssist:_aimWanted(cfg)
    if cfg.aimlock ~= true then
        return false
    end
    local mode = cfg.aimKeyMode or "Hold"
    local name = cfg.aimKey
    if not name or name == "None" then
        return true
    end
    if mode == "Toggle" then
        return self._aimToggleOn == true
    end
    return self:_keyIsDown(cfg)
end

function CombatAssist:_applyAim(cfg, dt, camera, target)
    if not camera or not target then
        return
    end
    local part = self:_aimPart(target, cfg.aimPart)
    if not part then
        return
    end
    if cfg.aimVisibleOnly == true and not self:_isVisible(camera, camera.CFrame.Position, target, part) then
        return
    end

    -- aimSmooth: 0 = hard 1-lock, 1 = max smoothing
    local smoothAmt = math.clamp(tonumber(cfg.aimSmooth) or 0.65, 0, 1)
    local screen, onScreen = camera:WorldToViewportPoint(part.Position)
    local goal = CFrame.lookAt(camera.CFrame.Position, part.Position)

    if smoothAmt <= 0 then
        if onScreen and screen.Z > 0 then
            local vs = camera.ViewportSize
            local dx = screen.X - vs.X * 0.5
            local dy = screen.Y - vs.Y * 0.5
            if mouseMoveRel(dx, dy) then
                return
            end
        end
        pcall(function()
            camera.CFrame = goal
        end)
        return
    end

    local strength = 1 - smoothAmt
    if onScreen and screen.Z > 0 then
        local vs = camera.ViewportSize
        local dx = screen.X - vs.X * 0.5
        local dy = screen.Y - vs.Y * 0.5
        local sens = 0.12 + strength * 0.88
        if mouseMoveRel(dx * sens, dy * sens) then
            return
        end
    end

    local alpha = 1 - math.pow(1 - strength, math.clamp(dt * 60, 0.1, 4))
    pcall(function()
        camera.CFrame = camera.CFrame:Lerp(goal, alpha)
    end)
end

function CombatAssist:_drawFov(cfg, camera, active)
    if cfg.aimShowFov == false or cfg.aimlock ~= true then
        if self._fov then
            self._fov.Visible = false
        end
        if self._fovGlow then
            self._fovGlow.Visible = false
        end
        return
    end
    local circle = self:_ensureFov()
    if not circle or not camera then
        return
    end
    local vs = camera.ViewportSize
    local center = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    local radius = cfg.aimFov or 120
    circle.Position = center
    circle.Radius = radius
    circle.Thickness = 3.2
    circle.Transparency = 0

    local color
    if not active then
        color = Color3.fromRGB(170, 175, 195)
    elseif self._targetModel then
        color = Color3.fromRGB(255, 65, 65)
    else
        color = Color3.fromRGB(90, 225, 115)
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

function CombatAssist:_tick(dt)
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.combat
    if not cfg or cfg.aimlock ~= true then
        self._targetModel = nil
        self._stickyTarget = nil
        self._stickyNeedRelease = false
        if self._fov then
            self._fov.Visible = false
        end
        return
    end

    local camera = self.app.services.Workspace.CurrentCamera
    local myRoot = self.app.player:root()
    local aimActive = self:_aimWanted(cfg)

    if aimActive then
        local myTeam = self:_myTeamId()
        self._targetModel = self:_resolveTarget(cfg, camera, myRoot, myTeam)
        if self._targetModel then
            self:_applyAim(cfg, dt, camera, self._targetModel)
        end
        self:_drawFov(cfg, camera, true)
    else
        self._targetModel = nil
        self._stickyTarget = nil
        self._stickyNeedRelease = false
        self:_drawFov(cfg, camera, false)
    end
end

function CombatAssist:_bindInputs()
    for _, c in ipairs(self._inputConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._inputConns = {}
    local uis = self.app.services.UserInputService
    if not uis then
        return
    end
    self._inputConns[#self._inputConns + 1] = uis.InputBegan:Connect(function(input, gp)
        if gp or not self:_alive() then
            return
        end
        local cfg = self.app.config.combat
        if not cfg or (cfg.aimKeyMode or "Hold") ~= "Toggle" then
            return
        end
        local name = cfg.aimKey
        if not name or name == "None" then
            return
        end
        local hit = false
        if input.UserInputType == Enum.UserInputType.Keyboard and resolveKeyCode(name) == input.KeyCode then
            hit = true
        elseif name == "MouseButton2" and input.UserInputType == Enum.UserInputType.MouseButton2 then
            hit = true
        elseif name == "MouseButton3" and input.UserInputType == Enum.UserInputType.MouseButton3 then
            hit = true
        end
        if hit then
            self._aimToggleOn = not self._aimToggleOn
        end
    end)
end

function CombatAssist:start()
    self:stop()
    self:_bindInputs()
    local rs = self.app.services.RunService
    local function step(dt)
        if not self:_alive() then
            return
        end
        local ok, err = pcall(function()
            self:_tick(dt)
        end)
        if not ok then
            warn("[HiveLine/Dropzone] CombatAssist", err)
        end
    end
    local priority = (Enum.RenderPriority.Camera.Value or 200) + 25
    pcall(function()
        rs:BindToRenderStep(BIND_NAME, priority, step)
        self._bound = true
    end)
    if not self._bound then
        self._conn = rs.RenderStepped:Connect(step)
    end
end

function CombatAssist:stop()
    if self._bound then
        pcall(function()
            self.app.services.RunService:UnbindFromRenderStep(BIND_NAME)
        end)
        self._bound = false
    end
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for _, c in ipairs(self._inputConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._inputConns = {}
    self._targetModel = nil
    self._stickyTarget = nil
    self._stickyNeedRelease = false
    self._aimToggleOn = false
    self:_destroyVisuals()
end

function CombatAssist:sync()
    local cfg = self.app.config.combat
    if cfg and cfg.aimlock then
        if not self._bound and not self._conn then
            self:start()
        else
            self:_bindInputs()
        end
    else
        self:stop()
    end
end

return CombatAssist
