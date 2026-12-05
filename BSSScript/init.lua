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
print("[HiveLine] loaded v20 — ConfigStore save/load + safer harvest (no equip remote)")