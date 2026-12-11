local ViewmodelChanger = {}
ViewmodelChanger.__index = ViewmodelChanger

local MATERIAL_LABELS = {
    "Default",
    "Neon",
    "ForceField",
    "Glass",
    "Ice",
    "Metal",
    "DiamondPlate",
    "Foil",
    "SmoothPlastic",
    "Plastic",
    "CorrodedMetal",
    "Wood",
    "Fabric",
    "Granite",
    "Marble",
    "Concrete",
    "Brick",
    "Slate",
    "Grass",
    "Sand",
    "Snow",
    "CrackedLava",
    "Glacier",
}

local COLOR_PRESETS = {
    Default = nil,
    White = Color3.fromRGB(255, 255, 255),
    Black = Color3.fromRGB(20, 20, 20),
    Red = Color3.fromRGB(255, 40, 40),
    Orange = Color3.fromRGB(255, 140, 40),
    Yellow = Color3.fromRGB(255, 230, 60),
    Green = Color3.fromRGB(40, 255, 90),
    Cyan = Color3.fromRGB(40, 230, 255),
    Blue = Color3.fromRGB(50, 110, 255),
    Purple = Color3.fromRGB(170, 60, 255),
    Magenta = Color3.fromRGB(255, 50, 200),
    Pink = Color3.fromRGB(255, 120, 180),
    Gold = Color3.fromRGB(255, 200, 60),
}

local COLOR_LABELS = {
    "Default",
    "White",
    "Black",
    "Red",
    "Orange",
    "Yellow",
    "Green",
    "Cyan",
    "Blue",
    "Purple",
    "Magenta",
    "Pink",
    "Gold",
}

local HAND_PART_NAMES = {
    Rightarm = true,
    Leftarm = true,
    RightHand = true,
    LeftHand = true,
    RightSkin = true,
    LeftSkin = true,
}

local function requirePath(rs, parts)
    local cur = rs
    for _, p in ipairs(parts) do
        cur = cur and cur:FindFirstChild(p)
        if not cur then
            return nil
        end
    end
    local ok, mod = pcall(require, cur)
    if ok then
        return mod
    end
    return nil
end

function ViewmodelChanger.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
        _cosmeticConfig = nil,
        _armsInst = nil,
        _armsMiss = 0,
        _lastTone = nil,
        _lastOutfit = nil,
        _lastMatKey = nil,
        _outfitNames = {},
        _outfitByName = {},
        _resolved = false,
    }, ViewmodelChanger)
end

function ViewmodelChanger:listMaterialLabels()
    return MATERIAL_LABELS
end

function ViewmodelChanger:listColorLabels()
    return COLOR_LABELS
end

function ViewmodelChanger:_materialEnum(label)
    if not label or label == "Default" or label == "" then
        return nil
    end
    local ok, mat = pcall(function()
        return Enum.Material[label]
    end)
    if ok and mat then
        return mat
    end
    return nil
end

function ViewmodelChanger:_colorFromLabel(label)
    if not label or label == "Default" or label == "" then
        return nil
    end
    return COLOR_PRESETS[label]
end

function ViewmodelChanger:_stripSurfaces(part)
    for _, c in ipairs(part:GetChildren()) do
        if c:IsA("SurfaceAppearance") or c:IsA("Texture") or c:IsA("Decal") then
            pcall(function()
                c:Destroy()
            end)
        end
    end
end

function ViewmodelChanger:_paintPart(part, material, color, strip, transparency)
    if not (part and part:IsA("BasePart")) then
        return
    end
    local hasLook = material or color or (transparency ~= nil and transparency > 0)
    if strip and hasLook then
        self:_stripSurfaces(part)
    end
    if material then
        pcall(function()
            part.Material = material
        end)
    end
    if color then
        pcall(function()
            part.Color = color
        end)
    end
    if transparency ~= nil then
        local t = math.clamp(tonumber(transparency) or 0, 0, 1)
        pcall(function()
            part.Transparency = t
        end)
        pcall(function()
            part.LocalTransparencyModifier = t
        end)
    end
end

