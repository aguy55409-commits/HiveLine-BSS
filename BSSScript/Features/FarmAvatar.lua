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
        _moveConn = nil,
        _decoy = nil,
        _decoyHum = nil,
        _decoyRoot = nil,
        _savedCam = nil,
        _savedCamType = nil,
        _savedWalk = nil,
        _savedJump = nil,
        _partState = {},
        _box = nil,
        _charConn = nil,
        _descConn = nil,
        _folder = nil,
        _bound = false,
        _busyLock = false,
        _standInSpeed = 48,
        _floorY = nil,
        _ghostReady = false,
    }, FarmAvatar)
end

function FarmAvatar:_cfg()
    local c = self.app.config.farmPresence
    if not c then
        return {
            enabled = true,
            localDecoy = true,
            greenBox = true,
            cameraOnDecoy = true,
            controlStandIn = true,
            standInSpeed = 48,
            syncWhenIdle = true,
            boxShowDistance = 4,
        }
    end
    return c
end

function FarmAvatar:active()
    return next(self._refs) ~= nil
end

function FarmAvatar:setBusy(busy)
    self._busyLock = busy == true
end

function FarmAvatar:getHome()
    if self._decoy and self._decoy.Parent then
        local ok, cf = pcall(function()
            return self._decoy:GetPivot()
        end)
        if ok and cf then
            self._home = cf
            return cf
        end
    end
    if self._decoyRoot and self._decoyRoot.Parent then
        self._home = self._decoyRoot.CFrame
        return self._home
    end
    return self._home
end

function FarmAvatar:_services()
    return self.app.services
end

function FarmAvatar:_clientFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    -- Must live in Workspace so the stand-in Humanoid can walk.
    local folder = workspace:FindFirstChild("HiveLine_ClientFX")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "HiveLine_ClientFX"
        folder.Parent = workspace
    end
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

function FarmAvatar:_hideRealMesh(char)
    if not char then
        return
    end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            if inst.Name == BOX_NAME then
                -- visibility handled in _updateBoxVisibility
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
            if not (inst.Parent and inst.Parent.Name == BOX_NAME) then
                inst.LocalTransparencyModifier = 1
                inst.Transparency = 1
            end
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") then
            inst.Enabled = false
        end
    end
end

function FarmAvatar:_updateBoxVisibility(root)
    local box = self._box
    if not box or not box.Parent then
        return
    end
    local home = self:getHome()
    local cfg = self:_cfg()
    local showDist = cfg.boxShowDistance or 4
    local away = true
    if home and root then
        away = (root.Position - home.Position).Magnitude >= showDist
    end
    -- Always show while busy (token/orbit), else only when server body left the stand-in.
    if self._busyLock or away then
        box.LocalTransparencyModifier = 0
        box.Transparency = 0.05
        local tag = box:FindFirstChild("HiveLine_ServerTag")
        if tag then
            tag.Enabled = true
        end
    else
        box.LocalTransparencyModifier = 1
        local tag = box:FindFirstChild("HiveLine_ServerTag")
        if tag then
            tag.Enabled = false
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

    local hum = self.app.player:humanoid()
    if hum and self._savedWalk then
        hum.WalkSpeed = self._savedWalk
        hum.JumpPower = self._savedJump or hum.JumpPower
        hum.PlatformStand = false
    end
    self._savedWalk = nil
    self._savedJump = nil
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
        self:_updateBoxVisibility(root)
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
    box.CanCollide = false
    box.CanQuery = false
    box.CanTouch = false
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
    bill.Size = UDim2.fromOffset(140, 28)
    bill.StudsOffset = Vector3.new(0, 4.2, 0)
    bill.AlwaysOnTop = true
    bill.Parent = box
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 16
    label.TextColor3 = GREEN
    label.TextStrokeTransparency = 0.3
    label.Text = "SERVER / REAL"
    label.Parent = bill

    self._box = box
    self:_updateBoxVisibility(root)
