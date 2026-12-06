local FarmAvatar = {}
FarmAvatar.__index = FarmAvatar

local BOX_NAME = "HiveLine_ServerBox"
local DECOY_NAME = "HiveLine_LocalDecoy"
local GREEN = Color3.fromRGB(72, 220, 108)

function FarmAvatar.new(app)
    return setmetatable({
        app = app,
        _refs = {},
        _anchor = nil,
        _conn = nil,
        _decoy = nil,
        _savedCam = nil,
        _partState = {},
        _box = nil,
        _charConn = nil,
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
    if cf then
        self._anchor = cf
    end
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

function FarmAvatar:_refreshLocalHide(char)
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            self:_savePartState(inst)
            inst.LocalTransparencyModifier = 1
        end
    end
    if self._box and self._box.Parent then
        self._box.LocalTransparencyModifier = 1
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

    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") and inst.Name == BOX_NAME then
            inst:Destroy()
        end
    end
end

function FarmAvatar:_applyGreenBox(char, root)
    local cfg = self:_cfg()
    if not cfg.greenBox then
        return
    end

    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            self:_savePartState(inst)
            if inst ~= root then
                inst.Transparency = 1
            end
        end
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
end

function FarmAvatar:_destroyDecoy()
    if self._decoy then
        pcall(function()
            self._decoy:Destroy()
        end)
        self._decoy = nil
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
        return false
    end

    clone.Name = DECOY_NAME

    for _, inst in ipairs(clone:GetDescendants()) do
        if inst:IsA("Script") or inst:IsA("LocalScript") then
            inst:Destroy()
        elseif inst:IsA("BasePart") then
            inst.Anchored = true
            inst.CanCollide = false
            inst.Massless = true
        end
    end

    local hum = clone:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        hum.PlatformStand = false
    end

    clone.Parent = workspace
    clone:PivotTo(anchor)
    self._decoy = clone

    local cam = workspace.CurrentCamera
    if cfg.cameraOnDecoy and hum and cam then
        self._savedCam = cam.CameraSubject
        cam.CameraSubject = hum
    end
    return true
end

function FarmAvatar:_syncDecoy()
    local cfg = self:_cfg()
    if not cfg.localDecoy or not self._decoy or not self._anchor then
        return
    end
    if self._decoy.Parent then
        self._decoy:PivotTo(self._anchor)
    end
end

function FarmAvatar:_start(anchorCf)
    local cfg = self:_cfg()
    if not cfg.enabled then
        return false
    end

    local char = self.app.player:character()
    local root = self.app.player:root()
    if not char or not root then
        return false
    end

    self._anchor = anchorCf or root.CFrame
    self._partState = {}

    self:_applyGreenBox(char, root)
    if not self:_buildDecoy(char, self._anchor) then
        self:_restoreCharacter(char)
        return false
    end

    self:_refreshLocalHide(char)

    if self._conn then
        self._conn:Disconnect()
    end
    self._conn = self.app.services.RunService.RenderStepped:Connect(function()
        self:_syncDecoy()
    end)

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
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end

    local char = self.app.player:character()
    if char then
        self:_restoreCharacter(char)
    else
        self._partState = {}
    end

    self:_destroyDecoy()

    local cam = workspace.CurrentCamera
    if cam then
        local hum = self.app.player:humanoid()
        if hum then
            cam.CameraSubject = hum
        elseif self._savedCam then
            cam.CameraSubject = self._savedCam
        end
    end
    self._savedCam = nil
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
    elseif anchorCf and self._decoy then
        self._decoy:PivotTo(anchorCf)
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
end

return FarmAvatar