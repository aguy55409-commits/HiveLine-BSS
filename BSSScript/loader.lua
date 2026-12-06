-- HiveLine deploy + load (generated)
getgenv().HIVELINE_VERSION = "v47"
print("[HiveLine] deploying v47 bundle to HiveLine/")
local ROOT = "HiveLine"
local files = {
	["init.lua"] = [=[
local HIVELINE_VERSION = (getgenv().HIVELINE_VERSION or "v47")
if type(HIVELINE_VERSION) == "string" then
    HIVELINE_VERSION = HIVELINE_VERSION:gsub("%s+", "")
end
getgenv().HIVELINE_VERSION = HIVELINE_VERSION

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
local GuiTheme = import("Core/GuiTheme.lua")
local Config = import("Config/Default.lua")
local PlayerUtil = import("Core/Player.lua")
local BeeSwarm = import("Game/BeeSwarm.lua")
local FieldZones = import("Game/FieldZones.lua")
local Movement = import("Features/Movement.lua")
local Collector = import("Features/Collector.lua")
local RageFarm = import("Features/RageFarm.lua")
local PositionGuard = import("Features/PositionGuard.lua")
local FarmAvatar = import("Features/FarmAvatar.lua")
local MobKite = import("Features/MobKite.lua")
local TokenEsp = import("Features/TokenEsp.lua")
local MobEsp = import("Features/MobEsp.lua")
local QoL = import("Features/QoL.lua")
local SessionStats = import("Features/SessionStats.lua")
local TokenBeams = import("Features/TokenBeams.lua")
local FarmBrain = import("Features/FarmBrain.lua")
local MobRadar = import("Features/MobRadar.lua")
local AntiAfk = import("Features/AntiAfk.lua")
local HiveHud = import("Features/HiveHud.lua")
local HoneyConvert = import("Features/HoneyConvert.lua")
local PromoCodes = import("Features/PromoCodes.lua")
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
    farmAvatar = nil,
    mobKite = nil,
    tokenEsp = nil,
    mobEsp = nil,
    qol = nil,
    sessionStats = nil,
    tokenBeams = nil,
    fieldZones = nil,
    farmBrain = nil,
    mobRadar = nil,
    antiAfk = nil,
    hiveHud = nil,
    honeyConvert = nil,
    promoCodes = nil,
    guiTheme = GuiTheme,
    toolHooks = nil,
    ui = nil,
}

state.fieldZones = FieldZones.new(Services)
state.gameApi:setFieldZones(state.fieldZones)

state.movement = Movement.new(state)
state.collector = Collector.new(state)
state.rageFarm = RageFarm.new(state)
state.positionGuard = PositionGuard.new(state)
state.farmAvatar = FarmAvatar.new(state)
state.mobKite = MobKite.new(state)
state.tokenEsp = TokenEsp.new(state)
state.mobEsp = MobEsp.new(state)
state.qol = QoL.new(state)
state.sessionStats = SessionStats.new()
state.tokenBeams = TokenBeams.new(state)
state.farmBrain = FarmBrain.new(state)
state.mobRadar = MobRadar.new(state)
state.antiAfk = AntiAfk.new(state)
state.hiveHud = HiveHud.new(state, GuiTheme)
state.honeyConvert = HoneyConvert.new(state)
state.promoCodes = PromoCodes.new(state)
state.toolHooks = ToolHooks.new(state)

state.movement:start()
if state.config.visual.tokenEsp then
    state.tokenEsp:start()
end
state.toolHooks:start()
state.qol:start()
if state.config.qol.antiAfk ~= false then
    state.antiAfk:start()
end
if state.config.hiveHud and state.config.hiveHud.enabled ~= false then
    state.hiveHud:start()
end
if state.config.honeyConvert and state.config.honeyConvert.enabled then
    state.honeyConvert:start()
end
state.mobKite:start()
if state.config.tokenFarm.enabled then
    state.rageFarm:start()
end

local function shutdownFeatures()
    if state.positionGuard then
        state.positionGuard:endSession()
    end
    if state.collector then
        state.collector:stop()
    end
    if state.rageFarm then
        state.rageFarm:stop()
    end
    if state.farmAvatar then
        state.farmAvatar:stop()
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
    if state.tokenBeams then
        state.tokenBeams:stop()
    end
    if state.farmBrain then
        state.farmBrain:stop()
    end
    if state.mobRadar then
        state.mobRadar:stop()
    end
    if state.antiAfk then
        state.antiAfk:stop()
    end
    if state.hiveHud then
        state.hiveHud:stop()
    end
    if state.honeyConvert then
        state.honeyConvert:stop()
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

state.farmBrain:start()
if state.config.visual.mobRadar then
    state.mobRadar:start()
    state.mobRadar:setEnabled(true)
end

getgenv().HiveLine = state
state.promoCodes:maybeAutoRedeem()

print("[HiveLine] loaded " .. HIVELINE_VERSION .. " — hive HUD, convert, codes")

pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "HiveLine " .. HIVELINE_VERSION,
        Text = "Hive tab + in-game hive card. If tabs are missing, run entry.lua loadstring.",
        Duration = 8,
    })
end)]=],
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
    VirtualUser = cloneref(game:GetService("VirtualUser")),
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
	["Core/GuiTheme.lua"] = [=[
local GuiTheme = {}

GuiTheme.Colors = {
    bg = Color3.fromRGB(14, 12, 20),
    panel = Color3.fromRGB(24, 20, 32),
    panelHi = Color3.fromRGB(32, 26, 44),
    stroke = Color3.fromRGB(255, 186, 72),
    strokeSoft = Color3.fromRGB(90, 78, 110),
    text = Color3.fromRGB(248, 242, 230),
    textDim = Color3.fromRGB(180, 168, 155),
    honey = Color3.fromRGB(255, 196, 64),
    pollen = Color3.fromRGB(140, 210, 255),
    mint = Color3.fromRGB(120, 230, 170),
    danger = Color3.fromRGB(255, 95, 95),
}

function GuiTheme.applyPanel(frame, opts)
    opts = opts or {}
    frame.BackgroundColor3 = opts.bg or GuiTheme.Colors.panel
    frame.BorderSizePixel = 0
    frame.BackgroundTransparency = opts.transparency or 0.08

    local corner = frame:FindFirstChild("_HL_Corner")
    if not corner then
        corner = Instance.new("UICorner")
        corner.Name = "_HL_Corner"
        corner.Parent = frame
    end
    corner.CornerRadius = UDim.new(0, opts.radius or 10)

    local stroke = frame:FindFirstChild("_HL_Stroke")
    if opts.stroke ~= false then
        if not stroke then
            stroke = Instance.new("UIStroke")
            stroke.Name = "_HL_Stroke"
            stroke.Parent = frame
        end
        stroke.Color = opts.strokeColor or GuiTheme.Colors.strokeSoft
        stroke.Thickness = opts.strokeThickness or 1.2
        stroke.Transparency = opts.strokeTransparency or 0.35
    elseif stroke then
        stroke:Destroy()
    end

    local grad = frame:FindFirstChild("_HL_Gradient")
    if opts.gradient then
        if not grad then
            grad = Instance.new("UIGradient")
            grad.Name = "_HL_Gradient"
            grad.Parent = frame
        end
        grad.Color = opts.gradient
        grad.Rotation = opts.gradientRotation or 35
    elseif grad then
        grad:Destroy()
    end

    return frame
end

function GuiTheme.makeLabel(parent, props)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Font = props.font or Enum.Font.GothamMedium
    label.TextSize = props.textSize or 14
    label.TextColor3 = props.color or GuiTheme.Colors.text
    label.TextXAlignment = props.align or Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Text = props.text or ""
    label.Size = props.size or UDim2.new(1, 0, 0, 18)
    label.Position = props.position or UDim2.new()
    label.Parent = parent
    if props.stroke then
        label.TextStrokeTransparency = 0.65
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
    end
    return label
end

function GuiTheme.formatNumber(n)
    n = tonumber(n) or 0
    if n >= 1e9 then
        return string.format("%.2fB", n / 1e9)
    end
    if n >= 1e6 then
        return string.format("%.2fM", n / 1e6)
    end
    if n >= 1e4 then
        return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n + 0.5))
end