function ViewmodelChanger:_findWeaponModels(vm)
    local out = {}
    if not vm then
        return out
    end
    for _, c in ipairs(vm:GetChildren()) do
        if c:IsA("Model") and c.Name ~= "FPHands" then
            out[#out + 1] = c
        end
    end
    -- also Guns folder under hands if present
    local hands = vm:FindFirstChild("FPHands")
    local guns = hands and hands:FindFirstChild("Guns")
    if guns then
        out[#out + 1] = guns
    end
    return out
end

function ViewmodelChanger:_applyMaterials(hands, vm, cfg)
    local handMat = self:_materialEnum(cfg.handMaterial)
    local handCol = self:_colorFromLabel(cfg.handColor)
    local handT = math.clamp((tonumber(cfg.handTransparency) or 0) / 100, 0, 1)
    local weapMat = self:_materialEnum(cfg.weaponMaterial)
    local weapCol = self:_colorFromLabel(cfg.weaponColor)
    local weapT = math.clamp((tonumber(cfg.weaponTransparency) or 0) / 100, 0, 1)
    local strip = cfg.stripSurfaces ~= false
    local touchHandT = (tonumber(cfg.handTransparency) or 0) > 0
    local touchWeapT = (tonumber(cfg.weaponTransparency) or 0) > 0
    -- write T when see-through > 0, or when resetting (had prior) via keepApplied every tick once slider used
    local handAlpha = (touchHandT or handMat or handCol) and handT or nil
    if cfg._handTActive then
        handAlpha = handT
    elseif touchHandT then
        cfg._handTActive = true
        handAlpha = handT
    end
    local weapAlpha = (touchWeapT or weapMat or weapCol) and weapT or nil
    if cfg._weapTActive then
        weapAlpha = weapT
    elseif touchWeapT then
        cfg._weapTActive = true
        weapAlpha = weapT
    end

    if hands and (handMat or handCol or handAlpha ~= nil) then
        for _, d in ipairs(hands:GetDescendants()) do
            if d:IsA("BasePart") and (HAND_PART_NAMES[d.Name] or (d.Parent and d.Parent.Name == "Skin")) then
                self:_paintPart(d, handMat, handCol, strip, handAlpha)
            end
        end
        for name in pairs(HAND_PART_NAMES) do
            local p = hands:FindFirstChild(name)
            if p and p:IsA("BasePart") then
                self:_paintPart(p, handMat, handCol, strip, handAlpha)
            end
        end
        local gloves = hands:FindFirstChild("Gloves")
        if gloves and handAlpha ~= nil then
            for _, d in ipairs(gloves:GetDescendants()) do
                if d:IsA("BasePart") then
                    self:_paintPart(d, nil, nil, false, handAlpha)
                end
            end
        end
    end

    if weapMat or weapCol or weapAlpha ~= nil then
        for _, model in ipairs(self:_findWeaponModels(vm)) do
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("BasePart") and d.Name ~= "RootPart" and d.Name ~= "PropRoot" and d.Name ~= "HumanoidRootPart" then
                    self:_paintPart(d, weapMat, weapCol, strip, weapAlpha)
                end
            end
            if model:IsA("BasePart") then
                self:_paintPart(model, weapMat, weapCol, strip, weapAlpha)
            end
        end
    end
end

function ViewmodelChanger:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function ViewmodelChanger:_resolve()
    if self._resolved then
        return
    end
    self._resolved = true
    local rs = self.app.services.ReplicatedStorage
    self._cosmeticConfig = requirePath(rs, {
        "RELOCATED_MODULES",
        "Systems",
        "Economy",
        "CosmeticsSystem",
        "SystemPackage",
        "CosmeticConfig",
    })
    self:_rebuildOutfitList()
end

function ViewmodelChanger:_rebuildOutfitList()
    self._outfitNames = { "Default (none)" }
    self._outfitByName = {}
    local cfg = self._cosmeticConfig
    if not (cfg and type(cfg.Outfits) == "table") then
        return
    end
    local assets = self.app.services.ReplicatedStorage:FindFirstChild("Assets")
    local outfitsFolder = assets and assets:FindFirstChild("Outfits")
    for _, o in ipairs(cfg.Outfits) do
        if type(o) == "table" and type(o.Id) == "string" and type(o.Name) == "string" then
            local hasAsset = outfitsFolder and outfitsFolder:FindFirstChild(o.Id) ~= nil
            local armsIsColor = typeof(o.Arms) == "Color3"
            -- Only list outfits we can actually change on the FP viewmodel
            if hasAsset or armsIsColor then
                local label = o.Name
                if hasAsset then
                    label = label .. " ★"
                elseif armsIsColor then
                    label = label .. " (arms)"
                end
                self._outfitNames[#self._outfitNames + 1] = label
                self._outfitByName[label] = o
                self._outfitByName[o.Name] = o
                self._outfitByName[o.Id] = o
            end
        end
    end
    table.sort(self._outfitNames, function(a, b)
        if a == "Default (none)" then
            return true
        end
        if b == "Default (none)" then
            return false
        end
        return a < b
    end)
end

function ViewmodelChanger:listOutfitLabels()
    self:_resolve()
    return self._outfitNames
end

function ViewmodelChanger:listToneLabels()
    self:_resolve()
    local out = { "Default" }
    local tones = self._cosmeticConfig and self._cosmeticConfig.SkinTones
    if type(tones) == "table" then
        for i in ipairs(tones) do
            out[#out + 1] = "Tone " .. tostring(i)
        end
    end
    return out
end

function ViewmodelChanger:_findHands()
    local cam = self.app.services.Workspace.CurrentCamera
    if not cam then
        return nil
    end
    local vm = cam:FindFirstChild("Viewmodel")
    if not vm then
        -- rare: nested / renamed
        for _, c in ipairs(cam:GetChildren()) do
            if c:IsA("Model") and (c.Name:lower():find("view") or c:FindFirstChild("Rightarm", true)) then
                vm = c
                break
            end
        end
    end
    if not vm then
        return nil
    end
    local fp = vm:FindFirstChild("FPHands")
    if fp and fp:IsA("Model") then
        return fp, vm
    end
    -- fallback: any descendant model that has FP arm parts
    for _, d in ipairs(vm:GetDescendants()) do
        if d:IsA("Model") and d:FindFirstChild("Rightarm") and d:FindFirstChild("Leftarm") then
            return d, vm
        end
    end
    if vm:FindFirstChild("Rightarm") and vm:FindFirstChild("Leftarm") then
        return vm, vm
    end
    return nil, vm
end

function ViewmodelChanger:_findArmsController()
    if self._armsInst and type(self._armsInst.setKit) == "function" then
        return self._armsInst
    end
    if type(getgc) ~= "function" then
        return nil
    end
    self._armsMiss += 1
    if self._armsMiss > 1 and self._armsMiss % 30 ~= 0 then
        return nil -- don't spam getgc
    end
    local ok, err = pcall(function()
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" and type(rawget(obj, "setKit")) == "function" and type(rawget(obj, "setSkin")) == "function" then
                if rawget(obj, "handL") or rawget(obj, "fake") or rawget(obj, "model") then
                    self._armsInst = obj
                    break
                end
            end
        end
    end)
    return self._armsInst
end

function ViewmodelChanger:_toneColor(cfg)
    local tones = self._cosmeticConfig and self._cosmeticConfig.SkinTones
    local idx = tonumber(cfg.skinToneIndex) or 0
    if idx <= 0 or type(tones) ~= "table" then
        return nil
    end
    local c = tones[idx]
    if typeof(c) == "Color3" then
        return c
    end
    return nil
end

function ViewmodelChanger:_paintTone(hands, color)
    if not hands or typeof(color) ~= "Color3" then
        return
    end
    for _, name in ipairs({ "Rightarm", "Leftarm", "RightSkin", "LeftSkin" }) do
        local p = hands:FindFirstChild(name, true)
        if p and p:IsA("BasePart") then
            p.Color = color
        end
    end
end

function ViewmodelChanger:_clearGloves(hands)
    local gloves = hands:FindFirstChild("Gloves")
    if not gloves then
        gloves = Instance.new("Folder")
        gloves.Name = "Gloves"
        gloves.Parent = hands
    end
    for _, c in ipairs(gloves:GetChildren()) do
        if c:GetAttribute("HiveLineVM") == true then
            pcall(function()
                c:Destroy()
            end)
        end
    end
    return gloves
end

function ViewmodelChanger:_weldOutfitSleeves(hands, outfitId)
    local assets = self.app.services.ReplicatedStorage:FindFirstChild("Assets")
    local folder = assets and assets:FindFirstChild("Outfits") and assets.Outfits:FindFirstChild(outfitId)
    if not folder then
        return false
    end
    local gloves = self:_clearGloves(hands)
    local function attach(sideName, armName)
        local src = folder:FindFirstChild(sideName)
        local arm = hands:FindFirstChild(armName)
        if not (src and arm and arm:IsA("BasePart")) then
            return
        end
        local clone = src:Clone()
        clone:SetAttribute("HiveLineVM", true)
        clone.Name = "HL_" .. outfitId .. "_" .. sideName
        clone.Parent = gloves
        for _, d in ipairs(clone:GetDescendants()) do
            if d:IsA("BasePart") then
                d.Anchored = false
                d.CanCollide = false
                d.CanQuery = false
                d.CanTouch = false
                d.Massless = true
                -- prefer Motor6D to Rig attachment if present
                local rig = arm:FindFirstChild("Gloves") or arm:FindFirstChild("Rig")
                local welded = false
                if rig and rig:IsA("Attachment") then
                    local att = d:FindFirstChildWhichIsA("Attachment", true)
                    if att then
                        local m = Instance.new("RigidConstraint")
                        -- RigidConstraint needs attachments; fallback weld if missing API quirks
                        pcall(function()
                            m.Attachment0 = rig
                            m.Attachment1 = att
                            m.Parent = d
                            welded = true
                        end)
                    end
                end
                if not welded then
                    d.CFrame = arm.CFrame
                    local w = Instance.new("WeldConstraint")
                    w.Part0 = arm
                    w.Part1 = d
                    w.Parent = d
                end
            end
        end
    end
    attach("Right Arm", "Rightarm")
    attach("Left Arm", "Leftarm")
    return true
end

function ViewmodelChanger:_applyOutfit(hands, cfg)
    local label = cfg.outfitLabel or "Default (none)"
    if label == "Default (none)" or label == "" then
        self:_clearGloves(hands)
        return
    end
    local o = self._outfitByName[label]
    if not o then
        return
    end

    local arms = self:_findArmsController()
    if arms and type(arms.setKit) == "function" then
        local ok = pcall(function()
            arms:setKit(o.Id)
        end)
        if ok then
            return
        end
    end

    -- Fallback visuals
    if typeof(o.Arms) == "Color3" then
        self:_clearGloves(hands)
        self:_paintTone(hands, o.Arms)
        return
    end
    self:_weldOutfitSleeves(hands, o.Id)
end

function ViewmodelChanger:_applySkin(hands, cfg)
    local color = self:_toneColor(cfg)
    if not color then
        return
    end
    local arms = self:_findArmsController()
    if arms and type(arms.setSkin) == "function" then
        local dummy = Instance.new("Model")
        local bc = Instance.new("BodyColors")
        bc.HeadColor3 = color
        bc.RightArmColor3 = color
        bc.LeftArmColor3 = color
        bc.TorsoColor3 = color
        bc.Parent = dummy
        local ok = pcall(function()
            arms:setSkin(dummy)
        end)
        dummy:Destroy()
        if ok then
            return
        end
    end
    self:_paintTone(hands, color)
end

function ViewmodelChanger:_matKey(cfg)
    return table.concat({
        tostring(cfg.handMaterial or ""),
        tostring(cfg.handColor or ""),
        tostring(cfg.handTransparency or 0),
        tostring(cfg.weaponMaterial or ""),
        tostring(cfg.weaponColor or ""),
        tostring(cfg.weaponTransparency or 0),
        tostring(cfg.stripSurfaces ~= false),
    }, "|")
end

function ViewmodelChanger:_tick()
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.viewmodel
    if not cfg or not cfg.enabled then
        return
    end
    self:_resolve()
    local hands, vm = self:_findHands()
    if not hands and not vm then
        return
    end
    local outfitKey = tostring(cfg.outfitLabel or "")
    local toneKey = tostring(cfg.skinToneIndex or 0)
    if hands then
        local gloves = hands:FindFirstChild("Gloves")
        local missingSleeves = true
        if gloves then
            for _, c in ipairs(gloves:GetChildren()) do
                if c:GetAttribute("HiveLineVM") == true then
                    missingSleeves = false
                    break
                end
            end
        end
        if outfitKey ~= self._lastOutfit or missingSleeves then
            self:_applyOutfit(hands, cfg)
            self._lastOutfit = outfitKey
        end
        if toneKey ~= self._lastTone then
            self:_applySkin(hands, cfg)
            self._lastTone = toneKey
        else
            local color = self:_toneColor(cfg)
            if color then
                self:_paintTone(hands, color)
            end
        end
    end
    -- materials every tick while keepApplied (weapon swaps / SA resets)
    self:_applyMaterials(hands, vm, cfg)
    self._lastMatKey = self:_matKey(cfg)
end

function ViewmodelChanger:applyNow()
    if not self:_alive() then
        return
    end
    self:_resolve()
    local cfg = self.app.config.viewmodel
    if not cfg then
        return
    end
    local hands, vm = self:_findHands()
    if not hands and not vm then
        return false, "no viewmodel (go first-person / hold a gun)"
    end
    if hands then
        self:_applyOutfit(hands, cfg)
        self:_applySkin(hands, cfg)
    end
    self:_applyMaterials(hands, vm, cfg)
    self._lastMatKey = self:_matKey(cfg)
    return true
end

function ViewmodelChanger:start()
    self:stop()
    self:_resolve()
    self._acc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        if not self:_alive() then
            return
        end
        local cfg = self.app.config.viewmodel
        if not cfg or not cfg.enabled or not cfg.keepApplied then
            return
        end
        self._acc += dt
        if self._acc < (cfg.refreshSec or 0.5) then
            return
        end
        self._acc = 0
        pcall(function()
            self:_tick()
        end)
    end)
end

function ViewmodelChanger:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    local hands = self:_findHands()
    if hands then
        pcall(function()
            self:_clearGloves(hands)
        end)
    end
end

function ViewmodelChanger:sync()
    local cfg = self.app.config.viewmodel
    if cfg and cfg.enabled then
        if not self._conn then
            self:start()
        end
        self:applyNow()
    else
        self:stop()
    end
end

return ViewmodelChanger
