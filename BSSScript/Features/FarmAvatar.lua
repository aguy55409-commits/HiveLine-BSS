local FarmAvatar = {}
FarmAvatar.__index = FarmAvatar

local BOX_NAME = "HiveLine_ServerBox"
local DECOY_NAME = "HiveLine_LocalDecoy"
local BIND_NAME = "HiveLineFarmPresenceCam"
local GREEN = Color3.fromRGB(72, 220, 108)

function FarmAvatar.new(app)
    return setmetatable({
        app = app,
        _refs = {},
        _anchor = nil,
        _conn = nil,
        _decoy = nil,
        _savedCam = nil,
        _savedCamType = nil,
        _partState = {},
        _box = nil,
        _charConn = nil,
        _folder = nil,
        _bound = false,
    }, FarmAvatar)
end

function FarmAvatar:_cfg()
    local c = self.app.config.farmPresence
    if not c then
        return { enabled = true, localDecoy = true, greenBox = true, cameraOnDecoy = true }
    end
    return c
end

function FarmAvatar:active()
    return next(self._refs) ~= nil
end

function FarmAvatar:setAnchor(cf)
    if not cf then
        return
    end
    self._anchor = cf
    if self._decoy and self._decoy.Parent then
        pcall(function()
            self._decoy:PivotTo(cf)
        end)
    end
end

function FarmAvatar:_clientFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    local parent = workspace.CurrentCamera or workspace
    pcall(function()
        if gethui then
            parent = gethui()
        end
    end)
    local folder = Instance.new("Folder")
    folder.Name = "HiveLine_ClientFX"
    folder.Parent = parent
    self._folder = folder
    return folder
end

function FarmAvatar:_savePartState(part)
    if self._partState[part] then
        return
    end
    self._partState[part] = {
        Transparency = part.Transparency,
        Material = part.Material,
        Color = part.Color,
        CanCollide = part.CanCollide,
        LocalTransparencyModifier = part.LocalTransparencyModifier,
    }
end

function FarmAvatar:_forceHideLocal(char)
    if not char then
        return
    end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            self:_savePartState(inst)
            inst.LocalTransparencyModifier = 1
        elseif inst:IsA("Decal") or inst:IsA("Texture") then
            inst.Transparency = 1
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
            inst.Enabled = false
        end
    end
    if self._box and self._box.Parent then
        -- LTM hides for us only; keep Transparency low so others still see the box.
        self._box.LocalTransparencyModifier = 1
        self._box.Transparency = 0.08
    end
end

function FarmAvatar:_restoreCharacter(char)
    if self._box then
        pcall(function()
            self._box:Destroy()
        end)
        self._box = nil
    end

    for part, state in pairs(self._partState) do
        if part and part.Parent then
            part.Transparency = state.Transparency
            part.Material = state.Material
            part.Color = state.Color
            part.CanCollide = state.CanCollide
            part.LocalTransparencyModifier = state.LocalTransparencyModifier
        end
    end
    self._partState = {}

    if char then
        for _, inst in ipairs(char:GetDescendants()) do
            if inst:IsA("BasePart") and inst.Name == BOX_NAME then
                inst:Destroy()
            elseif inst:IsA("Decal") or inst:IsA("Texture") then
                if inst.Transparency >= 1 then
                    inst.Transparency = 0
                end
            elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
                inst.Enabled = true
            end
        end
    end
end

function FarmAvatar:_applyGreenBox(char, root)
    local cfg = self:_cfg()
    if not cfg.greenBox then
        return
    end

    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") and inst.Name ~= BOX_NAME then
            self:_savePartState(inst)
            if inst ~= root then
                inst.Transparency = 1
            end
        end
    end

    local old = char:FindFirstChild(BOX_NAME)
    if old then
        old:Destroy()
    end

    local box = Instance.new("Part")
    box.Name = BOX_NAME
    box.Size = Vector3.new(4.2, 5.8, 2.4)
    box.Color = GREEN
    box.Material = Enum.Material.Neon
    box.Transparency = 0.08
    box.CanCollide = false
    box.Massless = true
    box.CFrame = root.CFrame
    box.Parent = char

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = root
    weld.Part1 = box
    weld.Parent = box

    self._box = box
    self:_savePartState(root)
    -- Never show the server box on our own screen (LTM is local-only).
    box.LocalTransparencyModifier = 1
end

function FarmAvatar:_destroyDecoy()
    if self._decoy then
        pcall(function()
            self._decoy:Destroy()
        end)
        self._decoy = nil
    end
end

function FarmAvatar:_stripCloneExtras(model)
    for _, inst in ipairs(model:GetDescendants()) do
        if inst.Name == BOX_NAME or inst.Name == DECOY_NAME then
            inst:Destroy()
        elseif inst:IsA("Script") or inst:IsA("LocalScript") then
            inst:Destroy()
        elseif inst:IsA("BodyMover") or inst:IsA("Constraint") then
            inst:Destroy()
        elseif inst:IsA("BasePart") then
            inst.LocalTransparencyModifier = 0
            if inst.Transparency >= 1 and inst.Name ~= "HumanoidRootPart" then
                inst.Transparency = 0
            end
        end
    end
end