return GuiTheme]=],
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
        priorityEspColors = true,
        tokenBeams = false,
        honeyTheme = true,
        mobRadar = true,
        farmAlerts = true,
        debugOverlay = false,
        espMaxTokens = 55,
        espScanCap = 350,
        espInterval = 0.35,
    },
    harvest = {
        enabled = true,
        onlyOnField = true,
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
        chainCount = 1,
        retryCount = 0,
        touchPulseRate = 0.035,
        verifyDelay = 0.06,
        minPriority = 0,
        fieldOnly = false,
        nearestFieldOnly = true,
        allowFilter = "",
        denyFilter = "",
        failCooldown = 8,
        pauseOnMob = false,
        autoSafeSnap = false,
        alertMinScore = 88,
    },
    qol = {
        noclip = false,
        infiniteJump = false,
        antiAfk = true,
        antiAfkInterval = 90,
    },
    farm = {
        autoCollect = false,
        collectRadius = 25,
        scanInterval = 0.1,
    },
    teleport = {
        field = "Sunflower Field",
    },
    bookmarks = {
        slots = {
            [1] = nil,
            [2] = nil,
            [3] = nil,
        },
    },
    farmPresence = {
        enabled = true,
        localDecoy = true,
        greenBox = true,
        cameraOnDecoy = true,
        controlStandIn = true,
        standInSpeed = 48,
        syncWhenIdle = true,
        boxShowDistance = 4,
    },
    mobKite = {
        enabled = false,
        triggerRadius = 28,
        clearRadius = 28,
        orbitRadius = 16,
        orbitSpeed = 3,
        teleportInterval = 1 / 120,
        lockGroundHeight = true,
    },
    hiveHud = {
        enabled = true,
        compact = false,
    },
    honeyConvert = {
        enabled = false,
        minFillRatio = 0.93,
        minPollenLeft = 12,
        minDrop = 50,
        maxWait = 28,
        pollInterval = 0.2,
        hiveSettle = 0.35,
        returnToSavedPosition = true,
    },
    promoCodes = {
        autoOnLoad = false,
        autoDelay = 4,
        useDefaultList = true,
        extraCodes = "",
        redeemDelay = 0.55,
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
        if touch and token.Parent and root.Parent then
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
	["Game/FieldZones.lua"] = [=[
local FieldZones = {}
FieldZones.__index = FieldZones

local DEFAULT_RADIUS = 72

function FieldZones.new(services)
    return setmetatable({
        services = services,
        _zones = {},
        _refreshedAt = 0,
        _refreshInterval = 10,
    }, FieldZones)
end

function FieldZones:_zoneEntry(zone)
    if zone:IsA("BasePart") then
        local sz = zone.Size
        local r = math.max(sz.X, sz.Z) * 0.55
        return zone.Position, math.max(r, 40)
    end
    if zone:IsA("Model") then
        local cf, size = zone:GetBoundingBox()
        local r = math.max(size.X, size.Z) * 0.5
        return cf.Position, math.max(r, DEFAULT_RADIUS)
    end
    local part = zone:FindFirstChildWhichIsA("BasePart", true)
    if part then
        return part.Position, DEFAULT_RADIUS
    end
    return nil, nil
end

function FieldZones:refresh(force)
    local now = os.clock()
    if not force and now - self._refreshedAt < self._refreshInterval then
        return
    end
    self._refreshedAt = now
    self._zones = {}

    local function ingest(folder)
        if not folder then
            return
        end
        for _, zone in ipairs(folder:GetChildren()) do
            local center, radius = self:_zoneEntry(zone)
            if center then
                self._zones[zone.Name] = { center = center, radius = radius }
            end
        end
    end

    local ws = self.services.Workspace
    ingest(ws:FindFirstChild("FlowerZones"))
    local map = ws:FindFirstChild("Map")
    if map then
        ingest(map:FindFirstChild("FlowerZones"))
    end
end

function FieldZones:nearestField(position)
    self:refresh()
    local bestName, bestDist = nil, math.huge
    for name, z in pairs(self._zones) do
        local d = (z.center - position).Magnitude
        if d < bestDist then
            bestDist = d
            bestName = name
        end
    end
    return bestName, bestDist
end

function FieldZones:isInField(fieldName, position)
    self:refresh()
    local z = self._zones[fieldName]
    if not z then
        return false
    end
    local flat = Vector3.new(position.X, z.center.Y, position.Z)
    return (flat - z.center).Magnitude <= z.radius
end

function FieldZones:isInAnyField(position)
    self:refresh()
    for name, z in pairs(self._zones) do
        local flat = Vector3.new(position.X, z.center.Y, position.Z)
        if (flat - z.center).Magnitude <= z.radius then
            return true, name
        end
    end
    return false, nil
end

function FieldZones:fieldNames()
    self:refresh(true)
    local names = {}
    for name in pairs(self._zones) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

function FieldZones:_flowerFolder()
    return self.services.Workspace:FindFirstChild("FlowerZones")
end

function FieldZones:getPlatform(fieldName)
    local folder = self:_flowerFolder()
    if not folder then
        return nil
    end
    local part = folder:FindFirstChild(fieldName)
    if part and part:IsA("BasePart") then
        return part
    end
    return nil
end

function FieldZones:resolveFieldName(preferred, position)
    if type(preferred) == "string" and preferred ~= "" and preferred ~= "Auto" then
        return preferred
    end
  return self:nearestField(position)
end

function FieldZones:buildRoute(fieldName, opts)
    opts = opts or {}
    local part = self:getPlatform(fieldName)
    if not part then
        return {}, nil
    end

    local spacing = math.max(opts.spacing or 12, 6)
    local margin = math.max(opts.margin or 6, 2)
    local pattern = opts.pattern or "ZigZag"
    local pos = part.Position
    local size = part.Size

    local minX = pos.X - size.X / 2 + margin
    local maxX = pos.X + size.X / 2 - margin
    local minZ = pos.Z - size.Z / 2 + margin
    local maxZ = pos.Z + size.Z / 2 - margin

    local points = {}

    if pattern == "Spiral" then
        local maxR = math.min(size.X, size.Z) * 0.46
        local angle = 0
        local radius = margin
        while radius < maxR do
            points[#points + 1] = Vector3.new(
                pos.X + math.cos(angle) * radius,
                pos.Y,
                pos.Z + math.sin(angle) * radius
            )
            angle += 0.65
            radius += spacing * 0.14
        end
        return points, part
    end

    local z = minZ
    local row = 0
    while z <= maxZ do
        local xStart, xEnd, step = minX, maxX, spacing
        if (pattern == "ZigZag" or pattern == "BreakBurst") and row % 2 == 1 then
            xStart, xEnd, step = maxX, minX, -spacing
        end

        local x = xStart
        while (step > 0 and x <= xEnd + 0.01) or (step < 0 and x >= xEnd - 0.01) do
            points[#points + 1] = Vector3.new(x, pos.Y, z)
            x += step
        end

        z += spacing
        row += 1
    end

    return points, part
end

return FieldZones]=],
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
        _presenceHeld = false,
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

function RageFarm:_releaseGuard()
    local guard = self.app.positionGuard
    if guard then
        guard:endSession()
    end
    local root = self.app.player:root()
    local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end
end

function RageFarm:_wantPresence()
    local avatar = self.app.farmAvatar
    if not avatar then
        return false
    end
    local fp = self.app.config.farmPresence
    if fp and fp.enabled == false then
        return false
    end
    return true
end

function RageFarm:_ensurePresence(root)
    if not self:_wantPresence() then
        return false
    end
    local avatar = self.app.farmAvatar
    if not avatar then
        return false
    end
    if not self._presenceHeld then
        if not avatar:acquire("tokenFarm", root.CFrame) then
            return false
        end
        self._presenceHeld = true
        task.wait()
    end
    return true
end

function RageFarm:_homeCFrame(root)
    local avatar = self.app.farmAvatar
    if avatar then
        local home = avatar:getHome()
        if home then
            return home
        end
    end
    if self:getAnchor() then
        return self:getAnchor()
    end
    return root.CFrame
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
            if self._presenceHeld and self.app.farmAvatar then
                self.app.farmAvatar:setBusy(false)
                self.app.farmAvatar:release("tokenFarm")
                self._presenceHeld = false
            end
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

        self:_ensurePresence(root)
        local home = self:_homeCFrame(root)

        if cfg.mobAvoid then
            local threat, dist = self.app.gameApi:nearestThreat(
                home.Position,
                cfg.mobRadius or 28,
                localPlayer
            )
            if threat and dist < (cfg.mobRadius or 28) then
                local safe = self:getAnchor() or home
                root.CFrame = safe
                return
            end
        end

        local gameApi = self.app.gameApi
        local token = gameApi:pickTokenNear(
            home.Position,
            cfg.scanRadius or 50,
            cfg.tokenPick or "Priority",
            cfg.tokenCandidates or 16,
            cfg
        )

        if not token then
            return
        end

        local hold = math.max(cfg.collectHold or TOKEN_HOLD, 0.12)
        self._busy = true
        if self.app.farmAvatar then
            self.app.farmAvatar:setBusy(true)
        end

        task.spawn(function()
            local guard = nil
            if cfg.antiPositionReset == true and self.app.positionGuard then
                guard = self.app.positionGuard
                guard:begin(root)
            end

            local stats = self.app.sessionStats
            local ok = false

            pcall(function()
                ok = gameApi:claimToken(token, root, hold, guard)
                if stats then
                    stats:recordCollect(ok)
                end
                if not ok and gameApi.markTokenFailed then
                    gameApi:markTokenFailed(token, cfg.failCooldown or 8)
                end

                if cfg.returnToSpot ~= false and root.Parent then
                    local dest = self:_homeCFrame(root)
                    if guard then
                        guard:setTarget(dest)
                    end
                    root.CFrame = dest
                    if guard then
                        guard:holdSeconds(0.12)
                    end
                end
            end)

            if guard then
                guard:endSession()
            else
                local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.PlatformStand = false
                end
            end

            if self.app.farmAvatar then
                self.app.farmAvatar:setBusy(false)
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
    self:_releaseGuard()
    if self.app.farmAvatar then
        self.app.farmAvatar:setBusy(false)
        self.app.farmAvatar:release("tokenFarm")
    end
    self._presenceHeld = false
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
        if hum then
            hum.PlatformStand = self._wasPlatformStand == true
            pcall(function()
                if hum.PlatformStand == false and hum:GetState() == Enum.HumanoidStateType.PlatformStanding then
                    hum:ChangeState(Enum.HumanoidStateType.Running)
                end
            end)
        end
    end

    self._root = nil
    self._wasPlatformStand = nil
end

return PositionGuard]=],
	["Features/FarmAvatar.lua"] = [=[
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
        -- Stand-in noclip: no map collision. Real body still does not push it.
        ps:CollisionGroupSetCollidable("HiveLineStandIn", "Default", false)
        ps:CollisionGroupSetCollidable("HiveLineStandIn", "HiveLineStandIn", false)
        ps:CollisionGroupSetCollidable("HiveLineStandIn", "HiveLineReal", false)
        ps:CollisionGroupSetCollidable("HiveLineReal", "Default", false)
        ps:CollisionGroupSetCollidable("HiveLineReal", "HiveLineReal", false)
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

function FarmAvatar:_noclipStandIn(model)
    if not model then
        return
    end
    self:_ensureGhostGroup()
    for _, inst in ipairs(model:GetDescendants()) do
        if inst:IsA("BasePart") then
            inst.Anchored = true
            inst.CanCollide = false
            inst.CanTouch = false
            inst.CanQuery = false
            inst.Massless = true
            inst.AssemblyLinearVelocity = Vector3.zero
            inst.AssemblyAngularVelocity = Vector3.zero
            pcall(function()
                inst.CollisionGroup = "HiveLineStandIn"
            end)
        end
    end
end

function FarmAvatar:_applyStandInPhysics(model, hum, speed)
    self:_noclipStandIn(model)
    if hum then
        hum.PlatformStand = true
        hum.AutoRotate = false
        hum.WalkSpeed = 0
        hum.JumpPower = 0
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
            hum:ChangeState(Enum.HumanoidStateType.Physics)
        end)
    end
    self._standInSpeed = speed or self._standInSpeed or 48
end

function FarmAvatar:_prepareWalkableClone(clone, home, speed)
    for _, inst in ipairs(clone:GetDescendants()) do
        if inst.Name == BOX_NAME then
            inst:Destroy()
        elseif inst:IsA("Script") or inst:IsA("LocalScript") then
            inst:Destroy()
        elseif inst:IsA("BodyMover") then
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

    self:_noclipStandIn(decoy)
    if hum then
        hum.PlatformStand = true
        hum:Move(Vector3.zero, false)
    end

    if cfg.controlStandIn == false then
        self._home = root.CFrame
        return
    end

    local uis = self:_services().UserInputService
    if not uis or uis:GetFocusedTextBox() then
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
    -- Right of the camera. A is left, D is right.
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

    local pos = root.Position
    local y = pos.Y
    if uis:IsKeyDown(Enum.KeyCode.Space) then
        y += (self._standInSpeed or 48) * math.clamp(dt or 0.016, 0, 0.05)
    end
    if uis:IsKeyDown(Enum.KeyCode.LeftControl) or uis:IsKeyDown(Enum.KeyCode.C) then
        y -= (self._standInSpeed or 48) * math.clamp(dt or 0.016, 0, 0.05)
    end

    if dir.Magnitude > 0 then
        dir = dir.Unit
        local step = (self._standInSpeed or cfg.standInSpeed or 48) * math.clamp(dt or 0.016, 0, 0.05)
        pos = pos + dir * step
    end

    local cf = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X, y, pos.Z) + flatLook)
    decoy:PivotTo(cf)
    self._home = cf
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