end

function FarmAvatar:_destroyDecoy()
    if self._decoy then
        pcall(function()
            self._decoy:Destroy()
        end)
    end
    self._decoy = nil
    self._decoyHum = nil
    self._decoyRoot = nil
end

function FarmAvatar:_ensureGhostGroup()
    if self._ghostReady then
        return
    end
    local ps = game:GetService("PhysicsService")
    pcall(function()
        ps:RegisterCollisionGroup("HiveLineStandIn")
        ps:RegisterCollisionGroup("HiveLineReal")
    end)
    pcall(function()
        -- Clone walks on the map; real body is ghosted and never pushes the clone.
        ps:CollisionGroupSetCollidable("HiveLineStandIn", "Default", true)
        ps:CollisionGroupSetCollidable("HiveLineStandIn", "HiveLineStandIn", false)
        ps:CollisionGroupSetCollidable("HiveLineStandIn", "HiveLineReal", false)
        ps:CollisionGroupSetCollidable("HiveLineReal", "Default", false)
        ps:CollisionGroupSetCollidable("HiveLineReal", "HiveLineReal", false)
        ps:CollisionGroupSetCollidable("HiveLineReal", "HiveLineStandIn", false)
    end)
    self._ghostReady = true
end

function FarmAvatar:_markGhost(part)
    self:_ensureGhostGroup()
    part.CanCollide = false
    part.CanQuery = false
    pcall(function()
        part.CollisionGroup = "HiveLineReal"
    end)
end

function FarmAvatar:_prepStandInParts(model)
    if not model then
        return
    end
    self:_ensureGhostGroup()
    for _, inst in ipairs(model:GetDescendants()) do
        if inst:IsA("BasePart") then
            inst.Anchored = false
            inst.Massless = false
            inst.CanTouch = false
            inst.CanQuery = false
            if inst.Name == "HumanoidRootPart" then
                inst.CanCollide = false
                inst.Transparency = 1
            else
                inst.CanCollide = true
            end
            pcall(function()
                inst.CollisionGroup = "HiveLineStandIn"
            end)
        end
    end
end

function FarmAvatar:_applyStandInPhysics(model, hum, speed)
    self:_prepStandInParts(model)
    speed = speed or self._standInSpeed or 48
    if hum then
        hum.PlatformStand = false
        hum.AutoRotate = true
        hum.WalkSpeed = speed
        hum.JumpPower = (self.app.config.movement and self.app.config.movement.jumpPower) or 50
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Running, true)
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end)
    end
    self._standInSpeed = speed
end

function FarmAvatar:_prepareWalkableClone(clone, home, speed)
    for _, inst in ipairs(clone:GetDescendants()) do
        if inst.Name == BOX_NAME then
            inst:Destroy()
        elseif inst:IsA("Script") or inst:IsA("LocalScript") then
            inst:Destroy()
        elseif inst:IsA("BodyMover") or inst:IsA("BodyVelocity") or inst:IsA("BodyPosition") then
            inst:Destroy()
        elseif inst:IsA("BasePart") then
            inst.LocalTransparencyModifier = 0
            if inst.Name == "HumanoidRootPart" then
                inst.Transparency = 1
            elseif inst.Transparency >= 1 then
                inst.Transparency = 0
            end
        end
    end

    local root = clone:FindFirstChild("HumanoidRootPart")
    local hum = clone:FindFirstChildOfClass("Humanoid")
    if not root or not hum then
        return false
    end

    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    hum.NameDisplayDistance = 0
    self:_applyStandInPhysics(clone, hum, speed)

    clone.PrimaryPart = root
    clone.Parent = self:_clientFolder()
    clone:PivotTo(home)

    self._decoy = clone
    self._decoyHum = hum
    self._decoyRoot = root
    self._standInSpeed = speed or 48
    return true
end

