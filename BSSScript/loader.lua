-- HiveLine deploy + load (generated)
local ROOT = "HiveLine"
local files = {
	["init.lua"] = [=[
local ROOT = (getgenv and getgenv().BSS_ROOT) or "BSSScript"
local PLACE_ID = 1537690962

if game.PlaceId ~= PLACE_ID then
    warn("[HiveLine] Expected Bee Swarm Simulator (" .. PLACE_ID .. "), got", game.PlaceId)
end

local function import(path)
    local read = readfile or (syn and syn.readfile)
    if not read then
        error("[HiveLine] readfile is required to load modules from disk")
    end
    local full = ROOT .. "/" .. path
    local src = read(full)
    if not src then
        error("[HiveLine] missing module: " .. full)
    end
    local chunk = loadstring(src, full)
    if not chunk then
        error("[HiveLine] failed to compile: " .. full)
    end
    return chunk()
end

local Services = import("Core/Services.lua")
local Config = import("Config/Default.lua")
local PlayerUtil = import("Core/Player.lua")
local BeeSwarm = import("Game/BeeSwarm.lua")
local Movement = import("Features/Movement.lua")
local Collector = import("Features/Collector.lua")
local RageFarm = import("Features/RageFarm.lua")
local PositionGuard = import("Features/PositionGuard.lua")
local MobKite = import("Features/MobKite.lua")
local TokenEsp = import("Features/TokenEsp.lua")
local MobEsp = import("Features/MobEsp.lua")
local QoL = import("Features/QoL.lua")
local ToolHooks = import("Features/ToolHooks.lua")
local ConfigStore = import("Core/ConfigStore.lua")
local ConfigSection = import("UI/ConfigSection.lua")
local UI = import("UI/Linoria.lua")

local state = {
    config = Config,
    services = Services,
    player = PlayerUtil.new(Services),
    gameApi = BeeSwarm.new(Services),
    movement = nil,
    collector = nil,
    rageFarm = nil,
    positionGuard = nil,
    mobKite = nil,
    tokenEsp = nil,
    mobEsp = nil,
    qol = nil,
    toolHooks = nil,
    ui = nil,
}

state.movement = Movement.new(state)
state.collector = Collector.new(state)
state.rageFarm = RageFarm.new(state)
state.positionGuard = PositionGuard.new(state)
state.mobKite = MobKite.new(state)
state.tokenEsp = TokenEsp.new(state)
state.mobEsp = MobEsp.new(state)
state.qol = QoL.new(state)
state.toolHooks = ToolHooks.new(state)

state.movement:start()
if state.config.visual.tokenEsp then
    state.tokenEsp:start()
end
state.toolHooks:start()
state.qol:start()
state.mobKite:start()
if state.config.tokenFarm.enabled then
    state.rageFarm:start()
end

local function shutdownFeatures()
    if state.collector then
        state.collector:stop()
    end
    if state.rageFarm then
        state.rageFarm:stop()
    end
    if state.mobKite then
        state.mobKite:stop()
    end
    if state.tokenEsp then
        state.tokenEsp:stop()
    end
    if state.mobEsp then
        state.mobEsp:stop()
    end
    if state.qol then
        state.qol:stop()
    end
    if state.toolHooks then
        state.toolHooks:stop()
    end
    if state.movement then
        state.movement:stop()
        state.movement:restore()
    end
    getgenv().HiveLine = nil
end

state.ui = UI.build({
    state = state,
    onUnload = shutdownFeatures,
    configStore = ConfigStore,
    configSection = ConfigSection,
})

getgenv().HiveLine = state
print("[HiveLine] loaded v20 — ConfigStore save/load + safer harvest (no equip remote)")]=],
	["Core/Services.lua"] = [=[
local cloneref = cloneref or clonereference or function(x)
    return x
end

return {
    Players = cloneref(game:GetService("Players")),
    RunService = cloneref(game:GetService("RunService")),
    TweenService = cloneref(game:GetService("TweenService")),
    UserInputService = cloneref(game:GetService("UserInputService")),
    CollectionService = cloneref(game:GetService("CollectionService")),
    ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage")),
    Workspace = cloneref(workspace),
}]=],
	["Core/Player.lua"] = [=[
local PlayerUtil = {}
PlayerUtil.__index = PlayerUtil

function PlayerUtil.new(services)
    return setmetatable({
        services = services,
        localPlayer = services.Players.LocalPlayer,
        _saved = { WalkSpeed = 16, JumpPower = 50 },
    }, PlayerUtil)
end

function PlayerUtil:character()
    return self.localPlayer.Character
end

function PlayerUtil:humanoid()
    local char = self:character()
    return char and char:FindFirstChildOfClass("Humanoid")
end

function PlayerUtil:root()
    local char = self:character()
    return char and char:FindFirstChild("HumanoidRootPart")
end

function PlayerUtil:alive()
    local hum = self:humanoid()
    return hum ~= nil and hum.Health > 0
end

function PlayerUtil:waitForCharacter()
    local char = self.localPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        return char
    end
    return self.localPlayer.CharacterAdded:Wait()
end

function PlayerUtil:rememberDefaults()
    local hum = self:humanoid()
    if hum then
        self._saved.WalkSpeed = hum.WalkSpeed
        self._saved.JumpPower = hum.JumpPower
    end
end

function PlayerUtil:restoreDefaults()
    local hum = self:humanoid()
    if hum then
        hum.WalkSpeed = self._saved.WalkSpeed
        hum.JumpPower = self._saved.JumpPower
    end
end

return PlayerUtil]=],
	["Core/ConfigStore.lua"] = [=[
local ConfigStore = {}
ConfigStore.__index = ConfigStore

local IGNORE = {
    MenuKeybind = true,
    HideMenuKeybind = true,
    SaveManager_ConfigName = true,
    SaveManager_ConfigList = true,
    HiveLine_ConfigName = true,
    HiveLine_ConfigList = true,
    ThemeManager_ThemeList = true,
    ThemeManager_CustomThemeList = true,
    ThemeManager_CustomThemeName = true,
}

function ConfigStore.new(folder)
    return setmetatable({
        folder = folder or "HiveLine/settings",
        autoloadFile = (folder or "HiveLine/settings") .. "/autoload.txt",
    }, ConfigStore)
end

function ConfigStore:hasFilesystem()
    return isfolder and makefolder and writefile and readfile and isfile
end

function ConfigStore:ensure()
    if not self:hasFilesystem() then
        return false, "writefile/isfolder not available in this executor"
    end
    if not isfolder("HiveLine") then
        makefolder("HiveLine")
    end
    if not isfolder(self.folder) then
        makefolder(self.folder)
    end
    return true
end

function ConfigStore:filePath(name)
    return self.folder .. "/" .. name .. ".json"
end

function ConfigStore:list()
    local ok, err = self:ensure()
    if not ok then
        return {}, err
    end
    local names = {}
    if listfiles then
        for _, path in ipairs(listfiles(self.folder)) do
            local base = path:match("([^/\\]+)%.json$")
            if base and base ~= "" then
                names[#names + 1] = base
            end
        end
    end
    table.sort(names)
    return names, nil
end

function ConfigStore:snapshot()
    local data = { version = 1, toggles = {}, options = {} }
    if Toggles then
        for idx, toggle in pairs(Toggles) do
            if not IGNORE[idx] and toggle and toggle.Type == "Toggle" then
                data.toggles[idx] = toggle.Value == true
            end
        end
    end
    if Options then
        for idx, option in pairs(Options) do
            if not IGNORE[idx] and option and option.Type then
                if option.Type == "Slider" or option.Type == "Dropdown" or option.Type == "Input" then
                    data.options[idx] = option.Value
                end
            end
        end
    end
    return data
end

function ConfigStore:save(name)
    if type(name) ~= "string" or name:gsub("%s", "") == "" then
        return false, "empty name"
    end
    name = name:gsub("[^%w_%-]", "")
    if name == "" then
        return false, "invalid name"
    end
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local encodedOk, encoded = pcall(function()
        return self:_encode(self:snapshot())
    end)
    if not encodedOk or type(encoded) ~= "string" then
        return false, "encode failed"
    end
    writefile(self:filePath(name), encoded)
    return true
end

function ConfigStore:_encode(tbl)
    local http = game:GetService("HttpService")
    return http:JSONEncode(tbl)
end

function ConfigStore:_decode(raw)
    local http = game:GetService("HttpService")
    return http:JSONDecode(raw)
end

function ConfigStore:load(name, afterApply)
    if type(name) ~= "string" or name == "" then
        return false, "no config selected"
    end
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local path = self:filePath(name)
    if not isfile(path) then
        return false, "file missing: " .. path
    end
    local raw = readfile(path)
    local decodeOk, data = pcall(function()
        return self:_decode(raw)
    end)
    if not decodeOk or type(data) ~= "table" then
        return false, "decode failed"
    end

    for idx, val in pairs(data.toggles or {}) do
        local t = Toggles and Toggles[idx]
        if t and type(val) == "boolean" then
            t:SetValue(val)
        end
    end
    for idx, val in pairs(data.options or {}) do
        local o = Options and Options[idx]
        if o and val ~= nil then
            pcall(function()
                o:SetValue(val)
            end)
        end
    end

    if afterApply then
        task.defer(afterApply)
    end
    return true
end

function ConfigStore:setAutoload(name)
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    writefile(self.autoloadFile, name)
    return true
end

function ConfigStore:getAutoload()
    if not self:hasFilesystem() or not isfile(self.autoloadFile) then
        return nil
    end
    local name = readfile(self.autoloadFile)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    return name
end

function ConfigStore:loadAutoload(afterApply)
    local name = self:getAutoload()
    if not name then
        return false, "no autoload"
    end
    return self:load(name, afterApply)
end

return ConfigStore]=],
	["Config/Default.lua"] = [=[
return {
    movement = {
        walkSpeed = 48,
        jumpPower = 50,
    },
    visual = {
        tokenEsp = true,
        mobEsp = false,
        sessionHud = true,
    },
    harvest = {
        interval = 0.05,
        bursts = 2,
    },
    tokenFarm = {
        enabled = false,
        returnToSpot = true,
        scanRadius = 50,
        actionInterval = 0.12,
        collectHold = 0.1,
        mobAvoid = true,
        mobRadius = 28,
        antiPositionReset = false,
        tokenPick = "Priority",
        tokenCandidates = 16,
    },
    qol = {
        noclip = false,
        infiniteJump = false,
    },
    farm = {
        autoCollect = false,
        collectRadius = 25,
        scanInterval = 0.1,
    },
    teleport = {
        field = "Sunflower Field",
    },
    mobKite = {
        enabled = false,
        triggerRadius = 28,
        clearRadius = 28,
        orbitRadius = 16,
        orbitSpeed = 3,
        teleportInterval = 0.07,
    },
}]=],
	["Game/BeeSwarm.lua"] = [=[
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
        _fields = {},
        _fieldsDirty = true,
        _skipTokens = {},
        _skipPositions = {},
        _collectibles = nil,
        _tokenNameByTexture = nil,
    }, BeeSwarm)
    self:refreshFields()
    return self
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

function BeeSwarm:_runHoverCollect(root, token, duration, onPulse, positionGuard)
    if not root.Parent or not token.Parent then
        return
    end

    local hum = root.Parent:FindFirstChildOfClass("Humanoid")
    local wasPlatform = hum and hum.PlatformStand
    if hum then
        hum.PlatformStand = true
    end

    local rs = self.services.RunService
    local endsAt = os.clock() + duration
    local conn = rs.Heartbeat:Connect(function()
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
    end)

    if onPulse then
        onPulse()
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

function BeeSwarm:claimToken(token, root, holdSeconds, positionGuard)
    if not token or not root or not self:isUncollectedToken(token) then
        return false
    end

    holdSeconds = holdSeconds or 0.1
    local touch = firetouchinterest

    local function pulseTouch()
        if touch and token.Parent then
            pcall(function()
                touch(token, root, 0)
                touch(token, root, 1)
            end)
        end
    end

    self:_runHoverCollect(root, token, holdSeconds, pulseTouch, positionGuard)

    if self:tokenPickupSucceeded(token) then
        self:markTokenSkipped(token)
        return true
    end

    self:_runHoverCollect(root, token, 0.06, pulseTouch, positionGuard)

    local ok = self:tokenPickupSucceeded(token)
    if ok then
        self:markTokenSkipped(token)
    end
    return ok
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
    local character = self.services.Players.LocalPlayer.Character
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Blacklist
    if character then
        params.FilterDescendantsInstances = { character }
    end
    local origin = target + Vector3.new(0, 250, 0)
    local result = self.services.Workspace:Raycast(origin, Vector3.new(0, -500, 0), params)
    if result then
        return CFrame.new(result.Position + Vector3.new(0, lift, 0))
    end
    return CFrame.new(target + Vector3.new(0, lift, 0))
end

function BeeSwarm:teleportToField(fieldName, root)
    local pos = self:fieldPosition(fieldName)
    if not pos or not root then
        return false
    end
    root.CFrame = self:raycastStandCFrame(pos, 4)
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

function BeeSwarm:pickTokenNear(origin, radius, mode, maxCandidates)
    maxCandidates = maxCandidates or 12
    local collectibles = self.services.Workspace:FindFirstChild("Collectibles")
    if not collectibles then
        return nil
    end

    local pool = {}
    for _, part in ipairs(collectibles:GetChildren()) do
        if self:isUncollectedToken(part) then
            local dist = (part.Position - origin).Magnitude
            if dist <= radius then
                table.insert(pool, { part = part, dist = dist })
            end
        end
    end

    if #pool == 0 then
        return nil
    end

    if mode == "Nearest" then
        table.sort(pool, function(a, b)
            return a.dist < b.dist
        end)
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

    local limit = math.min(maxCandidates, #pool)
    return pool[1].part
end

function BeeSwarm:readCoreStats(localPlayer)
    local player = localPlayer or self.services.Players.LocalPlayer
    local core = player:FindFirstChild("CoreStats")
    if not core then
        return nil, nil
    end
    local honey = core:FindFirstChild("Honey")
    local pollen = core:FindFirstChild("Pollen")
    return honey and honey.Value or nil, pollen and pollen.Value or nil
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

return BeeSwarm]=],
	["Features/Movement.lua"] = [=[
local Movement = {}
Movement.__index = Movement

function Movement.new(app)
    local self = setmetatable({
        app = app,
        _conn = nil,
        _charConn = nil,
    }, Movement)
    app.player:rememberDefaults()
    return self
end

function Movement:apply(cfg)
    cfg = cfg or self.app.config.movement
    local hum = self.app.player:humanoid()
    if not hum or hum.Health <= 0 then
        return
    end
    if hum.WalkSpeed ~= cfg.walkSpeed then
        hum.WalkSpeed = cfg.walkSpeed
    end
    if hum.JumpPower ~= cfg.jumpPower then
        hum.JumpPower = cfg.jumpPower
    end
end

function Movement:restore()
    self.app.player:restoreDefaults()
end

function Movement:start()
    self:stop()
    local services = self.app.services
    local player = services.Players.LocalPlayer

    self._conn = services.RunService.Heartbeat:Connect(function()
        self:apply()
    end)

    self._charConn = player.CharacterAdded:Connect(function()
        task.defer(function()
            self.app.player:rememberDefaults()
            self:apply()
        end)
    end)

    if player.Character then
        task.defer(function()
            self:apply()
        end)
    end
end

function Movement:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._charConn then
        self._charConn:Disconnect()
        self._charConn = nil
    end
end

return Movement]=],
	["Features/Collector.lua"] = [=[
local Collector = {}
Collector.__index = Collector

function Collector.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, Collector)
end

local function distance(a, b)
    return (a - b).Magnitude
end

function Collector:start()
    self:stop()
    local services = self.app.services
    self._acc = 0
    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.farm
        if not cfg.autoCollect then
            return
        end
        self._acc += dt
        if self._acc < cfg.scanInterval then
            return
        end
        self._acc = 0

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local nearest = nil
        local nearestDist = cfg.collectRadius
        for token in self.app.gameApi:iterTokens() do
            if self.app.gameApi:isUncollectedToken(token) then
                local d = distance(root.Position, token.Position)
                if d < nearestDist then
                    nearestDist = d
                    nearest = token
                end
            end
        end

        if nearest then
            local offset = (nearest.Position - root.Position).Unit * math.min(nearestDist - 2, 12)
            local target = root.Position + offset
            root.CFrame = CFrame.new(target, nearest.Position)
        end
    end)
end

function Collector:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

return Collector]=],
	["Features/RageFarm.lua"] = [=[
local RageFarm = {}
RageFarm.__index = RageFarm

local TOKEN_HOLD = 0.1

function RageFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _anchor = nil,
        _busy = false,
        _acc = 0,
    }, RageFarm)
