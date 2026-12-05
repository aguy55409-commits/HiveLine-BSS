local FALLBACK_FIELDS = {
    ["Sunflower Field"] = Vector3.new(-206, 4, 179),
    ["Dandelion Field"] = Vector3.new(-31, 4, 220),
    ["Mushroom Field"] = Vector3.new(-94, 4, 116),
    ["Blue Flower Field"] = Vector3.new(113, 4, 104),
    ["Clover Field"] = Vector3.new(174, 4, 190),
    ["Strawberry Field"] = Vector3.new(-179, 4, -10),
    ["Spider Field"] = Vector3.new(-266, 20, -5),
    ["Bamboo Field"] = Vector3.new(135, 20, -30),
    ["Pineapple Patch"] = Vector3.new(261, 50, 199),
    ["Cactus Field"] = Vector3.new(-194, 68, -107),
    ["Pumpkin Patch"] = Vector3.new(-189, 50, -194),
    ["Mountain Top Field"] = Vector3.new(72, 176, -167),
    ["Rose Field"] = Vector3.new(-328, 20, 124),
    ["Pepper Patch"] = Vector3.new(-487, 100, 48),
    ["Coconut Field"] = Vector3.new(-255, 72, 471),
    ["Stump Field"] = Vector3.new(422, 97, -174),
    ["Pine Tree Forest"] = Vector3.new(-318, 65, -151),
    ["Cabbage Patch"] = Vector3.new(-420, 40, 100),
}

local MOB_ROOTS = { "Monsters", "FieldBosses", "Vicious" }

local BeeSwarm = {}
BeeSwarm.__index = BeeSwarm

function BeeSwarm.new(services)
    local self = setmetatable({
        services = services,
        fieldZones = nil,
        _fields = {},
        _fieldsDirty = true,
        _skipTokens = {},
        _skipPositions = {},
        _failUntil = {},
        _collectibles = nil,
        _tokenNameByTexture = nil,
        _tokenCache = nil,
        _tokenCacheTime = 0,
        _tokenCacheInterval = 0.14,
        _filterParseCache = {},
    }, BeeSwarm)
    self:refreshFields()
    return self
end

function BeeSwarm:setFieldZones(fieldZones)
    self.fieldZones = fieldZones
end

function BeeSwarm:_collectiblesFolder()
    if self._collectibles and self._collectibles.Parent then
        return self._collectibles
    end
    self._collectibles = self.services.Workspace:FindFirstChild("Collectibles")
    return self._collectibles
end

function BeeSwarm:_positionKey(pos)
    return string.format(
        "%d,%d,%d",
        math.floor(pos.X + 0.5),
        math.floor(pos.Y + 0.5),
        math.floor(pos.Z + 0.5)
    )
end

function BeeSwarm:markTokenSkipped(token)
    if not token then
        return
    end
    self._skipTokens[token] = true
    if token.Position then
        self._skipPositions[self:_positionKey(token.Position)] = true
    end
    if token.Parent and not token:FindFirstChild("Collected") then
        local tag = Instance.new("Folder")
        tag.Name = "Collected"
        tag.Parent = token
    end
end

function BeeSwarm:tokenPickupSucceeded(token)
    if not token or not token.Parent then
        return true
    end
    if token:FindFirstChild("Collected") then
        return true
    end
    if not self:isUncollectedToken(token) then
        return true
    end
    return false
end

-- BSS field tokens: server validates you are on/near the part (no public "give all" remote).
-- CollectibleEvent is mostly server -> client (Spawn/Collect/Destroy animations).
function BeeSwarm:pulseTouchTokensInRadius(origin, radius, root, maxCount)
    if not root or not origin then
        return 0
    end
    maxCount = maxCount or 40
    local tokens = self:collectTokensNear(origin, radius, maxCount)
    local touch = firetouchinterest
    local n = 0
    for _, token in ipairs(tokens) do
        if self:isUncollectedToken(token) then
            if touch then
                pcall(function()
                    touch(token, root, 0)
                    touch(token, root, 1)
                end)
            end
            n += 1
        end
    end
    task.defer(function()
        for _, token in ipairs(tokens) do
            if self:tokenPickupSucceeded(token) then
                self:markTokenSkipped(token)
            end
        end
    end)
    return n
