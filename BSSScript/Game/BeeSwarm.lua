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
        _tokenCacheInterval = 0.07,
        _filterParseCache = {},
        monsterInfo = nil,
    }, BeeSwarm)
    self:refreshFields()
    return self
end

function BeeSwarm:setFieldZones(fieldZones)
    self.fieldZones = fieldZones
end

function BeeSwarm:setMonsterInfo(monsterInfo)
    self.monsterInfo = monsterInfo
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
                    touch(root, token, 0)
                    touch(root, token, 1)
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

function BeeSwarm:_runHoverCollect(root, token, duration, onPulse, positionGuard, pulseRate)
    if not root.Parent or not token.Parent then
        return
    end

    pulseRate = math.max(tonumber(pulseRate) or 0.03, 0.016)
    local hum = root.Parent:FindFirstChildOfClass("Humanoid")
    local wasPlatform = hum and hum.PlatformStand
    if hum then
        hum.PlatformStand = true
    end

    local rs = self.services.RunService
    local endsAt = os.clock() + duration
    local pulseAcc = 0
    local conn = rs.Heartbeat:Connect(function(dt)
        if not root.Parent or not token.Parent then
            return
        end
        local snap = self:_tokenSnapCFrame(token)
        root.CFrame = snap
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if positionGuard then
            positionGuard:setTarget(snap)
        end
        if hum and hum.Parent then
            hum.PlatformStand = true
        end
        pulseAcc += dt
        if onPulse and pulseAcc >= pulseRate then
            pulseAcc = 0
            onPulse()
        end
    end)

    if onPulse then
        onPulse()
    end

    while os.clock() < endsAt do
        if not root.Parent or not token.Parent then
            break
        end
        if self:tokenPickupSucceeded(token) then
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

function BeeSwarm:claimToken(token, root, holdSeconds, positionGuard, opts)
    if not token or not root or not self:isUncollectedToken(token) then
        return false
    end

    opts = opts or {}
    holdSeconds = holdSeconds or 0.12
    local retries = math.max(tonumber(opts.retries) or 2, 0)
    local pulseRate = opts.pulseRate or 0.028
    local vacuum = opts.vacuumRadius or 0
    local maxClaim = math.max(tonumber(opts.maxClaimSeconds) or 2.5, 0.4)
    local failCd = tonumber(opts.failCooldown) or 4
    local touch = firetouchinterest
    local started = os.clock()

    local function pulseTouch()
        if touch and token.Parent and root.Parent then
            pcall(function()
                touch(token, root, 0)
                touch(token, root, 1)
            end)
            local vis = token:FindFirstChild("HiveLine_HitboxVis", true)
            if vis and vis:IsA("BasePart") then
                pcall(function()
                    touch(vis, root, 0)
                    touch(vis, root, 1)
                end)
            end
        end
        if vacuum > 0 then
            self:pulseTouchTokensInRadius(token.Position, vacuum, root, opts.vacuumMax or 18)
        end
    end

    for attempt = 0, retries do
        if os.clock() - started >= maxClaim then
            break
        end
        local remain = maxClaim - (os.clock() - started)
        local hold = math.min(holdSeconds + attempt * 0.03, remain)
        if hold <= 0.02 then
            break
        end
        self:_runHoverCollect(root, token, hold, pulseTouch, positionGuard, pulseRate)
        if self:tokenPickupSucceeded(token) then
            self:markTokenSkipped(token)
            if vacuum > 0 then
                self:pulseTouchTokensInRadius(root.Position, vacuum, root, opts.vacuumMax or 18)
            end
            return true
        end
    end

    local ok = self:tokenPickupSucceeded(token)
    if ok then
        self:markTokenSkipped(token)
        return true
    end

    -- Stuck boost / unclaimed token — blacklist briefly and move on.
    self:markTokenFailed(token, failCd)
    return false
end

function BeeSwarm:claimTokenChain(origin, root, cfg, positionGuard)
    cfg = cfg or {}
    local chain = math.clamp(tonumber(cfg.chainCount) or 1, 1, 24)
    local claimed = 0
    local seen = {}
    local pos = origin
    local maxClaim = cfg.maxClaimSeconds or 2.5
    local failCd = cfg.failCooldown or 4

    for _ = 1, chain do
        local token = self:pickTokenNear(
            pos,
            cfg.scanRadius or 120,
            cfg.tokenPick or "Priority",
            cfg.tokenCandidates or 48,
            cfg
        )
        if not token or seen[token] then
            break
        end
        seen[token] = true
        local ok = self:claimToken(token, root, cfg.collectHold or 0.14, positionGuard, {
            retries = cfg.retryCount or 3,
            pulseRate = cfg.touchPulseRate or 0.025,
            vacuumRadius = cfg.vacuumRadius or 10,
            vacuumMax = cfg.vacuumMax or 22,
            maxClaimSeconds = maxClaim,
            failCooldown = failCd,
        })
        if ok then
            claimed += 1
            pos = token.Position
        else
            -- Skip and keep chain going (boosts / sticky tokens).
            continue
        end
    end

    return claimed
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