end

function RageFarm:setAnchor(cf)
    self._anchor = cf
end

function RageFarm:getAnchor()
    return self._anchor
end

function RageFarm:clearAnchor()
    self._anchor = nil
end

function RageFarm:start()
    self:stop()
    local services = self.app.services
    local localPlayer = services.Players.LocalPlayer

    self._acc = 0
    self._busy = false

    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.tokenFarm
        if not cfg or not cfg.enabled then
            return
        end
        if self._busy then
            return
        end

        self._acc += dt
        if self._acc < (cfg.actionInterval or 0.12) then
            return
        end
        self._acc = 0

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        if cfg.mobAvoid then
            local threat, dist = self.app.gameApi:nearestThreat(
                root.Position,
                cfg.mobRadius or 28,
                localPlayer
            )
            if threat and dist < (cfg.mobRadius or 28) then
                local safe = self:getAnchor()
                if safe then
                    root.CFrame = safe
                end
                return
            end
        end

        local gameApi = self.app.gameApi
        local token = gameApi:pickTokenNear(
            root.Position,
            cfg.scanRadius or 50,
            cfg.tokenPick or "Priority",
            cfg.tokenCandidates or 16
        )

        if not token then
            return
        end

        local returnSpot = root.CFrame
        local hold = cfg.collectHold or TOKEN_HOLD
        self._busy = true

        task.spawn(function()
            local guard = nil
            if cfg.antiPositionReset and self.app.positionGuard then
                guard = self.app.positionGuard
                guard:begin(root)
            end

            pcall(function()
                gameApi:claimToken(token, root, hold, guard)
                if cfg.returnToSpot ~= false and root.Parent then
                    if guard then
                        guard:setTarget(returnSpot)
                    end
                    root.CFrame = returnSpot
                    if guard then
                        guard:holdSeconds(0.12)
                    end
                end
            end)

            if guard then
                guard:endSession()
            end
            self._busy = false
        end)
    end)