end

local TOKEN_SNAP_OFFSET = Vector3.new(0, 0.35, 0)

function BeeSwarm:_tokenSnapCFrame(token)
    return CFrame.new(token.Position + TOKEN_SNAP_OFFSET)
end

function BeeSwarm:_triggerHarvestPulse()
    local hive = getgenv().HiveLine
    if not hive or not hive.toolHooks then
        return
    end
    pcall(function()
        hive.toolHooks:tryEquipCollector()
        local lc = hive.toolHooks:_getLocalCollect()
        if lc then
            hive.toolHooks:_toolCollectOnce(lc)
        end
    end)
end

function BeeSwarm:_runGroundCollect(root, token, duration, onPulse, positionGuard, opts)
    opts = opts or {}
    if not root.Parent or not token.Parent then
        return
    end

    local hum = root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end

    local pulseEvery = opts.pulseEvery or 0.05
    local snapOffset = opts.snapOffset or TOKEN_SNAP_OFFSET
    local endsAt = os.clock() + duration
    local attempt = 0

    while os.clock() < endsAt do
        if not root.Parent or not token.Parent then
            break
        end
        if not self:isUncollectedToken(token) then
            break
        end

        attempt += 1
        local tpos = token.Position
        local y = tpos.Y + snapOffset.Y
        if hum and self.services.Players.LocalPlayer then
            local keepGround = math.abs(tpos.Y - root.Position.Y) < 10
            if keepGround and hum.FloorMaterial ~= Enum.Material.Air then
                y = root.Position.Y
            end
        end

        local snap = CFrame.new(tpos.X, y, tpos.Z)
        root.CFrame = snap
        if positionGuard then
            positionGuard:setTarget(snap)
        end

        if onPulse then
            onPulse()
        end
        self:_triggerHarvestPulse()

        if self:tokenPickupSucceeded(token) then
            break
        end

        task.wait(pulseEvery)
    end
end

function BeeSwarm:_runHoverCollect(root, token, duration, onPulse, positionGuard, opts)
    opts = opts or {}
    if not root.Parent or not token.Parent then
        return
    end

    local hum = root.Parent:FindFirstChildOfClass("Humanoid")
    local wasPlatform = hum and hum.PlatformStand
    if hum then
        hum.PlatformStand = true
    end

    local pulseEvery = opts.pulseEvery or 0.04
    local snapOffset = opts.snapOffset or TOKEN_SNAP_OFFSET
    local rs = self.services.RunService
    local endsAt = os.clock() + duration
    local nextPulse = 0

    local conn = rs.Heartbeat:Connect(function()
        if not root.Parent or not token.Parent then
            return
        end
        local snap = CFrame.new(token.Position + snapOffset)
        root.CFrame = snap
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if positionGuard then
            positionGuard:setTarget(snap)
        end
        if hum and hum.Parent then
            hum.PlatformStand = true
        end
        if onPulse and os.clock() >= nextPulse then
            nextPulse = os.clock() + pulseEvery
            onPulse()
        end
    end)

    if onPulse then
        onPulse()
        nextPulse = os.clock() + pulseEvery
    end

    while os.clock() < endsAt do
        if not root.Parent or not token.Parent then
            break
        end
        task.wait()
    end

    conn:Disconnect()

    if hum and hum.Parent then
        hum.PlatformStand = wasPlatform == true
    end
    if root.Parent then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
end

