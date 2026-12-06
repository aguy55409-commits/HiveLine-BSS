local FarmAvatar = {}
FarmAvatar.__index = FarmAvatar

local BOX_NAME = "HiveLine_ServerBox"
local DECOY_NAME = "HiveLine_LocalStandIn"
local BIND_NAME = "HiveLineFarmPresenceCam"
local GREEN = Color3.fromRGB(72, 220, 108)

function FarmAvatar.new(app)
    return setmetatable({
        app = app,
        _refs = {},
        _home = nil,
        _conn = nil,
        _hb = nil,
        _decoy = nil,
        _savedCam = nil,
        _savedCamType = nil,
        _partState = {},
        _box = nil,
        _charConn = nil,
        _descConn = nil,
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

function FarmAvatar:getHome()
    return self._home
end

function FarmAvatar:setHome(cf)
    if not cf then
        return
    end
    self._home = cf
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
        else
            local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
            if pg then
                parent = pg
            end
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

-- Hide the real avatar mesh locally. Green box stays VISIBLE so you can see server pos.
function FarmAvatar:_hideRealMesh(char)
    if not char then
        return
    end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            if inst.Name == BOX_NAME then
                -- Server marker: visible on our client.
                inst.LocalTransparencyModifier = 0
                inst.Transparency = 0.05
            else
                self:_savePartState(inst)
                inst.LocalTransparencyModifier = 1
                if inst.Name ~= "HumanoidRootPart" then
                    inst.Transparency = 1
                else
                    inst.LocalTransparencyModifier = 1
                end
            end
        elseif inst:IsA("Decal") or inst:IsA("Texture") then
            if inst.Parent and inst.Parent.Name ~= BOX_NAME then
                inst.LocalTransparencyModifier = 1
                inst.Transparency = 1
            end
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") then
            inst.Enabled = false
        end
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
        for _, inst in ipairs(char:GetChildren()) do
            if inst.Name == BOX_NAME then
                inst:Destroy()
            end
        end
    end
end

function FarmAvatar:_ensureGreenBox(char, root)
    local cfg = self:_cfg()
    if not cfg.greenBox then
        return
    end
    if not char or not root then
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

    if self._box and self._box.Parent == char then
        self._box.LocalTransparencyModifier = 0
        self._box.Transparency = 0.05
        self._box.Color = GREEN
        return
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
    box.Transparency = 0.05
    box.LocalTransparencyModifier = 0
    box.CanCollide = false
    box.Massless = true
    box.CastShadow = false
    box.CFrame = root.CFrame
    box.Parent = char

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = root
    weld.Part1 = box
    weld.Parent = box

    local bill = Instance.new("BillboardGui")
    bill.Name = "HiveLine_ServerTag"
    bill.Size = UDim2.fromOffset(120, 24)
    bill.StudsOffset = Vector3.new(0, 4, 0)
    bill.AlwaysOnTop = true
    bill.Parent = box
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.TextColor3 = GREEN
    label.TextStrokeTransparency = 0.4
    label.Text = "SERVER"
    label.Parent = bill

    self._box = box
end

function FarmAvatar:_destroyDecoy()
    if self._decoy then
        pcall(function()
            self._decoy:Destroy()
        end)
        self._decoy = nil
    end
end

function FarmAvatar:_makeDummyDecoy(home)
    local model = Instance.new("Model")
    model.Name = DECOY_NAME

    local function part(name, size, cf, color)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.CFrame = cf
        p.Anchored = true
        p.CanCollide = false
        p.Massless = true
        p.Material = Enum.Material.SmoothPlastic
        p.Color = color or Color3.fromRGB(245, 205, 155)
        p.Parent = model
        return p
    end

    local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), home, Color3.fromRGB(163, 162, 165))
    root.Transparency = 1
    part("Head", Vector3.new(1.2, 1.2, 1.2), home * CFrame.new(0, 1.5, 0))
    part("Torso", Vector3.new(2, 2, 1), home * CFrame.new(0, 0.2, 0), Color3.fromRGB(80, 140, 220))
    part("Left Arm", Vector3.new(1, 2, 1), home * CFrame.new(-1.5, 0.2, 0))
    part("Right Arm", Vector3.new(1, 2, 1), home * CFrame.new(1.5, 0.2, 0))
    part("Left Leg", Vector3.new(1, 2, 1), home * CFrame.new(-0.5, -1.8, 0), Color3.fromRGB(60, 60, 80))
    part("Right Leg", Vector3.new(1, 2, 1), home * CFrame.new(0.5, -1.8, 0), Color3.fromRGB(60, 60, 80))

    local hum = Instance.new("Humanoid")
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    hum.Parent = model
    model.PrimaryPart = root
    model.Parent = self:_clientFolder()
    self._decoy = model
    return model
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
            if inst.Name ~= "HumanoidRootPart" and inst.Transparency >= 1 then
                inst.Transparency = 0
            end
            inst.Anchored = true
            inst.CanCollide = false
            inst.Massless = true
        end
    end