function FarmAvatar:_makeDummyWalkable(home, speed)
    local model = Instance.new("Model")
    model.Name = DECOY_NAME

    local function part(name, size, cf, color)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.CFrame = cf
        p.Anchored = false
        p.CanCollide = name ~= "HumanoidRootPart"
        p.Massless = false
        p.Material = Enum.Material.SmoothPlastic
        p.Color = color or Color3.fromRGB(245, 205, 155)
        p.Parent = model
        return p
    end

    local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), home, Color3.fromRGB(163, 162, 165))
    root.Transparency = 1
    root.CanCollide = false

    local head = part("Head", Vector3.new(1.2, 1.2, 1.2), home * CFrame.new(0, 1.5, 0))
    local torso = part("Torso", Vector3.new(2, 2, 1), home * CFrame.new(0, 0.2, 0), Color3.fromRGB(80, 140, 220))
    local la = part("Left Arm", Vector3.new(1, 2, 1), home * CFrame.new(-1.5, 0.2, 0))
    local ra = part("Right Arm", Vector3.new(1, 2, 1), home * CFrame.new(1.5, 0.2, 0))
    local ll = part("Left Leg", Vector3.new(1, 2, 1), home * CFrame.new(-0.5, -1.8, 0), Color3.fromRGB(60, 60, 80))
    local rl = part("Right Leg", Vector3.new(1, 2, 1), home * CFrame.new(0.5, -1.8, 0), Color3.fromRGB(60, 60, 80))

    local function weld(a, b)
        local w = Instance.new("WeldConstraint")
        w.Part0 = a
        w.Part1 = b
        w.Parent = a
    end
    weld(root, torso)
    weld(torso, head)
    weld(torso, la)
    weld(torso, ra)
    weld(torso, ll)
    weld(torso, rl)

    local hum = Instance.new("Humanoid")
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    hum.HipHeight = 2
    hum.Parent = model
    self:_applyStandInPhysics(model, hum, speed)

    model.PrimaryPart = root
    model.Parent = self:_clientFolder()
    model:PivotTo(home)

    self._decoy = model
    self._decoyHum = hum
    self._decoyRoot = root
    self._standInSpeed = speed or 48
end

function FarmAvatar:_buildDecoy(char, home)
    local cfg = self:_cfg()
    if cfg.localDecoy == false then
        return
    end
    self:_destroyDecoy()
    local speed = cfg.standInSpeed or (self.app.config.movement and self.app.config.movement.walkSpeed) or 48

    local ok, clone = pcall(function()
        return char:Clone()
    end)
    if ok and clone then
        clone.Name = DECOY_NAME
        if self:_prepareWalkableClone(clone, home, speed) then
            return
        end
        pcall(function()
            clone:Destroy()
        end)
    end
    self:_makeDummyWalkable(home, speed)
end