end

function RageFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
    self._acc = 0
end

return RageFarm]=],
	["Features/PositionGuard.lua"] = [=[
local PositionGuard = {}
PositionGuard.__index = PositionGuard

function PositionGuard.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _root = nil,
        _target = nil,
        _active = false,
        _wasPlatformStand = nil,
    }, PositionGuard)
end

function PositionGuard:begin(root)
    self:endSession()
    if not root or not root.Parent then
        return
    end

    self._root = root
    self._active = true
    local hum = root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        self._wasPlatformStand = hum.PlatformStand
        hum.PlatformStand = true
    end

    local rs = self.app.services.RunService
    self._conn = rs.RenderStepped:Connect(function()
        if not self._active or not self._root or not self._root.Parent then
            return
        end
        if not self._target then
            return
        end

        local h = self._root.Parent:FindFirstChildOfClass("Humanoid")
        self._root.CFrame = self._target
        self._root.AssemblyLinearVelocity = Vector3.zero
        self._root.AssemblyAngularVelocity = Vector3.zero
        if h then
            h.PlatformStand = true
        end
    end)
end

function PositionGuard:setTarget(cframe)
    self._target = cframe
end

function PositionGuard:holdSeconds(seconds)
    if seconds and seconds > 0 then
        task.wait(seconds)
    end
end

function PositionGuard:endSession()
    self._active = false
    self._target = nil

    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end

    local root = self._root
    if root and root.Parent then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        local hum = root.Parent:FindFirstChildOfClass("Humanoid")
        if hum and self._wasPlatformStand ~= nil then
            hum.PlatformStand = self._wasPlatformStand == true
        end
    end

    self._root = nil
    self._wasPlatformStand = nil
end

return PositionGuard]=],
	["Features/MobKite.lua"] = [=[
local MobKite = {}
MobKite.__index = MobKite

function MobKite.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _kiting = false,
        _origin = nil,
        _orbitAngle = 0,
        _tpAcc = 0,
        _flip = 1,
    }, MobKite)
end

function MobKite:_returnHome(root)
    if self._origin and root and root.Parent then
        root.CFrame = self._origin
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
    self._kiting = false
    self._origin = nil
end

function MobKite:_orbitAroundMob(root, mobPart, cfg, dt)
    local mobPos = mobPart.Position
    self._orbitAngle += dt * (cfg.orbitSpeed or 3) * self._flip
    if self._orbitAngle > math.pi * 2 then
        self._orbitAngle -= math.pi * 2
        self._flip *= -1
    end

    local r = cfg.orbitRadius or 16
    local offset = Vector3.new(math.cos(self._orbitAngle) * r, 3.2, math.sin(self._orbitAngle) * r)
    local target = mobPos + offset
    root.CFrame = CFrame.new(target)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero

    local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = true
    end
end

function MobKite:start()
    self:stop()
    local services = self.app.services
    local localPlayer = services.Players.LocalPlayer

    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.mobKite
        if not cfg or not cfg.enabled then
            if self._kiting then
                local root = self.app.player:root()
                self:_returnHome(root)
            end
            return
        end

        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local gameApi = self.app.gameApi
        local trigger = cfg.triggerRadius or 28
        local clearDist = cfg.clearRadius or 28
        local search = math.max(trigger, clearDist) + 40

        if not self._kiting then
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end
            local threat, dist = gameApi:nearestThreat(root.Position, trigger, localPlayer)
            if threat and dist < trigger then
                self._origin = root.CFrame
                self._kiting = true
                self._orbitAngle = 0
                self._flip = 1
            end
            return
        end

        if not self._origin then
            self._kiting = false
            return
        end

        local threat, _ = gameApi:nearestThreat(root.Position, search, localPlayer)
        if not threat then
            self:_returnHome(root)
            return
        end

        local mobDistFromOrigin = (threat.Position - self._origin.Position).Magnitude
        if mobDistFromOrigin >= clearDist then
            self:_returnHome(root)
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end
            return
        end

        self._tpAcc += dt
        local interval = cfg.teleportInterval or 0.07
        if self._tpAcc >= interval then
            self._tpAcc = 0
            self:_orbitAroundMob(root, threat, cfg, interval)
        end
    end)
end

function MobKite:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    local root = self.app.player:root()
    if self._kiting then
        self:_returnHome(root)
    end
    self._kiting = false
    self._origin = nil
end

return MobKite]=],
	["Features/TokenEsp.lua"] = [=[
local TokenEsp = {}
TokenEsp.__index = TokenEsp

function TokenEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _tracked = {},
    }, TokenEsp)
end

local function makeHighlight(token)
    local h = token:FindFirstChild("HiveLineHighlight")
    if h and h:IsA("Highlight") then
        return h
    end
    h = Instance.new("Highlight")
    h.Name = "HiveLineHighlight"
    h.Adornee = token
    h.FillColor = Color3.fromRGB(255, 214, 64)
    h.FillTransparency = 0.55
    h.OutlineColor = Color3.fromRGB(255, 255, 255)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = token
    return h
end

local function makeLabel(token, text)
    local bb = token:FindFirstChild("HiveLineEsp")
    if not bb then
        bb = Instance.new("BillboardGui")
        bb.Name = "HiveLineEsp"
        bb.AlwaysOnTop = true
        bb.Size = UDim2.fromOffset(140, 28)
        bb.StudsOffset = Vector3.new(0, 2.8, 0)
        bb.MaxDistance = 1200
        bb.Parent = token

        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.BackgroundTransparency = 0.35
        label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        label.BorderSizePixel = 0
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.GothamBold
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextScaled = true
        label.TextStrokeTransparency = 0.5
        label.Parent = bb
    end
    local label = bb:FindFirstChild("Label")
    if label then
        label.Text = text
    end
    return bb
end

function TokenEsp:clearToken(token)
    if not token then
        return
    end
    self._tracked[token] = nil
    local h = token:FindFirstChild("HiveLineHighlight")
    if h then
        h:Destroy()
    end
    local bb = token:FindFirstChild("HiveLineEsp")
    if bb then
        bb:Destroy()
    end
end

function TokenEsp:sync()
    local gameApi = self.app.gameApi
    local folder = gameApi:_collectiblesFolder()
    if not folder then
        return
    end

    local seen = {}
    for _, token in ipairs(folder:GetChildren()) do
        if gameApi:isUncollectedToken(token) then
            seen[token] = true
            local label = gameApi:tokenDisplayName(token)
            makeHighlight(token)
            makeLabel(token, label)
            self._tracked[token] = true
        end
    end

    for token in pairs(self._tracked) do
        if not seen[token] or not token.Parent then
            self:clearToken(token)
        end
    end
end

function TokenEsp:start()
    self:stop()
    local rs = self.app.services.RunService
    self._acc = 0
    self._conn = rs.Heartbeat:Connect(function(dt)
        if not self.app.config.visual.tokenEsp then
            return
        end
        self._acc += dt
        if self._acc < 0.2 then
            return
        end
        self._acc = 0
        self:sync()
    end)
    self:sync()
end

function TokenEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for token in pairs(self._tracked) do
        self:clearToken(token)
    end
    table.clear(self._tracked)
end

function TokenEsp:setEnabled(on)
    self.app.config.visual.tokenEsp = on
    if on then
        self:start()
    else
        self:stop()
    end
end

return TokenEsp]=],
	["Features/MobEsp.lua"] = [=[
local MobEsp = {}
MobEsp.__index = MobEsp

local MOB_ROOTS = { "Monsters", "FieldBosses", "Vicious" }

function MobEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _tracked = {},
    }, MobEsp)
end