return FarmAvatar]=],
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

function MobKite:_wantPresence()
    local avatar = self.app.farmAvatar
    if not avatar then
        return false
    end
    local fp = self.app.config.farmPresence
    if fp and fp.enabled == false then
        return false
    end
    return true
end

function MobKite:_homeCFrame(root)
    local avatar = self.app.farmAvatar
    if avatar then
        local home = avatar:getHome()
        if home then
            return home
        end
    end
    return self._origin or (root and root.CFrame)
end

function MobKite:_returnHome(root)
    local dest = self:_homeCFrame(root)
    if dest and root and root.Parent then
        root.CFrame = dest
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
    if self.app.farmAvatar then
        self.app.farmAvatar:setBusy(false)
        self.app.farmAvatar:release("mobKite")
    end
    self._kiting = false
    self._origin = nil
end

function MobKite:_hopRandom(root, mobPart, cfg)
    local mobPos = mobPart.Position
    local angle = math.random() * math.pi * 2
    local r = cfg.orbitRadius or 16
    local flat = Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
    local home = self:_homeCFrame(root)
    local groundY = home and home.Position.Y or mobPos.Y
    if cfg.lockGroundHeight == false then
        groundY = mobPos.Y
    end
    local target = Vector3.new(mobPos.X + flat.X, groundY, mobPos.Z + flat.Z)
    root.CFrame = CFrame.lookAt(target, Vector3.new(mobPos.X, groundY, mobPos.Z))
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
        local avatar = self.app.farmAvatar

        if not self._kiting then
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end

            local probe = root.Position
            if avatar and avatar:getHome() then
                probe = avatar:getHome().Position
            end

            local threat, dist = gameApi:nearestThreat(probe, trigger, localPlayer)
            if threat and dist < trigger then
                local home = (avatar and avatar:getHome()) or root.CFrame
                self._origin = home
                self._kiting = true
                self._orbitAngle = 0
                self._flip = 1
                if self:_wantPresence() and avatar then
                    avatar:acquire("mobKite", home)
                    avatar:setBusy(true)
                end
                return
            end
            return
        end

        if not self._origin then
            self._kiting = false
            return
        end

        local home = self:_homeCFrame(root)
        local threat, _ = gameApi:nearestThreat(home.Position, search, localPlayer)
        if not threat then
            self:_returnHome(root)
            return
        end

        local mobDistFromOrigin = (threat.Position - home.Position).Magnitude
        if mobDistFromOrigin >= clearDist then
            self:_returnHome(root)
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.PlatformStand = false
            end
            return
        end

        if avatar then
            avatar:setBusy(true)
        end

        -- 120 hops/sec. Heartbeat is often 60fps, so allow up to 2 hops per frame.
        local step = 1 / 120
        self._tpAcc += dt
        local hops = 0
        while self._tpAcc >= step and hops < 3 do
            self._tpAcc -= step
            hops += 1
            self:_hopRandom(root, threat, cfg)
        end
        if self._tpAcc > step * 3 then
            self._tpAcc = 0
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

local function colorForScore(score)
    if score >= 92 then
        return Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 255, 200)
    end
    if score >= 75 then
        return Color3.fromRGB(255, 150, 70), Color3.fromRGB(255, 220, 180)
    end
    if score >= 50 then
        return Color3.fromRGB(120, 200, 255), Color3.fromRGB(200, 235, 255)
    end
    return Color3.fromRGB(180, 180, 190), Color3.fromRGB(240, 240, 245)
end

local function makeHighlight(token, gameApi, priorityColors)
    local h = token:FindFirstChild("HiveLineHighlight")
    if h and h:IsA("Highlight") then
        if priorityColors and gameApi then
            local fill, outline = colorForScore(gameApi:tokenPriorityScore(token))
            h.FillColor = fill
            h.OutlineColor = outline
        end
        return h
    end
    h = Instance.new("Highlight")
    h.Name = "HiveLineHighlight"
    h.Adornee = token
    local fill, outline = Color3.fromRGB(255, 214, 64), Color3.fromRGB(255, 255, 255)
    if priorityColors and gameApi then
        fill, outline = colorForScore(gameApi:tokenPriorityScore(token))
    end
    h.FillColor = fill
    h.FillTransparency = 0.5
    h.OutlineColor = outline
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
        label.BackgroundTransparency = 0.12
        label.BackgroundColor3 = Color3.fromRGB(18, 14, 24)
        label.BorderSizePixel = 0
        label.Size = UDim2.new(1, -6, 1, -4)
        label.Position = UDim2.new(0, 3, 0, 2)
        label.Font = Enum.Font.GothamBold
        label.TextColor3 = Color3.fromRGB(255, 244, 220)
        label.TextScaled = true
        label.TextStrokeTransparency = 0.55
        label.Parent = bb

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = label

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 186, 72)
        stroke.Thickness = 1
        stroke.Transparency = 0.45
        stroke.Parent = label

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 4)
        pad.PaddingRight = UDim.new(0, 4)
        pad.Parent = label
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
    local root = self.app.player:root()
    if not root then
        return
    end

    local vis = self.app.config.visual
    local tf = self.app.config.tokenFarm
    local scan = math.min(tf.scanRadius or 120, vis.espScanCap or 350)
    local max = vis.espMaxTokens or 55
    local pool = gameApi:queryTokens(root.Position, scan, tf, max)

    local seen = {}
    for _, entry in ipairs(pool) do
        local token = entry.part
        seen[token] = true
        local label = gameApi:tokenDisplayName(token)
        makeHighlight(token, gameApi, vis.priorityEspColors ~= false)
        makeLabel(token, string.format("%s [%.0f]", label, entry.dist))
        self._tracked[token] = true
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
        local interval = self.app.config.visual.espInterval or 0.35
        if self._acc < interval then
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
	["Features/TokenBeams.lua"] = [=[
local TokenBeams = {}
TokenBeams.__index = TokenBeams

function TokenBeams.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _beam = nil,
        _a0 = nil,
        _a1 = nil,
    }, TokenBeams)
end

function TokenBeams:_cleanup()
    if self._beam then
        self._beam:Destroy()
        self._beam = nil
    end
    if self._a0 then
        self._a0:Destroy()
        self._a0 = nil
    end
    if self._a1 then
        self._a1:Destroy()
        self._a1 = nil
    end
end

function TokenBeams:setEnabled(on)
    self._enabled = on
    if not on then
        self:_cleanup()
    end
end