function FarmAvatar:_prepareClonePhysics(model)
    local root = model:FindFirstChild("HumanoidRootPart")
    for _, inst in ipairs(model:GetDescendants()) do
        if inst:IsA("BasePart") then
            inst.CanCollide = false
            inst.Massless = true
            inst.Anchored = true
        end
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        hum.PlatformStand = true
        hum.AutoRotate = false
        pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.Physics)
        end)
    end
    if root then
        root.Anchored = true
        root.Transparency = 1
    end
end

function FarmAvatar:_buildDecoy(char, anchor)
    local cfg = self:_cfg()
    if not cfg.localDecoy then
        return true
    end

    self:_destroyDecoy()

    local ok, clone = pcall(function()
        return char:Clone()
    end)
    if not ok or not clone then
        warn("[HiveLine] FarmAvatar: character Clone() failed — local decoy unavailable")
        return false
    end

    clone.Name = DECOY_NAME
    self:_stripCloneExtras(clone)
    self:_prepareClonePhysics(clone)

    local folder = self:_clientFolder()
    clone.Parent = folder
    pcall(function()
        clone:PivotTo(anchor)
    end)
    self._decoy = clone
    return true
end

function FarmAvatar:_lockCameraToAnchor()
    local cfg = self:_cfg()
    if not cfg.cameraOnDecoy then
        return
    end
    local cam = workspace.CurrentCamera
    local anchor = self._anchor
    if not cam or not anchor then
        return
    end

    cam.CameraType = Enum.CameraType.Scriptable
    local lookFrom = anchor * CFrame.new(0, 3.2, 11)
    cam.CFrame = CFrame.lookAt(lookFrom.Position, anchor.Position + Vector3.new(0, 1.5, 0))

    if self._decoy and self._decoy.Parent then
        pcall(function()
            self._decoy:PivotTo(anchor)
        end)
    end
end

function FarmAvatar:_tickVisual()
    local char = self.app.player:character()
    self:_forceHideLocal(char)
    self:_lockCameraToAnchor()
end

function FarmAvatar:_bindCamera()
    if self._bound then
        return
    end
    local rs = self.app.services.RunService
    pcall(function()
        rs:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 25, function()
            if not self:active() then
                return
            end
            self:_tickVisual()
        end)
    end)
    self._bound = true
    if self._conn then
        self._conn:Disconnect()
    end
    self._conn = rs.RenderStepped:Connect(function()
        if self:active() then
            self:_tickVisual()
        end
    end)
end

function FarmAvatar:_unbindCamera()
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
end

function FarmAvatar:_start(anchorCf)
    local cfg = self:_cfg()
    if cfg.enabled == false then
        return false
    end

    local char = self.app.player:character()
    local root = self.app.player:root()
    if not char or not root then
        return false
    end

    self._anchor = anchorCf or root.CFrame
    self._partState = {}

    -- 1) Decoy first (clone real body before green-box mutation)
    if not self:_buildDecoy(char, self._anchor) then
        return false
    end

    -- 2) Lock camera to decoy BEFORE any teleport
    local cam = workspace.CurrentCamera
    if cam then
        self._savedCam = cam.CameraSubject
        self._savedCamType = cam.CameraType
    end
    self:_bindCamera()
    self:_lockCameraToAnchor()

    -- 3) Hide real body locally, green box for others
    self:_applyGreenBox(char, root)
    self:_forceHideLocal(char)
    self:_lockCameraToAnchor()

    if self._charConn then
        self._charConn:Disconnect()
    end
    local lp = self.app.services.Players.LocalPlayer
    self._charConn = lp.CharacterAdded:Connect(function()
        self._refs = {}
        self:_teardown()
    end)
    return true
end

function FarmAvatar:_teardown()
    self:_unbindCamera()

    local char = self.app.player:character()
    if char then
        self:_restoreCharacter(char)
    else
        self._partState = {}
    end

    self:_destroyDecoy()

    local cam = workspace.CurrentCamera
    if cam then
        if self._savedCamType then
            cam.CameraType = self._savedCamType
        else
            cam.CameraType = Enum.CameraType.Custom
        end
        local hum = self.app.player:humanoid()
        if hum then
            cam.CameraSubject = hum
        elseif self._savedCam then
            cam.CameraSubject = self._savedCam
        end
    end
    self._savedCam = nil
    self._savedCamType = nil
    self._anchor = nil
end

function FarmAvatar:acquire(reason, anchorCf)
    if type(reason) ~= "string" then
        reason = "default"
    end
    local wasActive = self:active()
    self._refs[reason] = true
    if anchorCf then
        self._anchor = anchorCf
    end
    if not wasActive then
        local ok = self:_start(anchorCf)
        if not ok then
            self._refs[reason] = nil
            return false
        end
    else
        self:setAnchor(anchorCf)
        self:_tickVisual()
    end
    return true
end

function FarmAvatar:release(reason)
    if type(reason) ~= "string" then
        reason = "default"
    end
    self._refs[reason] = nil
    if not self:active() then
        self:_teardown()
        if self._charConn then
            self._charConn:Disconnect()
            self._charConn = nil
        end
    end
end

function FarmAvatar:stop()
    self._refs = {}
    self:_teardown()
    if self._charConn then
        self._charConn:Disconnect()
        self._charConn = nil
    end
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
end

return FarmAvatar