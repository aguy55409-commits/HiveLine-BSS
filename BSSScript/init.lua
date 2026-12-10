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
local Quests = import("Game/Quests.lua")
local FieldFlowers = import("Game/FieldFlowers.lua")
local MonsterInfo = import("Game/MonsterInfo.lua")
local Movement = import("Features/Movement.lua")
local Collector = import("Features/Collector.lua")
local RageFarm = import("Features/RageFarm.lua")
local PositionGuard = import("Features/PositionGuard.lua")
local MobKite = import("Features/MobKite.lua")
local TokenHitbox = import("Features/TokenHitbox.lua")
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
local ZoneFarm = import("Features/ZoneFarm.lua")
local QuestAssist = import("Features/QuestAssist.lua")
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
    tokenHitbox = nil,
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
    zoneFarm = nil,
    quests = nil,
    questAssist = nil,
    ui = nil,
}

state.fieldZones = FieldZones.new(Services)
state.gameApi:setFieldZones(state.fieldZones)
state.monsterInfo = MonsterInfo.new(Services)
state.gameApi:setMonsterInfo(state.monsterInfo)
state.fieldFlowers = FieldFlowers.new(Services, state.fieldZones)

state.movement = Movement.new(state)
state.collector = Collector.new(state)
state.rageFarm = RageFarm.new(state)
state.positionGuard = PositionGuard.new(state)
state.mobKite = MobKite.new(state)
state.tokenHitbox = TokenHitbox.new(state)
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
state.quests = Quests.new(Services)
state.zoneFarm = ZoneFarm.new(state)
state.questAssist = QuestAssist.new(state)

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
state.questAssist:start()
if state.config.zoneFarm and state.config.zoneFarm.enabled then
    state.zoneFarm:start()
end
if state.config.tokenFarm.enabled then
    state.rageFarm:start()
end
if type(state.config.tokenHitbox) ~= "table" then
    state.config.tokenHitbox = {
        enabled = true,
        scale = 4,
        maxSize = 28,
        includeChildC = true,
        showBox = true,
        vacuum = true,
    }
end
if state.config.tokenHitbox.enabled ~= false then
    state.tokenHitbox:start()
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
    if state.tokenHitbox then
        state.tokenHitbox:stop()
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
    if state.zoneFarm then
        state.zoneFarm:stop()
    end
    if state.questAssist then
        state.questAssist:stop()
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
end)