function TokenBeams:tick()
    if not self._enabled then
        self:_cleanup()
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local cfg = self.app.config.tokenFarm
    local token = self.app.gameApi:pickTokenNear(
        root.Position,
        math.min(cfg.scanRadius or 120, 400),
        "Priority",
        cfg.tokenCandidates or 24,
        cfg
    )

    if not token then
        self:_cleanup()
        return
    end

    if not self._a0 then
        self._a0 = Instance.new("Attachment")
        self._a0.Name = "HiveLineBeam0"
        self._a0.Parent = root
    end
    if not self._a1 then
        self._a1 = Instance.new("Attachment")
        self._a1.Name = "HiveLineBeam1"
        self._a1.Parent = token
    else
        self._a1.Parent = token
    end

    if not self._beam then
        local beam = Instance.new("Beam")
        beam.Name = "HiveLineTokenBeam"
        beam.Attachment0 = self._a0
        beam.Attachment1 = self._a1
        beam.FaceCamera = true
        beam.Width0 = 0.35
        beam.Width1 = 0.12
        beam.Transparency = NumberSequence.new(0.25)
        beam.LightEmission = 0.85
        beam.Parent = root
        self._beam = beam
    end

    local score = self.app.gameApi:tokenPriorityScore(token)
    if score >= 90 then
        self._beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 80))
    elseif score >= 70 then
        self._beam.Color = ColorSequence.new(Color3.fromRGB(255, 148, 64))
    else
        self._beam.Color = ColorSequence.new(Color3.fromRGB(160, 200, 255))
    end
end

function TokenBeams:start()
    self:stop()
    self._enabled = true
    self._conn = self.app.services.RunService.RenderStepped:Connect(function()
        self:tick()
    end)
end

function TokenBeams:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_cleanup()
end

return TokenBeams]=],
	["Features/SessionStats.lua"] = [=[
local SessionStats = {}
SessionStats.__index = SessionStats

function SessionStats.new()
    return setmetatable({
        collected = 0,
        missed = 0,
        sessionStart = os.clock(),
    }, SessionStats)
end

function SessionStats:recordCollect(ok)
    if ok then
        self.collected += 1
    else
        self.missed += 1
    end
end

function SessionStats:summary()
    local mins = math.max((os.clock() - self.sessionStart) / 60, 0.01)
    local rate = self.collected / mins
    return string.format(
        "tokens %d (%.1f/min) | miss %d",
        self.collected,
        rate,
        self.missed
    )
end

function SessionStats:reset()
    self.collected = 0
    self.missed = 0
    self.sessionStart = os.clock()
end

return SessionStats]=],
	["Features/FarmBrain.lua"] = [=[
local FarmBrain = {}
FarmBrain.__index = FarmBrain

function FarmBrain.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
        _alerted = {},
        _gui = nil,
        _label = nil,
    }, FarmBrain)
end

function FarmBrain:_ensureGui()
    if self._gui then
        return
    end
    local player = self.app.services.Players.LocalPlayer
    local sg = Instance.new("ScreenGui")
    sg.Name = "HiveLineOverlay"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.Parent = player:WaitForChild("PlayerGui")

    local label = Instance.new("TextLabel")
    label.Name = "DebugStrip"
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 8)
    label.Size = UDim2.fromOffset(520, 26)
    label.BackgroundColor3 = Color3.fromRGB(22, 18, 30)
    label.BackgroundTransparency = 0.15
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(255, 232, 200)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = label
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 186, 72)
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.Parent = label
    label.Text = ""
    label.Visible = false
    label.Parent = sg

    self._gui = sg
    self._label = label
end

function FarmBrain:_tickAlerts()
    local vis = self.app.config.visual
    if not vis.farmAlerts then
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local cfg = self.app.config.tokenFarm
    local pool = self.app.gameApi:queryTokens(root.Position, cfg.scanRadius or 200, cfg, 40)
    local now = os.clock()
    for _, entry in ipairs(pool) do
        local token = entry.part
        local score = self.app.gameApi:tokenPriorityScore(token)
        if score >= (cfg.alertMinScore or 88) then
            local key = self.app.gameApi:_positionKey(token.Position)
            if not self._alerted[key] then
                self._alerted[key] = now
                local name = self.app.gameApi:tokenDisplayName(token)
                local lib = self.app.ui and self.app.ui.library
                if lib then
                    lib:Notify("High token: " .. name, 4)
                end
                pcall(function()
                    local s = Instance.new("Sound")
                    s.SoundId = "rbxassetid://9125402735"
                    s.Volume = 0.35
                    s.Parent = self.app.services.Workspace
                    s:Play()
                    task.delay(2, function()
                        s:Destroy()
                    end)
                end)
            end
        end
    end

    for key, t in pairs(self._alerted) do
        if now - t > 45 then
            self._alerted[key] = nil
        end
    end
end

function FarmBrain:_tickOverlay()
    local vis = self.app.config.visual
    self:_ensureGui()
    if not vis.debugOverlay then
        self._label.Visible = false
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local fieldName = self.app.fieldZones:nearestField(root.Position)
    local cfg = self.app.config.tokenFarm
    local token = self.app.gameApi:pickTokenNear(
        root.Position,
        math.min(cfg.scanRadius or 120, 600),
        cfg.tokenPick or "Priority",
        12,
        cfg
    )
    local tokenLine = "none"
    if token then
        tokenLine = string.format(
            "%s (%.0f, p%d)",
            self.app.gameApi:tokenDisplayName(token),
            (token.Position - root.Position).Magnitude,
            self.app.gameApi:tokenPriorityScore(token)
        )
    end

    self._label.Text = string.format(
        "Field: %s | Next: %s | Cache: %d",
        fieldName or "?",
        tokenLine,
        #(self.app.gameApi._tokenCache or {})
    )
    self._label.Visible = true
end

function FarmBrain:start()
    self:stop()
    self._acc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        self._acc += dt
        if self._acc < 0.25 then
            return
        end
        self._acc = 0
        self:_tickAlerts()
        self:_tickOverlay()
    end)
end

function FarmBrain:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._gui then
        self._gui:Destroy()
        self._gui = nil
        self._label = nil
    end
end

return FarmBrain]=],
	["Features/MobRadar.lua"] = [=[
local MobRadar = {}
MobRadar.__index = MobRadar

function MobRadar.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _gui = nil,
        _arrow = nil,
    }, MobRadar)
end

function MobRadar:_ensure()
    if self._gui then
        return
    end
    local player = self.app.services.Players.LocalPlayer
    local sg = Instance.new("ScreenGui")
    sg.Name = "HiveLineMobRadar"
    sg.ResetOnSpawn = false
    sg.Parent = player:WaitForChild("PlayerGui")

    local arrow = Instance.new("TextLabel")
    arrow.Name = "Arrow"
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Position = UDim2.new(0.5, 0, 0.5, 0)
    arrow.Size = UDim2.fromOffset(40, 40)
    arrow.BackgroundTransparency = 1
    arrow.Text = "▼"
    arrow.TextColor3 = Color3.fromRGB(255, 120, 100)
    arrow.TextStrokeTransparency = 0.15
    arrow.TextStrokeColor3 = Color3.fromRGB(40, 10, 10)
    arrow.TextSize = 30
    arrow.Visible = false
    arrow.Parent = sg

    local glow = Instance.new("Frame")
    glow.Name = "Glow"
    glow.AnchorPoint = Vector2.new(0.5, 0.5)
    glow.Position = UDim2.new(0.5, 0, 0.5, 0)
    glow.Size = UDim2.fromOffset(56, 56)
    glow.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
    glow.BackgroundTransparency = 0.88
    glow.BorderSizePixel = 0
    glow.Visible = false
    glow.ZIndex = 0
    glow.Parent = sg
    local glowCorner = Instance.new("UICorner")
    glowCorner.CornerRadius = UDim.new(1, 0)
    glowCorner.Parent = glow
    self._glow = glow

    self._gui = sg
    self._arrow = arrow
end

function MobRadar:setEnabled(on)
    self._enabled = on
    if not on and self._arrow then
        self._arrow.Visible = false
    end
end

function MobRadar:tick()
    if not self._enabled then
        return
    end
    self:_ensure()
    local cam = self.app.services.Workspace.CurrentCamera
    local root = self.app.player:root()
    if not cam or not root then
        return
    end

    local threat = self.app.gameApi:nearestThreat(
        root.Position,
        self.app.config.tokenFarm.mobRadius or 80,
        self.app.services.Players.LocalPlayer
    )
    if not threat then
        self._arrow.Visible = false
        if self._glow then
            self._glow.Visible = false
        end
        return
    end

    local _, onScreen = cam:WorldToViewportPoint(threat.Position)
    if onScreen then
        self._arrow.Visible = false
        if self._glow then
            self._glow.Visible = false
        end
        return
    end

    local look = cam.CFrame.LookVector
    local toMob = (threat.Position - root.Position)
    local flatMob = Vector3.new(toMob.X, 0, toMob.Z)
    if flatMob.Magnitude < 0.1 then
        self._arrow.Visible = false
        return
    end
    flatMob = flatMob.Unit
    local flatLook = Vector3.new(look.X, 0, look.Z).Unit
    local cross = flatLook:Cross(flatMob)
    local dot = flatLook:Dot(flatMob)
    local angle = math.atan2(cross.Y, dot)

    self._arrow.Rotation = math.deg(angle) + 180
    self._arrow.Visible = true
    if self._glow then
        self._glow.Visible = true
        self._glow.Position = self._arrow.Position
    end
end

function MobRadar:start()
    self:stop()
    self._enabled = true
    self._acc = 0
    self._conn = self.app.services.RunService.RenderStepped:Connect(function(dt)
        self._acc += dt
        if self._acc < 0.08 then
            return
        end
        self._acc = 0
        self:tick()
    end)
end

function MobRadar:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._gui then
        self._gui:Destroy()
        self._gui = nil
        self._arrow = nil
    end
end