local function ensureHighlight(model)
    local h = model:FindFirstChild("HiveLineMobEsp")
    if h and h:IsA("Highlight") then
        return h
    end
    h = Instance.new("Highlight")
    h.Name = "HiveLineMobEsp"
    h.Adornee = model
    h.FillColor = Color3.fromRGB(220, 60, 60)
    h.FillTransparency = 0.65
    h.OutlineColor = Color3.fromRGB(255, 120, 120)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = model
    return h
end

function MobEsp:clear(model)
    if not model then
        return
    end
    self._tracked[model] = nil
    local h = model:FindFirstChild("HiveLineMobEsp")
    if h then
        h:Destroy()
    end
end

function MobEsp:sync()
    local ws = self.app.services.Workspace
    local alive = {}
    for _, rootName in ipairs(MOB_ROOTS) do
        local folder = ws:FindFirstChild(rootName)
        if folder then
            for _, mob in ipairs(folder:GetChildren()) do
                if mob:IsA("Model") then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        alive[mob] = true
                        if not self._tracked[mob] then
                            ensureHighlight(mob)
                            self._tracked[mob] = true
                        end
                    end
                end
            end
        end
    end
    for model in pairs(self._tracked) do
        if not alive[model] or not model.Parent then
            self:clear(model)
        end
    end
end

function MobEsp:setEnabled(on)
    self._enabled = on
    if not on then
        for model in pairs(self._tracked) do
            self:clear(model)
        end
    end
end

function MobEsp:start()
    self:stop()
    self._enabled = true
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if self._enabled then
            self:sync()
        end
    end)
end

function MobEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for model in pairs(self._tracked) do
        self:clear(model)
    end
    self._tracked = {}
end