function BeeSwarm:raycastStandCFrame(target, lift)
    lift = lift or 4
    local y = self:groundYAt(target.X, target.Z, target.Y)
    if y then
        return CFrame.new(target.X, y + lift, target.Z)
    end
    return CFrame.new(target + Vector3.new(0, lift, 0))
end

function BeeSwarm:groundYAt(x, z, hintY)
    hintY = tonumber(hintY) or 0
    local character = self.services.Players.LocalPlayer.Character
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Blacklist
    local block = {}
    if character then
        block[#block + 1] = character
    end
    local markers = self.services.Workspace:FindFirstChild("HiveLineRouteMarkers")
    if markers then
        block[#block + 1] = markers
    end
    params.FilterDescendantsInstances = block
    local originY = math.max(hintY + 40, 120)
    local origin = Vector3.new(x, originY, z)
    local result = self.services.Workspace:Raycast(origin, Vector3.new(0, -400, 0), params)
    if result then
        return result.Position.Y
    end
    return hintY
end

function BeeSwarm:snapPositionOnGround(pos)
    if typeof(pos) ~= "Vector3" then
        return pos
    end
    local y = self:groundYAt(pos.X, pos.Z, pos.Y)
    return Vector3.new(pos.X, y, pos.Z)
end

function BeeSwarm:teleportToField(fieldName, root)
    local pos = self:fieldPosition(fieldName)
    if not pos or not root then
        return false
    end
    return self:teleportHrp(root, self:raycastStandCFrame(pos, 4))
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
        local sa = self:tokenPriorityScore(a.part) - a.dist * 0.02
        local sb = self:tokenPriorityScore(b.part) - b.dist * 0.02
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

function BeeSwarm:_ownerMatches(ownerInst, player)
    if not ownerInst or player == nil then
        return false
    end
    local val = ownerInst.Value
    if val == nil then
        return false
    end
    if val == player then
        return true
    end
    if typeof(val) == "Instance" and val:IsA("Player") then
        return val == player
    end
    if val == player.Name or val == player.UserId then
        return true
    end
    local s = tostring(val)
    return s == player.Name or s == tostring(player.UserId)
end

function BeeSwarm:getOwnedHiveModel(localPlayer)
    local player = localPlayer or self.services.Players.LocalPlayer
    local combs = self.services.Workspace:FindFirstChild("Honeycombs")
        or self.services.Workspace:FindFirstChild("Hives")
    if not combs then
        return nil
    end
    for _, hive in ipairs(combs:GetChildren()) do
        local owner = hive:FindFirstChild("Owner")
            or hive:FindFirstChild("HiveOwner")
            or hive:FindFirstChild("Player")
            or hive:FindFirstChild("OwnerName")
        if owner and self:_ownerMatches(owner, player) then
            return hive
        end
    end
    return nil
end

function BeeSwarm:getHiveStandPart(hive)
    if not hive then
        return nil
    end
    -- Prefer real stand/spawn parts under the owned honeycomb model.
    for _, name in ipairs({
        "Spawn",
        "HoneySpawn",
        "Platform",
        "Pad",
        "Convert",
        "Stand",
        "Floor",
        "Base",
    }) do
        local inst = hive:FindFirstChild(name, true)
        if inst and inst:IsA("BasePart") then
            return inst
        end
    end
    if hive.PrimaryPart then
        return hive.PrimaryPart
    end
    return hive:FindFirstChildWhichIsA("BasePart", true)
end

-- Oriented stand pose for HRP (top of part + HRP half-height along stand up).
function BeeSwarm:cframeOnPart(part, root)
    if not part or not part:IsA("BasePart") then
        return nil
    end
    local hrp = root
    if not hrp then
        local char = self.services.Players.LocalPlayer.Character
        hrp = char and char:FindFirstChild("HumanoidRootPart")
    end
    local halfHrp = (hrp and hrp.Size.Y or 2) * 0.5
    local top = part.CFrame * CFrame.new(0, part.Size.Y * 0.5 + halfHrp, 0)
    local look = part.CFrame.LookVector
    if look.Magnitude < 1e-3 then
        look = Vector3.new(0, 0, -1)
    end
    return CFrame.lookAt(top.Position, top.Position + Vector3.new(look.X, 0, look.Z))
end

function BeeSwarm:getHiveStandCFrame(localPlayer, _lift)
    local hive = self:getOwnedHiveModel(localPlayer)
    local stand = self:getHiveStandPart(hive)
    if not stand then
        return nil, false, nil, nil
    end
    local cf = self:cframeOnPart(stand, nil)
    if not cf then
        return nil, false, hive, stand
    end
    return cf, true, hive, stand
end

function BeeSwarm:describeOwnedHive(localPlayer)
    local hive = self:getOwnedHiveModel(localPlayer)
    local stand = self:getHiveStandPart(hive)
    if not hive then
        return "Hive: not claimed"
    end
    local standName = stand and stand.Name or "?"
    return string.format("Hive: %s · stand %s", hive.Name, standName)
end

-- Unified HRP teleport — never creates hitbox parts.
function BeeSwarm:teleportHrp(root, cf)
    if typeof(root) == "CFrame" and cf == nil then
        cf = root
        local char = self.services.Players.LocalPlayer.Character
        root = char and char:FindFirstChild("HumanoidRootPart")
    end
    if not root or typeof(cf) ~= "CFrame" then
        return false
    end
    if root.Name ~= "HumanoidRootPart" then
        local hrp = root.Parent and root.Parent:FindFirstChild("HumanoidRootPart")
        root = hrp or root
    end
    root.CFrame = cf
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
    return true
end

function BeeSwarm:teleportHrpToPart(root, part)
    local cf = self:cframeOnPart(part, root)
    if not cf then
        return false
    end
    return self:teleportHrp(root, cf)
end

function BeeSwarm:computePath(fromPos, toPos)
    if typeof(fromPos) ~= "Vector3" or typeof(toPos) ~= "Vector3" then
        return { toPos }
    end
    local pfs = self.services.PathfindingService
    if not pfs then
        return { toPos }
    end
    local path = pfs:CreatePath({
        AgentRadius = 2,
        AgentHeight = 5,
        AgentCanJump = true,
        WaypointSpacing = 6,
    })
    local ok = pcall(function()
        path:ComputeAsync(fromPos, toPos)
    end)
    if not ok or path.Status ~= Enum.PathStatus.Success then
        return { toPos }
    end
    local out = {}
    for _, wp in ipairs(path:GetWaypoints()) do
        out[#out + 1] = wp.Position
    end
    if #out == 0 then
        out[1] = toPos
    end
    return out
end

function BeeSwarm:teleportToHive(localPlayer, root)
    if not root then
        local char = self.services.Players.LocalPlayer.Character
        root = char and char:FindFirstChild("HumanoidRootPart")
    end
    if not root then
        return false
    end
    local cf, ok = self:getHiveStandCFrame(localPlayer)
    if not ok or not cf then
        return false
    end
    return self:teleportHrp(root, cf)
end

function BeeSwarm:teleportToSpawn(root)
    if not root then
        return false
    end
    local spawn = self.services.Workspace:FindFirstChild("Spawn")
    if spawn and spawn:IsA("BasePart") then
        return self:teleportHrpToPart(root, spawn)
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

function BeeSwarm:mobHitboxRadius(mobPart)
    if not mobPart then
        return 4
    end
    local model = mobPart:FindFirstAncestorOfClass("Model")
    if model and model:IsA("Model") then
        local ok, packed = pcall(function()
            local cf, size = model:GetBoundingBox()
            return size
        end)
        if ok and packed then
            return math.max(packed.X, packed.Z) * 0.5
        end
    end
    if mobPart:IsA("BasePart") then
        return math.max(mobPart.Size.X, mobPart.Size.Z) * 0.5
    end
    return 4
end

function BeeSwarm:mobOrbitCFrame(mobPart, homePos, cfg, angleRad)
    if not mobPart then
        return nil
    end
    cfg = cfg or {}
    local mobPos = mobPart.Position
    local hitR = self:mobHitboxRadius(mobPart)
    local pad = cfg.orbitRadius or cfg.mobStandoff or 4
    local stand = hitR + pad
    if self.monsterInfo then
        stand = self.monsterInfo:standoffDistance(mobPart, pad)
    end
    local flat = Vector3.new(math.cos(angleRad) * stand, 0, math.sin(angleRad) * stand)
    local y = mobPos.Y
    if cfg.lockGroundHeight ~= false and typeof(homePos) == "Vector3" then
        y = homePos.Y
    elseif typeof(homePos) == "CFrame" then
        y = homePos.Position.Y
    end
    local pos = Vector3.new(mobPos.X, y, mobPos.Z) + flat
    local look = Vector3.new(mobPos.X, y, mobPos.Z)
    return CFrame.lookAt(pos, look)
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
                    local limit = nearestDist
                    if self.monsterInfo then
                        limit = math.min(limit, self.monsterInfo:aggroDistance(root))
                    end
                    if d < limit then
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