return MobRadar]=],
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
	["Features/AntiAfk.lua"] = [=[
local AntiAfk = {}
AntiAfk.__index = AntiAfk

function AntiAfk.new(app)
    return setmetatable({
        app = app,
        _idleConn = nil,
        _pulseConn = nil,
        _disabledIdle = {},
    }, AntiAfk)
end

function AntiAfk:_silenceIdleEvent()
    local player = self.app.services.Players.LocalPlayer
    if type(getconnections) ~= "function" then
        return
    end
    pcall(function()
        for _, conn in ipairs(getconnections(player.Idled)) do
            if conn.Disable and not self._disabledIdle[conn] then
                conn:Disable()
                self._disabledIdle[conn] = true
            end
        end
    end)
end

function AntiAfk:_pulse()
    local vu = self.app.services.VirtualUser
    if not vu then
        return
    end
    pcall(function()
        vu:CaptureController()
        vu:ClickButton2(Vector2.new(0, 0))
    end)
end

function AntiAfk:start()
    self:stop()

    local player = self.app.services.Players.LocalPlayer
    local rs = self.app.services.RunService

    self:_silenceIdleEvent()

    self._idleConn = player.Idled:Connect(function()
        local cfg = self.app.config.qol
        if not cfg or not cfg.antiAfk then
            return
        end
        self:_pulse()
    end)

    local acc = 0
    self._pulseConn = rs.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.qol
        if not cfg or not cfg.antiAfk then
            return
        end
        acc += dt
        local interval = cfg.antiAfkInterval or 90
        if acc >= interval then
            acc = 0
            self:_pulse()
        end
    end)
end

function AntiAfk:stop()
    if self._idleConn then
        self._idleConn:Disconnect()
        self._idleConn = nil
    end
    if self._pulseConn then
        self._pulseConn:Disconnect()
        self._pulseConn = nil
    end
    if type(getconnections) == "function" then
        for conn in pairs(self._disabledIdle) do
            pcall(function()
                if conn.Enable then
                    conn:Enable()
                end
            end)
        end
    end
    self._disabledIdle = {}
end

return AntiAfk]=],
	["Features/HiveHud.lua"] = [=[
local HiveHud = {}
HiveHud.__index = HiveHud

function HiveHud.new(app, guiTheme)
    local GuiTheme = guiTheme

    return setmetatable({
        app = app,
        _conn = nil,
        _gui = nil,
        _startHoney = nil,
        _startPollen = nil,
        _enabled = true,
        _theme = GuiTheme,
    }, HiveHud)
end

function HiveHud:_theme()
    return self._theme
end

function HiveHud:_ensureGui()
    local GuiTheme = self:_theme()
    if self._gui then
        return
    end
    local player = self.app.services.Players.LocalPlayer
    local sg = Instance.new("ScreenGui")
    sg.Name = "HiveLineHiveHud"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = player:WaitForChild("PlayerGui")

    local root = Instance.new("Frame")
    root.Name = "Card"
    root.AnchorPoint = Vector2.new(0, 0)
    root.Position = UDim2.new(0, 14, 0, 14)
    root.Size = UDim2.fromOffset(280, 132)
    GuiTheme.applyPanel(root, {
        gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 28, 18)),
            ColorSequenceKeypoint.new(0.45, GuiTheme.Colors.panel),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 16, 28)),
        }),
        strokeColor = GuiTheme.Colors.honey,
        strokeTransparency = 0.2,
        radius = 12,
    })
    root.Parent = sg

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.Parent = root

    local title = GuiTheme.makeLabel(root, {
        text = "HiveLine",
        textSize = 17,
        color = GuiTheme.Colors.honey,
        stroke = true,
    })
    title.Font = Enum.Font.GothamBold

    local mode = GuiTheme.makeLabel(root, {
        text = "Idle",
        textSize = 13,
        color = GuiTheme.Colors.textDim,
        position = UDim2.new(0, 0, 0, 22),
    })
    mode.Name = "Mode"

    local honeyRow = GuiTheme.makeLabel(root, {
        text = "Honey —",
        position = UDim2.new(0, 0, 0, 44),
    })
    honeyRow.Name = "Honey"

    local pollenRow = GuiTheme.makeLabel(root, {
        text = "Pollen —",
        position = UDim2.new(0, 0, 0, 64),
    })
    pollenRow.Name = "Pollen"

    local barBack = Instance.new("Frame")
    barBack.Name = "PollenBarBack"
    barBack.Position = UDim2.new(0, 0, 0, 86)
    barBack.Size = UDim2.new(1, 0, 0, 10)
    barBack.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    barBack.BorderSizePixel = 0
    barBack.Parent = root
    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = barBack

    local barFill = Instance.new("Frame")
    barFill.Name = "Fill"
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = GuiTheme.Colors.pollen
    barFill.BorderSizePixel = 0
    barFill.Parent = barBack
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = barFill

    local session = GuiTheme.makeLabel(root, {
        text = "Session +0 honey",
        textSize = 12,
        color = GuiTheme.Colors.mint,
        position = UDim2.new(0, 0, 0, 102),
    })
    session.Name = "Session"

    self._gui = sg
    self._card = root
    self._labels = {
        mode = mode,
        honey = honeyRow,
        pollen = pollenRow,
        session = session,
        barFill = barFill,
    }
end

function HiveHud:setEnabled(on)
    self._enabled = on == true
    if self._gui then
        self._gui.Enabled = self._enabled
    end
end

function HiveHud:_farmModeLine()
    local cfg = self.app.config
    if self.app.honeyConvert and self.app.honeyConvert:blocksFarming() then
        return "Converting @ hive"
    end
    if cfg.tokenFarm and cfg.tokenFarm.enabled then
        return "Token TP farm"
    end
    return "Harvest / idle"
end

function HiveHud:_tick()
    local GuiTheme = self:_theme()
    local vis = self.app.config.hiveHud
    if not vis or vis.enabled == false then
        if self._gui then
            self._gui.Enabled = false
        end
        return
    end
    self:_ensureGui()
    self._gui.Enabled = true

    local snap = self.app.gameApi:readHiveSnapshot()
    if not snap then
        return
    end
    if not self._startHoney then
        self._startHoney = snap.honey or 0
        self._startPollen = snap.pollen or 0
    end

    local cap = snap.capacity or math.max(snap.pollen or 1, 1)
    local ratio = math.clamp((snap.pollen or 0) / cap, 0, 1)

    self._labels.mode.Text = self:_farmModeLine()
    self._labels.honey.Text = string.format(
        "Honey %s  ·  Tickets %s",
        GuiTheme.formatNumber(snap.honey),
        GuiTheme.formatNumber(snap.tickets or 0)
    )
    self._labels.pollen.Text = string.format(
        "Pollen %s / %s",
        GuiTheme.formatNumber(snap.pollen),
        GuiTheme.formatNumber(cap)
    )
    self._labels.barFill.Size = UDim2.new(ratio, 0, 1, 0)

    local dh = (snap.honey or 0) - (self._startHoney or 0)
    self._labels.session.Text = string.format("Session %+s honey", GuiTheme.formatNumber(dh))

    if vis.compact then
        self._card.Size = UDim2.fromOffset(240, 108)
        self._labels.session.Visible = false
    else
        self._card.Size = UDim2.fromOffset(280, 132)
        self._labels.session.Visible = true
    end
end

function HiveHud:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        self._acc = (self._acc or 0) + 1
        if self._acc % 8 ~= 0 then
            return
        end
        pcall(function()
            self:_tick()
        end)
    end)
end

function HiveHud:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._gui then
        self._gui:Destroy()
        self._gui = nil
        self._labels = nil
        self._card = nil
    end
end

return HiveHud]=],
	["Features/HoneyConvert.lua"] = [=[
local HoneyConvert = {}
HoneyConvert.__index = HoneyConvert

function HoneyConvert.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _busy = false,
        _returnCf = nil,
    }, HoneyConvert)
end

function HoneyConvert:blocksFarming()
    return self._busy == true
end

function HoneyConvert:_pollenRatio(snap)
    if not snap or not snap.pollen then
        return 0
    end
    local cap = snap.capacity
    if not cap or cap <= 0 then
        cap = math.max(snap.pollen, 1)
    end
    return snap.pollen / cap
end

function HoneyConvert:_shouldConvert()
    local cfg = self.app.config.honeyConvert
    if not cfg or not cfg.enabled then
        return false
    end
    if self._busy then
        return false
    end
    local snap = self.app.gameApi:readHiveSnapshot()
    if not snap or (snap.pollen or 0) <= 0 then
        return false
    end
    return self:_pollenRatio(snap) >= (cfg.minFillRatio or 0.92)
end

function HoneyConvert:_restoreSavedPosition(root)
    if not root or not self._returnCf then
        return
    end
    root.CFrame = self._returnCf
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