return MobEsp]=],
	["Features/QoL.lua"] = [=[
local QoL = {}
QoL.__index = QoL

function QoL.new(app)
    return setmetatable({
        app = app,
        _hb = nil,
        _jump = nil,
        _collide = {},
    }, QoL)
end

function QoL:_setNoclip(on)
    local char = self.app.player:character()
    if not char then
        return
    end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            if on then
                if not self._collide[part] then
                    self._collide[part] = true
                end
                part.CanCollide = false
            elseif self._collide[part] then
                part.CanCollide = true
                self._collide[part] = nil
            end
        end
    end
end

function QoL:start()
    self:stop()
    local services = self.app.services
    local uis = services.UserInputService

    self._hb = services.RunService.Heartbeat:Connect(function()
        local cfg = self.app.config.qol
        if not cfg then
            return
        end

        if cfg.noclip then
            self:_setNoclip(true)
        else
            self:_setNoclip(false)
        end

        if cfg.infiniteJump then
            local hum = self.app.player:humanoid()
            if hum and hum:GetState() == Enum.HumanoidStateType.Freefall then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end
    end)

    self._jump = uis.JumpRequest:Connect(function()
        local cfg = self.app.config.qol
        if not cfg or not cfg.infiniteJump then
            return
        end
        local hum = self.app.player:humanoid()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

function QoL:stop()
    if self._hb then
        self._hb:Disconnect()
        self._hb = nil
    end
    if self._jump then
        self._jump:Disconnect()
        self._jump = nil
    end
    self:_setNoclip(false)
    self._collide = {}
end

return QoL]=],
	["Features/ToolHooks.lua"] = [=[
local ToolHooks = {}
ToolHooks.__index = ToolHooks

local TIMING_KEYS = {
    Cooldown = true,
    cooldown = true,
    CollectTime = true,
    CollectionTime = true,
    GatherTime = true,
    SwingCooldown = true,
    SwingTime = true,
    ToolCooldown = true,
    ClickCooldown = true,
    LastClick = true,
    LastCollect = true,
    LastSwing = true,
    NextCollect = true,
    NextSwing = true,
    nextCollect = true,
    nextSwing = true,
    lastCollect = true,
    lastSwing = true,
}

local function isTimingKey(key)
    if type(key) ~= "string" then
        return false
    end
    if TIMING_KEYS[key] then
        return true
    end
    local lk = string.lower(key)
    return lk:find("cooldown", 1, true) ~= nil
        or lk:find("swingtime", 1, true) ~= nil
        or lk:find("collecttime", 1, true) ~= nil
        or lk:find("gathertime", 1, true) ~= nil
        or lk:find("lastcollect", 1, true) ~= nil
        or lk:find("lastswing", 1, true) ~= nil
        or lk:find("nextcollect", 1, true) ~= nil
        or lk:find("lastclick", 1, true) ~= nil
end

local function looksLikeCollectorStats(tbl)
    if type(tbl) ~= "table" then
        return false
    end
    return type(rawget(tbl, "Power")) == "number"
        or type(rawget(tbl, "Cooldown")) == "number"
        or type(rawget(tbl, "Cost")) == "number"
end

local function zeroTimingsInTable(tbl, seen)
    if type(tbl) ~= "table" then
        return
    end
    if seen[tbl] then
        return
    end
    seen[tbl] = true

    if looksLikeCollectorStats(tbl) then
        for key, val in pairs(tbl) do
            if isTimingKey(key) and type(val) == "number" then
                rawset(tbl, key, 0)
            end
        end
    end

    for key, val in pairs(tbl) do
        if type(val) == "table" then
            zeroTimingsInTable(val, seen)
        elseif isTimingKey(key) and type(val) == "number" then
            rawset(tbl, key, 0)
        end
    end
end

local function foreachUpvalue(fn, visit)
    if type(fn) ~= "function" then
        return
    end
    if debug and debug.getupvalue then
        for i = 1, 80 do
            local name, val = debug.getupvalue(fn, i)
            if val == nil then
                break
            end
            visit(name, val, i)
        end
        return
    end
    if type(getupvalues) == "function" then
        local uvs = { getupvalues(fn) }
        for i, val in ipairs(uvs) do
            visit(i, val, i)
        end
    end
end

local function setGameIdentity()
    if setthreadidentity then
        setthreadidentity(2)
    elseif setthreadcontext then
        setthreadcontext(2)
    end
end

local function restoreIdentity()
    if setthreadidentity then
        setthreadidentity(7)
    elseif setthreadcontext then
        setthreadcontext(7)
    end
end

function ToolHooks.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _charConn = nil,
        _toolConns = {},
        _patchedTools = {},
        _collectorsHooked = false,
        _getStatHooked = false,
        _localCollect = nil,
        _lcHooksInstalled = false,
        _runLastSwingIdx = nil,
        _collectionStarted = false,
        _gameEvents = nil,
    }, ToolHooks)
end

function ToolHooks:_getLocalCollect()
    if self._localCollect ~= nil then
        return self._localCollect
    end
    local rs = self.app.services.ReplicatedStorage
    setGameIdentity()
    local ok, lc = pcall(function()
        return require(rs.Collectors.LocalCollect)
    end)
    restoreIdentity()
    if ok and type(lc) == "table" then
        self._localCollect = lc
    end
    return self._localCollect
end

function ToolHooks:_getGameEvents()
    if self._gameEvents then
        return self._gameEvents
    end
    local rs = self.app.services.ReplicatedStorage
    setGameIdentity()
    local ok, ev = pcall(function()
        return require(rs.Events)
    end)
    restoreIdentity()
    if ok and type(ev) == "table" then
        self._gameEvents = ev
    end
    return self._gameEvents
end

function ToolHooks:_findRunLastSwingIndex(runFn)
    if self._runLastSwingIdx then
        return self._runLastSwingIdx
    end
    if type(runFn) ~= "function" or not debug or not debug.getupvalue then
        return nil
    end
    for i = 1, 24 do
        local name, val = debug.getupvalue(runFn, i)
        if val == nil then
            break
        end
        if name == "u2" or (type(val) == "number" and val >= 0) then
            self._runLastSwingIdx = i
            if name == "u2" then
                break
            end
        end
    end
    return self._runLastSwingIdx
end

function ToolHooks:_getEquippedCollectorName()
    local rs = self.app.services.ReplicatedStorage
    local ok, name = pcall(function()
        local stats = require(rs.ClientStatCache):Get()
        return stats and stats.EquippedCollector
    end)
    if ok and type(name) == "string" and name ~= "" and name ~= "None" then
        return name
    end
    return nil
end

function ToolHooks:patchEquippedCollectorStats()
    local equipped = self:_getEquippedCollectorName()
    if not equipped then
        return
    end
    local collectors = self:_getCollectorsModule()
    if not collectors or type(collectors.Get) ~= "function" then
        return
    end
    pcall(function()
        local stats = collectors.Get(equipped)
        if type(stats) == "table" then
            zeroTimingsInTable(stats, {})
        end
    end)
    if type(collectors.GetStat) == "function" and not self._getStatHooked then
        local oldGetStat = collectors.GetStat
        local selfRef = self
        collectors.GetStat = function(collectorType, statName, ...)
            if statName == "Cooldown" or statName == "cooldown" then
                return 0
            end
            local val = oldGetStat(collectorType, statName, ...)
            if statName == "Cooldown" and type(val) == "number" then
                return 0
            end
            return val
        end
        self._getStatHooked = true
    end
end

function ToolHooks:_resetSwingClock(lc)
    if not lc or type(lc.Run) ~= "function" then
        return
    end
    local idx = self:_findRunLastSwingIndex(lc.Run)
    if idx and debug.setupvalue then
        pcall(debug.setupvalue, lc.Run, idx, 0)
    end
end

function ToolHooks:hookCollectorsGetStat()
    self:patchEquippedCollectorStats()
end

function ToolHooks:hookLocalCollect()
    local lc = self:_getLocalCollect()
    if not lc or self._lcHooksInstalled then
        return
    end

    local function zeroCooldown()
        return 0
    end
    local function hugeSwing()
        return 999
    end

    if type(hookfunction) == "function" then
        if type(lc.GetCollectorCooldown) == "function" then
            hookfunction(lc.GetCollectorCooldown, zeroCooldown)
        end
        if type(lc.GetCooldownNow) == "function" then
            hookfunction(lc.GetCooldownNow, zeroCooldown)
        end
        if type(lc.GetSwingSpeedMultiplier) == "function" then
            hookfunction(lc.GetSwingSpeedMultiplier, hugeSwing)
        end
    else
        lc.GetCollectorCooldown = zeroCooldown
        lc.GetCooldownNow = zeroCooldown
        lc.GetSwingSpeedMultiplier = hugeSwing
    end

    self._lcHooksInstalled = true
end

function ToolHooks:_runAsGame(fn)
    setGameIdentity()
    local ok, err = pcall(fn)
    restoreIdentity()
    return ok, err
end

function ToolHooks:_getCollectorsModule()
    local rs = self.app.services.ReplicatedStorage
    local ok, mod = pcall(function()
        return require(rs.Collectors)
    end)
    if ok then
        return mod
    end
    return nil
end

function ToolHooks:patchCollectorDefinitionTables()
    local collectors = self:_getCollectorsModule()
    if not collectors then
        return
    end

    local seen = {}
    local function patchFn(fn)
        foreachUpvalue(fn, function(_, val)
            if type(val) == "table" then
                zeroTimingsInTable(val, seen)
            end
        end)
    end

    patchFn(collectors.Exists)
    if collectors.Get then
        patchFn(collectors.Get)
    end
    if collectors.GetTypes then
        patchFn(collectors.GetTypes)
    end

    if type(collectors.Get) == "function" then
        local equipped = self:_getEquippedCollectorName()
        if equipped then
            pcall(function()
                local stats = collectors.Get(equipped)
                zeroTimingsInTable(stats, {})
            end)
        end
    end
end

function ToolHooks:hookCollectorsGet()
    if self._collectorsHooked then
        return
    end
    local collectors = self:_getCollectorsModule()
    if not collectors or type(collectors.Get) ~= "function" then
        return
    end
    local oldGet = collectors.Get
    collectors.Get = function(...)
        local stats = oldGet(...)
        if type(stats) == "table" then
            zeroTimingsInTable(stats, {})
        end
        return stats
    end
    self._collectorsHooked = true
end

local function zeroToolEnv(env)
    if type(env) ~= "table" then
        return
    end
    zeroTimingsInTable(env, {})
    for key, val in pairs(env) do
        if type(val) == "number" and isTimingKey(key) then
            env[key] = 0
        end
    end
end

local function hookCollectStart(env)
    if type(env) ~= "table" or type(env.collectStart) ~= "function" or env._hiveCollectHook then
        return
    end
    local original = env.collectStart
    env.collectStart = function(...)
        zeroToolEnv(env)
        foreachUpvalue(original, function(name, val, index)
            if type(val) == "number" and name and isTimingKey(name) then
                if debug and debug.setupvalue then
                    pcall(debug.setupvalue, original, index, 0)
                end
            elseif type(val) == "table" then
                zeroTimingsInTable(val, {})
            end
        end)
        return original(...)
    end
    env._hiveCollectHook = true
end

function ToolHooks:patchTool(tool)
    if not tool then
        return
    end

    local mouseScript = tool:FindFirstChild("ClientScriptMouse")
    if not mouseScript then
        return
    end

    if type(getsenv) ~= "function" then
        return
    end

    local ok, env = pcall(getsenv, mouseScript)
    if not ok or type(env) ~= "table" then
        return
    end

    zeroToolEnv(env)

    foreachUpvalue(env.collectStart or function() end, function(_, val)
        if type(val) == "table" then
            zeroTimingsInTable(val, {})
        end
    end)

    for _, fn in pairs(env) do
        if type(fn) == "function" then
            foreachUpvalue(fn, function(name, val, index)
                if type(val) == "table" then
                    zeroTimingsInTable(val, {})
                    if debug and debug.setupvalue then
                        pcall(debug.setupvalue, fn, index, val)
                    end
                elseif type(val) == "number" and name and isTimingKey(name) then
                    if debug and debug.setupvalue then
                        pcall(debug.setupvalue, fn, index, 0)
                    end
                end
            end)
        end
    end

    hookCollectStart(env)
    self._patchedTools[tool] = true
end

function ToolHooks:patchAllCollectorTools()
    local player = self.app.services.Players.LocalPlayer
    local char = player.Character
    if char then
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") then
                self:patchTool(child)
            end
        end
    end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, child in ipairs(backpack:GetChildren()) do
            if child:IsA("Tool") then
                self:patchTool(child)
            end
        end
    end
end

function ToolHooks:tryEquipCollector()
    local player = self.app.services.Players.LocalPlayer
    local char = player.Character
    if not char then
        return
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        return
    end
    if char:FindFirstChildOfClass("Tool") then
        return
    end

    local equippedName = nil
    pcall(function()
        local cache = require(self.app.services.ReplicatedStorage.ClientStatCache)
        equippedName = cache:Get().EquippedCollector
    end)
    if not equippedName then
        return
    end

    local backpack = player:FindFirstChildOfClass("Backpack")
    local tool = backpack and backpack:FindFirstChild(equippedName)
    if tool and tool:IsA("Tool") then
        pcall(function()
            hum:EquipTool(tool)
        end)
        task.defer(function()
            self:patchTool(tool)
        end)
        return
    end

    -- Never InvokeServer equip here — BSS anti-cheat can kick on scripted ItemPackageEvent.
end

function ToolHooks:clearToolConn(tool)
    local conn = self._toolConns[tool]
    if conn then
        conn:Disconnect()
        self._toolConns[tool] = nil
    end
    self._patchedTools[tool] = nil
end

function ToolHooks:bindCharacter()
    if self._charConn then
        self._charConn:Disconnect()
    end

    local player = self.app.services.Players.LocalPlayer

    local function onChild(child)
        if child:IsA("Tool") then
            task.defer(function()
                self:patchTool(child)
            end)
            self._toolConns[child] = child.AncestryChanged:Connect(function(_, parent)
                if not parent then
                    self:clearToolConn(child)
                end
            end)
        end
    end

    self._charConn = player.CharacterAdded:Connect(function(char)
        for tool, conn in pairs(self._toolConns) do
            conn:Disconnect()
            self._toolConns[tool] = nil
        end
        table.clear(self._patchedTools)
        self._collectionStarted = false
        self._localCollect = nil
        self._lcHooksInstalled = false
        self._runLastSwingIdx = nil

        char.ChildAdded:Connect(onChild)
        for _, child in ipairs(char:GetChildren()) do
            onChild(child)
        end
    end)

    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        backpack.ChildAdded:Connect(function(child)
            onChild(child)
        end)
        for _, child in ipairs(backpack:GetChildren()) do
            onChild(child)
        end
    end

    if player.Character then
        player.Character.ChildAdded:Connect(onChild)
        for _, child in ipairs(player.Character:GetChildren()) do
            onChild(child)
        end
    end
end

function ToolHooks:dumpGatherCooldowns()
    local lines = { "[HiveLine] Gather cooldown snapshot" }
    local collectors = self:_getCollectorsModule()
    if collectors and type(collectors.Get) == "function" then
        pcall(function()
            local cache = require(self.app.services.ReplicatedStorage.ClientStatCache)
            local equipped = cache:Get().EquippedCollector
            local stats = collectors.Get(equipped)
            if type(stats) == "table" then
                table.insert(lines, "Equipped: " .. tostring(equipped))
                for k, v in pairs(stats) do
                    if type(k) == "string" and type(v) == "number" then
                        table.insert(lines, "  " .. k .. " = " .. tostring(v))
                    end
                end
            end
        end)
    end
    local char = self.app.player:character()
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool and tool:FindFirstChild("ClientScriptMouse") and type(getsenv) == "function" then
        local env = getsenv(tool.ClientScriptMouse)
        table.insert(lines, "Tool: " .. tool.Name)
        for k, v in pairs(env) do
            if type(k) == "string" and type(v) == "number" and isTimingKey(k) then
                table.insert(lines, "  env." .. k .. " = " .. v)
            end
        end
    else
        table.insert(lines, "Equip your collector tool for ClientScriptMouse stats")
    end
    local dump = table.concat(lines, "\n")
    print(dump)
    return dump
end

function ToolHooks:applyGatherPatch()
    self:hookCollectorsGetStat()
    self:hookCollectorsGet()
    self:patchCollectorDefinitionTables()
    self:hookLocalCollect()
    self:patchAllCollectorTools()
end

function ToolHooks:_toolCollectOnce(lc)
    if lc and type(lc.Run) == "function" then
        self:_resetSwingClock(lc)
        pcall(lc.Run)
        return
    end
    local events = self:_getGameEvents()
    if events and type(events.ClientCall) == "function" then
        pcall(events.ClientCall, "ToolCollect")
    end
end

function ToolHooks:autoHarvest()
    local lc = self:_getLocalCollect()
    if not lc then
        return
    end

    self:hookLocalCollect()
    self:hookCollectorsGetStat()

    local h = self.app.config.harvest or {}
    local bursts = math.min(h.bursts or 2, 3)

    self:_runAsGame(function()
        if not self._collectionStarted and type(lc.StartCollection) == "function" then
            pcall(lc.StartCollection)
            self._collectionStarted = true
        end
        for _ = 1, bursts do
            self:_resetSwingClock(lc)
            if type(lc.Run) == "function" then
                pcall(lc.Run)
            else
                self:_toolCollectOnce(lc)
            end
        end
    end)
end

function ToolHooks:start()
    self:stop()

    self:bindCharacter()
    self:applyGatherPatch()

    local services = self.app.services
    local h = self.app.config.harvest or {}
    local interval = math.max(h.interval or 0.03, 0.05)
    self._patchAcc = 0
    self._fireAcc = 0
    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        self._patchAcc += dt
        if self._patchAcc >= 0.35 then
            self._patchAcc = 0
            self:applyGatherPatch()
        end

        self._fireAcc += dt
        if self._fireAcc >= interval then
            self._fireAcc = 0
            self:autoHarvest()
        end
    end)