function FarmAvatar:_freezeRealBody(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        if self._savedWalk == nil then
            self._savedWalk = hum.WalkSpeed
            self._savedJump = hum.JumpPower
        end
        hum.WalkSpeed = 0
        hum.JumpPower = 0
    end
    if not char then
        return
    end
    -- Real body never collides with the stand-in or the map while this mode is on.
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            self:_markGhost(inst)
            -- Keep HRP touchable so token claims still register.
            if inst.Name == "HumanoidRootPart" then
                inst.CanTouch = true
                inst.CanQuery = false
                inst.CanCollide = false
            end
            if not self._busyLock then
                inst.AssemblyLinearVelocity = Vector3.zero
                inst.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
    if self._box and self._box.Parent then
        self._box.CanCollide = false
        self._box.CanQuery = false
        self._box.CanTouch = false
        pcall(function()
            self._box.CollisionGroup = "HiveLineReal"
        end)
    end
end

function FarmAvatar:_rayIgnore()
    local filter = {}
    if self._decoy then
        filter[#filter + 1] = self._decoy
    end
    local char = self.app.player:character()
    if char then
        filter[#filter + 1] = char
    end
    local fx = workspace:FindFirstChild("HiveLine_ClientFX")
    if fx then
        filter[#filter + 1] = fx
    end
    for _, plr in ipairs(self:_services().Players:GetPlayers()) do
        if plr.Character then
            filter[#filter + 1] = plr.Character
        end
    end
    for _, name in ipairs({
        "Collectibles",
        "Monsters",
        "FieldBosses",
        "Vicious",
        "Bees",
        "Particles",
        "Camera",
    }) do
        local inst = workspace:FindFirstChild(name)
        if inst then
            filter[#filter + 1] = inst
        end
    end
    return filter
end

function FarmAvatar:_isGroundHit(hit)
    local inst = hit.Instance
    if not inst then
        return false
    end
    if hit.Normal.Y < 0.65 then
        return false
    end
    if inst:IsA("Terrain") then
        return true
    end
    if not inst:IsA("BasePart") then
        return false
    end
    if inst.Name == BOX_NAME or inst.Name == DECOY_NAME then
        return false
    end
    -- Only solid map geometry. Bees, tokens, and characters get skipped.
    return inst.Anchored and inst.CanCollide and inst.Transparency < 0.95
end

function FarmAvatar:_groundY(atPos)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = self:_rayIgnore()
    local origin = Vector3.new(atPos.X, math.max(atPos.Y, self._floorY or atPos.Y) + 10, atPos.Z)

    for _ = 1, 10 do
        params.FilterDescendantsInstances = filter
        local hit = workspace:Raycast(origin, Vector3.new(0, -120, 0), params)
        if not hit then
            break
        end
        if self:_isGroundHit(hit) then
            return hit.Position.Y + 3
        end
        filter[#filter + 1] = hit.Instance
    end

    return self._floorY or atPos.Y
end

function FarmAvatar:_moveStandIn(dt)
    local cfg = self:_cfg()
    local decoy = self._decoy
    local hum = self._decoyHum
    local root = self._decoyRoot
    if not decoy or not root or not root.Parent then
        return
    end

    -- Keep clone unanchored with map collisions; refresh speed from config.
    self:_prepStandInParts(decoy)
    local speed = cfg.standInSpeed or self._standInSpeed or 48
    self._standInSpeed = speed
    if hum then
        hum.PlatformStand = false
        hum.WalkSpeed = speed
        hum.JumpPower = (self.app.config.movement and self.app.config.movement.jumpPower) or 50
    end

    if cfg.controlStandIn == false then
        if hum then
            hum:Move(Vector3.zero, false)
        end
        self._home = root.CFrame
        return
    end

    local uis = self:_services().UserInputService
    if not uis or uis:GetFocusedTextBox() then
        if hum then
            hum:Move(Vector3.zero, false)
        end
        self._home = root.CFrame
        return
    end

    local cam = workspace.CurrentCamera
    if not cam then
        self._home = root.CFrame
        return
    end

    local look = cam.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude < 0.05 then
        flatLook = Vector3.new(0, 0, -1)
    else
        flatLook = flatLook.Unit
    end
    local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)

    local dir = Vector3.zero
    if uis:IsKeyDown(Enum.KeyCode.W) or uis:IsKeyDown(Enum.KeyCode.Up) then
        dir += flatLook
    end
    if uis:IsKeyDown(Enum.KeyCode.S) or uis:IsKeyDown(Enum.KeyCode.Down) then
        dir -= flatLook
    end
    if uis:IsKeyDown(Enum.KeyCode.D) or uis:IsKeyDown(Enum.KeyCode.Right) then
        dir += flatRight
    end
    if uis:IsKeyDown(Enum.KeyCode.A) or uis:IsKeyDown(Enum.KeyCode.Left) then
        dir -= flatRight
    end

    if hum then
        if dir.Magnitude > 0 then
            hum:Move(dir.Unit, false)
        else
            hum:Move(Vector3.zero, false)
        end
        if uis:IsKeyDown(Enum.KeyCode.Space) then
            pcall(function()
                hum.Jump = true
            end)
        end
    else
        -- Fallback if humanoid missing: CFrame step (should be rare).
        if dir.Magnitude > 0 then
            local step = speed * math.clamp(dt or 0.016, 0, 0.05)
            decoy:PivotTo(root.CFrame + dir.Unit * step)
        end
    end

    self._home = root.CFrame
end

function FarmAvatar:_syncRealToStandIn()
    local cfg = self:_cfg()
    if cfg.syncWhenIdle == false then
        return
    end
    if self._busyLock then
        return
    end
    local root = self.app.player:root()
    local home = self:getHome()
    if not root or not home then
        return
    end
    -- Soft-follow under the stand-in; velocity killed so no fling.
    root.CFrame = home
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end

function FarmAvatar:_lockCameraToStandIn()
    local cfg = self:_cfg()
    if cfg.cameraOnDecoy == false then
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end
    if self._decoyHum and self._decoyHum.Parent then
        cam.CameraType = Enum.CameraType.Custom
        if cam.CameraSubject ~= self._decoyHum then
            cam.CameraSubject = self._decoyHum
        end
    end
end

function FarmAvatar:_tickVisual(dt)
    if not self:active() then
        return
    end
    local char = self.app.player:character()
    local root = self.app.player:root()
    self:_freezeRealBody(char)
    self:_ensureGreenBox(char, root)
    self:_hideRealMesh(char)
    self:_moveStandIn(dt or 0)
    self:_syncRealToStandIn()
    self:_updateBoxVisibility(root)
    self:_lockCameraToStandIn()
end

function FarmAvatar:_bindLoops()
    if self._bound then
        return
    end
    local rs = self:_services().RunService

    pcall(function()
        rs:UnbindFromRenderStep(BIND_NAME)
    end)
    pcall(function()
        rs:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Last.Value, function(dt)
            self:_tickVisual(dt)
        end)
    end)

    if self._conn then
        self._conn:Disconnect()
    end
    self._conn = rs.RenderStepped:Connect(function(dt)
        self:_tickVisual(dt)
    end)

    if self._hb then
        self._hb:Disconnect()
    end
    self._hb = rs.Heartbeat:Connect(function(dt)
        self:_tickVisual(dt)
    end)

    self._bound = true
end

function FarmAvatar:_unbindLoops()
    if self._bound then
        pcall(function()
            self:_services().RunService:UnbindFromRenderStep(BIND_NAME)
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
    self._busyLock = false

    local cam = workspace.CurrentCamera
    if cam then
        self._savedCam = cam.CameraSubject
        self._savedCamType = cam.CameraType
    end

    self:_buildDecoy(char, self._home)
    if not self._decoy then
        self:_makeDummyWalkable(self._home, cfg.standInSpeed or 48)
    end

    self:_freezeRealBody(char)
    self:_ensureGreenBox(char, root)
    self:_hideRealMesh(char)
    self:_bindLoops()
    self:_lockCameraToStandIn()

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
    self._charConn = self:_services().Players.LocalPlayer.CharacterAdded:Connect(function()
        self._refs = {}
        self:_teardown()
    end)

    local lib = self.app.ui and self.app.ui.library
    if lib then
        lib:Notify("Move the stand-in (WASD). Green box = server body.", 4)
    end
    return true
end

function FarmAvatar:_teardown()
    self:_unbindLoops()
    self._busyLock = false

    local char = self.app.player:character()
    local home = self:getHome()
    if char then
        self:_restoreCharacter(char)
        local root = self.app.player:root()
        if root and home then
            root.CFrame = home
        end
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
    if not wasActive then
        local ok = self:_start(homeCf)
        if not ok then
            self._refs[reason] = nil
            return false
        end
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