function HoneyConvert:_runConvert()
    local cfg = self.app.config.honeyConvert
    local root = self.app.player:root()
    if not root or not cfg then
        return
    end

    self._busy = true
    self._returnCf = root.CFrame

    local wasToken = self.app.config.tokenFarm and self.app.config.tokenFarm.enabled
    if self.app.rageFarm then
        self.app.rageFarm:stop()
    end

    local lib = self.app.ui and self.app.ui.library
    if lib then
        lib:Notify("HiveLine — converting at hive…", 3)
    end

    local startPollen = self.app.gameApi:readHiveSnapshot().pollen or 0
    self.app.gameApi:teleportToHive(nil, root)
    task.wait(cfg.hiveSettle or 0.35)

    local timeout = cfg.maxWait or 28
    local started = os.clock()
    local lastPollen = startPollen

    while os.clock() - started < timeout do
        task.wait(cfg.pollInterval or 0.2)
        local snap = self.app.gameApi:readHiveSnapshot()
        local pollen = snap and snap.pollen or 0
        if pollen <= (cfg.minPollenLeft or 12) then
            break
        end
        if lastPollen - pollen >= (cfg.minDrop or 50) and pollen < startPollen * 0.85 then
            break
        end
        lastPollen = pollen
        root = self.app.player:root()
        if root then
            self.app.gameApi:teleportToHive(nil, root)
        end
    end

    root = self.app.player:root()
    if root and cfg.returnToSavedPosition ~= false then
        self:_restoreSavedPosition(root)
    end

    self._busy = false

    if wasToken and self.app.config.tokenFarm and self.app.config.tokenFarm.enabled then
        if self.app.rageFarm then
            self.app.rageFarm:start()
        end
    end

    if lib then
        lib:Notify("HiveLine — back to field", 2)
    end
end

function HoneyConvert:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if not self:_shouldConvert() then
            return
        end
        task.spawn(function()
            pcall(function()
                self:_runConvert()
            end)
        end)
    end)
end

function HoneyConvert:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
end