end

function FarmAvatar:_buildDecoy(char, home)
    local cfg = self:_cfg()
    if cfg.localDecoy == false then
        return
    end

    self:_destroyDecoy()

    local ok, clone = pcall(function()
        return char:Clone()
    end)
    if ok and clone then
        clone.Name = DECOY_NAME
        self:_stripCloneExtras(clone)
        local hum = clone:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
            hum.PlatformStand = true
        end
        clone.Parent = self:_clientFolder()
        pcall(function()
            clone:PivotTo(home)
        end)
        self._decoy = clone
        return
    end

    self:_makeDummyDecoy(home)
end

function FarmAvatar:_lockCameraToHome()
    local cfg = self:_cfg()
    if cfg.cameraOnDecoy == false then
        return
    end
    local cam = workspace.CurrentCamera
    local home = self._home
    if not cam or not home then
        return
    end

    cam.CameraType = Enum.CameraType.Scriptable

    if self._decoy and self._decoy.Parent then
        pcall(function()
            self._decoy:PivotTo(home)
        end)
        local hum = self._decoy:FindFirstChildOfClass("Humanoid")
        if hum then
            -- Prefer Custom follow on the stand-in so it feels like "you".
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = hum
            return
        end
    end

    local lookFrom = (home * CFrame.new(0, 3.5, 12)).Position
    local lookAt = home.Position + Vector3.new(0, 1.6, 0)
    cam.CFrame = CFrame.lookAt(lookFrom, lookAt)
end

function FarmAvatar:_tickVisual()
    if not self:active() then
        return
    end
    local char = self.app.player:character()
    local root = self.app.player:root()
    self:_ensureGreenBox(char, root)
    self:_hideRealMesh(char)
    self:_lockCameraToHome()
end

function FarmAvatar:_bindLoops()
    if self._bound then
        return
    end
    local rs = self.app.services.RunService

    pcall(function()
        rs:UnbindFromRenderStep(BIND_NAME)
    end)
    pcall(function()
        rs:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Last.Value, function()
            self:_tickVisual()
        end)
    end)

    if self._conn then
        self._conn:Disconnect()
    end
    self._conn = rs.RenderStepped:Connect(function()
        self:_tickVisual()
    end)

    if self._hb then
        self._hb:Disconnect()
    end
    self._hb = rs.Heartbeat:Connect(function()
        self:_tickVisual()
    end)

    self._bound = true
end

function FarmAvatar:_unbindLoops()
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
    if self._hb then
        self._hb:Disconnect()
        self._hb = nil
    end
    if self._descConn then
        self._descConn:Disconnect()
        self._descConn = nil
    end
end

function FarmAvatar:_start(homeCf)
    local cfg = self:_cfg()
    if cfg.enabled == false then
        return false
    end

    local char = self.app.player:character()
    local root = self.app.player:root()
    if not char or not root then
        return false
    end

    self._home = homeCf or root.CFrame
    self._partState = {}

    local cam = workspace.CurrentCamera
    if cam then
        self._savedCam = cam.CameraSubject
        self._savedCamType = cam.CameraType
    end

    self:_buildDecoy(char, self._home)
    if not self._decoy then
        self:_makeDummyDecoy(self._home)
    end

    self:_ensureGreenBox(char, root)
    self:_hideRealMesh(char)
    self:_bindLoops()
    self:_lockCameraToHome()

    if self._descConn then
        self._descConn:Disconnect()
    end
    self._descConn = char.DescendantAdded:Connect(function(inst)
        if not self:active() then
            return
        end
        if inst:IsA("BasePart") and inst.Name ~= BOX_NAME then
            self:_savePartState(inst)
            inst.LocalTransparencyModifier = 1
            if inst.Name ~= "HumanoidRootPart" then
                inst.Transparency = 1
            end
        end
    end)

    if self._charConn then
        self._charConn:Disconnect()
    end
    local lp = self.app.services.Players.LocalPlayer
    self._charConn = lp.CharacterAdded:Connect(function()
        self._refs = {}
        self:_teardown()
    end)

    local lib = self.app.ui and self.app.ui.library
    if lib then
        lib:Notify("Stand-in locked — green box = server body", 3)
    end
    return true
end

function FarmAvatar:_teardown()
    self:_unbindLoops()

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
    self._home = nil
end

function FarmAvatar:acquire(reason, homeCf)
    if type(reason) ~= "string" then
        reason = "default"
    end
    local wasActive = self:active()
    self._refs[reason] = true
    if homeCf and not wasActive then
        self._home = homeCf
    elseif homeCf and wasActive and not self._home then
        self._home = homeCf
    end
    if not wasActive then
        local ok = self:_start(self._home or homeCf)
        if not ok then
            self._refs[reason] = nil
            return false
        end
    else
        -- Keep existing home as restore point; only refresh visuals.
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