function BeeSwarm:claimToken(token, root, holdSeconds, positionGuard, farmCfg)
    if not token or not root or not self:isUncollectedToken(token) then
        return false
    end

    farmCfg = farmCfg or {}
    holdSeconds = holdSeconds or 0.1
    local touch = firetouchinterest
    local retries = math.clamp(farmCfg.retryCount or 2, 0, 4)
    local pulseEvery = farmCfg.touchPulseRate or 0.035
    local verifyDelay = farmCfg.verifyDelay or 0.06

    local function pulseTouch()
        if not token.Parent or not root.Parent then
            return
        end
        if touch then
            pcall(function()
                touch(token, root, 0)
                touch(token, root, 1)
            end)
        end
        local char = root.Parent
        if char then
            local extra = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
            if extra and touch then
                pcall(function()
                    touch(token, extra, 0)
                    touch(token, extra, 1)
                end)
            end
        end
    end

    local offsets = {
        TOKEN_SNAP_OFFSET,
        Vector3.new(0.15, 0.35, 0),
        Vector3.new(-0.15, 0.35, 0),
        Vector3.new(0, 0.55, 0),
    }

    for attempt = 1, retries + 1 do
        if not self:isUncollectedToken(token) then
            return self:tokenPickupSucceeded(token)
        end

        local hold = holdSeconds + (attempt - 1) * 0.06
        local offset = offsets[((attempt - 1) % #offsets) + 1]
        local collectFn = self._runGroundCollect
        if farmCfg.groundCollect == false then
            collectFn = self._runHoverCollect
        end
        collectFn(self, root, token, hold, pulseTouch, positionGuard, {
            pulseEvery = pulseEvery,
            snapOffset = offset,
        })

        task.wait(verifyDelay)

        if self:tokenPickupSucceeded(token) then
            self:markTokenSkipped(token)
            return true
        end
    end

    return false
end

function BeeSwarm:playerOnField()
    if not self.fieldZones then
        return true
    end
    local root = self.services.Players.LocalPlayer.Character
    local hrp = root and root:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return false
    end
    return self.fieldZones:isInAnyField(hrp.Position)
end

function BeeSwarm:tokenTextureId(token)
    local front = token and token:FindFirstChild("FrontDecal")
    if not front or not front:IsA("Decal") then
        return nil
    end
    local id = tostring(front.Texture):match("%d+")
    return id
end

function BeeSwarm:buildTokenNameCache()
    if self._tokenNameByTexture then
        return
    end
    local map = {}
    local rs = self.services.ReplicatedStorage

    local bucket = rs:FindFirstChild("Collectibles")
    if bucket then
        for _, child in ipairs(bucket:GetChildren()) do
            if child:IsA("ModuleScript") then
                local icon = child:FindFirstChild("Icon")
                if icon and icon:IsA("Decal") then
                    local id = tostring(icon.Texture):match("%d+")
                    if id then
                        map[id] = child.Name
                    end
                end
                local iconPlus = child:FindFirstChild("IconPlus")
                if iconPlus and iconPlus:IsA("Decal") then
                    local id = tostring(iconPlus.Texture):match("%d+")
                    if id then
                        map[id] = child.Name .. "+"
                    end
                end
            end
        end
    end

    local buffs = rs:FindFirstChild("Buffs")
    if buffs then
        for _, child in ipairs(buffs:GetChildren()) do
            if child:IsA("Decal") and child.Name:find("Icon") then
                local id = tostring(child.Texture):match("%d+")
                local name = child.Name:gsub(" Icon", "")
                if id then
                    map[id] = name
                end
            end
        end
    end

    self._tokenNameByTexture = map
end

function BeeSwarm:tokenDisplayName(token)
    self:buildTokenNameCache()
    local id = self:tokenTextureId(token)
    if id and self._tokenNameByTexture[id] then
        return self._tokenNameByTexture[id]
    end
    if id then
        return "Token " .. id
    end
    return "Token"
end

function BeeSwarm:markFieldsDirty()
    self._fieldsDirty = true
end

function BeeSwarm:_zoneCenter(zone)
    if zone:IsA("BasePart") then
        return zone.CFrame.Position
    end
    if zone:IsA("Model") then
        if zone.PrimaryPart then
            return zone.PrimaryPart.Position
        end
        local cf = zone:GetBoundingBox()
        return cf.Position
    end
    local part = zone:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

function BeeSwarm:refreshFields()
    self._fields = {}
    for name, pos in pairs(FALLBACK_FIELDS) do
        self._fields[name] = pos
    end

    local zones = self.services.Workspace:FindFirstChild("FlowerZones")
    if zones then
        for _, zone in ipairs(zones:GetChildren()) do
            local center = self:_zoneCenter(zone)
            if center then
                self._fields[zone.Name] = center
            end
        end
    end

    local map = self.services.Workspace:FindFirstChild("Map")
    if map then
        local fz = map:FindFirstChild("FlowerZones")
        if fz then
            for _, zone in ipairs(fz:GetChildren()) do
                local center = self:_zoneCenter(zone)
                if center then
                    self._fields[zone.Name] = center
                end
            end
        end
    end

    self._fieldsDirty = false
end

function BeeSwarm:fieldNames()
    if self._fieldsDirty then
        self:refreshFields()
    end
    local names = {}
    for name in pairs(self._fields) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function BeeSwarm:fieldPosition(fieldName)
    if self._fieldsDirty then
        self:refreshFields()
    end
    return self._fields[fieldName]
end

function BeeSwarm:_fieldRaycastInclude(fieldPart)
    local include = {}
    if not fieldPart then
        return include
    end
    if fieldPart:IsA("BasePart") then
        include[#include + 1] = fieldPart
    end
    for _, desc in ipairs(fieldPart:GetDescendants()) do
        if desc:IsA("BasePart") and desc.Transparency < 1 then
            include[#include + 1] = desc
        end
    end
    return include
end

-- Stand on the flower patch (FlowerZones part + ZoneGroup), not mid-air above the part center.
function BeeSwarm:snapToFieldSurface(fieldPart, worldPos, opts)
    opts = opts or {}
    local hip = opts.hip or 2.25
    local xz = Vector3.new(worldPos.X, 0, worldPos.Z)

    local include = self:_fieldRaycastInclude(fieldPart)
    if #include > 0 then
        local topHint = worldPos.Y
        if fieldPart and fieldPart:IsA("BasePart") then
            topHint = fieldPart.Position.Y + fieldPart.Size.Y * 0.5
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances = include
        local origin = Vector3.new(worldPos.X, topHint + 60, worldPos.Z)
        local result = self.services.Workspace:Raycast(origin, Vector3.new(0, -160, 0), params)
        if result then
            return CFrame.new(result.Position + Vector3.new(0, hip, 0))
        end
        if fieldPart and fieldPart:IsA("BasePart") then
            local localPt = fieldPart.CFrame:PointToObjectSpace(worldPos)
            local onTop = fieldPart.CFrame:PointToWorldSpace(
                Vector3.new(localPt.X, fieldPart.Size.Y * 0.5, localPt.Z)
            )
            return CFrame.new(onTop + Vector3.new(0, hip, 0))
        end
    end

    return CFrame.new(xz.X, worldPos.Y + hip, xz.Z)
end

function BeeSwarm:raycastStandCFrame(target, lift, fieldPart)
    if fieldPart then
        return self:snapToFieldSurface(fieldPart, target, { hip = lift or 2.25 })
    end
    lift = lift or 2.5
    local character = self.services.Players.LocalPlayer.Character
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Blacklist
    if character then
        params.FilterDescendantsInstances = { character }
    end
    local origin = target + Vector3.new(0, 120, 0)
    local result = self.services.Workspace:Raycast(origin, Vector3.new(0, -280, 0), params)
    if result then
        return CFrame.new(result.Position + Vector3.new(0, lift, 0))
    end
    return CFrame.new(target + Vector3.new(0, lift, 0))
end

function BeeSwarm:teleportToField(fieldName, root, fieldZones)
    local pos = self:fieldPosition(fieldName)
    if not pos or not root then
        return false
    end
    local part = fieldZones and fieldZones.getPlatform and fieldZones:getPlatform(fieldName)
    root.CFrame = self:raycastStandCFrame(pos, 2.25, part)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    return true
end

-- Macro-style collectible check: flat token in Workspace.Collectibles (YVector.Y == 1),
-- visible part "C" with FrontDecal, no Collected tag.
function BeeSwarm:isUncollectedToken(token)
    if not token or not token.Parent then
        return false
    end
    if self._skipTokens[token] then
        return false
    end
    if token.Position then
        if self._skipPositions[self:_positionKey(token.Position)] then
            return false
        end
    end
    if token.Parent ~= self:_collectiblesFolder() then
        return false
    end
    if token.Name ~= "C" or not token:IsA("BasePart") then
        return false
    end
    if token.Transparency > 0.05 then
        return false
    end
    if token:FindFirstChild("Collected") then
        return false
    end
    if token.CFrame.YVector.Y ~= 1 then
        return false
    end
    local front = token:FindFirstChild("FrontDecal")
    if not front or not front:IsA("Decal") or front.Transparency >= 1 then
        return false
    end
    return true
end

function BeeSwarm:iterTokens()
    local collectibles = self.services.Workspace:FindFirstChild("Collectibles")
    if not collectibles then
        return function() end
    end
    local list = collectibles:GetChildren()
    local i = 0
    return function()
        while true do
            i += 1
            local child = list[i]
            if child == nil then
                return nil
            end
            if self:isUncollectedToken(child) then
                return child
            end
        end
    end
end

local TOKEN_PRIORITY_KEYWORDS = {
    { "sprout", 100 },
    { "star", 96 },
    { "gift", 94 },
    { "ticket", 92 },
    { "diamond", 90 },
    { "tabby", 88 },
    { "glue", 86 },
    { "festive", 85 },
    { "royal", 84 },
    { "moon", 83 },
    { "gold", 80 },
    { "oil", 78 },
    { "enzymes", 77 },
    { "tropical", 72 },
    { "honey", 70 },
    { "gumdrop", 55 },
    { "pollen", 40 },
    { "ability", 38 },
    { "bomb", 35 },
    { "boost", 30 },
}

function BeeSwarm:tokenPriorityScore(token)
    local name = string.lower(self:tokenDisplayName(token))
    local best = 10
    for _, entry in ipairs(TOKEN_PRIORITY_KEYWORDS) do
        if string.find(name, entry[1], 1, true) then
            best = math.max(best, entry[2])
        end
    end
    return best
end

function BeeSwarm:_parseKeywords(text)
    if self._filterParseCache[text] then
        return self._filterParseCache[text]
    end
    local list = {}
    if type(text) == "string" and text:gsub("%s", "") ~= "" then
        for piece in string.gmatch(text:lower(), "[^,%s]+") do
            list[#list + 1] = piece
        end
    end
    self._filterParseCache[text] = list
    return list
end

function BeeSwarm:markTokenFailed(token, seconds)
    seconds = seconds or 8
    if token and token.Position then
        self._failUntil[self:_positionKey(token.Position)] = os.clock() + seconds
    end
end

function BeeSwarm:tokenAllowed(token, farmCfg)
    farmCfg = farmCfg or {}
    if not self:isUncollectedToken(token) then
        return false
    end

    local key = self:_positionKey(token.Position)
    local untilT = self._failUntil[key]
    if untilT and os.clock() < untilT then
        return false
    end

    local score = self:tokenPriorityScore(token)
    local minP = farmCfg.minPriority or 0
    if score < minP then
        return false
    end

    local name = string.lower(self:tokenDisplayName(token))
    local allow = self:_parseKeywords(farmCfg.allowFilter or "")
    if #allow > 0 then
        local ok = false
        for _, kw in ipairs(allow) do
            if string.find(name, kw, 1, true) then
                ok = true
                break
            end
        end
        if not ok then
            return false
        end
    end

    local deny = self:_parseKeywords(farmCfg.denyFilter or "")
    for _, kw in ipairs(deny) do
        if string.find(name, kw, 1, true) then
            return false
        end
    end

    if farmCfg.fieldOnly and self.fieldZones then
        local inside = self.fieldZones:isInAnyField(token.Position)
        if not inside then
            return false
        end
    end

    if farmCfg.nearestFieldOnly and self.fieldZones then
        local root = self.services.Players.LocalPlayer.Character
        local hrp = root and root:FindFirstChild("HumanoidRootPart")
        if hrp then
            local playerField = self.fieldZones:nearestField(hrp.Position)
            if playerField and not self.fieldZones:isInField(playerField, token.Position) then
                return false
            end
        end
    end

    return true
end

function BeeSwarm:refreshTokenCache(force)
    local now = os.clock()
    if not force and self._tokenCache and now - self._tokenCacheTime < self._tokenCacheInterval then
        return self._tokenCache
    end
    self._tokenCacheTime = now
    local list = {}
    local folder = self:_collectiblesFolder()
    if folder then
        for _, child in ipairs(folder:GetChildren()) do
            if self:isUncollectedToken(child) then
                list[#list + 1] = child
            end
        end
    end
    self._tokenCache = list
    return list
end

function BeeSwarm:queryTokens(origin, radius, farmCfg, maxCount)
    farmCfg = farmCfg or {}
    maxCount = maxCount or 80
    local cache = self:refreshTokenCache()
    local pool = {}
    for _, part in ipairs(cache) do
        if self:tokenAllowed(part, farmCfg) then
            local dist = (part.Position - origin).Magnitude
            if dist <= radius then
                pool[#pool + 1] = { part = part, dist = dist }
            end
        end
    end
    table.sort(pool, function(a, b)
        return a.dist < b.dist
    end)
    if #pool > maxCount then
        local trimmed = {}
        for i = 1, maxCount do
            trimmed[i] = pool[i]
        end
        pool = trimmed
    end
    return pool
end

function BeeSwarm:pickTokenNear(origin, radius, mode, maxCandidates, farmCfg)
    farmCfg = farmCfg or {}
    maxCandidates = maxCandidates or 12
    local pool = self:queryTokens(origin, radius, farmCfg, math.max(maxCandidates * 3, 40))
    if #pool == 0 then
        return nil
    end

    if mode == "Nearest" then
        return pool[1].part
    end

    table.sort(pool, function(a, b)
        local distWeight = farmCfg.distWeight or 0.09
        local sa = self:tokenPriorityScore(a.part) - a.dist * distWeight
        local sb = self:tokenPriorityScore(b.part) - b.dist * distWeight
        if sa == sb then
            return a.dist < b.dist
        end
        return sa > sb
    end)

    return pool[1].part
end

function BeeSwarm:readCoreStats(localPlayer)
    local snap = self:readHiveSnapshot(localPlayer)
    if not snap then
        return nil, nil
    end
    return snap.honey, snap.pollen
end

function BeeSwarm:readHiveSnapshot(localPlayer)
    local player = localPlayer or self.services.Players.LocalPlayer
    local core = player:FindFirstChild("CoreStats")
    if not core then
        return nil
    end

    local function num(childName)
        local v = core:FindFirstChild(childName)
        if v and (v:IsA("IntValue") or v:IsA("NumberValue") or v:IsA("DoubleConstrainedValue")) then
            return v.Value
        end
        return nil
    end

    local snap = {
        honey = num("Honey"),
        pollen = num("Pollen"),
        capacity = num("Capacity") or num("PollenCapacity") or num("MaxPollen"),
        tickets = num("Tickets"),
        gunpowder = num("Gunpowder"),
    }

    pcall(function()
        local cache = require(self.services.ReplicatedStorage.ClientStatCache):Get()
        if type(cache) == "table" then
            snap.capacity = snap.capacity
                or cache.Capacity
                or cache.PollenCapacity
                or cache.BackpackCapacity
            snap.tickets = snap.tickets or cache.Tickets
            snap.honey = snap.honey or cache.Honey
            snap.pollen = snap.pollen or cache.Pollen
        end
    end)

    if not snap.capacity or snap.capacity <= 0 then
        snap.capacity = math.max(snap.pollen or 0, 10000)
    end

    return snap
end

function BeeSwarm:_promoCodeEvent()
    local events = self.services.ReplicatedStorage:FindFirstChild("Events")
    if not events then
        return nil
    end
    return events:FindFirstChild("PromoCodeEvent")
end

function BeeSwarm:redeemPromoCode(code)
    if type(code) ~= "string" or code:gsub("%s", "") == "" then
        return false
    end
    local ev = self:_promoCodeEvent()
    if not ev or not ev.FireServer then
        return false
    end
    local ok = pcall(function()
        ev:FireServer(code)
    end)
    return ok
end

function BeeSwarm:teleportToHive(localPlayer, root)
    if not root then
        return false
    end
    local player = localPlayer or self.services.Players.LocalPlayer
    local combs = self.services.Workspace:FindFirstChild("Honeycombs")
    if combs then
        for _, hive in ipairs(combs:GetChildren()) do
            local owner = hive:FindFirstChild("Owner") or hive:FindFirstChild("HiveOwner")
            if owner and owner.Value == player.Name then
                local stand = hive:FindFirstChild("Spawn")
                    or hive:FindFirstChild("HoneySpawn")
                    or hive:FindFirstChild("Platform")
                    or hive.PrimaryPart
                    or hive:FindFirstChildWhichIsA("BasePart", true)
                if stand then
                    local y = stand.Position + Vector3.new(0, 5, 0)
                    root.CFrame = CFrame.new(y)
                    return true
                end
            end
        end
    end
    root.CFrame = CFrame.new(-16, 6, 296)
    return true
end

function BeeSwarm:teleportToSpawn(root)
    if not root then
        return false
    end
    local spawn = self.services.Workspace:FindFirstChild("Spawn")
    if spawn and spawn:IsA("BasePart") then
        root.CFrame = spawn.CFrame + Vector3.new(0, 4, 0)
        return true
    end
    root.CFrame = CFrame.new(0, 10, 0)
    return true
end

function BeeSwarm:collectTokensNear(origin, radius, maxCount)
    local found = {}
    local collectibles = self.services.Workspace:FindFirstChild("Collectibles")
    if not collectibles then
        return found
    end

    for _, part in ipairs(collectibles:GetChildren()) do
        if self:isUncollectedToken(part) then
            local dist = (part.Position - origin).Magnitude
            if dist <= radius then
                table.insert(found, { part = part, dist = dist })
            end
        end
    end

    table.sort(found, function(a, b)
        return a.dist < b.dist
    end)

    local out = {}
    local limit = maxCount or #found
    for idx = 1, math.min(limit, #found) do
        out[idx] = found[idx].part
    end
    return out
end

local THREAT_NAMES = {
    "snail", "ladybug", "rhino", "spider", "scorpion", "mantis", "werewolf",
    "vicious", "mondo", "crab", "ant", "ufo", "stump", "king", "rogue",
}

local function looksThreatening(model, localPlayer)
    if not model:IsA("Model") then
        return false
    end
    if model == localPlayer.Character then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        return false
    end
    local name = string.lower(model.Name)
    for _, key in ipairs(THREAT_NAMES) do
        if string.find(name, key, 1, true) then
            return true
        end
    end
    if model.Parent and string.lower(model.Parent.Name) == "monsters" then
        return true
    end
    return false
end

function BeeSwarm:nearestThreat(origin, radius, localPlayer)
    local nearest, nearestDist = nil, radius
    local function scan(container)
        if not container then
            return
        end
        for _, child in ipairs(container:GetChildren()) do
            if looksThreatening(child, localPlayer) then
                local root = child.PrimaryPart or child:FindFirstChild("HumanoidRootPart") or child:FindFirstChildWhichIsA("BasePart")
                if root then
                    local d = (root.Position - origin).Magnitude
                    if d < nearestDist then
                        nearestDist = d
                        nearest = root
                    end
                end
            end
        end
    end

    for _, rootName in ipairs(MOB_ROOTS) do
        scan(self.services.Workspace:FindFirstChild(rootName))
    end
    return nearest, nearestDist
end

return BeeSwarm