return HoneyConvert]=],
	["Features/PromoCodes.lua"] = [=[
local PromoCodes = {}
PromoCodes.__index = PromoCodes

-- Common BSS codes (many may be expired — server ignores invalid ones).
PromoCodes.DEFAULT_LIST = {
    "777",
    "BeesBuzz123",
    "ClubBean",
    "38217",
    "Bopmaster",
    "Connoisseur",
    "Crawlers",
    "Nectar",
    "Roof",
    "Wax",
    "ThreeBeeVee",
}

function PromoCodes.new(app)
    return setmetatable({
        app = app,
        _redeeming = false,
    }, PromoCodes)
end

function PromoCodes:parseCustomList(raw)
    local out = {}
    if type(raw) ~= "string" or raw:gsub("%s", "") == "" then
        return out
    end
    for piece in string.gmatch(raw, "[^,;]+") do
        local code = piece:gsub("^%s+", ""):gsub("%s+$", "")
        if code ~= "" then
            out[#out + 1] = code
        end
    end
    return out
end

function PromoCodes:redeemOne(code)
    return self.app.gameApi:redeemPromoCode(code)
end

function PromoCodes:redeemList(codes, delaySec, onProgress)
    if self._redeeming then
        return false, "busy"
    end
    self._redeeming = true
    delaySec = delaySec or 0.55

    task.spawn(function()
        local okCount = 0
        for i, code in ipairs(codes) do
            if onProgress then
                pcall(onProgress, code, i, #codes)
            end
            if self.app.gameApi:redeemPromoCode(code) then
                okCount += 1
            end
            task.wait(delaySec)
        end
        self._redeeming = false
        local lib = self.app.ui and self.app.ui.library
        if lib then
            lib:Notify(
                string.format("Promo pass done (%d/%d fired)", okCount, #codes),
                4
            )
        end
    end)
    return true
end

function PromoCodes:redeemAllConfigured()
    local cfg = self.app.config.promoCodes or {}
    local list = {}
    local seen = {}
    local function add(code)
        local key = string.lower(code)
        if not seen[key] then
            seen[key] = true
            list[#list + 1] = code
        end
    end

    if cfg.useDefaultList ~= false then
        for _, code in ipairs(PromoCodes.DEFAULT_LIST) do
            add(code)
        end
    end
    for _, code in ipairs(self:parseCustomList(cfg.extraCodes or "")) do
        add(code)
    end

    if #list == 0 then
        return false, "empty"
    end
    return self:redeemList(list, cfg.redeemDelay or 0.55)
end

function PromoCodes:maybeAutoRedeem()
    local cfg = self.app.config.promoCodes
    if not cfg or not cfg.autoOnLoad then
        return
    end
    task.delay(cfg.autoDelay or 4, function()
        if self.app.ui and self.app.ui.library and self.app.ui.library.Unloaded then
            return
        end
        self:redeemAllConfigured()
    end)
end

return PromoCodes]=],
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

        local harvest = self.app.config.harvest or {}
        if harvest.enabled == false then
            return
        end
        if harvest.onlyOnField and self.app.gameApi and not self.app.gameApi:playerOnField() then
            return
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

    local function resolveBuildTag()
        local tag = getgenv().HIVELINE_VERSION
        if type(tag) == "string" and tag ~= "" then
            return tag
        end
        if readfile and isfile and isfile("HiveLine/VERSION.txt") then
            local disk = readfile("HiveLine/VERSION.txt")
            if type(disk) == "string" and disk ~= "" then
                return disk
            end
        end
        return "stale — run entry.lua"
    end

    local versionTag = resolveBuildTag()
    local Window = Library:CreateWindow({
        Title = "HiveLine · " .. tostring(versionTag) .. " · Bee Swarm",
        Center = true,
        AutoShow = true,
        TabPadding = 8,
        MenuFadeTime = 0.2,
    })

    local function applyHoneyTheme()
        pcall(function()
            Library.AccentColor = Color3.fromRGB(255, 179, 64)
            Library.AccentColorDark = Color3.fromRGB(215, 130, 40)
            Library.OutlineColor = Color3.fromRGB(42, 38, 48)
            Library.MainColor = Color3.fromRGB(24, 22, 30)
            Library.BackgroundColor = Color3.fromRGB(16, 14, 20)
            Library.FontColor = Color3.fromRGB(245, 242, 235)
            if Library.UpdateColorsUsingRegistry then
                Library:UpdateColorsUsingRegistry()
            end
        end)
    end
    if state.config.visual.honeyTheme ~= false then
        applyHoneyTheme()
    end

    local Tabs = {
        Main = Window:AddTab("Main"),
        ["Mob avoid"] = Window:AddTab("Mob avoid"),
        Rage = Window:AddTab("Rage"),
        QoL = Window:AddTab("QoL"),
        Stats = Window:AddTab("Stats"),
        Hive = Window:AddTab("Hive"),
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
    VisualBox:AddToggle("PriorityEspColors", {
        Text = "Token ESP colors by priority",
        Default = state.config.visual.priorityEspColors ~= false,
    })
    VisualBox:AddToggle("TokenBeams", {
        Text = "Beam to best token",
        Default = state.config.visual.tokenBeams == true,
    })
    VisualBox:AddToggle("HoneyTheme", {
        Text = "Honey gold UI theme",
        Default = state.config.visual.honeyTheme ~= false,
    })
    VisualBox:AddToggle("MobRadar", {
        Text = "Mob radar arrow (off-screen)",
        Default = state.config.visual.mobRadar ~= false,
    })
    VisualBox:AddToggle("FarmAlerts", {
        Text = "Alert sound on rare tokens",
        Default = state.config.visual.farmAlerts ~= false,
    })
    VisualBox:AddToggle("DebugOverlay", {
        Text = "Debug field / token strip",
        Default = state.config.visual.debugOverlay == true,
    })
    VisualBox:AddSlider("EspMaxTokens", {
        Text = "ESP max tokens (perf)",
        Default = state.config.visual.espMaxTokens or 55,
        Min = 15,
        Max = 120,
        Rounding = 0,
    })
    VisualBox:AddSlider("EspScanCap", {
        Text = "ESP scan cap (studs)",
        Default = state.config.visual.espScanCap or 350,
        Min = 80,
        Max = 800,
        Rounding = 0,
    })

    local StatsBox = Tabs.Main:AddRightGroupbox("Session")
    StatsBox:AddLabel("Token farm success tracking.", true)
    local StatsLabel = StatsBox:AddLabel("tokens 0 | miss 0", true)
    StatsBox:AddButton({
        Text = "Reset session stats",
        Func = function()
            if state.sessionStats then
                state.sessionStats:reset()
                StatsLabel:SetText(state.sessionStats:summary())
            end
            Library:Notify("Session stats reset", 2)
        end,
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
    TokenTpBox:AddToggle("FarmPresenceEnabled", {
        Text = "Controllable stand-in (WASD)",
        Default = state.config.farmPresence.enabled ~= false,
        Tooltip = "You move a local fake character. Token/mob returns go to that stand-in. Green box = real/server body.",
    })
    TokenTpBox:AddToggle("FarmPresenceGreenBox", {
        Text = "Green box = server/real body",
        Default = state.config.farmPresence.greenBox ~= false,
    })
    TokenTpBox:AddToggle("TokenMobAvoid", {
        Text = "Mob avoid (use safe anchor on Rage tab)",
        Default = state.config.tokenFarm.mobAvoid,
    })
    TokenTpBox:AddToggle("TokenAntiPositionReset", {
        Text = "Anti position reset (advanced)",
        Default = state.config.tokenFarm.antiPositionReset == true,
        Tooltip = "Locks PlatformStand during token TP only. Leave OFF for normal movement (v20 default).",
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
        Default = state.config.tokenFarm.tokenCandidates or 24,
        Min = 1,
        Max = 120,
        Rounding = 0,
        Tooltip = "How many tokens to rank when using Priority (more = smarter, slightly heavier).",
    })
    TokenTpBox:AddSlider("TokenChainCount", {
        Text = "Chain per run",
        Default = state.config.tokenFarm.chainCount or 4,
        Min = 1,
        Max = 12,
        Rounding = 0,
        Tooltip = "Collect this many tokens before returning (same trip).",
    })
    TokenTpBox:AddSlider("TokenRetryCount", {
        Text = "Collect retries",
        Default = state.config.tokenFarm.retryCount or 2,
        Min = 0,
        Max = 4,
        Rounding = 0,
    })
    TokenTpBox:AddSlider("TokenMobRadius", {
        Text = "Mob avoid radius",
        Default = state.config.tokenFarm.mobRadius or 28,
        Min = 10,
        Max = 60,
        Rounding = 0,
        Suffix = " studs",
    })

    local FarmPlus = Tabs.Main:AddRightGroupbox("Farm filters (cached)")
    FarmPlus:AddLabel("Shared token cache ~0.14s — easy on FPS.", true)
    FarmPlus:AddToggle("TokenNearestField", {
        Text = "Only tokens on your current field",
        Default = state.config.tokenFarm.nearestFieldOnly ~= false,
    })
    FarmPlus:AddToggle("TokenFieldOnly", {
        Text = "Must be inside any field zone",
        Default = state.config.tokenFarm.fieldOnly == true,
    })
    FarmPlus:AddToggle("TokenPauseOnMob", {
        Text = "Pause farm while mob nearby",
        Default = state.config.tokenFarm.pauseOnMob ~= false,
    })
    FarmPlus:AddToggle("TokenAutoSafeSnap", {
        Text = "Auto safe snap on mob (uses anchor)",
        Default = state.config.tokenFarm.autoSafeSnap ~= false,
    })
    FarmPlus:AddSlider("TokenMinPriority", {
        Text = "Min token priority",
        Default = state.config.tokenFarm.minPriority or 0,
        Min = 0,
        Max = 95,
        Rounding = 0,
    })
    FarmPlus:AddInput("TokenAllowFilter", {
        Text = "Allow (comma keywords)",
        Default = state.config.tokenFarm.allowFilter or "",
    })
    FarmPlus:AddInput("TokenDenyFilter", {
        Text = "Deny (comma keywords)",
        Default = state.config.tokenFarm.denyFilter or "bomb,boost",
    })
    FarmPlus:AddSlider("TokenFailCooldown", {
        Text = "Miss cooldown per spot",
        Default = state.config.tokenFarm.failCooldown or 8,
        Min = 2,
        Max = 30,
        Rounding = 0,
        Suffix = " s",
    })

    local HarvestBox = Tabs.Main:AddRightGroupbox("Auto harvest")
    HarvestBox:AddLabel("Uses LocalCollect — no equip remotes.", true)
    HarvestBox:AddToggle("HarvestEnabled", {
        Text = "Auto harvest",
        Default = state.config.harvest.enabled ~= false,
    })
    HarvestBox:AddToggle("HarvestOnlyOnField", {
        Text = "Harvest only on fields",
        Default = state.config.harvest.onlyOnField ~= false,
    })

    local StatsTab = Tabs.Stats:AddLeftGroupbox("Session")
    StatsTab:AddLabel("Token TP success / misses.", true)
    StatsTab:AddLabel("Shared scans reduce CPU vs per-feature loops.", true)
    local StatsTabLabel = StatsTab:AddLabel("tokens 0 | miss 0", true)
    StatsTab:AddButton({
        Text = "Reset stats",
        Func = function()
            if state.sessionStats then
                state.sessionStats:reset()
                StatsTabLabel:SetText(state.sessionStats:summary())
            end
        end,
    })

    Tabs.Stats:AddRightGroupbox("Perf tips"):AddLabel(
        "Lower ESP max, widen scan cap carefully, chain 3–5 tokens.",
        true
    )

    local HudBox = Tabs.Hive:AddLeftGroupbox("In-game hive card")
    HudBox:AddLabel("Rendered in PlayerGui — honey, pollen bar, farm mode.", true)
    HudBox:AddToggle("HiveHudEnabled", {
        Text = "Show hive stats card",
        Default = state.config.hiveHud.enabled ~= false,
    })
    HudBox:AddToggle("HiveHudCompact", {
        Text = "Compact card",
        Default = state.config.hiveHud.compact == true,
    })

    local ConvertBox = Tabs.Hive:AddLeftGroupbox("Auto convert")
    ConvertBox:AddLabel("Hive TP when pollen is full; then restore your exact pre-TP spot.", true)
    ConvertBox:AddToggle("HoneyConvertEnabled", {
        Text = "Auto convert at hive",
        Default = state.config.honeyConvert.enabled == true,
    })
    ConvertBox:AddSlider("HoneyConvertFill", {
        Text = "Trigger fill %",
        Default = math.floor((state.config.honeyConvert.minFillRatio or 0.93) * 100),
        Min = 70,
        Max = 100,
        Rounding = 0,
        Suffix = "%",
    })

    local CodeBox = Tabs.Hive:AddRightGroupbox("Promo codes")
    CodeBox:AddLabel("Fires PromoCodeEvent — invalid/expired codes are harmless.", true)
    CodeBox:AddToggle("PromoAutoLoad", {
        Text = "Redeem on script load",
        Default = state.config.promoCodes.autoOnLoad == true,
    })
    CodeBox:AddToggle("PromoUseDefaults", {
        Text = "Include default code list",
        Default = state.config.promoCodes.useDefaultList ~= false,
    })
    CodeBox:AddInput("PromoExtraCodes", {
        Text = "Extra codes (comma)",
        Default = state.config.promoCodes.extraCodes or "",
    })
    CodeBox:AddInput("PromoSingleCode", {
        Text = "Redeem one",
        Default = "",
    })
    CodeBox:AddButton({
        Text = "Redeem entered code",
        Func = function()
            local code = Options.PromoSingleCode and Options.PromoSingleCode.Value
            if not code or code:gsub("%s", "") == "" then
                return Library:Notify("Type a code first", 2)
            end
            if state.promoCodes:redeemOne(code) then
                Library:Notify("Fired code: " .. code, 3)
            else
                Library:Notify("PromoCodeEvent missing", 3)
            end
        end,
    }):AddButton({
        Text = "Redeem all",
        Func = function()
            local pc = state.config.promoCodes
            pc.autoOnLoad = toggleVal("PromoAutoLoad", pc.autoOnLoad == true)
            pc.useDefaultList = toggleVal("PromoUseDefaults", pc.useDefaultList ~= false)
            pc.extraCodes = optVal("PromoExtraCodes", pc.extraCodes or "")
            state.promoCodes:redeemAllConfigured()
            Library:Notify("Redeeming code list…", 3)
        end,
    })

    local MobKiteBox = Tabs["Mob avoid"]:AddLeftGroupbox("Orbit confuse")
    MobKiteBox:AddLabel("120 hops/sec to a random spot around the mob, at your ground height. Returns to the stand-in.", true)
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
    MobKiteBox:AddToggle("MobKiteLockGround", {
        Text = "Orbit at saved ground height",
        Default = state.config.mobKite.lockGroundHeight ~= false,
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

    local BmBox = Tabs.Teleport:AddRightGroupbox("Bookmarks")
    BmBox:AddLabel("Saved in memory for this session.", true)
    local function saveBookmark(slot)
        local root = state.player:root()
        if not root then
            return
        end
        local p = root.Position
        state.config.bookmarks.slots[slot] = { p.X, p.Y, p.Z }
        Library:Notify("Bookmark " .. slot .. " saved", 2)
    end
    local function goBookmark(slot)
        local root = state.player:root()
        local packed = state.config.bookmarks.slots[slot]
        if not root or not packed then
            return Library:Notify("Bookmark empty", 2)
        end
        root.CFrame = CFrame.new(packed[1], packed[2], packed[3] + 3)
        Library:Notify("Bookmark " .. slot, 2)
    end
    for i = 1, 3 do
        BmBox:AddButton({
            Text = "Save spot " .. i,
            Func = function()
                saveBookmark(i)
            end,
        }):AddButton({
            Text = "Go " .. i,
            Func = function()
                goBookmark(i)
            end,
        })
    end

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
    QoLBox:AddToggle("AntiAfk", {
        Text = "Anti AFK",
        Default = state.config.qol.antiAfk ~= false,
        Tooltip = "VirtualUser pulse + idle kick bypass when available.",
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
        vis.priorityEspColors = toggleVal("PriorityEspColors", vis.priorityEspColors ~= false)
        vis.tokenBeams = toggleVal("TokenBeams", vis.tokenBeams == true)
        vis.honeyTheme = toggleVal("HoneyTheme", vis.honeyTheme ~= false)
        vis.mobRadar = toggleVal("MobRadar", vis.mobRadar ~= false)
        vis.farmAlerts = toggleVal("FarmAlerts", vis.farmAlerts ~= false)
        vis.debugOverlay = toggleVal("DebugOverlay", vis.debugOverlay == true)
        vis.espMaxTokens = optVal("EspMaxTokens", vis.espMaxTokens or 55)
        vis.espScanCap = optVal("EspScanCap", vis.espScanCap or 350)
        if vis.honeyTheme then
            applyHoneyTheme()
        end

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

        if state.tokenBeams then
            if vis.tokenBeams then
                if not state.tokenBeams._conn then
                    state.tokenBeams:start()
                end
                state.tokenBeams:setEnabled(true)
            else
                state.tokenBeams:setEnabled(false)
                state.tokenBeams:stop()
            end
        end

        if state.tokenEsp and state.tokenEsp._conn then
            state.tokenEsp:sync()
        end

        if state.mobRadar then
            if vis.mobRadar then
                if not state.mobRadar._conn then
                    state.mobRadar:start()
                end
                state.mobRadar:setEnabled(true)
            else
                state.mobRadar:setEnabled(false)
            end
        end
    end

    local function syncHarvest()
        local h = state.config.harvest
        h.enabled = toggleVal("HarvestEnabled", h.enabled ~= false)
        h.onlyOnField = toggleVal("HarvestOnlyOnField", h.onlyOnField ~= false)
    end

    local function syncQoL()
        local q = state.config.qol
        q.noclip = toggleVal("NoClip", q.noclip == true)
        q.infiniteJump = toggleVal("InfiniteJump", q.infiniteJump == true)
        q.antiAfk = toggleVal("AntiAfk", q.antiAfk ~= false)
        if state.qol and not state.qol._hb then
            state.qol:start()
        end
        if state.antiAfk then
            if q.antiAfk then
                state.antiAfk:start()
            else
                state.antiAfk:stop()
            end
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
        tf.tokenCandidates = optVal("TokenCandidates", tf.tokenCandidates or 24)
        tf.chainCount = optVal("TokenChainCount", tf.chainCount or 4)
        tf.retryCount = optVal("TokenRetryCount", tf.retryCount or 2)
        tf.mobRadius = optVal("TokenMobRadius", tf.mobRadius or 28)
        tf.nearestFieldOnly = toggleVal("TokenNearestField", tf.nearestFieldOnly ~= false)
        tf.fieldOnly = toggleVal("TokenFieldOnly", tf.fieldOnly == true)
        tf.pauseOnMob = toggleVal("TokenPauseOnMob", tf.pauseOnMob ~= false)
        tf.autoSafeSnap = toggleVal("TokenAutoSafeSnap", tf.autoSafeSnap ~= false)
        tf.minPriority = optVal("TokenMinPriority", tf.minPriority or 0)
        tf.allowFilter = optVal("TokenAllowFilter", tf.allowFilter or "")
        tf.denyFilter = optVal("TokenDenyFilter", tf.denyFilter or "")
        tf.failCooldown = optVal("TokenFailCooldown", tf.failCooldown or 8)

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

    local function syncFarmPresence()
        local fp = state.config.farmPresence
        if not fp then
            return
        end
        fp.enabled = toggleVal("FarmPresenceEnabled", fp.enabled ~= false)
        fp.greenBox = toggleVal("FarmPresenceGreenBox", fp.greenBox ~= false)
        fp.localDecoy = fp.enabled
        fp.cameraOnDecoy = fp.enabled
        fp.controlStandIn = fp.enabled
        fp.syncWhenIdle = true
    end

    local function syncMobKite()
        local mk = state.config.mobKite
        mk.enabled = toggleVal("MobKiteEnabled", mk.enabled)
        mk.triggerRadius = optVal("MobKiteTrigger", mk.triggerRadius or 28)
        mk.clearRadius = optVal("MobKiteClear", mk.clearRadius or 28)
        mk.orbitRadius = optVal("MobKiteOrbit", mk.orbitRadius or 16)
        mk.lockGroundHeight = toggleVal("MobKiteLockGround", mk.lockGroundHeight ~= false)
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

    local function syncHiveHud()
        local hud = state.config.hiveHud
        hud.enabled = toggleVal("HiveHudEnabled", hud.enabled ~= false)
        hud.compact = toggleVal("HiveHudCompact", hud.compact == true)
        if not state.hiveHud then
            return
        end
        if hud.enabled then
            if not state.hiveHud._conn then
                state.hiveHud:start()
            end
            state.hiveHud:setEnabled(true)
        else
            state.hiveHud:stop()
        end
    end

    local function syncHoneyConvert()
        local hc = state.config.honeyConvert
        hc.enabled = toggleVal("HoneyConvertEnabled", hc.enabled == true)
        local pct = optVal("HoneyConvertFill", math.floor((hc.minFillRatio or 0.93) * 100))
        hc.minFillRatio = math.clamp((tonumber(pct) or 93) / 100, 0.7, 1)
        if state.honeyConvert then
            if hc.enabled then
                state.honeyConvert:start()
            else
                state.honeyConvert:stop()
            end
        end
    end

    local function syncPromoConfig()
        local pc = state.config.promoCodes
        pc.autoOnLoad = toggleVal("PromoAutoLoad", pc.autoOnLoad == true)
        pc.useDefaultList = toggleVal("PromoUseDefaults", pc.useDefaultList ~= false)
        pc.extraCodes = optVal("PromoExtraCodes", pc.extraCodes or "")
    end

    local function resyncAll()
        syncMovement()
        syncVisual()
        syncTokenFarm()
        syncFarmPresence()
        syncMobKite()
        syncHarvest()
        syncQoL()
        syncSoftFarm()
        syncHiveHud()
        syncHoneyConvert()
        syncPromoConfig()
    end

    ConfigSection.build(Tabs["UI Settings"], Library, configStore, resyncAll)
    ThemeManager:ApplyToTab(Tabs["UI Settings"])

    bindOpt("WalkSpeed", syncMovement)
    bindOpt("JumpPower", syncMovement)
    bindToggle("TokenEsp", syncVisual)
    bindToggle("MobEsp", syncVisual)
    bindToggle("SessionHud", syncVisual)
    bindToggle("PriorityEspColors", syncVisual)
    bindToggle("TokenBeams", syncVisual)
    bindToggle("HoneyTheme", syncVisual)
    bindToggle("MobRadar", syncVisual)
    bindToggle("FarmAlerts", syncVisual)
    bindToggle("DebugOverlay", syncVisual)
    bindOpt("EspMaxTokens", syncVisual)
    bindOpt("EspScanCap", syncVisual)
    bindToggle("HarvestEnabled", syncHarvest)
    bindToggle("HarvestOnlyOnField", syncHarvest)
    bindToggle("NoClip", syncQoL)
    bindToggle("InfiniteJump", syncQoL)
    bindToggle("AntiAfk", syncQoL)
    bindToggle("TokenTpEnabled", syncTokenFarm)
    bindToggle("TokenReturnSpot", syncTokenFarm)
    bindToggle("FarmPresenceEnabled", syncFarmPresence)
    bindToggle("FarmPresenceGreenBox", syncFarmPresence)
    bindToggle("TokenMobAvoid", syncTokenFarm)
    bindToggle("TokenAntiPositionReset", syncTokenFarm)
    bindOpt("TokenScanRadius", syncTokenFarm)
    bindOpt("TokenActionInterval", syncTokenFarm)
    bindOpt("TokenCollectHold", syncTokenFarm)
    bindOpt("TokenPickMode", syncTokenFarm)
    bindOpt("TokenCandidates", syncTokenFarm)
    bindOpt("TokenChainCount", syncTokenFarm)
    bindOpt("TokenRetryCount", syncTokenFarm)
    bindOpt("TokenMobRadius", syncTokenFarm)
    bindToggle("TokenNearestField", syncTokenFarm)
    bindToggle("TokenFieldOnly", syncTokenFarm)
    bindToggle("TokenPauseOnMob", syncTokenFarm)
    bindToggle("TokenAutoSafeSnap", syncTokenFarm)
    bindOpt("TokenMinPriority", syncTokenFarm)
    bindOpt("TokenAllowFilter", syncTokenFarm)
    bindOpt("TokenDenyFilter", syncTokenFarm)
    bindOpt("TokenFailCooldown", syncTokenFarm)

    bindToggle("MobKiteEnabled", syncMobKite)
    bindOpt("MobKiteTrigger", syncMobKite)
    bindOpt("MobKiteClear", syncMobKite)
    bindOpt("MobKiteOrbit", syncMobKite)
    bindToggle("MobKiteLockGround", syncMobKite)

    bindToggle("AutoCollect", syncSoftFarm)
    bindOpt("CollectRadius", syncSoftFarm)
    bindToggle("HiveHudEnabled", syncHiveHud)
    bindToggle("HiveHudCompact", syncHiveHud)
    bindToggle("HoneyConvertEnabled", syncHoneyConvert)
    bindOpt("HoneyConvertFill", syncHoneyConvert)
    bindToggle("PromoAutoLoad", syncPromoConfig)
    bindToggle("PromoUseDefaults", syncPromoConfig)
    bindOpt("PromoExtraCodes", syncPromoConfig)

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
        local fieldTag = ""
        local root = state.player:root()
        if root and state.fieldZones then
            fieldTag = state.fieldZones:nearestField(root.Position) or "?"
            fieldTag = " @ " .. fieldTag
        end
        local build = getgenv().HIVELINE_VERSION or (isfile and isfile("HiveLine/VERSION.txt") and readfile("HiveLine/VERSION.txt")) or "?"
        local line = ("HiveLine %s | %s%s | %d fps | %d ms"):format(
            tostring(build),
            tag,
            fieldTag,
            math.floor(fps),
            ping
        )
        if toggleVal("SessionHud", state.config.visual.sessionHud ~= false) then
            local honey, pollen = state.gameApi:readCoreStats()
            if honey and pollen then
                line = line
                    .. (" | honey %s | pollen %s"):format(
                        tostring(math.floor(honey)),
                        tostring(math.floor(pollen))
                    )
            end
            if state.sessionStats then
                line = line .. " | " .. state.sessionStats:summary()
                local summary = state.sessionStats:summary()
                pcall(function()
                    StatsLabel:SetText(summary)
                    StatsTabLabel:SetText(summary)
                end)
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
        Library:Notify(
            "HiveLine "
                .. tostring(getgenv().HIVELINE_VERSION or "?")
                .. " — Hive tab: convert + codes",
            6
        )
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
writefile(ROOT .. "/VERSION.txt", "v47")
getgenv().BSS_ROOT = ROOT
local initPath = ROOT .. "/init.lua"
local chunk = loadstring(readfile(initPath), initPath)
if not chunk then error("[HiveLine] compile failed") end
chunk()
print("[HiveLine] v47 deployed and loaded from", ROOT)