end

function ToolHooks:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._collectionStarted = false
    local lc = self._localCollect
    if lc and type(lc.StopCollection) == "function" then
        self:_runAsGame(function()
            pcall(lc.StopCollection)
        end)
    end
end

return ToolHooks]=],
	["UI/ConfigSection.lua"] = [=[
local ConfigSection = {}

function ConfigSection.build(tab, library, store, afterLoad)
    local section = tab:AddLeftGroupbox("Configuration")

    if not store:hasFilesystem() then
        section:AddLabel("This executor cannot save files (need writefile + isfolder).", true)
        return section
    end

    local names, listErr = store:list()
    if listErr then
        section:AddLabel("Config folder error: " .. tostring(listErr), true)
    end

    section:AddLabel("HiveLine/settings — saves every toggle & slider.", true)
    section:AddInput("HiveLine_ConfigName", { Text = "Config name", Default = "default" })
    section:AddDropdown("HiveLine_ConfigList", {
        Text = "Saved configs",
        Values = names,
        AllowNull = true,
    })

    local function refreshList()
        local n = store:list()
        Options.HiveLine_ConfigList:SetValues(n)
        Options.HiveLine_ConfigList:SetValue(nil)
    end

    section:AddDivider()

    section:AddButton("Save new", function()
        local name = Options.HiveLine_ConfigName.Value
        local ok, err = store:save(name)
        if not ok then
            return library:Notify("Save failed: " .. tostring(err), 4)
        end
        library:Notify(("Saved config %q"):format(name), 3)
        refreshList()
    end):AddButton("Load", function()
        local name = Options.HiveLine_ConfigList.Value or Options.HiveLine_ConfigName.Value
        local ok, err = store:load(name, afterLoad)
        if not ok then
            return library:Notify("Load failed: " .. tostring(err), 4)
        end
        library:Notify(("Loaded config %q"):format(name), 3)
    end)

    section:AddButton("Overwrite selected", function()
        local name = Options.HiveLine_ConfigList.Value
        if not name then
            return library:Notify("Pick a config from the list", 2)
        end
        local ok, err = store:save(name)
        if not ok then
            return library:Notify("Overwrite failed: " .. tostring(err), 4)
        end
        library:Notify(("Updated config %q"):format(name), 3)
        refreshList()
    end)

    section:AddButton("Refresh list", refreshList)

    section:AddButton("Set autoload", function()
        local name = Options.HiveLine_ConfigList.Value or Options.HiveLine_ConfigName.Value
        if not name or name == "" then
            return library:Notify("Pick or type a config name", 2)
        end
        local ok, err = store:setAutoload(name)
        if not ok then
            return library:Notify("Autoload failed: " .. tostring(err), 4)
        end
        autoloadLabel:SetText("Autoload: " .. name)
        library:Notify(("Autoload set to %q"):format(name), 3)
    end)

    local autoloadName = store:getAutoload()
    local autoloadLabel = section:AddLabel(
        autoloadName and ("Autoload: " .. autoloadName) or "Autoload: none",
        true
    )

    section:AddButton("Test save (diagnostic)", function()
        local ok, err = store:save("_diag_test")
        library:Notify(
            ok and "Wrote HiveLine/settings/_diag_test.json" or ("Test save failed: " .. tostring(err)),
            4
        )
        refreshList()
    end)

    return section
end

return ConfigSection]=],
	["UI/Linoria.lua"] = [=[
local LINORIA = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

local function httpGet(url)
    if game.HttpGet then
        return game:HttpGet(url)
    end
    return game:HttpGetAsync(url)
end

local UI = {}

function UI.build(ctx)
    local state = ctx.state
    local ConfigSection = ctx.configSection
    local ConfigStoreMod = ctx.configStore
    if not ConfigSection or not ConfigStoreMod then
        error("[HiveLine] UI.build missing configSection or configStore")
    end
    local Library = loadstring(httpGet(LINORIA .. "Library.lua"))()
    local ThemeManager = loadstring(httpGet(LINORIA .. "addons/ThemeManager.lua"))()
    local SaveManager = loadstring(httpGet(LINORIA .. "addons/SaveManager.lua"))()

    local function unloadScript()
        pcall(function()
            Library:Unload()
        end)
    end

    local Window = Library:CreateWindow({
        Title = "HiveLine Rage",
        Center = true,
        AutoShow = true,
        TabPadding = 8,
        MenuFadeTime = 0.2,
    })

    local Tabs = {
        Main = Window:AddTab("Main"),
        ["Mob avoid"] = Window:AddTab("Mob avoid"),
        Rage = Window:AddTab("Rage"),
        QoL = Window:AddTab("QoL"),
        Teleport = Window:AddTab("Teleport"),
        ["UI Settings"] = Window:AddTab("UI Settings"),
    }

    local MainUnload = Tabs.Main:AddLeftGroupbox("Script")
    MainUnload:AddButton({
        Text = "Unload HiveLine",
        Func = unloadScript,
    })
    MainUnload:AddLabel("Stops all loops and removes the UI.", true)

    local MovementBox = Tabs.Main:AddLeftGroupbox("Movement")
    MovementBox:AddLabel("Walk speed is forced every frame (game cannot reset it).", true)
    MovementBox:AddSlider("WalkSpeed", {
        Text = "Walk speed",
        Default = state.config.movement.walkSpeed,
        Min = 16,
        Max = 150,
        Rounding = 0,
        Suffix = " studs/s",
    })
    MovementBox:AddSlider("JumpPower", {
        Text = "Jump power",
        Default = state.config.movement.jumpPower,
        Min = 50,
        Max = 200,
        Rounding = 0,
    })

    local VisualBox = Tabs.Main:AddRightGroupbox("Visual")
    VisualBox:AddToggle("TokenEsp", {
        Text = "Token ESP (name + highlight)",
        Default = state.config.visual.tokenEsp,
    })
    VisualBox:AddToggle("MobEsp", {
        Text = "Mob ESP (monsters + bosses)",
        Default = state.config.visual.mobEsp == true,
    })
    VisualBox:AddToggle("SessionHud", {
        Text = "Honey / pollen in watermark",
        Default = state.config.visual.sessionHud ~= false,
    })

    local TokenTpBox = Tabs.Main:AddLeftGroupbox("Token teleport farm")
    TokenTpBox:AddLabel("TP to token → collect → return to your spot.", true)
    TokenTpBox:AddToggle("TokenTpEnabled", {
        Text = "Token TP farm",
        Default = state.config.tokenFarm.enabled,
    })
    TokenTpBox:AddToggle("TokenReturnSpot", {
        Text = "Return after each token",
        Default = state.config.tokenFarm.returnToSpot ~= false,
    })
    TokenTpBox:AddToggle("TokenMobAvoid", {
        Text = "Mob avoid (use safe anchor on Rage tab)",
        Default = state.config.tokenFarm.mobAvoid,
    })
    TokenTpBox:AddToggle("TokenAntiPositionReset", {
        Text = "Anti position reset (while collecting)",
        Default = state.config.tokenFarm.antiPositionReset == true,
        Tooltip = "Re-applies your TP position every frame during a token run (restricted zones).",
    })
    TokenTpBox:AddSlider("TokenScanRadius", {
        Text = "Scan radius",
        Default = state.config.tokenFarm.scanRadius or 50,
        Min = 15,
        Max = 5000,
        Rounding = 0,
        Suffix = " studs",
    })
    TokenTpBox:AddSlider("TokenActionInterval", {
        Text = "Time between runs",
        Default = state.config.tokenFarm.actionInterval or 0.12,
        Min = 0.01,
        Max = 0.5,
        Rounding = 2,
        Suffix = " s",
    })
    TokenTpBox:AddSlider("TokenCollectHold", {
        Text = "Hang on token",
        Default = state.config.tokenFarm.collectHold or 0.1,
        Min = 0.01,
        Max = 3,
        Rounding = 2,
        Suffix = " s",
        Tooltip = "How long you stay snapped on the token before returning.",
    })
    TokenTpBox:AddDropdown("TokenPickMode", {
        Text = "Token pick mode",
        Values = { "Priority", "Nearest" },
        Default = state.config.tokenFarm.tokenPick or "Priority",
    })
    TokenTpBox:AddSlider("TokenCandidates", {
        Text = "Priority scan pool",
        Default = state.config.tokenFarm.tokenCandidates or 16,
        Min = 1,
        Max = 80,
        Rounding = 0,
        Tooltip = "How many tokens to rank when using Priority (more = smarter, slightly heavier).",
    })
    TokenTpBox:AddSlider("TokenMobRadius", {
        Text = "Mob avoid radius",
        Default = state.config.tokenFarm.mobRadius or 28,
        Min = 10,
        Max = 60,
        Rounding = 0,
        Suffix = " studs",
    })

    Tabs.Main:AddRightGroupbox("Auto harvest"):AddLabel("Always on — equipped collector, no swing cooldown.", true)

    local MobKiteBox = Tabs["Mob avoid"]:AddLeftGroupbox("Orbit confuse")
    MobKiteBox:AddLabel("Saves your spot, TPs around the mob, returns when mob is far enough.", true)
    MobKiteBox:AddToggle("MobKiteEnabled", {
        Text = "Mob orbit avoid",
        Default = state.config.mobKite.enabled,
    })
    MobKiteBox:AddSlider("MobKiteTrigger", {
        Text = "Start when mob within",
        Default = state.config.mobKite.triggerRadius or 28,
        Min = 10,
        Max = 60,
        Rounding = 0,
        Suffix = " studs",
    })
    MobKiteBox:AddSlider("MobKiteClear", {
        Text = "Stop when mob away from saved spot",
        Default = state.config.mobKite.clearRadius or 28,
        Min = 15,
        Max = 80,
        Rounding = 0,
        Suffix = " studs",
    })
    MobKiteBox:AddSlider("MobKiteOrbit", {
        Text = "Orbit radius around mob",
        Default = state.config.mobKite.orbitRadius or 16,
        Min = 8,
        Max = 40,
        Rounding = 0,
        Suffix = " studs",
    })

    local AnchorBox = Tabs["Mob avoid"]:AddRightGroupbox("Safe snap (token farm)")
    AnchorBox:AddLabel("Optional — only used when mobs are too close.", true)
    AnchorBox:AddButton({
        Text = "Set safe spot",
        Func = function()
            local root = state.player:root()
            if root then
                state.rageFarm:setAnchor(root.CFrame)
                Library:Notify("Safe spot saved", 2)
            end
        end,
    })
    AnchorBox:AddButton({
        Text = "Teleport to safe spot",
        Func = function()
            local root = state.player:root()
            local anchor = state.rageFarm:getAnchor()
            if root and anchor then
                root.CFrame = anchor
            end
        end,
    })
    AnchorBox:AddButton({
        Text = "Clear anchor",
        Func = function()
            state.rageFarm:clearAnchor()
            Library:Notify("Anchor cleared", 2)
        end,
    })

    local RageUnload = Tabs.Rage:AddRightGroupbox("Script")
    RageUnload:AddButton({
        Text = "Unload HiveLine",
        Func = unloadScript,
    })

    local SoftBox = Tabs.Rage:AddRightGroupbox("Soft collect (legacy)")
    SoftBox:AddToggle("AutoCollect", {
        Text = "Soft auto collect",
        Default = state.config.farm.autoCollect,
        Tooltip = "Slower drift-collect; turn off when using rage",
    })
    SoftBox:AddSlider("CollectRadius", {
        Text = "Soft radius",
        Default = state.config.farm.collectRadius,
        Min = 8,
        Max = 60,
        Rounding = 0,
    })

    local TpBox = Tabs.Teleport:AddLeftGroupbox("Fields")
    TpBox:AddButton({
        Text = "Refresh field list (from game)",
        Func = function()
            state.gameApi:refreshFields()
            Options.FieldSelect:SetValues(state.gameApi:fieldNames())
            Library:Notify("Fields refreshed from FlowerZones", 2)
        end,
    })
    TpBox:AddDropdown("FieldSelect", {
        Values = state.gameApi:fieldNames(),
        Default = state.config.teleport.field,
        Text = "Field",
    })
    TpBox:AddButton({
        Text = "Teleport to hive",
        Func = function()
            local root = state.player:root()
            if root and state.gameApi:teleportToHive(nil, root) then
                Library:Notify("Teleported to hive", 3)
            end
        end,
    })
    TpBox:AddButton({
        Text = "Teleport to spawn",
        Func = function()
            local root = state.player:root()
            if root and state.gameApi:teleportToSpawn(root) then
                Library:Notify("Teleported to spawn", 3)
            end
        end,
    })
    TpBox:AddButton({
        Text = "Teleport to field (ground snap)",
        Func = function()
            local field = Options.FieldSelect.Value
            local root = state.player:root()
            if root and state.gameApi:teleportToField(field, root) then
                Library:Notify("Teleported to " .. field, 3)
            else
                Library:Notify("Could not teleport", 3)
            end
        end,
    })

    local QoLBox = Tabs.QoL:AddLeftGroupbox("Character")
    QoLBox:AddLabel("Client-side only — use on your own risk in public servers.", true)
    QoLBox:AddToggle("NoClip", {
        Text = "Noclip",
        Default = state.config.qol.noclip == true,
    })
    QoLBox:AddToggle("InfiniteJump", {
        Text = "Infinite jump",
        Default = state.config.qol.infiniteJump == true,
    })

    local QoLInfo = Tabs.QoL:AddRightGroupbox("Probe notes")
    QoLInfo:AddLabel("Live scan saw ~590 field tokens + 23 FlowerZones.", true)
    QoLInfo:AddLabel("Priority favors Sprout/Gift/Star over plain pollen.", true)

    local MenuGroup = Tabs["UI Settings"]:AddRightGroupbox("Menu")
    MenuGroup:AddButton("Unload", unloadScript)
    MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {
        Default = "End",
        NoUI = true,
        Text = "Menu keybind",
    })
    Library.ToggleKeybind = Options.MenuKeybind
    MenuGroup:AddLabel("Hide menu but keep the normal game mouse visible.", true)
    MenuGroup:AddLabel("Hide menu bind"):AddKeyPicker("HideMenuKeybind", {
        Default = "Home",
        NoUI = true,
        Text = "Hide menu keep cursor",
    })

    local InputService = state.services.UserInputService
    local RenderStepped = state.services.RunService.RenderStepped
    local keepGameMouse = false
    local keepMouseGeneration = 0

    local function stopKeepGameMouse()
        keepGameMouse = false
        keepMouseGeneration += 1
    end

    local function startKeepGameMouse()
        keepGameMouse = true
        keepMouseGeneration += 1
        local generation = keepMouseGeneration
        task.spawn(function()
            while keepGameMouse and generation == keepMouseGeneration and not Library.Unloaded do
                local holder = Window.Holder
                if holder and not holder.Visible then
                    InputService.MouseIconEnabled = true
                end
                RenderStepped:Wait()
            end
        end)
    end

    local function hideMenuKeepCursor()
        local holder = Window.Holder
        if not holder or not holder.Visible then
            return
        end
        Library:Toggle()
        startKeepGameMouse()
        task.delay(0.25, function()
            if keepGameMouse and not Library.Unloaded then
                InputService.MouseIconEnabled = true
            end
        end)
    end

    local nativeToggle = Library.Toggle
    function Library.Toggle()
        nativeToggle()
        if Window.Holder and Window.Holder.Visible then
            stopKeepGameMouse()
        end
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(input, processed)
        if processed or Library.Unloaded then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        local pick = Options.HideMenuKeybind
        if not pick or input.KeyCode.Name ~= pick.Value then
            return
        end
        hideMenuKeepCursor()
    end))

    ThemeManager:SetLibrary(Library)
    SaveManager:SetLibrary(Library)
    SaveManager:IgnoreThemeSettings()
    ThemeManager:SetFolder("HiveLine")
    SaveManager:SetFolder("HiveLine/bss")

    local configStore = ConfigStoreMod.new("HiveLine/settings")

    local function optVal(name, fallback)
        local entry = Options[name]
        if entry and entry.Value ~= nil then
            return entry.Value
        end
        return fallback
    end

    local function toggleVal(name, fallback)
        local entry = Toggles[name]
        if entry and entry.Value ~= nil then
            return entry.Value
        end
        return fallback
    end

    local function bindOpt(name, handler)
        local entry = Options[name]
        if entry then
            entry:OnChanged(handler)
        end
    end

    local function bindToggle(name, handler)
        local entry = Toggles[name]
        if entry then
            entry:OnChanged(handler)
        end
    end

    local function syncMovement()
        state.config.movement.walkSpeed = optVal("WalkSpeed", state.config.movement.walkSpeed)
        state.config.movement.jumpPower = optVal("JumpPower", state.config.movement.jumpPower)
        state.movement:apply(state.config.movement)
    end

    local function syncVisual()
        local vis = state.config.visual
        vis.tokenEsp = toggleVal("TokenEsp", vis.tokenEsp)
        vis.mobEsp = toggleVal("MobEsp", vis.mobEsp == true)
        vis.sessionHud = toggleVal("SessionHud", vis.sessionHud ~= false)

        if state.tokenEsp then
            if vis.tokenEsp then
                if not state.tokenEsp._conn then
                    state.tokenEsp:start()
                end
                state.tokenEsp:setEnabled(true)
            else
                state.tokenEsp:setEnabled(false)
            end
        end

        if state.mobEsp then
            if vis.mobEsp then
                if not state.mobEsp._conn then
                    state.mobEsp:start()
                end
                state.mobEsp:setEnabled(true)
            else
                state.mobEsp:setEnabled(false)
            end
        end
    end

    local function syncQoL()
        local q = state.config.qol
        q.noclip = toggleVal("NoClip", q.noclip == true)
        q.infiniteJump = toggleVal("InfiniteJump", q.infiniteJump == true)
        if state.qol and not state.qol._hb then
            state.qol:start()
        end
    end

    local function syncTokenFarm()
        local tf = state.config.tokenFarm
        tf.enabled = toggleVal("TokenTpEnabled", tf.enabled)
        tf.returnToSpot = toggleVal("TokenReturnSpot", tf.returnToSpot ~= false)
        tf.mobAvoid = toggleVal("TokenMobAvoid", tf.mobAvoid)
        tf.antiPositionReset = toggleVal("TokenAntiPositionReset", tf.antiPositionReset == true)
        tf.scanRadius = optVal("TokenScanRadius", tf.scanRadius or 50)
        tf.actionInterval = optVal("TokenActionInterval", tf.actionInterval or 0.12)
        tf.collectHold = optVal("TokenCollectHold", tf.collectHold or 0.1)
        tf.tokenPick = optVal("TokenPickMode", tf.tokenPick or "Priority")
        tf.tokenCandidates = optVal("TokenCandidates", tf.tokenCandidates or 16)
        tf.mobRadius = optVal("TokenMobRadius", tf.mobRadius or 28)

        if tf.enabled then
            state.collector:stop()
            if toggleVal("AutoCollect", false) and Toggles.AutoCollect then
                Toggles.AutoCollect:SetValue(false)
            end
            state.rageFarm:start()
        else
            state.rageFarm:stop()
        end
    end

    local function syncMobKite()
        local mk = state.config.mobKite
        mk.enabled = toggleVal("MobKiteEnabled", mk.enabled)
        mk.triggerRadius = optVal("MobKiteTrigger", mk.triggerRadius or 28)
        mk.clearRadius = optVal("MobKiteClear", mk.clearRadius or 28)
        mk.orbitRadius = optVal("MobKiteOrbit", mk.orbitRadius or 16)
        if not state.mobKite._conn then
            state.mobKite:start()
        end
    end

    local function syncSoftFarm()
        state.config.farm.autoCollect = toggleVal("AutoCollect", state.config.farm.autoCollect)
        state.config.farm.collectRadius = optVal("CollectRadius", state.config.farm.collectRadius)
        if state.config.farm.autoCollect and not state.config.tokenFarm.enabled then
            state.collector:start()
        else
            state.collector:stop()
        end
    end

    local function resyncAll()
        syncMovement()
        syncVisual()
        syncTokenFarm()
        syncMobKite()
        syncQoL()
        syncSoftFarm()
    end

    ConfigSection.build(Tabs["UI Settings"], Library, configStore, resyncAll)
    ThemeManager:ApplyToTab(Tabs["UI Settings"])

    bindOpt("WalkSpeed", syncMovement)
    bindOpt("JumpPower", syncMovement)
    bindToggle("TokenEsp", syncVisual)
    bindToggle("MobEsp", syncVisual)
    bindToggle("SessionHud", syncVisual)
    bindToggle("NoClip", syncQoL)
    bindToggle("InfiniteJump", syncQoL)
    bindToggle("TokenTpEnabled", syncTokenFarm)
    bindToggle("TokenReturnSpot", syncTokenFarm)
    bindToggle("TokenMobAvoid", syncTokenFarm)
    bindToggle("TokenAntiPositionReset", syncTokenFarm)
    bindOpt("TokenScanRadius", syncTokenFarm)
    bindOpt("TokenActionInterval", syncTokenFarm)
    bindOpt("TokenCollectHold", syncTokenFarm)
    bindOpt("TokenPickMode", syncTokenFarm)
    bindOpt("TokenCandidates", syncTokenFarm)
    bindOpt("TokenMobRadius", syncTokenFarm)

    bindToggle("MobKiteEnabled", syncMobKite)
    bindOpt("MobKiteTrigger", syncMobKite)
    bindOpt("MobKiteClear", syncMobKite)
    bindOpt("MobKiteOrbit", syncMobKite)

    bindToggle("AutoCollect", syncSoftFarm)
    bindOpt("CollectRadius", syncSoftFarm)

    Library:SetWatermarkVisibility(true)
    local frameTimer = tick()
    local frameCounter = 0
    local fps = 60
    local watermarkConn = state.services.RunService.RenderStepped:Connect(function()
        frameCounter += 1
        if tick() - frameTimer >= 1 then
            fps = frameCounter
            frameTimer = tick()
            frameCounter = 0
        end
        local ping = 0
        pcall(function()
            ping = math.floor(
                game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
            )
        end)
        local tag = toggleVal("TokenTpEnabled", false) and "token TP" or "harvest"
        local line = ("HiveLine | %s | %d fps | %d ms"):format(tag, math.floor(fps), ping)
        if toggleVal("SessionHud", state.config.visual.sessionHud ~= false) then
            local honey, pollen = state.gameApi:readCoreStats()
            if honey and pollen then
                line = line
                    .. (" | honey %s | pollen %s"):format(
                        tostring(math.floor(honey)),
                        tostring(math.floor(pollen))
                    )
            end
        end
        Library:SetWatermark(line)
    end)

    Library:OnUnload(function()
        stopKeepGameMouse()
        InputService.MouseIconEnabled = true
        watermarkConn:Disconnect()
        if ctx.onUnload then
            ctx.onUnload()
        end
        Library.Unloaded = true
    end)

    task.defer(function()
        state.toolHooks:start()
        resyncAll()
        task.wait(0.15)
        local loaded, err = configStore:loadAutoload(resyncAll)
        if loaded then
            Library:Notify("Autoloaded HiveLine config", 3)
        elseif err and err ~= "no autoload" then
            Library:Notify("Autoload skipped: " .. tostring(err), 4)
        end
    end)

    return {
        library = Library,
        window = Window,
    }
end

return UI]=],
}
local function ensure(p)
	if not isfolder(p) then makefolder(p) end
end
ensure(ROOT)
ensure(ROOT .. "/Core")
ensure(ROOT .. "/Config")
ensure(ROOT .. "/Game")
ensure(ROOT .. "/Features")
ensure(ROOT .. "/UI")
for rel, src in pairs(files) do
	writefile(ROOT .. '/' .. rel, src)
end
getgenv().BSS_ROOT = ROOT
local initPath = ROOT .. "/init.lua"
local chunk = loadstring(readfile(initPath), initPath)
if not chunk then error("[HiveLine] compile failed") end
chunk()
print("[HiveLine] deployed and loaded from", ROOT)