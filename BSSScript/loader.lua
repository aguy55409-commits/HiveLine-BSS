-- HiveLine deploy + load (generated)
getgenv().HIVELINE_VERSION = "v139"
print("[HiveLine] deploying v139 bundle to HiveLine/")
local ROOT = "HiveLine"
local files = {
	["init.lua"] = [=[
local HIVELINE_VERSION = (getgenv().HIVELINE_VERSION or "v89")
getgenv().HIVELINE_VERSION = tostring(HIVELINE_VERSION):gsub("%s+", "")

local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"

local function import(path)
    local read = readfile or (syn and syn.readfile)
    if not read then
        error("[HiveLine] readfile required")
    end
    local full = ROOT .. "/" .. path
    local src = read(full)
    if type(src) ~= "string" or src == "" then
        error("[HiveLine] missing module: " .. full .. " (BSS_ROOT=" .. tostring(ROOT) .. ")")
    end
    local chunk = loadstring(src, full)
    if not chunk then
        error("[HiveLine] compile failed: " .. full)
    end
    return chunk()
end

-- Kill any prior session (shared across packs).
import("Shared/KillPrevious.lua")()

local Registry = import("Games/Registry.lua")
local pack = Registry.resolve(game.PlaceId, game.GameId)

if not pack then
    local known = Registry.list and Registry.list() or {}
    warn(
        "[HiveLine] no pack for PlaceId "
            .. tostring(game.PlaceId)
            .. " GameId "
            .. tostring(game.GameId)
            .. " · registered: "
            .. table.concat(known, ", ")
    )
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HiveLine " .. tostring(getgenv().HIVELINE_VERSION),
            Text = "Unsupported place " .. tostring(game.PlaceId),
            Duration = 6,
        })
    end)
    return
end

print(
    "[HiveLine] "
        .. tostring(getgenv().HIVELINE_VERSION)
        .. " · loading pack "
        .. tostring(pack.id)
        .. " ("
        .. tostring(pack.name)
        .. ") · place "
        .. tostring(game.PlaceId)
)

local boot = import(pack.entry)
if type(boot) ~= "function" then
    error("[HiveLine] pack entry must return function: " .. tostring(pack.entry))
end

boot({
    import = import,
    root = ROOT,
    pack = pack,
    version = getgenv().HIVELINE_VERSION,
})
]=],
	["Shared/KillPrevious.lua"] = [=[
-- Hard-kill any previous HiveLine session (all packs share getgenv().HiveLine*).
return function()
    getgenv().HiveLineAlive = false
    local prevUnload = rawget(getgenv(), "HiveLineUnload")
    if type(prevUnload) == "function" then
        pcall(prevUnload)
    end
    local prev = rawget(getgenv(), "HiveLine")
    if type(prev) == "table" then
        pcall(function()
            prev.alive = false
            if type(prev.shutdown) == "function" then
                prev:shutdown()
            end
        end)
        pcall(function()
            if prev.ui and prev.ui.library then
                if prev.ui.library._onUnload then
                    prev.ui.library._onUnload()
                end
                if prev.ui.library.Unload then
                    prev.ui.library:Unload()
                end
            end
        end)
    end
    getgenv().HiveLine = nil
    getgenv().HiveLineUnload = nil
    getgenv().Toggles = nil
    getgenv().Options = nil
    pcall(function()
        local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, child in ipairs(pg:GetChildren()) do
                if child.Name == "HiveLineKontra" or tostring(child.Name):find("HiveLine") then
                    child:Destroy()
                end
            end
        end
    end)
    for _, name in ipairs({ "HiveLineRouteGhosts", "HiveLineRouteMarkers" }) do
        local f = workspace:FindFirstChild(name)
        if f then
            pcall(function()
                f:Destroy()
            end)
        end
    end
end
]=],
	["Games/Registry.lua"] = [=[
-- PlaceId / GameId → game pack. Match instances can use a different PlaceId than the hub.
local PACKS = {
    BSS = {
        id = "BSS",
        name = "Bee Swarm Simulator",
        entry = "Games/BSS/init.lua",
    },
    Dropzone = {
        id = "Dropzone",
        name = "DROPZONE",
        entry = "Games/Dropzone/init.lua",
    },
    BloxStrike = {
        id = "BloxStrike",
        name = "BloxStrike",
        entry = "Games/BloxStrike/init.lua",
    },
    Fisch = {
        id = "Fisch",
        name = "Fisch",
        entry = "Games/Fisch/init.lua",
    },
}

-- Direct PlaceId map (hub + known match places)
local BY_PLACE = {
    [1537690962] = PACKS.BSS,
    [97410220632721] = PACKS.Dropzone, -- DROPZONE hub / experience page
    [116409709288055] = PACKS.Dropzone, -- live match place (probed)
    [114234929420007] = PACKS.BloxStrike,
    [16732694052] = PACKS.Fisch,
}

-- Universe / GameId fallback (DROPZONE matches share this)
local BY_GAME = {
    [10769850944] = PACKS.Dropzone,
    [7633926880] = PACKS.BloxStrike,
    [5750914919] = PACKS.Fisch,
}

local Registry = {}

setmetatable(Registry, {
    __index = function(_, key)
        if type(key) == "number" then
            return BY_PLACE[key]
        end
        return rawget(Registry, key)
    end,
})

function Registry.resolve(placeId, gameId)
    placeId = tonumber(placeId) or placeId
    gameId = tonumber(gameId) or gameId
    return BY_PLACE[placeId] or BY_GAME[gameId]
end

function Registry.list()
    local out = {}
    for id, pack in pairs(BY_PLACE) do
        out[#out + 1] = string.format("%s=%s", tostring(id), pack.id)
    end
    table.sort(out)
    return out
end

-- Also expose packs for iteration if needed
Registry.PACKS = PACKS
Registry.BY_PLACE = BY_PLACE
Registry.BY_GAME = BY_GAME

return Registry
]=],
	["Games/BSS/init.lua"] = [=[
-- Bee Swarm Simulator pack (place 1537690962)
return function(ctx)
    local import = ctx.import
    local pack = ctx.pack

    local Services = import("Core/Services.lua")
    local Config = import("Config/Default.lua")
    local PlayerUtil = import("Core/Player.lua")
    local BeeSwarm = import("Game/BeeSwarm.lua")
    local FieldZones = import("Game/FieldZones.lua")
    local FieldFlowers = import("Game/FieldFlowers.lua")
    local Movement = import("Features/Movement.lua")
    local ToolHooks = import("Features/ToolHooks.lua")
    local ZoneFarm = import("Features/ZoneFarm.lua")
    local HoneyConvert = import("Features/HoneyConvert.lua")
    local PathWalk = import("Features/PathWalk.lua")
    local TokenFarm = import("Features/TokenFarm.lua")
    local AntiAfk = import("Features/AntiAfk.lua")
    local RouteStore = import("Core/RouteStore.lua")
    local HomeStore = import("Core/HomeStore.lua")
    local RouteRecorder = import("Features/RouteRecorder.lua")
    local RouteVisual = import("Features/RouteVisual.lua")
    local ConfigStore = import("Core/ConfigStore.lua")
    local ConfigSection = import("UI/ConfigSection.lua")
    local UI = import("UI/App.lua")

    local SESSION_ID = (tonumber(rawget(getgenv(), "HiveLineSessionId")) or 0) + 1
    getgenv().HiveLineSessionId = SESSION_ID
    getgenv().HiveLineAlive = true

    local state = {
        packId = pack.id,
        packName = pack.name,
        placeId = game.PlaceId,
        config = Config,
        services = Services,
        player = PlayerUtil.new(Services),
        gameApi = BeeSwarm.new(Services),
        fieldZones = FieldZones.new(Services),
        fieldFlowers = nil,
        movement = nil,
        toolHooks = nil,
        zoneFarm = nil,
        tokenFarm = nil,
        honeyConvert = nil,
        pathWalk = nil,
        antiAfk = nil,
        routeStore = RouteStore.new(),
        homeStore = HomeStore.new(),
        convertStore = HomeStore.new("HiveLine/convert_spot.json"),
        routeRecorder = nil,
        routeVisual = nil,
        ui = nil,
        alive = true,
        sessionId = SESSION_ID,
        _connections = {},
    }

    function state:isAlive()
        return self.alive == true
            and getgenv().HiveLineAlive == true
            and getgenv().HiveLine == self
            and getgenv().HiveLineSessionId == self.sessionId
    end

    function state:track(conn)
        if conn then
            self._connections[#self._connections + 1] = conn
        end
        return conn
    end

    state.gameApi:setFieldZones(state.fieldZones)
    state.fieldFlowers = FieldFlowers.new(Services, state.fieldZones)
    state.movement = Movement.new(state)
    state.toolHooks = ToolHooks.new(state)
    state.zoneFarm = ZoneFarm.new(state)
    state.tokenFarm = TokenFarm.new(state)
    state.pathWalk = PathWalk.new(state)
    state.honeyConvert = HoneyConvert.new(state)
    state.antiAfk = AntiAfk.new(state)
    state.routeRecorder = RouteRecorder.new(state)
    state.routeVisual = RouteVisual.new(state)

    local function shutdownFeatures(force)
        if state._shutDownDone and not force then
            return
        end
        state._shutDownDone = true
        state.alive = false
        getgenv().HiveLineAlive = false

        if state.config then
            if state.config.zoneFarm then
                state.config.zoneFarm.enabled = false
            end
            if state.config.tokenFarm then
                state.config.tokenFarm.enabled = false
            end
            if state.config.honeyConvert then
                state.config.honeyConvert.enabled = false
            end
            if state.config.harvest then
                state.config.harvest.enabled = false
            end
            if state.config.qol then
                state.config.qol.antiAfk = false
            end
            if state.config.visual then
                state.config.visual.routeMarkers = false
            end
            if state.config.movement then
                state.config.movement.overrideWalkSpeed = false
                state.config.movement.overrideJumpPower = false
            end
        end

        for _, key in ipairs({
            "honeyConvert",
            "zoneFarm",
            "tokenFarm",
            "routeVisual",
            "routeRecorder",
            "pathWalk",
            "toolHooks",
            "antiAfk",
            "movement",
        }) do
            local feat = state[key]
            if feat then
                pcall(function()
                    if feat.stop then
                        feat:stop()
                    end
                end)
                pcall(function()
                    if feat.releaseInputs then
                        feat:releaseInputs()
                    end
                end)
                pcall(function()
                    if feat.clearPath then
                        feat:clearPath()
                    end
                end)
                pcall(function()
                    if feat.restore then
                        feat:restore()
                    end
                end)
                pcall(function()
                    if feat.clear then
                        feat:clear()
                    end
                end)
            end
        end

        for _, conn in ipairs(state._connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        state._connections = {}

        pcall(function()
            if state.ui and state.ui.library and state.ui.library.Unload then
                state.ui.library:Unload()
            end
        end)

        local lp = state.services and state.services.Players and state.services.Players.LocalPlayer
        if lp then
            local pg = lp:FindFirstChild("PlayerGui")
            if pg then
                for _, child in ipairs(pg:GetChildren()) do
                    if child.Name == "HiveLineKontra" or tostring(child.Name):find("HiveLine") then
                        pcall(function()
                            child:Destroy()
                        end)
                    end
                end
            end
        end

        for _, name in ipairs({ "HiveLineRouteGhosts", "HiveLineRouteMarkers" }) do
            local f = workspace:FindFirstChild(name)
            if f then
                pcall(function()
                    f:Destroy()
                end)
            end
        end

        getgenv().Toggles = nil
        getgenv().Options = nil
        pcall(function()
            _G.Toggles = nil
            _G.Options = nil
        end)

        getgenv().HiveLine = nil
        getgenv().HiveLineUnload = nil
        print("[HiveLine/BSS] unloaded · session " .. tostring(SESSION_ID) .. " killed")
    end

    function state:shutdown()
        shutdownFeatures(true)
    end

    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end

    state.movement:start()
    state.toolHooks:start()
    if state.config.qol.antiAfk ~= false then
        state.antiAfk:start()
    end
    if state.config.visual.routeMarkers ~= false then
        state.routeVisual:setEnabled(true)
        state.routeVisual:start()
    end
    if state.config.honeyConvert and state.config.honeyConvert.enabled then
        state.honeyConvert:start()
    end
    if state.config.zoneFarm and state.config.zoneFarm.enabled then
        state.zoneFarm:start()
    end
    if state.config.tokenFarm and state.config.tokenFarm.enabled then
        state.tokenFarm:start()
    end

    state.ui = UI.build({
        state = state,
        onUnload = function()
            shutdownFeatures(true)
        end,
        configStore = ConfigStore,
        configSection = ConfigSection,
    })

    getgenv().HiveLine = state
    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end
    getgenv().HiveLineAlive = true

    print("[HiveLine/BSS] routes + convert · " .. tostring(getgenv().HIVELINE_VERSION))

    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HiveLine BSS " .. tostring(getgenv().HIVELINE_VERSION),
            Text = "Unload kills all loops. Delete = menu.",
            Duration = 5,
        })
    end)

    return state
end
]=],
	["Games/BloxStrike/init.lua"] = [=[
-- BloxStrike (place 114234929420007 · GameId 7633926880)
return function(ctx)
    local import = ctx.import
    local pack = ctx.pack

    local Services = import("Core/Services.lua")
    local AntiAfk = import("Features/AntiAfk.lua")
    local ConfigStore = import("Core/ConfigStore.lua")
    local DefaultConfig = import("Games/BloxStrike/Config/Default.lua")
    local TeamCheck = import("Games/BloxStrike/Core/TeamCheck.lua")
    local Visibility = import("Games/BloxStrike/Core/Visibility.lua")
    local TargetSelect = import("Games/BloxStrike/Core/TargetSelect.lua")
    local AimUtil = import("Games/BloxStrike/Core/AimUtil.lua")
    local CombatInput = import("Games/BloxStrike/Core/CombatInput.lua")
    local BloxStrikeApi = import("Games/BloxStrike/Game/BloxStrikeApi.lua")
    local Chams = import("Games/BloxStrike/Features/Chams.lua")
    local Ragebot = import("Games/BloxStrike/Features/Ragebot.lua")
    local AntiAim = import("Games/BloxStrike/Features/AntiAim.lua")
    local CombatHooks = import("Games/BloxStrike/Features/CombatHooks.lua")
    local UI = import("Games/BloxStrike/UI/App.lua")

    TargetSelect.setVisibility(Visibility)

    local SESSION_ID = (tonumber(rawget(getgenv(), "HiveLineSessionId")) or 0) + 1
    getgenv().HiveLineSessionId = SESSION_ID
    getgenv().HiveLineAlive = true

    local state = {
        packId = pack.id,
        packName = pack.name,
        placeId = game.PlaceId,
        gameId = game.GameId,
        config = nil,
        configStore = nil,
        services = Services,
        import = import,
        localPlayer = Services.Players.LocalPlayer,
        teamCheck = TeamCheck,
        targetSelect = TargetSelect,
        aimUtil = AimUtil,
        combatInput = CombatInput,
        gameApi = nil,
        antiAfk = nil,
        chams = nil,
        ragebot = nil,
        antiAim = nil,
        combatHooks = nil,
        ui = nil,
        alive = true,
        sessionId = SESSION_ID,
        _connections = {},
    }

    function state:isAlive()
        return self.alive == true
            and getgenv().HiveLineAlive == true
            and getgenv().HiveLine == self
            and getgenv().HiveLineSessionId == self.sessionId
    end

    function state:track(conn)
        if conn then
            self._connections[#self._connections + 1] = conn
        end
        return conn
    end

    function state:syncFeatures()
        if self.chams then
            self.chams:sync()
        end
        if self.ragebot then
            self.ragebot:sync()
        end
        if self.antiAim then
            self.antiAim:sync()
        end
        if self.combatHooks then
            self.combatHooks:sync()
        end
    end

    state.gameApi = BloxStrikeApi.new(Services)

    state.configStore = ConfigStore.new("HiveLine/settings")
    local loadedConfig, loadErr = state.configStore:loadPackInto("BloxStrike", DefaultConfig)
    state.config = loadedConfig
    if loadErr then
        warn("[HiveLine/BloxStrike] config load: " .. tostring(loadErr))
    end
    local BLOX_STRIKE_REV = 6
    if (state.config._bloxStrikeRev or 0) < BLOX_STRIKE_REV then
        state.config.chams = state.config.chams or {}
        state.config.chams.enabled = true
        state.config.chams.teamCheck = true
        state.config.chams.maxDistance = 2500
        state.config.chams.fillTransparency = state.config.chams.fillTransparency or 0.5
        state.config.chams.updateHz = state.config.chams.updateHz or 20

        state.config.rage = state.config.rage or {}
        state.config.rage.enabled = true
        state.config.rage.teamCheck = state.config.rage.teamCheck ~= false
        state.config.rage.visibleOnly = state.config.rage.visibleOnly == true
        state.config.rage.drawFov = state.config.rage.drawFov ~= false
        state.config.rage.fov = state.config.rage.fov or 110
        state.config.rage.maxDistance = state.config.rage.maxDistance or 500
        state.config.rage.aimPart = state.config.rage.aimPart or "Head"
        state.config.rage.holdRmb = false
        state.config.rage.autoFire = state.config.rage.autoFire ~= false
        state.config.rage.thirdPerson = true
        state.config.rage.thirdPersonDistance = state.config.rage.thirdPersonDistance or 5.75
        state.config.rage.thirdPersonHeight = state.config.rage.thirdPersonHeight or 1.55
        state.config.rage.thirdPersonShoulder = state.config.rage.thirdPersonShoulder or 1.35
        state.config.rage.thirdPersonFov = state.config.rage.thirdPersonFov or 90
        state.config.rage.fireRate = state.config.rage.fireRate or 12

        state.config._bloxStrikeRev = BLOX_STRIKE_REV
    end

    local function saveConfigNow()
        if state.configStore and state.config then
            pcall(function()
                state.configStore:savePackConfig("BloxStrike", state.config)
            end)
        end
    end

    state.antiAfk = AntiAfk.new(state)
    state.chams = Chams.new(state)
    state.ragebot = Ragebot.new(state)
    state.antiAim = AntiAim.new(state)
    state.combatHooks = CombatHooks.new(state)

    local function shutdownFeatures(force)
        if state._shutDownDone and not force then
            return
        end
        state._shutDownDone = true
        state.alive = false
        getgenv().HiveLineAlive = false

        if state.config then
            if state.config.qol then
                state.config.qol.antiAfk = false
            end
            if state.config.chams then
                state.config.chams.enabled = false
            end
            if state.config.rage then
                state.config.rage.enabled = false
            end
            if state.config.antiAim then
                state.config.antiAim.enabled = false
            end
            if state.config.desync then
                state.config.desync.enabled = false
            end
        end

        for _, key in ipairs({ "chams", "ragebot", "antiAim", "combatHooks", "antiAfk" }) do
            local feat = state[key]
            if feat and feat.stop then
                pcall(function()
                    feat:stop()
                end)
            end
        end

        for _, conn in ipairs(state._connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        state._connections = {}

        pcall(function()
            if state.ui and state.ui.library and state.ui.library.Unload then
                state.ui.library:Unload()
            end
        end)

        local lp = state.services.Players.LocalPlayer
        if lp then
            local pg = lp:FindFirstChild("PlayerGui")
            if pg then
                for _, child in ipairs(pg:GetChildren()) do
                    local n = tostring(child.Name)
                    if n == "HiveLineKontra" or n:find("HiveLine", 1, true) then
                        pcall(function()
                            child:Destroy()
                        end)
                    end
                end
            end
        end

        getgenv().Toggles = nil
        getgenv().Options = nil
        getgenv().HiveLine = nil
        getgenv().HiveLineUnload = nil
        saveConfigNow()
        print("[HiveLine/BloxStrike] unloaded · session " .. tostring(SESSION_ID) .. " killed")
    end

    function state:shutdown()
        shutdownFeatures(true)
    end

    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end

    getgenv().HiveLine = state
    getgenv().HiveLineAlive = true

    if state.config.qol.antiAfk ~= false then
        state.antiAfk:start()
    end
    state:syncFeatures()

    state.ui = UI.build({
        state = state,
        onUnload = function()
            shutdownFeatures(true)
        end,
    })

    local cfgAcc = 0
    state:track(Services.RunService.Heartbeat:Connect(function(dt)
        if not state:isAlive() then
            return
        end
        cfgAcc += dt
        if cfgAcc >= 2.5 then
            cfgAcc = 0
            saveConfigNow()
        end
    end))

    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end

    print(
        "[HiveLine/BloxStrike] chams · rage · aa · desync · "
            .. tostring(getgenv().HIVELINE_VERSION)
            .. " · place "
            .. tostring(game.PlaceId)
    )

    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HiveLine BloxStrike " .. tostring(getgenv().HIVELINE_VERSION),
            Text = "Chams / ragebot / anti-aim / desync · Delete = menu",
            Duration = 5,
        })
    end)

    state:syncFeatures()

    return state
end]=],
	["Games/BloxStrike/Config/Default.lua"] = [=[
return {
    qol = {
        antiAfk = true,
    },
    chams = {
        enabled = true,
        teamCheck = true,
        maxDistance = 2500,
        fillTransparency = 0.5,
        updateHz = 20,
    },
    rage = {
        enabled = true,
        teamCheck = true,
        visibleOnly = false,
        drawFov = true,
        fov = 110,
        maxDistance = 500,
        aimPart = "Head",
        holdRmb = false,
        autoFire = true,
        thirdPerson = true,
        thirdPersonDistance = 5.75,
        thirdPersonHeight = 1.55,
        thirdPersonShoulder = 1.35,
        thirdPersonFov = 90,
        fireRate = 12,
    },
    antiAim = {
        enabled = false,
        mode = "Spin",
        speed = 10,
    },
    desync = {
        enabled = false,
        mode = "Strafe",
        strength = 2.5,
    },
}]=],
	["Games/BloxStrike/Core/TeamCheck.lua"] = [=[
local TeamCheck = {}

local COMBAT_TEAMS = {
    Terrorists = true,
    ["Counter-Terrorists"] = true,
}

local NON_COMBAT = {
    Spectator = true,
    spec = true,
    None = true,
    Neutral = true,
    Lobby = true,
}

function TeamCheck.getTeam(player)
    if not player then
        return nil
    end
    local t = player:GetAttribute("Team")
    if t ~= nil then
        return tostring(t)
    end
    return player.Team and player.Team.Name or nil
end

function TeamCheck.hasCombatTeam(player)
    local t = TeamCheck.getTeam(player)
    if not t or t == "" then
        return false
    end
    if COMBAT_TEAMS[t] then
        return true
    end
    return not NON_COMBAT[t] and not NON_COMBAT[string.lower(t)]
end

function TeamCheck.isEnemy(app, other, teamCheckOn)
    if not other or other == app.localPlayer then
        return false
    end
    if teamCheckOn == false then
        return true
    end
    local lp = app.localPlayer
    local mine = TeamCheck.getTeam(lp)
    local theirs = TeamCheck.getTeam(other)
    if not TeamCheck.hasCombatTeam(lp) or not TeamCheck.hasCombatTeam(other) then
        return false
    end
    local gamemode = workspace:GetAttribute("Gamemode")
    if gamemode == "Deathmatch" then
        return true
    end
    if mine and theirs then
        return mine ~= theirs
    end
    if lp.Team and other.Team then
        return lp.Team ~= other.Team
    end
    return false
end

return TeamCheck]=],
	["Games/BloxStrike/Core/CharacterUtil.lua"] = [=[
-- BloxStrike uses MovementV2 shells (often no Humanoid on the model).
local CharacterUtil = {}

local _resolver = nil
local _presentation = nil

local function resolver()
    if _resolver ~= nil then
        return _resolver or nil
    end
    local ok, mod = pcall(function()
        return require(game:GetService("ReplicatedStorage").Components.Common.CharacterResolver)
    end)
    _resolver = ok and mod or false
    return _resolver ~= false and _resolver or nil
end

local function presentation()
    if _presentation ~= nil then
        return _presentation or nil
    end
    local ok, mod = pcall(function()
        return require(game:GetService("ReplicatedStorage").Components.Common.CharacterPresentationDescriptor)
    end)
    _presentation = ok and mod or false
    return _presentation ~= false and _presentation or nil
end

function CharacterUtil.localCharacter(player)
    local r = resolver()
    if r and r.getLocalCharacter and player == game:GetService("Players").LocalPlayer then
        local ok, char = pcall(r.getLocalCharacter)
        if ok and char then
            return char
        end
    end
    return player and player.Character or nil
end

function CharacterUtil.playerCharacter(player)
    return player and player.Character or nil
end

function CharacterUtil.isAlive(model)
    if not model then
        return false
    end
    local r = resolver()
    if r and r.isAliveCharacter then
        local ok, alive = pcall(r.isAliveCharacter, model)
        if ok then
            return alive == true
        end
    end
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        return hum.Health > 0
    end
    local vis = presentation()
    if vis and vis.VisibleAttribute then
        local v = model:GetAttribute(vis.VisibleAttribute)
        if v == false then
            return false
        end
    end
    return true
end

-- Chams / ESP: show everyone with a valid body, not only PVS-visible shells.
function CharacterUtil.isEspTarget(model)
    if not model or not model.Parent then
        return false
    end
    if not model:FindFirstChild("HumanoidRootPart") then
        return false
    end
    if model:GetAttribute("Dead") == true then
        return false
    end
    if CharacterUtil.isAlive(model) then
        return true
    end
    local parent = model.Parent.Name
    if parent == "Characters" or parent == "_PVS_CulledCharacters" then
        return true
    end
    return false
end

return CharacterUtil]=],
	["Games/BloxStrike/Core/AimSolve.lua"] = [=[
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AimSolve = {}

local _cc = nil

function AimSolve.clearCache()
    _cc = nil
end

local function cameraController()
    if _cc ~= nil then
        return _cc or nil
    end
    local ok, mod = pcall(function()
        return require(ReplicatedStorage.Controllers.CameraController)
    end)
    _cc = ok and mod or false
    return _cc ~= false and _cc or nil
end

function AimSolve.partWorldPos(part)
    if not part or not part:IsA("BasePart") then
        return nil
    end
    return part.Position
end

function AimSolve.fireOrigin(fallback)
    local CC = cameraController()
    if CC and CC.toWeaponFirePosition then
        local ok, pos = pcall(CC.toWeaponFirePosition)
        if ok and typeof(pos) == "Vector3" then
            return pos
        end
    end
    return fallback
end

function AimSolve.eyeFromCharacter(hrp)
    if not hrp then
        return nil
    end
    return hrp.Position + Vector3.new(0, 1.45, 0)
end

function AimSolve.lookCFrameAt(origin, worldPos)
    if not origin or not worldPos then
        return nil
    end
    return CFrame.lookAt(origin, worldPos)
end

function AimSolve.aimWorldPoint(worldPos, fallbackOrigin)
    if not worldPos then
        return false
    end
    local CC = cameraController()
    if not CC then
        return false
    end

    local origin = AimSolve.fireOrigin(fallbackOrigin) or fallbackOrigin
    if not origin then
        return false
    end

    local cf = AimSolve.lookCFrameAt(origin, worldPos)
    if not cf then
        return false
    end

    if CC.setForceLockOverride then
        pcall(CC.setForceLockOverride, cf)
    end
    pcall(function()
        CC.setBaseCameraCFrame(cf)
    end)
    pcall(function()
        CC.updateCamera(1 / 60)
    end)
    return true
end

function AimSolve.releaseLock()
    local CC = cameraController()
    if CC and CC.resetForceLockOverride then
        pcall(CC.resetForceLockOverride)
    end
end

return AimSolve]=],
	["Games/BloxStrike/Core/Visibility.lua"] = [=[
local Visibility = {}

function Visibility.rayVisible(origin, targetPos, ignoreList)
    local delta = targetPos - origin
    local dist = delta.Magnitude
    if dist < 0.05 then
        return true
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList or {}
    params.IgnoreWater = true
    local hit = workspace:Raycast(origin, delta, params)
    if not hit then
        return true
    end
    return (hit.Position - origin).Magnitude >= dist - 1.25
end

function Visibility.canSeePartFromCamera(localChar, targetChar, targetPart)
    local cam = workspace.CurrentCamera
    if not cam or not targetChar or not targetPart then
        return false
    end
    local ignore = { targetChar, cam }
    for _, child in ipairs(cam:GetChildren()) do
        ignore[#ignore + 1] = child
    end
    if localChar then
        ignore[#ignore + 1] = localChar
    end
    return Visibility.rayVisible(cam.CFrame.Position, targetPart.Position, ignore)
end

return Visibility]=],
	["Games/BloxStrike/Core/TargetSelect.lua"] = [=[
local TargetSelect = {}
local Visibility = nil

function TargetSelect.setVisibility(mod)
    Visibility = mod
end

function TargetSelect.partForName(character, name)
    if not character then
        return nil
    end
    if name == "Head" then
        return character:FindFirstChild("Head")
    end
    if name == "Torso" or name == "UpperTorso" then
        return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    end
    return character:FindFirstChild("HumanoidRootPart")
end

function TargetSelect.pickBest(app, opts)
    opts = opts or {}
    local cfg = opts.cfg or {}
    local fovDeg = opts.fovDeg or cfg.fov or 110
    local visibleOnly = opts.visibleOnly
    if visibleOnly == nil then
        visibleOnly = cfg.visibleOnly == true
    end
    local aimPartName = opts.aimPart or cfg.aimPart or "Head"
    local maxDistance = opts.maxDistance or cfg.maxDistance or 500
    local teamCheck = opts.teamCheck
    if teamCheck == nil then
        teamCheck = cfg.teamCheck ~= false
    end

    local CharacterUtil = app.import("Games/BloxStrike/Core/CharacterUtil.lua")
    local lp = app.localPlayer
    local cam = workspace.CurrentCamera
    local lpChar = lp and CharacterUtil.localCharacter(lp)
    if not cam or not lp or not lpChar then
        return nil, nil, nil
    end
    local AimSolve = app.import("Games/BloxStrike/Core/AimSolve.lua")
    local hrp = lpChar:FindFirstChild("HumanoidRootPart")
    local eye = AimSolve.eyeFromCharacter(hrp)
    local origin = AimSolve.fireOrigin(eye) or cam.CFrame.Position
    local look = cam.CFrame.LookVector
    local fovRad = math.rad(math.clamp(fovDeg, 1, 360))
    local bestPlr, bestPos, bestPart, bestAng = nil, nil, nil, math.huge
    local TeamCheck = app.teamCheck

    for _, plr in ipairs(app.services.Players:GetPlayers()) do
        local char = CharacterUtil.playerCharacter(plr)
        if plr ~= lp and TeamCheck.isEnemy(app, plr, teamCheck) and char and CharacterUtil.isEspTarget(char) then
                local part = TargetSelect.partForName(char, aimPartName)
                if part then
                    local pos = AimSolve.partWorldPos(part)
                    if (pos - origin).Magnitude > maxDistance then
                        continue
                    end
                    local dir = (pos - origin).Unit
                    local ang = math.acos(math.clamp(look:Dot(dir), -1, 1))
                    if ang <= fovRad * 0.5 then
                        if visibleOnly and Visibility then
                            if not Visibility.canSeePartFromCamera(lpChar, char, part) then
                                continue
                            end
                        end
                        if ang < bestAng then
                            bestAng = ang
                            bestPlr = plr
                            bestPos = pos
                            bestPart = part
                        end
                    end
                end
        end
    end
    return bestPlr, bestPos, bestPart
end

return TargetSelect]=],
	["Games/BloxStrike/Core/AimUtil.lua"] = [=[
local AimUtil = {}

function AimUtil.fovRadiusPx(fovDeg)
    local cam = workspace.CurrentCamera
    if not cam then
        return 0
    end
    local vf = math.rad(cam.FieldOfView)
    local af = math.rad(math.clamp(fovDeg or 90, 1, 360))
    if vf <= 0.001 then
        return 0
    end
    return (cam.ViewportSize.Y * 0.5) * math.tan(af * 0.5) / math.tan(vf * 0.5)
end

return AimUtil]=],
	["Games/BloxStrike/Core/RageCamera.lua"] = [=[
local AimSolve = nil
local CharacterUtil = nil

local RageCamera = {}
RageCamera.__index = RageCamera

function RageCamera.new(app)
    return setmetatable({
        app = app,
        _active = false,
        _aimPos = nil,
        _cfg = nil,
        _origUpdate = nil,
        _cc = nil,
        _renderName = "HiveLineBloxStrikeCam",
    }, RageCamera)
end

local function charUtil(app)
    if not CharacterUtil then
        CharacterUtil = app.import("Games/BloxStrike/Core/CharacterUtil.lua")
    end
    return CharacterUtil
end

local function aimSolve(app)
    if not AimSolve then
        AimSolve = app.import("Games/BloxStrike/Core/AimSolve.lua")
    end
    return AimSolve
end

function RageCamera:_cameraController()
    if self._cc ~= nil then
        return self._cc or nil
    end
    local ok, mod = pcall(function()
        return require(self.app.services.ReplicatedStorage.Controllers.CameraController)
    end)
    self._cc = ok and mod or false
    return self._cc ~= false and self._cc or nil
end

function RageCamera:_applyAim()
    local aim = self._aimPos
    local lp = self.app.localPlayer
    local char = lp and charUtil(self.app).localCharacter(lp)
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not aim or not hrp then
        return
    end
    local AS = aimSolve(self.app)
    local eye = AS.eyeFromCharacter(hrp)
    AS.aimWorldPoint(aim, eye)
end

function RageCamera:setAim(cfg, aimWorldPos)
    self._cfg = cfg
    self._aimPos = aimWorldPos
end

function RageCamera:start(cfg)
    self:stop()
    self._cfg = cfg
    self._active = true

    local CC = self:_cameraController()
    local rs = self.app.services.RunService
    if CC then
        pcall(function()
            CC.setPerspective("ThirdPerson")
        end)
        if CC.updateCamera and not self._origUpdate then
            local inst = self
            self._origUpdate = CC.updateCamera
            CC.updateCamera = function(dt)
                if inst._active then
                    inst:_applyAim()
                end
                return inst._origUpdate(dt)
            end
        end
    end

    rs:BindToRenderStep(self._renderName, Enum.RenderPriority.Last.Value, function(dt)
        if not self._active then
            return
        end
        local CC2 = self:_cameraController()
        if CC2 and self._origUpdate then
            return
        end
        self:_applyScriptable(self._cfg or cfg, dt)
    end)
end

function RageCamera:_applyScriptable(cfg, _dt)
    local aim = self._aimPos
    local cam = workspace.CurrentCamera
    local lp = self.app.localPlayer
    local char = lp and charUtil(self.app).localCharacter(lp)
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not cam or not hrp or not aim then
        return
    end
    local AS = aimSolve(self.app)
    local eye = AS.fireOrigin(AS.eyeFromCharacter(hrp)) or AS.eyeFromCharacter(hrp)
    local dist = tonumber(cfg.thirdPersonDistance) or 5.75
    local shoulder = tonumber(cfg.thirdPersonShoulder) or 1.35
    local lookDir = (aim - eye)
    if lookDir.Magnitude < 0.05 then
        return
    end
    lookDir = lookDir.Unit
    local right = lookDir:Cross(Vector3.yAxis).Unit
    local camPos = eye - lookDir * dist + right * shoulder
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = CFrame.lookAt(camPos, aim)
    cam.FieldOfView = tonumber(cfg.thirdPersonFov) or 90
    AS.aimWorldPoint(aim, eye)
end

function RageCamera:stop()
    self._active = false
    self._aimPos = nil
    self._cfg = nil

    local rs = self.app.services.RunService
    pcall(function()
        rs:UnbindFromRenderStep(self._renderName)
    end)

    aimSolve(self.app).releaseLock()

    local CC = self:_cameraController()
    if CC and self._origUpdate then
        CC.updateCamera = self._origUpdate
        self._origUpdate = nil
    end
    if CC then
        pcall(function()
            CC.SetEnabled(true)
            CC.setPerspective("FirstPerson")
            CC.restoreGameplayAim()
            CC.resetForceLockOverride()
        end)
    end
end

function RageCamera:apply(cfg, aimWorldPos)
    if not self._active then
        self:start(cfg)
    end
    self:setAim(cfg, aimWorldPos)
    self:_applyAim()
end

function RageCamera:restore()
    self:stop()
end

return RageCamera]=],
	["Games/BloxStrike/Core/CombatInput.lua"] = [=[
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatInput = {}

local _gameState = nil

local function gameState()
    if _gameState ~= nil then
        return _gameState or nil
    end
    local ok, mod = pcall(function()
        return require(ReplicatedStorage.Components.Common.GameState)
    end)
    _gameState = ok and mod or false
    return _gameState ~= false and _gameState or nil
end

function CombatInput.canFireInRound()
    local gs = gameState()
    if not gs or not gs.GetState then
        return true
    end
    local ok, st = pcall(gs.GetState)
    if not ok or not st then
        return true
    end
    return st ~= "Buy Period"
end

local FAKE_MOUSE = {
    UserInputType = Enum.UserInputType.MouseButton1,
    KeyCode = Enum.KeyCode.Unknown,
}

function CombatInput.holdingFire()
    return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

function CombatInput.shouldRageFire(cfg)
    if not cfg or cfg.autoFire == false then
        return false
    end
    if cfg.holdRmb ~= false then
        return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end
    return true
end

function CombatInput.requestFire(api, _aimWorldPos)
    if not api then
        return false
    end
    local eq = api:equippedWeapon()
    if eq and type(eq.shoot) == "function" then
        local ok = pcall(function()
            eq:shoot()
        end)
        if ok then
            return true
        end
    end
    local fire = api:fireAction()
    if fire and type(fire.Callback) == "function" then
        local ok = pcall(function()
            fire.Callback(Enum.UserInputState.Begin, FAKE_MOUSE)
        end)
        if ok then
            task.delay(0.04, function()
                pcall(function()
                    fire.Callback(Enum.UserInputState.End, FAKE_MOUSE)
                end)
            end)
            return true
        end
    end
    return false
end

function CombatInput.requestReload(api)
    if not api then
        return false
    end
    local reload = api:reloadAction()
    if reload and type(reload.Callback) == "function" then
        return pcall(function()
            reload.Callback(Enum.UserInputState.Begin, FAKE_MOUSE)
            task.defer(function()
                reload.Callback(Enum.UserInputState.End, FAKE_MOUSE)
            end)
        end)
    end
    local eq = api:equippedWeapon()
    if eq and type(eq.reload) == "function" then
        return pcall(function()
            eq:reload()
        end)
    end
    return false
end

return CombatInput]=],
	["Games/BloxStrike/Core/InputAssist.lua"] = [=[
return require(script.Parent.CombatInput)]=],
	["Games/BloxStrike/Game/BloxStrikeApi.lua"] = [=[
local BloxStrikeApi = {}
BloxStrikeApi.__index = BloxStrikeApi

function BloxStrikeApi.new(services)
    return setmetatable({
        services = services,
        _rs = services.ReplicatedStorage,
        _fireAction = nil,
        _reloadAction = nil,
        _inventory = nil,
        _controlRemote = nil,
        _controlCodec = nil,
        _runtime = nil,
        _runtimeScanAt = 0,
    }, BloxStrikeApi)
end

function BloxStrikeApi:remotes()
    local nr = self._rs:FindFirstChild("NetworkRemotes")
    if not nr then
        return nil
    end
    return {
        shootWeapon = nr:FindFirstChild("Inventory") and nr.Inventory:FindFirstChild("ShootWeapon"),
        reloadWeapon = nr:FindFirstChild("Inventory") and nr.Inventory:FindFirstChild("ReloadWeapon"),
        clientBatch = nr:FindFirstChild("Behavior") and nr.Behavior:FindFirstChild("ClientBatch"),
    }
end

function BloxStrikeApi:movementRemotes()
    local mv = self._rs:FindFirstChild("MovementV2Remotes")
    if not mv then
        return nil
    end
    return {
        control = mv:FindFirstChild("Control"),
        trace = mv:FindFirstChild("Trace"),
        diagnostics = mv:FindFirstChild("Diagnostics"),
    }
end

function BloxStrikeApi:inventoryController()
    if self._inventory then
        return self._inventory
    end
    local ok, mod = pcall(function()
        return require(self._rs.Controllers.InventoryController)
    end)
    if ok then
        self._inventory = mod
    end
    return self._inventory
end

function BloxStrikeApi:fireAction()
    if self._fireAction then
        return self._fireAction
    end
    local ok, mod = pcall(function()
        return require(self._rs.Controllers.InputController.Actions.Fire)
    end)
    if ok then
        self._fireAction = mod
    end
    return self._fireAction
end

function BloxStrikeApi:reloadAction()
    if self._reloadAction then
        return self._reloadAction
    end
    local ok, mod = pcall(function()
        return require(self._rs.Controllers.InputController.Actions.Reload)
    end)
    if ok then
        self._reloadAction = mod
    end
    return self._reloadAction
end

function BloxStrikeApi:controlCodec()
    if self._controlCodec then
        return self._controlCodec
    end
    local mv = self._rs:FindFirstChild("MovementV2")
    if not mv then
        return nil
    end
    local ok, mod = pcall(function()
        return require(mv.ControlCodec)
    end)
    if ok then
        self._controlCodec = mod
    end
    return self._controlCodec
end

function BloxStrikeApi:findMovementRuntime()
    local now = os.clock()
    if self._runtime and now - self._runtimeScanAt < 2 then
        return self._runtime
    end
    self._runtimeScanAt = now
    if type(getgc) ~= "function" then
        return self._runtime
    end
    local ok, found = pcall(function()
        for _, t in ipairs(getgc(true)) do
            if type(t) == "table" then
                local ch = rawget(t, "_channels")
                local map = rawget(t, "_mapping")
                if type(ch) == "table" and type(map) == "table" and rawget(ch, "Control") then
                    return t
                end
            end
        end
        return nil
    end)
    if ok and type(found) == "table" then
        self._runtime = found
        local ch = found._channels
        self._controlRemote = ch and ch.Control
    end
    return self._runtime
end

function BloxStrikeApi:equippedWeapon()
    local ic = self:inventoryController()
    if not ic or not ic.getCurrentEquipped then
        return nil
    end
    local eq = ic.getCurrentEquipped()
    if eq and eq.Properties and eq.Properties.Class == "Weapon" then
        return eq
    end
    return nil
end

return BloxStrikeApi]=],
	["Games/BloxStrike/Features/CombatHooks.lua"] = [=[
local CombatHooks = {}
CombatHooks.__index = CombatHooks

function CombatHooks.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _restore = nil,
        _desyncAcc = 0,
        _memFault = false,
    }, CombatHooks)
end

function CombatHooks:_cfg()
    return self.app.config
end

function CombatHooks:_desyncOn()
    return self:_cfg().desync and self:_cfg().desync.enabled
end

function CombatHooks:_antiAimOn()
    return self:_cfg().antiAim and self:_cfg().antiAim.enabled
end

function CombatHooks:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._restore then
        pcall(self._restore)
        self._restore = nil
    end
end

function CombatHooks:sync()
    if self:_desyncOn() or self:_antiAimOn() then
        self:start()
    else
        self:stop()
    end
end

function CombatHooks:_tickDesync(dt)
    if self._memFault or not self:_desyncOn() then
        return
    end
    local cfg = self:_cfg().desync
    local api = self.app.gameApi
    if not api then
        return
    end
    self._desyncAcc += dt
    local interval = cfg.mode == "Freeze" and 0.35 or 0.12
    if self._desyncAcc < interval then
        return
    end
    self._desyncAcc = 0

    local rt = api:findMovementRuntime()
    if not rt or not rt._channels or not rt._channels.Control then
        return
    end
    local codec = api:controlCodec()
    local mapping = rt._mapping
    if not codec or not mapping or not mapping.Generation then
        return
    end

    if cfg.mode == "Freeze" then
        local hrp = self.app.localPlayer.Character and self.app.localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp and sethiddenproperty then
            pcall(sethiddenproperty, hrp, "NetworkIsSleeping", true)
        end
        return
    end

    pcall(function()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end
        local strength = tonumber(cfg.strength) or 2.5
        local right = cam.CFrame.RightVector
        local offset = right * math.sin(os.clock() * 6) * strength
        if cfg.mode == "Random" then
            offset = right * (math.random() * 2 - 1) * strength
        end
        local snap = rt._state
        if type(snap) ~= "table" then
            return
        end
        local clone = table.clone(snap)
        if typeof(clone.Position) == "Vector3" then
            clone.Position = clone.Position + Vector3.new(offset.X, 0, offset.Z)
        end
        local buf = codec.encodeDiscontinuity(clone)
        if buf then
            rt._channels.Control:FireServer(buf)
            return
        end
        local hrp = self.app.localPlayer.Character and self.app.localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local pos = hrp.Position
            hrp.CFrame = CFrame.new(pos + Vector3.new(offset.X, 0, offset.Z), pos + cam.CFrame.LookVector)
        end
    end)
end

function CombatHooks:start()
    self:stop()
    local rs = self.app.services.RunService
    self._conn = rs.Heartbeat:Connect(function(dt)
        local ok, err = pcall(function()
            self:_tickDesync(dt)
        end)
        if not ok then
            local msg = tostring(err)
            if msg:find("memory", 1, true) then
                self._memFault = true
                self:stop()
            end
        end
    end)
end

return CombatHooks]=],
	["Games/BloxStrike/Features/Chams.lua"] = [=[
local Chams = {}
Chams.__index = Chams

function Chams.new(app)
    return setmetatable({ app = app, _conn = nil, _highlights = {} }, Chams)
end

function Chams:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function Chams:_clear()
    for plr, h in pairs(self._highlights) do
        pcall(function()
            h:Destroy()
        end)
        self._highlights[plr] = nil
    end
end

function Chams:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_clear()
end

function Chams:sync()
    local cfg = self.app.config.chams
    if cfg and cfg.enabled then
        self:start()
    else
        self:stop()
    end
end

function Chams:start()
    self:stop()
    local cfg = self.app.config.chams or {}
    local Players = self.app.services.Players
    local lp = self.app.localPlayer
    local accent = Color3.fromRGB(72, 156, 255)
    local acc = 0
    local hz = math.clamp(cfg.updateHz or 20, 8, 45)
    local TeamCheck = self.app.teamCheck
    local CharacterUtil = self.app.import("Games/BloxStrike/Core/CharacterUtil.lua")

    self._conn = self.app.services.RunService.RenderStepped:Connect(function(dt)
        if not self:_alive() then
            return
        end
        acc += dt
        if acc < 1 / hz then
            return
        end
        acc = 0
        local maxDist = cfg.maxDistance or 2500
        local teamCheck = cfg.teamCheck ~= false
        local lpChar = CharacterUtil.localCharacter(lp)
        local lpRoot = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
        local seen = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = CharacterUtil.playerCharacter(plr)
            if plr ~= lp and TeamCheck.isEnemy(self.app, plr, teamCheck) and char then
                if CharacterUtil.isEspTarget(char) then
                    seen[plr] = true
                    if lpRoot then
                        local tp = char:FindFirstChild("HumanoidRootPart")
                        if tp and (tp.Position - lpRoot.Position).Magnitude > maxDist then
                            if self._highlights[plr] then
                                self._highlights[plr].Enabled = false
                            end
                            continue
                        end
                    end
                    local h = self._highlights[plr]
                    if not h or h.Parent ~= char then
                        if h then
                            pcall(function()
                                h:Destroy()
                            end)
                        end
                        h = Instance.new("Highlight")
                        h.Name = "HiveLineChams"
                        h.FillColor = accent
                        h.OutlineColor = Color3.fromRGB(255, 255, 255)
                        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        h.Parent = char
                        self._highlights[plr] = h
                    end
                    h.Enabled = true
                    h.FillTransparency = cfg.fillTransparency or 0.5
                    h.OutlineTransparency = 0
                    h.Adornee = char
                elseif self._highlights[plr] then
                    self._highlights[plr]:Destroy()
                    self._highlights[plr] = nil
                end
            elseif self._highlights[plr] then
                self._highlights[plr]:Destroy()
                self._highlights[plr] = nil
            end
        end
        for plr, h in pairs(self._highlights) do
            if not seen[plr] then
                pcall(function()
                    h:Destroy()
                end)
                self._highlights[plr] = nil
            end
        end
    end)
end

return Chams]=],
	["Games/BloxStrike/Features/Ragebot.lua"] = [=[
local Ragebot = {}
Ragebot.__index = Ragebot

function Ragebot.new(app)
    return setmetatable({
        app = app,
        _hb = nil,
        _render = nil,
        _fov = nil,
        _camera = nil,
        _lastShot = 0,
        _renderName = "HiveLineBloxStrikeRage",
    }, Ragebot)
end

function Ragebot:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function Ragebot:_cfg()
    return self.app.config.rage or {}
end

function Ragebot:_cameraMod()
    if not self._camera then
        self._camera = self.app.import("Games/BloxStrike/Core/RageCamera.lua").new(self.app)
    end
    return self._camera
end

function Ragebot:_drawFov(cfg)
    if not Drawing or not Drawing.new then
        return
    end
    if not self._fov then
        local c = Drawing.new("Circle")
        c.Thickness = 1.5
        c.Filled = false
        c.NumSides = 48
        c.Color = Color3.fromRGB(44, 120, 224)
        c.Visible = false
        self._fov = c
    end
    local cam = workspace.CurrentCamera
    if not cfg.drawFov or not cam then
        self._fov.Visible = false
        return
    end
    self._fov.Position = cam.ViewportSize * 0.5
    self._fov.Radius = self.app.aimUtil.fovRadiusPx(cfg.fov)
    self._fov.Visible = self._fov.Radius > 2
end

function Ragebot:stop()
    local rs = self.app.services.RunService
    pcall(function()
        rs:UnbindFromRenderStep(self._renderName)
    end)
    self._render = nil
    if self._hb then
        self._hb:Disconnect()
        self._hb = nil
    end
    if self._fov then
        self._fov.Visible = false
    end
    if self._camera then
        self._camera:restore()
    end
end

function Ragebot:sync()
    if self:_cfg().enabled then
        self:start()
    else
        self:stop()
    end
end

function Ragebot:start()
    self:stop()
    local rs = self.app.services.RunService
    local TargetSelect = self.app.targetSelect
    local CombatInput = self.app.combatInput or self.app.inputAssist
    local camMod = self:_cameraMod()
    local cfg0 = self:_cfg()
    if cfg0.thirdPerson ~= false then
        camMod:start(cfg0)
    end

    rs:BindToRenderStep(self._renderName, Enum.RenderPriority.Last.Value - 1, function()
        if not self:_alive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg.enabled then
            return
        end
        self:_drawFov(cfg)

        local _, aimPos, aimPart = TargetSelect.pickBest(self.app, { cfg = cfg })
        if aimPart then
            local AimSolve = self.app.import("Games/BloxStrike/Core/AimSolve.lua")
            aimPos = AimSolve.partWorldPos(aimPart) or aimPos
        end
        if cfg.thirdPerson ~= false then
            camMod:apply(cfg, aimPos)
        elseif aimPos then
            local AimSolve = self.app.import("Games/BloxStrike/Core/AimSolve.lua")
            local CharacterUtil = self.app.import("Games/BloxStrike/Core/CharacterUtil.lua")
            local hrp = CharacterUtil.localCharacter(self.app.localPlayer)
            hrp = hrp and hrp:FindFirstChild("HumanoidRootPart")
            AimSolve.aimWorldPoint(aimPos, AimSolve.eyeFromCharacter(hrp))
        end

        if not aimPos or not CombatInput.shouldRageFire(cfg) then
            return
        end
        if CombatInput.canFireInRound and not CombatInput.canFireInRound() then
            return
        end
        local rate = math.clamp(tonumber(cfg.fireRate) or 12, 4, 24)
        local now = os.clock()
        if now - self._lastShot < 1 / rate then
            return
        end
        self._lastShot = now
        local AimSolve = self.app.import("Games/BloxStrike/Core/AimSolve.lua")
        AimSolve.aimWorldPoint(aimPos)
        CombatInput.requestFire(self.app.gameApi)
    end)
end

return Ragebot]=],
	["Games/BloxStrike/Features/AntiAim.lua"] = [=[
local AntiAim = {}
AntiAim.__index = AntiAim

function AntiAim.new(app)
    return setmetatable({ app = app, _conn = nil, _t = 0 }, AntiAim)
end

function AntiAim:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function AntiAim:_cfg()
    return self.app.config.antiAim or {}
end

function AntiAim:_root()
    local CharacterUtil = self.app.import("Games/BloxStrike/Core/CharacterUtil.lua")
    local lp = self.app.localPlayer
    local char = lp and CharacterUtil.localCharacter(lp)
    return char and char:FindFirstChild("HumanoidRootPart")
end

function AntiAim:_yawForMode(mode, cam, speed, t)
    local base = 0
    if cam then
        local lv = cam.CFrame.LookVector
        base = math.atan2(-lv.X, -lv.Z)
    end
    mode = tostring(mode or "Spin")
    if mode == "Backward" then
        return base + math.pi
    end
    if mode == "Jitter" then
        local step = math.floor(t * speed * 2) % 4
        local tbl = { -1.1, 1.1, -0.6, 0.6 }
        return base + math.pi + tbl[step + 1]
    end
    return base + t * speed
end

function AntiAim:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function AntiAim:sync()
    if self:_cfg().enabled then
        self:start()
    else
        self:stop()
    end
end

function AntiAim:start()
    self:stop()
    self._conn = self.app.services.RunService.RenderStepped:Connect(function(dt)
        if not self:_alive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg.enabled then
            return
        end
        local root = self:_root()
        if not root then
            return
        end
        self._t += dt
        local cam = workspace.CurrentCamera
        local yaw = self:_yawForMode(cfg.mode, cam, tonumber(cfg.speed) or 8, self._t)
        local pos = root.Position
        root.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
    end)
end

return AntiAim]=],
	["Games/BloxStrike/UI/App.lua"] = [=[
local UI = {}

local ACCENT = Color3.fromRGB(52, 132, 235)

local function loadKontraUi()
    local read = readfile or (syn and syn.readfile)
    local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"
    local src = read(ROOT .. "/UI/KontraVapeV3.lua") or read("HiveLine/UI/KontraVapeV3.lua")
    return loadstring(src, "KontraVapeV3")()
end

function UI.build(ctx)
    local state = ctx.state
    local VapeV3 = loadKontraUi()
    local Library = { Unloaded = false }
    local versionTag = getgenv().HIVELINE_VERSION or "?"
    local playerGui = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")

    local kontra = VapeV3.new({
        parent = playerGui,
        name = "HiveLineKontra",
        title = "HiveLine",
        subtitle = versionTag .. " · BloxStrike",
        accent = ACCENT,
        size = Vector2.new(460, 380),
        toggleKey = Enum.KeyCode.Delete,
        menuKeys = { Enum.KeyCode.Delete },
        startHidden = false,
    })
    Library._kontra = kontra

    function Library:Notify(msg)
        kontra:notify("HiveLine", tostring(msg or ""))
    end
    function Library:Toggle(v)
        kontra:setMenuVisible(type(v) == "boolean" and v or not kontra.visible)
    end
    function Library:Unload()
        kontra:destroy()
    end

    local function unloadScript()
        Library.Unloaded = true
        getgenv().HiveLineAlive = false
        if state then
            state.alive = false
        end
        pcall(function()
            local kill = rawget(getgenv(), "HiveLineUnload")
            if type(kill) == "function" then
                kill()
            elseif ctx.onUnload then
                ctx.onUnload()
            end
        end)
        pcall(function()
            Library:Unload()
        end)
    end

    local function apply()
        state:syncFeatures()
    end

    if type(state.config.chams) ~= "table" then
        state.config.chams = {}
    end
    if type(state.config.rage) ~= "table" then
        state.config.rage = {}
    end
    local ch = state.config.chams
    local rg = state.config.rage
    local aa = state.config.antiAim or {}
    local ds = state.config.desync or {}

    local Home = kontra:addTab("Home")
    Home:Label("BloxStrike · minimal combat pack")
    Home:Toggle("Ragebot", rg.enabled == true, function(v)
        rg.enabled = v == true
        apply()
    end)
    Home:Toggle("Anti-aim", aa.enabled == true, function(v)
        aa.enabled = v == true
        apply()
    end)
    Home:Toggle("Desync", ds.enabled == true, function(v)
        ds.enabled = v == true
        apply()
    end)
    Home:Toggle("Anti-AFK", state.config.qol.antiAfk ~= false, function(v)
        state.config.qol.antiAfk = v == true
        if state.antiAfk then
            if v then
                state.antiAfk:start()
            else
                state.antiAfk:stop()
            end
        end
    end)
    Home:Button("Unload script", unloadScript)

    local Visuals = kontra:addTab("Visuals")
    Visuals:Toggle("Chams", ch.enabled == true, function(v)
        ch.enabled = v == true
        apply()
    end)
    Visuals:Toggle("Team check", ch.teamCheck ~= false, function(v)
        ch.teamCheck = v == true
    end)
    Visuals:Slider("Fill fade", 10, 90, math.floor((ch.fillTransparency or 0.5) * 100), function(v)
        ch.fillTransparency = (tonumber(v) or 50) / 100
    end, 0)

    local Combat = kontra:addTab("Combat")
    local rage = Combat:Fold("Ragebot", true)
    rage:Toggle("Enabled", rg.enabled == true, function(v)
        rg.enabled = v == true
        apply()
    end)
    rage:Label("Third-person aim + auto shoot (no RMB required)")
    rage:Toggle("Third person", rg.thirdPerson ~= false, function(v)
        rg.thirdPerson = v == true
        apply()
    end)
    rage:Toggle("Require RMB", rg.holdRmb == true, function(v)
        rg.holdRmb = v == true
    end)
    rage:Slider("Cam distance", 35, 100, math.floor((rg.thirdPersonDistance or 5.75) * 10), function(v)
        rg.thirdPersonDistance = (tonumber(v) or 58) / 10
    end, 0)
    rage:Toggle("Auto fire", rg.autoFire ~= false, function(v)
        rg.autoFire = v == true
    end)
    rage:Toggle("Team check", rg.teamCheck ~= false, function(v)
        rg.teamCheck = v == true
    end)
    rage:Toggle("Visible only", rg.visibleOnly == true, function(v)
        rg.visibleOnly = v == true
    end)
    rage:Toggle("Draw FOV", rg.drawFov ~= false, function(v)
        rg.drawFov = v == true
    end)
    rage:Slider("FOV°", 40, 180, rg.fov or 110, function(v)
        rg.fov = tonumber(v) or 110
    end, 0)
    rage:Dropdown("Aim part", { "Head", "UpperTorso", "HumanoidRootPart" }, rg.aimPart or "Head", function(v)
        rg.aimPart = tostring(v)
    end)

    local aaFold = Combat:Fold("Anti-aim", false)
    aaFold:Toggle("Enabled", aa.enabled == true, function(v)
        aa.enabled = v == true
        apply()
    end)
    aaFold:Dropdown("Mode", { "Spin", "Backward", "Jitter" }, aa.mode or "Spin", function(v)
        aa.mode = tostring(v)
    end)
    aaFold:Slider("Speed", 1, 24, aa.speed or 10, function(v)
        aa.speed = tonumber(v) or 10
    end, 0)

    local dsFold = Combat:Fold("Desync (MovementV2)", false)
    dsFold:Label("Best in live round · uses Control uplink when found")
    dsFold:Toggle("Enabled", ds.enabled == true, function(v)
        ds.enabled = v == true
        apply()
    end)
    dsFold:Dropdown("Mode", { "Strafe", "Random", "Freeze" }, ds.mode or "Strafe", function(v)
        ds.mode = tostring(v)
    end)
    dsFold:Slider("Strength", 1, 8, math.floor((ds.strength or 2.5) * 10 + 0.5) / 10, function(v)
        ds.strength = tonumber(v) or 2.5
    end, 1)

    return {
        library = Library,
        kontra = kontra,
    }
end

return UI]=],
	["Games/Fisch/init.lua"] = [=[
-- Fisch (place 16732694052 · Universe 5750914919)
return function(ctx)
    local import = ctx.import
    local pack = ctx.pack

    local Services = import("Core/Services.lua")
    local AntiAfk = import("Features/AntiAfk.lua")
    local ConfigStore = import("Core/ConfigStore.lua")
    local DefaultConfig = import("Games/Fisch/Config/Default.lua")
    local FischApi = import("Games/Fisch/Game/FischApi.lua")
    local AutoFish = import("Games/Fisch/Features/AutoFish.lua")
    local AutoSell = import("Games/Fisch/Features/AutoSell.lua")
    local Travel = import("Games/Fisch/Features/Travel.lua")
    local QuestAssist = import("Games/Fisch/Features/QuestAssist.lua")
    local UI = import("Games/Fisch/UI/App.lua")

    local SESSION_ID = (tonumber(rawget(getgenv(), "HiveLineSessionId")) or 0) + 1
    getgenv().HiveLineSessionId = SESSION_ID
    getgenv().HiveLineAlive = true

    local state = {
        packId = pack.id,
        packName = pack.name,
        placeId = game.PlaceId,
        gameId = game.GameId,
        config = nil,
        configStore = nil,
        services = Services,
        import = import,
        localPlayer = Services.Players.LocalPlayer,
        gameApi = nil,
        antiAfk = nil,
        autoFish = nil,
        autoSell = nil,
        travel = nil,
        questAssist = nil,
        ui = nil,
        alive = true,
        sessionId = SESSION_ID,
        _connections = {},
    }

    function state:isAlive()
        return self.alive == true
            and getgenv().HiveLineAlive == true
            and getgenv().HiveLine == self
            and getgenv().HiveLineSessionId == self.sessionId
    end

    function state:track(conn)
        if conn then
            self._connections[#self._connections + 1] = conn
        end
        return conn
    end

    function state:syncFeatures()
        if self.autoFish then
            self.autoFish:sync()
        end
        if self.autoSell then
            self.autoSell:sync()
        end
        if self.questAssist then
            self.questAssist:sync()
        end
    end

    state.gameApi = FischApi.new(Services)

    state.configStore = ConfigStore.new("HiveLine/settings")
    local loadedConfig, loadErr = state.configStore:loadPackInto("Fisch", DefaultConfig)
    state.config = loadedConfig
    if loadErr then
        warn("[HiveLine/Fisch] config load: " .. tostring(loadErr))
    end

    if (state.config._fischRev or 0) < 1 then
        state.config.fishing = DefaultConfig.fishing
        state.config.economy = DefaultConfig.economy
        state.config._fischRev = 1
    end

    local function saveConfigNow()
        if state.configStore and state.config then
            pcall(function()
                state.configStore:savePackConfig("Fisch", state.config)
            end)
        end
    end

    state.antiAfk = AntiAfk.new(state)
    state.autoFish = AutoFish.new(state)
    state.autoSell = AutoSell.new(state)
    state.travel = Travel.new(state)
    state.questAssist = QuestAssist.new(state)

    local function shutdownFeatures(force)
        if state._shutDownDone and not force then
            return
        end
        state._shutDownDone = true
        state.alive = false
        getgenv().HiveLineAlive = false

        if state.config then
            if state.config.qol then
                state.config.qol.antiAfk = false
            end
            if state.config.fishing then
                state.config.fishing.autoLoop = false
            end
            if state.config.economy then
                state.config.economy.autoSellAll = false
            end
            if state.config.quests then
                state.config.quests.autoNavigate = false
            end
        end

        for _, key in ipairs({ "autoFish", "autoSell", "questAssist", "antiAfk" }) do
            local feat = state[key]
            if feat and feat.stop then
                pcall(function()
                    feat:stop()
                end)
            end
        end

        for _, conn in ipairs(state._connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        state._connections = {}

        pcall(function()
            if state.ui and state.ui.library and state.ui.library.Unload then
                state.ui.library:Unload()
            end
        end)

        local lp = state.services.Players.LocalPlayer
        if lp then
            local pg = lp:FindFirstChild("PlayerGui")
            if pg then
                for _, child in ipairs(pg:GetChildren()) do
                    local n = tostring(child.Name)
                    if n == "HiveLineKontra" or n:find("HiveLine", 1, true) then
                        pcall(function()
                            child:Destroy()
                        end)
                    end
                end
            end
        end

        getgenv().Toggles = nil
        getgenv().Options = nil
        getgenv().HiveLine = nil
        getgenv().HiveLineUnload = nil
        saveConfigNow()
        print("[HiveLine/Fisch] unloaded · session " .. tostring(SESSION_ID) .. " killed")
    end

    function state:shutdown()
        shutdownFeatures(true)
    end

    getgenv().HiveLine = state
    getgenv().HiveLineAlive = true

    if state.config.qol.antiAfk ~= false then
        state.antiAfk:start()
    end
    state:syncFeatures()

    state.ui = UI.build({
        state = state,
        onUnload = function()
            shutdownFeatures(true)
        end,
    })

    local cfgAcc = 0
    state:track(Services.RunService.Heartbeat:Connect(function(dt)
        if not state:isAlive() then
            return
        end
        cfgAcc += dt
        if cfgAcc >= 2.5 then
            cfgAcc = 0
            saveConfigNow()
        end
    end))

    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end

    print(
        "[HiveLine/Fisch] fishing · economy · travel · quests · "
            .. tostring(getgenv().HIVELINE_VERSION)
            .. " · place "
            .. tostring(game.PlaceId)
    )

    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HiveLine Fisch " .. tostring(getgenv().HIVELINE_VERSION),
            Text = "Delete = menu · Fishing / Economy / Travel tabs",
            Duration = 6,
        })
    end)

    state:syncFeatures()
    return state
end]=],
	["Games/Fisch/Config/Default.lua"] = [=[
return {
    qol = {
        antiAfk = true,
    },
    fishing = {
        autoLoop = false,
        instantCast = true,
        instantShake = true,
        instantReel = true,
    },
    economy = {
        autoSellAll = false,
        sellInterval = 15,
        autoFavorite = false,
    },
    travel = {
        lastSpot = "moosewood",
    },
    quests = {
        autoNavigate = false,
    },
    visuals = {
        playerEsp = false,
        maxDistance = 2500,
    },
}]=],
	["Games/Fisch/Game/FischApi.lua"] = [=[
local FischApi = {}
FischApi.__index = FischApi

function FischApi.new(services)
    return setmetatable({
        services = services,
        _rs = services.ReplicatedStorage,
        _fish = nil,
        _net = nil,
        _rodCtrl = nil,
        _reelCtrl = nil,
        _reelScanAt = 0,
        _reelCache = nil,
    }, FischApi)
end

function FischApi:fishing()
    if self._fish then
        return self._fish or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.shared.modules.fishing)
    end)
    self._fish = ok and mod or false
    return self._fish ~= false and self._fish or nil
end

function FischApi:net()
    if self._net then
        return self._net or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.packages.Net)
    end)
    self._net = ok and mod or false
    return self._net ~= false and self._net or nil
end

function FischApi:rodController()
    if self._rodCtrl then
        return self._rodCtrl or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.client.legacyControllers.FishingRodController)
    end)
    self._rodCtrl = ok and mod or false
    return self._rodCtrl ~= false and self._rodCtrl or nil
end

function FischApi:reelController()
    if self._reelCtrl then
        return self._reelCtrl or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.client.legacyControllers.ReelController)
    end)
    self._reelCtrl = ok and mod or false
    return self._reelCtrl ~= false and self._reelCtrl or nil
end

function FischApi:remoteEvent(path)
    local inst = self._rs
    for seg in string.gmatch(path, "[^/]+") do
        inst = inst and inst:FindFirstChild(seg)
    end
    if inst and inst:IsA("RemoteEvent") then
        return inst
    end
    return nil
end

function FischApi:remoteFunction(path)
    local inst = self._rs
    for seg in string.gmatch(path, "[^/]+") do
        inst = inst and inst:FindFirstChild(seg)
    end
    if inst and inst:IsA("RemoteFunction") then
        return inst
    end
    return nil
end

function FischApi:netInvoke(rfPath, ...)
    local Net = self:net()
    local rf = self:remoteFunction("packages/Net/" .. rfPath)
    if Net and Net.Invoke and rf then
        return pcall(Net.Invoke, rf, ...)
    end
    if rf then
        return pcall(function()
            return rf:InvokeServer(...)
        end)
    end
    return false, "no_rf"
end

function FischApi:netFire(rePath, ...)
    local Net = self:net()
    local re = self:remoteEvent("packages/Net/" .. rePath)
    if Net and Net.Fire and re then
        return pcall(Net.Fire, re, ...)
    end
    if re then
        return pcall(re.FireServer, re, ...)
    end
    return false, "no_re"
end

function FischApi:activeRodClient()
    local rc = self:rodController()
    if not rc or not rc.GetRod then
        return nil
    end
    local ok, rod = pcall(function()
        return rc:GetRod()
    end)
    if ok and type(rod) == "table" then
        return rod
    end
    return nil
end

function FischApi:findReelInstances()
    local now = os.clock()
    if self._reelCache and now - self._reelScanAt < 0.35 then
        return self._reelCache
    end
    self._reelScanAt = now
    local list = {}
    if type(getgc) == "function" then
        pcall(function()
            for _, t in ipairs(getgc(true)) do
                if type(t) == "table" and type(rawget(t, "EndMinigame")) == "function" then
                    list[#list + 1] = t
                end
            end
        end)
    end
    self._reelCache = list
    return list
end

function FischApi:hasActiveReel()
    return #self:findReelInstances() > 0
end

function FischApi:tryCast()
    local rod = self:activeRodClient()
    if rod and type(rod.Cast) == "function" then
        local ok = pcall(function()
            rod:Cast()
        end)
        if ok then
            return true
        end
    end
    local rc = self:rodController()
    if rc and rc.Start then
        pcall(function()
            rc:Start()
        end)
    end
    rod = self:activeRodClient()
    if rod and type(rod.Cast) == "function" then
        return pcall(function()
            rod:Cast()
        end)
    end
    local Fish = self:fishing()
    if Fish and Fish.CastBobber then
        return pcall(Fish.CastBobber)
    end
    return false
end

function FischApi:tryShake()
    local rod = self:activeRodClient()
    if rod and type(rod.Bite) == "function" then
        return pcall(function()
            rod:Bite()
        end)
    end
    local Fish = self:fishing()
    if Fish and Fish.Bite then
        return pcall(Fish.Bite)
    end
    return false
end

function FischApi:tryCompleteReel()
    local ok = false
    for _, reel in ipairs(self:findReelInstances()) do
        if type(reel.AddProgress) == "function" then
            pcall(function()
                reel:AddProgress(1)
            end)
            ok = true
        end
        if type(reel.EndMinigame) == "function" then
            pcall(function()
                reel:EndMinigame(true)
            end)
            ok = true
        end
    end
    return ok or self:netFire("RE/Reel/Finish")
end

function FischApi:sellAll()
    local ev = self._rs:FindFirstChild("events") and self._rs.events:FindFirstChild("SellAll")
    if ev and ev:IsA("RemoteEvent") then
        return pcall(ev.FireServer, ev)
    end
    ev = self._rs:FindFirstChild("events") and self._rs.events:FindFirstChild("selleverything")
    if ev and ev:IsA("RemoteEvent") then
        return pcall(ev.FireServer, ev)
    end
    local Fish = self:fishing()
    if Fish and Fish.SellFish then
        return pcall(Fish.SellFish)
    end
    return false
end

function FischApi:teleportCFrame(cf)
    if typeof(cf) ~= "CFrame" then
        return false
    end
    local lp = self.services.Players.LocalPlayer
    local char = lp and lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        pcall(function()
            hrp.CFrame = cf
        end)
    end
    self:netInvoke("RF/RequestTeleportCFrame", cf)
    self:netFire("RE/FastTravel/Teleport")
    return true
end

function FischApi:questNavigate()
    return self:netFire("RE/Quests/RequestNavigate")
end

function FischApi:rodFavorite()
    return self:netInvoke("RF/Rod/Favorite")
end

return FischApi]=],
	["Games/Fisch/Data/Teleports.lua"] = [=[
-- Approximate anchors; adjust in-game via Travel tab offsets if needed.
return {
    { id = "moosewood", label = "Moosewood (dock)", pos = Vector3.new(383, 135, 247) },
    { id = "ancient_isle", label = "Ancient Isles pier", pos = Vector3.new(-2650, 142, 1120) },
    { id = "sunstone", label = "Sunstone (surface)", pos = Vector3.new(-950, 165, -950) },
    { id = "depths", label = "The Depths gate", pos = Vector3.new(1480, 130, -620) },
    { id = "vertigo", label = "Vertigo drop", pos = Vector3.new(-120, 45, 3020) },
}]=],
	["Games/Fisch/Features/AutoFish.lua"] = [=[
local AutoFish = {}
AutoFish.__index = AutoFish

function AutoFish.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, AutoFish)
end

function AutoFish:_cfg()
    return self.app.config.fishing or {}
end

function AutoFish:_anyOn()
    local c = self:_cfg()
    return c.autoLoop or c.instantCast or c.instantShake or c.instantReel
end

function AutoFish:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function AutoFish:sync()
    if self:_anyOn() then
        self:start()
    else
        self:stop()
    end
end

function AutoFish:start()
    self:stop()
    local rs = self.app.services.RunService
    local api = self.app.gameApi
    self._conn = rs.Heartbeat:Connect(function(dt)
        if not self.app.isAlive or not self.app:isAlive() then
            return
        end
        local cfg = self:_cfg()
        if not self:_anyOn() then
            return
        end
        if not api then
            return
        end
        self._acc += dt
        local tick = cfg.autoLoop and 0.08 or 0.15
        if self._acc < tick then
            return
        end
        self._acc = 0

        if cfg.instantReel and api:hasActiveReel() then
            api:tryCompleteReel()
            return
        end
        if cfg.instantShake then
            api:tryShake()
        end
        if cfg.instantCast or cfg.autoLoop then
            if not api:hasActiveReel() then
                api:tryCast()
            end
        end
    end)
end

return AutoFish]=],
	["Games/Fisch/Features/AutoSell.lua"] = [=[
local AutoSell = {}
AutoSell.__index = AutoSell

function AutoSell.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, AutoSell)
end

function AutoSell:_cfg()
    return self.app.config.economy or {}
end

function AutoSell:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function AutoSell:sync()
    if self:_cfg().autoSellAll then
        self:start()
    else
        self:stop()
    end
end

function AutoSell:start()
    self:stop()
    local rs = self.app.services.RunService
    local api = self.app.gameApi
    self._conn = rs.Heartbeat:Connect(function(dt)
        if not self.app.isAlive or not self.app:isAlive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg.autoSellAll or not api then
            return
        end
        self._acc += dt
        local interval = math.clamp(tonumber(cfg.sellInterval) or 12, 4, 120)
        if self._acc < interval then
            return
        end
        self._acc = 0
        api:sellAll()
    end)
end

return AutoSell]=],
	["Games/Fisch/Features/Travel.lua"] = [=[
local Travel = {}
Travel.__index = Travel

function Travel.new(app)
    return setmetatable({ app = app }, Travel)
end

function Travel:teleportById(id)
    local api = self.app.gameApi
    if not api then
        return false
    end
    local spots = self.app.import("Games/Fisch/Data/Teleports.lua")
    for _, s in ipairs(spots) do
        if s.id == id or s.label == id then
            return api:teleportCFrame(CFrame.new(s.pos))
        end
    end
    return false
end

function Travel:teleportLabel(label)
    return self:teleportById(label)
end

return Travel]=],
	["Games/Fisch/Features/QuestAssist.lua"] = [=[
local QuestAssist = {}
QuestAssist.__index = QuestAssist

function QuestAssist.new(app)
    return setmetatable({ app = app, _conn = nil, _acc = 0 }, QuestAssist)
end

function QuestAssist:_cfg()
    return self.app.config.quests or {}
end

function QuestAssist:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function QuestAssist:sync()
    if self:_cfg().autoNavigate then
        self:start()
    else
        self:stop()
    end
end

function QuestAssist:start()
    self:stop()
    local api = self.app.gameApi
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        if not self.app.isAlive or not self.app:isAlive() or not api then
            return
        end
        if not self:_cfg().autoNavigate then
            return
        end
        self._acc += dt
        if self._acc < 8 then
            return
        end
        self._acc = 0
        api:questNavigate()
    end)
end

return QuestAssist]=],
	["Games/Fisch/UI/App.lua"] = [=[
local UI = {}

local ACCENT = Color3.fromRGB(42, 168, 128)

local function loadKontraUi()
    local read = readfile or (syn and syn.readfile)
    local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"
    local src = read(ROOT .. "/UI/KontraVapeV3.lua") or read("HiveLine/UI/KontraVapeV3.lua")
    return loadstring(src, "KontraVapeV3")()
end

function UI.build(ctx)
    local state = ctx.state
    local VapeV3 = loadKontraUi()
    local Library = { Unloaded = false }
    local versionTag = getgenv().HIVELINE_VERSION or "?"
    local playerGui = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")
    local travel = state.travel
    local spots = state.import("Games/Fisch/Data/Teleports.lua")
    local spotLabels = {}
    for _, s in ipairs(spots) do
        spotLabels[#spotLabels + 1] = s.label
    end

    local kontra = VapeV3.new({
        parent = playerGui,
        name = "HiveLineKontra",
        title = "HiveLine",
        subtitle = versionTag .. " · Fisch",
        accent = ACCENT,
        size = Vector2.new(480, 420),
        toggleKey = Enum.KeyCode.Delete,
        menuKeys = { Enum.KeyCode.Delete },
        startHidden = false,
    })
    Library._kontra = kontra

    function Library:Notify(msg)
        kontra:notify("HiveLine", tostring(msg or ""))
    end
    function Library:Toggle(v)
        kontra:setMenuVisible(type(v) == "boolean" and v or not kontra.visible)
    end
    function Library:Unload()
        kontra:destroy()
    end

    local function unloadScript()
        Library.Unloaded = true
        getgenv().HiveLineAlive = false
        if state then
            state.alive = false
        end
        pcall(function()
            local kill = rawget(getgenv(), "HiveLineUnload")
            if type(kill) == "function" then
                kill()
            elseif ctx.onUnload then
                ctx.onUnload()
            end
        end)
        pcall(function()
            Library:Unload()
        end)
    end

    local function apply()
        state:syncFeatures()
    end

    local fish = state.config.fishing or {}
    local eco = state.config.economy or {}
    local q = state.config.quests or {}
    local vis = state.config.visuals or {}

    local Home = kontra:addTab("Home")
    Home:Label("Fisch QoL · dump 20261216_022040")
    Home:Toggle("Anti-AFK", state.config.qol.antiAfk ~= false, function(v)
        state.config.qol.antiAfk = v == true
        if state.antiAfk then
            if v then
                state.antiAfk:start()
            else
                state.antiAfk:stop()
            end
        end
    end)
    Home:Button("Unload script", unloadScript)

    local Fishing = kontra:addTab("Fishing")
    Fishing:Label("Instant cast / shake / reel (client controllers)")
    Fishing:Toggle("Auto fish loop", fish.autoLoop == true, function(v)
        fish.autoLoop = v == true
        apply()
    end)
    Fishing:Toggle("Instant cast", fish.instantCast ~= false, function(v)
        fish.instantCast = v == true
        apply()
    end)
    Fishing:Toggle("Instant shake", fish.instantShake ~= false, function(v)
        fish.instantShake = v == true
        apply()
    end)
    Fishing:Toggle("Instant reel", fish.instantReel ~= false, function(v)
        fish.instantReel = v == true
        apply()
    end)

    local Economy = kontra:addTab("Economy")
    Economy:Toggle("Auto sell all", eco.autoSellAll == true, function(v)
        eco.autoSellAll = v == true
        apply()
    end)
    Economy:Slider("Sell every (s)", 5, 90, eco.sellInterval or 15, function(v)
        eco.sellInterval = tonumber(v) or 15
    end, 0)
    Economy:Button("Sell all now", function()
        if state.gameApi then
            state.gameApi:sellAll()
            Library:Notify("SellAll fired")
        end
    end)
    Economy:Toggle("Auto favorite rod (WIP)", eco.autoFavorite == true, function(v)
        eco.autoFavorite = v == true
    end)
    Economy:Button("Favorite equipped rod", function()
        if state.gameApi then
            state.gameApi:rodFavorite()
        end
    end)

    local TravelTab = kontra:addTab("Travel")
    TravelTab:Label("HRP + RequestTeleportCFrame · verify spots in-world")
    local defaultSpot = state.config.travel and state.config.travel.lastSpot
    local pick = defaultSpot
    for _, s in ipairs(spots) do
        if s.id == defaultSpot then
            pick = s.label
            break
        end
    end
    TravelTab:Dropdown("Location", spotLabels, pick or spotLabels[1], function(v)
        state.config.travel = state.config.travel or {}
        for _, s in ipairs(spots) do
            if s.label == v then
                state.config.travel.lastSpot = s.id
                break
            end
        end
    end)
    TravelTab:Button("Teleport", function()
        if travel and state.config.travel then
            local ok = travel:teleportById(state.config.travel.lastSpot or "moosewood")
            Library:Notify(ok and "Teleport sent" or "Teleport failed")
        end
    end)

    local Quests = kontra:addTab("Quests")
    Quests:Label("Quest compass / navigate remotes")
    Quests:Toggle("Auto quest navigate (spam)", q.autoNavigate == true, function(v)
        q.autoNavigate = v == true
        apply()
    end)
    Quests:Button("Request navigate once", function()
        if state.gameApi then
            state.gameApi:questNavigate()
        end
    end)

    local Visuals = kontra:addTab("Visuals")
    Visuals:Label("Player ESP coming later")
    Visuals:Toggle("Player ESP (stub)", vis.playerEsp == true, function(v)
        vis.playerEsp = v == true
        apply()
    end)

    return {
        library = Library,
        kontra = kontra,
    }
end

return UI]=],
	["Games/Dropzone/init.lua"] = [=[
-- DROPZONE pack (hub 97410220632721 / match places / GameId 10769850944)
return function(ctx)
    local import = ctx.import
    local pack = ctx.pack

    local Services = import("Core/Services.lua")
    local PlayerUtil = import("Core/Player.lua")
    local AntiAfk = import("Features/AntiAfk.lua")
    local ConfigStore = import("Core/ConfigStore.lua")
    local DefaultConfig = import("Games/Dropzone/Config/Default.lua")
    local DropzoneApi = import("Games/Dropzone/Game/DropzoneApi.lua")
    local Ballistics = import("Games/Dropzone/Game/Ballistics.lua")
    local LootEsp = import("Games/Dropzone/Features/LootEsp.lua")
    local PlayerEsp = import("Games/Dropzone/Features/PlayerEsp.lua")
    local CombatFeed = import("Games/Dropzone/Features/CombatFeed.lua")
    local CombatAssist = import("Games/Dropzone/Features/CombatAssist.lua")
    local ViewmodelChanger = import("Games/Dropzone/Features/ViewmodelChanger.lua")
    local Lunge = import("Games/Dropzone/Features/Lunge.lua")
    local UI = import("Games/Dropzone/UI/App.lua")

    local SESSION_ID = (tonumber(rawget(getgenv(), "HiveLineSessionId")) or 0) + 1
    getgenv().HiveLineSessionId = SESSION_ID
    getgenv().HiveLineAlive = true

    local state = {
        packId = pack.id,
        packName = pack.name,
        placeId = game.PlaceId,
        gameId = game.GameId,
        config = nil,
        configStore = nil,
        services = Services,
        player = PlayerUtil.new(Services),
        import = import,
        gameApi = nil,
        antiAfk = nil,
        lootEsp = nil,
        playerEsp = nil,
        combatFeed = nil,
        combatAssist = nil,
        viewmodel = nil,
        lunge = nil,
        ui = nil,
        alive = true,
        sessionId = SESSION_ID,
        _connections = {},
    }

    function state:isAlive()
        return self.alive == true
            and getgenv().HiveLineAlive == true
            and getgenv().HiveLine == self
            and getgenv().HiveLineSessionId == self.sessionId
    end

    function state:track(conn)
        if conn then
            self._connections[#self._connections + 1] = conn
        end
        return conn
    end

    state.configStore = ConfigStore.new("HiveLine/settings")
    local loadedConfig, loadErr = state.configStore:loadPackInto("Dropzone", DefaultConfig)
    state.config = loadedConfig
    if loadErr then
        warn("[HiveLine/Dropzone] config load: " .. tostring(loadErr))
    end

    local function saveConfigNow()
        if state.configStore and state.config then
            pcall(function()
                state.configStore:savePackConfig("Dropzone", state.config)
            end)
        end
    end

    state.gameApi = DropzoneApi.new(Services)
    state.gameApi:setBallisticsUtil(Ballistics)
    state.antiAfk = AntiAfk.new(state)
    state.lootEsp = LootEsp.new(state)
    state.playerEsp = PlayerEsp.new(state)
    state.combatFeed = CombatFeed.new(state)
    state.combatAssist = CombatAssist.new(state)
    state.viewmodel = ViewmodelChanger.new(state)
    state.lunge = Lunge.new(state)

    local function shutdownFeatures(force)
        if state._shutDownDone and not force then
            return
        end
        state._shutDownDone = true
        state.alive = false
        getgenv().HiveLineAlive = false

        if state.config then
            if state.config.qol then
                state.config.qol.antiAfk = false
            end
            if state.config.lootEsp then
                state.config.lootEsp.enabled = false
            end
            if state.config.playerEsp then
                state.config.playerEsp.enabled = false
            end
            if state.config.combat then
                state.config.combat.aimlock = false
            end
            if state.config.viewmodel then
                state.config.viewmodel.enabled = false
            end
            if state.config.lunge then
                state.config.lunge.enabled = false
            end
        end

        for _, key in ipairs({ "lootEsp", "playerEsp", "combatFeed", "combatAssist", "viewmodel", "lunge", "antiAfk" }) do
            local feat = state[key]
            if feat and feat.stop then
                pcall(function()
                    feat:stop()
                end)
            end
        end
        if state.gameApi and state.gameApi.disconnect then
            pcall(function()
                state.gameApi:disconnect()
            end)
        end

        for _, conn in ipairs(state._connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        state._connections = {}

        pcall(function()
            if state.ui and state.ui.library and state.ui.library.Unload then
                state.ui.library:Unload()
            end
        end)

        local lp = state.services.Players.LocalPlayer
        if lp then
            local pg = lp:FindFirstChild("PlayerGui")
            if pg then
                for _, child in ipairs(pg:GetChildren()) do
                    local n = tostring(child.Name)
                    if n == "HiveLineKontra" or n:find("HiveLine") then
                        pcall(function()
                            child:Destroy()
                        end)
                    end
                end
            end
        end

        getgenv().Toggles = nil
        getgenv().Options = nil
        getgenv().HiveLine = nil
        getgenv().HiveLineUnload = nil
        saveConfigNow()
        print("[HiveLine/Dropzone] unloaded · session " .. tostring(SESSION_ID) .. " killed")
    end

    function state:shutdown()
        shutdownFeatures(true)
    end

    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end

    if state.config.qol.antiAfk ~= false then
        state.antiAfk:start()
    end
    if state.config.lootEsp.enabled then
        state.lootEsp:start()
    end
    if state.config.playerEsp.enabled then
        state.playerEsp:start()
    end
    if state.config.combat.killFeed or state.config.combat.damageLog then
        state.combatFeed:start()
    end
    if state.config.combat.aimlock then
        state.combatAssist:start()
    end
    if state.config.viewmodel and state.config.viewmodel.enabled then
        state.viewmodel:start()
    end
    if state.config.lunge and state.config.lunge.enabled ~= false then
        state.lunge:start()
    end
    state.ui = UI.build({
        state = state,
        onUnload = function()
            shutdownFeatures(true)
        end,
    })

    local cfgAcc = 0
    state:track(Services.RunService.Heartbeat:Connect(function(dt)
        if not state:isAlive() then
            return
        end
        cfgAcc += dt
        if cfgAcc >= 2.5 then
            cfgAcc = 0
            saveConfigNow()
        end
    end))

    getgenv().HiveLine = state
    getgenv().HiveLineUnload = function()
        shutdownFeatures(true)
    end
    getgenv().HiveLineAlive = true

    print(
        "[HiveLine/Dropzone] ESP + combat · "
            .. tostring(getgenv().HIVELINE_VERSION)
            .. " · place "
            .. tostring(game.PlaceId)
    )

    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HiveLine DROPZONE " .. tostring(getgenv().HIVELINE_VERSION),
            Text = "Chams / loot / aimlock / viewmodel · Delete = menu",
            Duration = 5,
        })
    end)

    return state
end
]=],
	["Games/Dropzone/Config/Default.lua"] = [=[
return {
    qol = {
        antiAfk = true,
        antiAfkInterval = 60,
    },
    lootEsp = {
        enabled = true,
        maxDistance = 250,
        showName = true,
        showIcon = true,
        showDistance = true,
        maxLabels = 40,
        refreshSec = 3, -- loot list + tags refresh interval (not per-frame)
        categories = {
            Weapon = true,
            Heal = true,
            Ammo = true,
            Attachment = true,
            Helmet = true,
            Vest = true,
            Backpack = true,
            Throwable = true,
            Boost = true,
            Fuel = true,
            Other = true,
        },
    },
    playerEsp = {
        enabled = true,
        maxDistance = 2500,
        -- tags (off — chams only)
        showTags = false,
        showName = false,
        showDistance = false,
        showHealth = false,
        showWeapon = false,
        showTeam = false,
        textSize = 12,
        tagTransparency = 20,
        -- filters
        showBots = true,
        hideTeammates = true,
        -- colors
        teamColor = true,
        colorPreset = "Red",
        -- geometry off — chams only
        box = false,
        boxStyle = "Full",
        boxThickness = 1.5,
        skeleton = false,
        skeletonThickness = 1.5,
        tracers = false,
        tracerFrom = "Bottom",
        tracerThickness = 1.2,
        healthBar = false,
        chams = true,
        chamsTransparency = 45,
        drawTransparency = 0,
        maxLabels = 100,
        refreshSec = 3, -- chams roster rescan (chams-only mode)
        refreshHz = 60, -- legacy draw overlay mode if enabled
    },
    combat = {
        killFeed = true,
        damageLog = true,
        maxFeed = 8,
        aimlock = false,
        aimKey = "E",
        aimKeyMode = "Hold", -- Hold | Toggle
        aimFov = 120,
        aimSmooth = 0, -- 0 = hard lock, 1 = max smooth
        aimPart = "Head",
        aimShowFov = true,
        aimTeamCheck = true,
        aimVisibleOnly = true,
        aimSticky = false,
    },
    viewmodel = {
        enabled = true,
        keepApplied = true,
        refreshSec = 0.75,
        skinToneIndex = 1, -- 0 = leave, 1..n = CosmeticConfig.SkinTones
        outfitLabel = "Default (none)",
        -- materials: "Default" = don't touch
        handMaterial = "Default",
        handColor = "Default",
        handTransparency = 0, -- 0 solid .. 100 invisible
        weaponMaterial = "Default",
        weaponColor = "Default",
        weaponTransparency = 0,
        stripSurfaces = true, -- remove SurfaceAppearance so Material/Color show
    },
    visual = {
        honeyTheme = false,
    },
    lunge = {
        enabled = true,
        key = "V",
        speed = 100,
        durationMs = 100,
        cooldownSec = 5,
        showCooldown = true,
    },
}
]=],
	["Games/Dropzone/Core/DrawingUtil.lua"] = [=[
-- Thin Drawing API wrapper (executor). Falls back to no-ops if missing.
local DrawingUtil = {}

local function getDrawing()
    local d = rawget(getfenv and getfenv() or {}, "Drawing") or rawget(_G, "Drawing") or Drawing
    if type(d) == "table" and type(d.new) == "function" then
        return d
    end
    return nil
end

function DrawingUtil.available()
    return getDrawing() ~= nil
end

function DrawingUtil.line(props)
    local D = getDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Line")
    end)
    if not ok or not obj then
        return nil
    end
    obj.Visible = false
    obj.From = Vector2.zero
    obj.To = Vector2.zero
    obj.Color = (props and props.Color) or Color3.new(1, 1, 1)
    obj.Thickness = (props and props.Thickness) or 1
    obj.Transparency = (props and props.Transparency) or 0
    if obj.ZIndex ~= nil then
        obj.ZIndex = (props and props.ZIndex) or 2
    end
    return obj
end

function DrawingUtil.circle(props)
    local D = getDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Circle")
    end)
    if not ok or not obj then
        return nil
    end
    obj.Visible = false
    obj.Filled = false
    obj.NumSides = 48
    obj.Radius = (props and props.Radius) or 80
    obj.Thickness = (props and props.Thickness) or 1.5
    obj.Color = (props and props.Color) or Color3.fromRGB(80, 180, 90)
    obj.Transparency = (props and props.Transparency) or 0.2
    obj.Position = Vector2.zero
    return obj
end

function DrawingUtil.square(props)
    local D = getDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Square")
    end)
    if not ok or not obj then
        return nil
    end
    obj.Visible = false
    obj.Filled = (props and props.Filled) == true
    obj.Thickness = (props and props.Thickness) or 1
    obj.Color = (props and props.Color) or Color3.new(1, 1, 1)
    obj.Transparency = (props and props.Transparency) or 0
    obj.Size = Vector2.new(0, 0)
    obj.Position = Vector2.zero
    if obj.ZIndex ~= nil then
        obj.ZIndex = (props and props.ZIndex) or 2
    end
    return obj
end

function DrawingUtil.destroy(obj)
    if not obj then
        return
    end
    pcall(function()
        obj.Visible = false
        if obj.Remove then
            obj:Remove()
        elseif obj.Destroy then
            obj:Destroy()
        end
    end)
end

function DrawingUtil.worldToScreen(camera, worldPos)
    if not camera then
        return nil, false
    end
    local v, onScreen = camera:WorldToViewportPoint(worldPos)
    if v.Z < 0 then
        return nil, false
    end
    return Vector2.new(v.X, v.Y), onScreen == true, v.Z
end

return DrawingUtil
]=],
	["Games/Dropzone/Core/FovRing.lua"] = [=[
-- Crosshair FOV ring: executor Drawing API or ScreenGui + UIStroke fallback.
local FovRing = {}
FovRing.__index = FovRing

function FovRing.new(app, guiName, defaultColor)
    return setmetatable({
        app = app,
        _guiName = guiName or "HiveLineFovRing",
        _defaultColor = defaultColor or Color3.fromRGB(90, 225, 115),
        _draw = nil,
        _gui = nil,
        _frame = nil,
        _stroke = nil,
        _mode = nil,
    }, FovRing)
end

function FovRing:_drawingUtil()
    if self.app.import then
        return self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return nil
end

function FovRing:_ensure()
    if self._mode then
        return true
    end
    local du = self:_drawingUtil()
    if du and du.available() then
        self._draw = du.circle({
            Radius = 80,
            Thickness = 3.2,
            Color = self._defaultColor,
            Transparency = 0,
        })
        if self._draw then
            if self._draw.Filled ~= nil then
                self._draw.Filled = false
            end
            self._mode = "drawing"
            return true
        end
    end
    self:_ensureGui()
    self._mode = self._frame and "gui" or nil
    return self._mode ~= nil
end

function FovRing:_ensureGui()
    if self._gui and self._gui.Parent then
        return
    end
    local lp = self.app.services.Players.LocalPlayer
    local pg = lp and lp:FindFirstChild("PlayerGui")
    if not pg then
        return
    end
    local old = pg:FindFirstChild(self._guiName)
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = self._guiName
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 220
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = pg

    local frame = Instance.new("Frame")
    frame.Name = "Ring"
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 3
    stroke.Color = self._defaultColor
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = frame

    self._gui = gui
    self._frame = frame
    self._stroke = stroke
end

function FovRing:update(camera, radius, color, visible)
    if not self:_ensure() then
        return
    end
    if not camera then
        self:hide()
        return
    end

    local vs = camera.ViewportSize
    local center = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    local r = math.max(10, tonumber(radius) or 80)

    if not visible then
        self:hide()
        return
    end

    if self._mode == "drawing" and self._draw then
        self._draw.Position = center
        self._draw.Radius = r
        self._draw.Color = color or self._defaultColor
        self._draw.Thickness = 3.2
        self._draw.Transparency = 0
        if self._draw.Filled ~= nil then
            self._draw.Filled = false
        end
        self._draw.Visible = true
        return
    end

    if self._frame and self._stroke then
        self._frame.Position = UDim2.fromOffset(center.X, center.Y)
        self._frame.Size = UDim2.fromOffset(r * 2, r * 2)
        self._stroke.Color = color or self._defaultColor
        self._stroke.Thickness = 3
        self._frame.Visible = true
    end
end

function FovRing:hide()
    if self._draw then
        self._draw.Visible = false
    end
    if self._frame then
        self._frame.Visible = false
    end
end

function FovRing:destroy()
    local du = self:_drawingUtil()
    if self._draw and du then
        du.destroy(self._draw)
    end
    self._draw = nil
    if self._gui then
        pcall(function()
            self._gui:Destroy()
        end)
    end
    self._gui = nil
    self._frame = nil
    self._stroke = nil
    self._mode = nil
end

return FovRing]=],
	["Games/Dropzone/Game/DropzoneApi.lua"] = [=[
local DropzoneApi = {}
DropzoneApi.__index = DropzoneApi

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

function DropzoneApi.new(services)
    local self = setmetatable({
        services = services,
        _lootSvc = nil,
        _itemConfig = nil,
        _itemInfo = nil,
        _itemIcon = nil,
        _lootByUid = {},
        _worldLoot = {}, -- uid -> {uid,itemId,pos,model} indexed once + streamed
        _metaCache = {}, -- itemId -> {name,icon,category}
        _lootConn = nil,
        _worldConns = {},
        _remotes = nil,
        _weaponResolved = false,
        _weaponStats = nil,
        _weaponConfig = nil,
        _ballisticsMod = nil,
        _ballisticCache = {},
        _gcWeapon = nil,
        _gcWeaponAt = 0,
        _ballisticsUtil = nil,
    }, DropzoneApi)
    self:_resolve()
    self:_hookLootSync()
    self:_hookWorldLoot()
    return self
end

function DropzoneApi:setBallisticsUtil(mod)
    self._ballisticsUtil = mod
end

function DropzoneApi:_resolve()
    local rs = self.services.ReplicatedStorage
    local baseInv = { "RELOCATED_MODULES", "Systems", "Gameplay", "InventorySystem", "SystemPackage" }
    local baseLoot = { "RELOCATED_MODULES", "Systems", "Gameplay", "LootSystem", "SystemPackage" }

    self._itemConfig = requirePath(rs, { baseInv[1], baseInv[2], baseInv[3], baseInv[4], baseInv[5], "ItemConfig" })
    self._itemInfo = requirePath(rs, { baseInv[1], baseInv[2], baseInv[3], baseInv[4], baseInv[5], "ItemInfo" })
    self._itemIcon = requirePath(rs, { baseInv[1], baseInv[2], baseInv[3], baseInv[4], baseInv[5], "ItemIcon" })
    self._lootSvc = requirePath(rs, { baseLoot[1], baseLoot[2], baseLoot[3], baseLoot[4], baseLoot[5], "LootClientService" })

    local rem = rs:FindFirstChild("RELOCATED_MODULES")
    rem = rem and rem:FindFirstChild("Utilities")
    rem = rem and rem:FindFirstChild("Net")
    rem = rem and rem:FindFirstChild("Remotes")
    self._remotes = rem
end

function DropzoneApi:remote(name)
    return self._remotes and self._remotes:FindFirstChild(name)
end

function DropzoneApi:_ingestLootEntry(entry)
    if type(entry) ~= "table" then
        return
    end
    local uid = entry.uid or entry.Uid or entry.UID
    local itemId = entry.itemId or entry.ItemId or entry.id
    local pos = entry.pos or entry.Pos or entry.position
    if type(uid) ~= "number" or type(itemId) ~= "string" then
        return
    end
    if typeof(pos) ~= "Vector3" then
        return
    end
    self._lootByUid[uid] = {
        uid = uid,
        itemId = itemId,
        pos = pos,
        weapon = entry.weapon,
        count = entry.count or entry.Count,
        dur = entry.dur or entry.Dur,
        model = entry.model,
    }
end

function DropzoneApi:_hookLootSync()
    local ev = self:remote("LootSync")
    if not ev or not ev.OnClientEvent then
        return
    end
    if self._lootConn then
        self._lootConn:Disconnect()
    end
    self._lootConn = ev.OnClientEvent:Connect(function(payload)
        -- Payloads vary: full table, list, or {op, entries}
        if type(payload) ~= "table" then
            return
        end
        if payload.uid and payload.itemId then
            self:_ingestLootEntry(payload)
            return
        end
        if payload.remove or payload.Remove then
            local uid = payload.uid or payload.Uid
            if type(uid) == "number" then
                self._lootByUid[uid] = nil
            end
            return
        end
        for _, entry in pairs(payload) do
            if type(entry) == "table" then
                if entry.remove then
                    local uid = entry.uid
                    if type(uid) == "number" then
                        self._lootByUid[uid] = nil
                    end
                else
                    self:_ingestLootEntry(entry)
                end
            end
        end
    end)
end

function DropzoneApi:_meta(itemId)
    if type(itemId) ~= "string" then
        return { name = tostring(itemId), icon = nil, category = "Other" }
    end
    local cached = self._metaCache[itemId]
    if cached then
        return cached
    end
    local name
    if self._itemConfig and type(self._itemConfig.displayName) == "function" then
        pcall(function()
            name = self._itemConfig.displayName(itemId)
        end)
    end
    if (not name or name == "") and self._itemInfo and type(self._itemInfo.name) == "function" then
        pcall(function()
            name = self._itemInfo.name(itemId)
        end)
    end
    local icon
    if self._itemInfo then
        for _, fnName in ipairs({ "lootArt", "artImage", "art", "lootFill" }) do
            local fn = self._itemInfo[fnName]
            if type(fn) == "function" then
                local art
                pcall(function()
                    art = fn(itemId)
                end)
                if type(art) == "string" and art ~= "" then
                    icon = art
                    break
                end
                if type(art) == "table" then
                    local img = art.Image or art.image or art.Id or art.id
                    if type(img) == "string" and img ~= "" then
                        icon = img
                        break
                    end
                end
            end
        end
    end
    cached = {
        name = (type(name) == "string" and name ~= "" and name) or itemId,
        icon = icon,
        category = self:categoryOf(itemId),
    }
    self._metaCache[itemId] = cached
    return cached
end

function DropzoneApi:displayName(itemId)
    return self:_meta(itemId).name
end

function DropzoneApi:itemIcon(itemId)
    return self:_meta(itemId).icon
end

local WEAPON_SLOTS = {
    Primary1 = true,
    Primary2 = true,
    Pistol = true,
    Melee = true,
    Weapon = true,
}

function DropzoneApi:normalizeCategory(cat, itemId)
    if type(cat) == "string" and cat ~= "" then
        if WEAPON_SLOTS[cat] then
            return "Weapon"
        end
        return cat
    end
    if self._itemConfig and type(self._itemConfig.isWeapon) == "function" then
        local isW
        pcall(function()
            isW = self._itemConfig.isWeapon(itemId)
        end)
        if isW then
            return "Weapon"
        end
    end
    return "Other"
end

function DropzoneApi:categoryOf(itemId)
    local cat
    if self._itemConfig and type(self._itemConfig.categoryOf) == "function" then
        pcall(function()
            cat = self._itemConfig.categoryOf(itemId)
        end)
    end
    return self:normalizeCategory(cat, itemId)
end

function DropzoneApi:_trackWorldInst(inst)
    if not inst or not (inst:IsA("BasePart") or inst:IsA("Model")) then
        return
    end
    local uid = inst:GetAttribute("LootUid")
    if type(uid) ~= "number" then
        return
    end
    local itemId = inst:GetAttribute("ItemId") or inst:GetAttribute("itemId")
    if type(itemId) ~= "string" then
        if inst.Parent then
            itemId = inst.Parent:GetAttribute("ItemId") or inst.Parent.Name
        end
        if type(itemId) ~= "string" then
            itemId = tostring(inst.Name)
        end
    end
    local pos
    if inst:IsA("BasePart") then
        pos = inst.Position
    else
        local part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        pos = part and part.Position
    end
    if typeof(pos) ~= "Vector3" then
        return
    end
    self._worldLoot[uid] = {
        uid = uid,
        itemId = itemId,
        pos = pos,
        model = inst,
    }
end

function DropzoneApi:refreshWorldLootIndex()
    local ws = self.services.Workspace
    for _, inst in ipairs(ws:GetDescendants()) do
        self:_trackWorldInst(inst)
    end
    for uid, entry in pairs(self._worldLoot) do
        local model = entry.model
        if not model or not model.Parent then
            self._worldLoot[uid] = nil
        elseif model:IsA("BasePart") then
            entry.pos = model.Position
        elseif model:IsA("Model") then
            local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
            if part then
                entry.pos = part.Position
            else
                self._worldLoot[uid] = nil
            end
        end
    end
end

function DropzoneApi:_hookWorldLoot()
    local ws = self.services.Workspace
    -- One-time index (avoid per-frame GetDescendants)
    for _, inst in ipairs(ws:GetDescendants()) do
        self:_trackWorldInst(inst)
    end
    self._worldConns[#self._worldConns + 1] = ws.DescendantAdded:Connect(function(inst)
        self:_trackWorldInst(inst)
        if inst:IsA("BasePart") or inst:IsA("Model") then
            pcall(function()
                inst:GetAttributeChangedSignal("LootUid"):Connect(function()
                    self:_trackWorldInst(inst)
                end)
            end)
        end
    end)
    self._worldConns[#self._worldConns + 1] = ws.DescendantRemoving:Connect(function(inst)
        local uid = inst:GetAttribute("LootUid")
        if type(uid) == "number" then
            local cur = self._worldLoot[uid]
            if cur and cur.model == inst then
                self._worldLoot[uid] = nil
            end
        end
    end)
end

function DropzoneApi:collectLoot(origin, maxDistance)
    local out = {}
    local seen = {}
    maxDistance = maxDistance or 250
    local maxDistSq = maxDistance * maxDistance

    local function push(uid, itemId, pos, model)
        if seen[uid] or type(uid) ~= "number" then
            return
        end
        if typeof(pos) ~= "Vector3" or not origin then
            return
        end
        local d = origin - pos
        local distSq = d.X * d.X + d.Y * d.Y + d.Z * d.Z
        if distSq > maxDistSq then
            return
        end
        seen[uid] = true
        local meta = self:_meta(itemId)
        out[#out + 1] = {
            uid = uid,
            itemId = itemId,
            pos = pos,
            model = model,
            distance = math.sqrt(distSq),
            name = meta.name,
            icon = meta.icon,
            category = meta.category,
        }
    end

    for uid, entry in pairs(self._lootByUid) do
        local pos = entry.pos
        if entry.model and entry.model.Parent and entry.model:IsA("BasePart") then
            pos = entry.model.Position
        end
        push(uid, entry.itemId, pos, entry.model)
    end

    if self._lootSvc and type(self._lootSvc.getNearby) == "function" then
        local nearby
        pcall(function()
            nearby = self._lootSvc.getNearby()
        end)
        if type(nearby) == "table" then
            for _, entry in pairs(nearby) do
                if type(entry) == "table" then
                    local uid = entry.uid or entry.Uid
                    local itemId = entry.itemId or entry.ItemId
                    local pos = entry.pos or entry.Pos
                    push(uid, itemId, pos, entry.model)
                    if type(uid) == "number" then
                        self:_ingestLootEntry(entry)
                    end
                end
            end
        end
    end

    for uid, entry in pairs(self._worldLoot) do
        local pos = entry.pos
        local model = entry.model
        if model and model.Parent then
            if model:IsA("BasePart") then
                pos = model.Position
            elseif model:IsA("Model") then
                local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    pos = part.Position
                end
            end
        else
            self._worldLoot[uid] = nil
        end
        push(uid, entry.itemId, pos, model)
    end

    table.sort(out, function(a, b)
        return a.distance < b.distance
    end)
    return out
end

function DropzoneApi:liveFolder()
    return self.services.Workspace:FindFirstChild("Live")
end

function DropzoneApi:_ballistics()
    return self._ballisticsUtil
end

function DropzoneApi:_resolveWeaponModules()
    if self._weaponResolved then
        return
    end
    self._weaponResolved = true
    local rs = self.services.ReplicatedStorage
    local base = { "RELOCATED_MODULES", "Systems", "Gameplay", "WeaponSystem", "SystemPackage" }
    self._weaponStats = requirePath(rs, { base[1], base[2], base[3], base[4], base[5], "WeaponStats" })
    self._weaponConfig = requirePath(rs, { base[1], base[2], base[3], base[4], base[5], "WeaponConfig" })
    self._ballisticsMod = requirePath(rs, { base[1], base[2], base[3], base[4], base[5], "Ballistics" })
end

function DropzoneApi:getEquippedWeaponId()
    local lp = self.services.Players.LocalPlayer
    local live = self:liveFolder()
    if live and lp then
        local me = live:FindFirstChild(lp.Name)
        local eq = me and me:GetAttribute("Equipped")
        if type(eq) == "string" and eq ~= "" then
            return eq
        end
    end
    local cam = self.services.Workspace.CurrentCamera
    local vm = cam and cam:FindFirstChild("Viewmodel")
    if vm then
        for _, c in ipairs(vm:GetChildren()) do
            if c:IsA("Model") and c.Name ~= "FPHands" then
                return c.Name
            end
        end
    end
    return nil
end

function DropzoneApi:_gcWeaponProfile()
    if type(getgc) ~= "function" then
        return nil
    end
    local now = tick()
    if self._gcWeapon and now - (self._gcWeaponAt or 0) < 1.5 then
        return self._gcWeapon
    end
    local best
    pcall(function()
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                local wid = rawget(obj, "weaponId") or rawget(obj, "itemId") or rawget(obj, "WeaponId")
                local spd = rawget(obj, "muzzleVelocity")
                    or rawget(obj, "bulletVelocity")
                    or rawget(obj, "bulletSpeed")
                    or rawget(obj, "velocity")
                local grav = rawget(obj, "bulletGravity") or rawget(obj, "gravity") or rawget(obj, "bulletDrop")
                if type(spd) == "number" and (type(wid) == "string" or grav) then
                    best = { weaponId = wid, speed = spd, gravity = grav }
                    break
                end
            end
        end
    end)
    self._gcWeapon = best
    self._gcWeaponAt = now
    return best
end

function DropzoneApi:getWeaponProfile(weaponId)
    weaponId = weaponId or self:getEquippedWeaponId()
    if weaponId and self._ballisticCache[weaponId] then
        return self._ballisticCache[weaponId]
    end
    self:_resolveWeaponModules()
    local util = self:_ballistics()
    local wsGrav = self.services.Workspace.Gravity
    local profile

    if util and util.profileFromStats then
        profile = util.profileFromStats(self._weaponStats, weaponId, wsGrav)
    else
        profile = { weaponId = weaponId, speed = 1200, gravity = wsGrav }
    end

    if self._weaponConfig and weaponId and type(self._weaponConfig[weaponId]) == "table" then
        local raw = self._weaponConfig[weaponId]
        if util then
            local extra = util.profileFromStats({ get = function()
                return raw
            end }, weaponId, wsGrav)
            if extra.speed then
                profile.speed = extra.speed
            end
            if extra.gravity then
                profile.gravity = extra.gravity
            end
        end
    end

    local gc = self:_gcWeaponProfile()
    if gc then
        if (not weaponId or gc.weaponId == nil or gc.weaponId == weaponId) and type(gc.speed) == "number" then
            profile.speed = gc.speed
        end
        if type(gc.gravity) == "number" and util then
            profile.gravity = util.normalizeGravity(gc.gravity, wsGrav)
        end
        if not weaponId and type(gc.weaponId) == "string" then
            profile.weaponId = gc.weaponId
        end
    end

    local key = profile.weaponId or weaponId or "_default"
    self._ballisticCache[key] = profile
    return profile
end

function DropzoneApi:muzzleOrigin(camera)
    if not camera then
        return nil
    end
    local vm = camera:FindFirstChild("Viewmodel")
    if vm then
        for _, d in ipairs(vm:GetDescendants()) do
            if d.Name == "Muzzle" and d:IsA("Attachment") then
                return d.WorldPosition
            end
        end
    end
    return camera.CFrame.Position
end

function DropzoneApi:predictAimPoint(origin, targetPos, targetVel, weaponId)
    if typeof(origin) ~= "Vector3" or typeof(targetPos) ~= "Vector3" then
        return targetPos
    end
    targetVel = typeof(targetVel) == "Vector3" and targetVel or Vector3.zero
    local profile = self:getWeaponProfile(weaponId)
    local util = self:_ballistics()
    if not util then
        return targetPos
    end

    self:_resolveWeaponModules()
    local fromGame = util.tryGameSolver(
        self._ballisticsMod,
        origin,
        targetPos,
        targetVel,
        profile.weaponId or weaponId,
        profile.speed,
        profile.gravity
    )
    if typeof(fromGame) == "Vector3" then
        return fromGame
    end

    return util.solveAim(origin, targetPos, targetVel, profile.speed, profile.gravity, 16)
end

function DropzoneApi:disconnect()
    if self._lootConn then
        self._lootConn:Disconnect()
        self._lootConn = nil
    end
    for _, c in ipairs(self._worldConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._worldConns = {}
end

return DropzoneApi
]=],
	["Games/Dropzone/Game/Ballistics.lua"] = [=[
local Ballistics = {}

local SPEED_KEYS = {
    "bulletVelocity",
    "BulletVelocity",
    "muzzleVelocity",
    "MuzzleVelocity",
    "bulletSpeed",
    "BulletSpeed",
    "velocity",
    "Velocity",
    "speed",
    "Speed",
    "muzzleSpeed",
    "MuzzleSpeed",
}

local GRAV_KEYS = {
    "bulletGravity",
    "BulletGravity",
    "gravity",
    "Gravity",
    "bulletDrop",
    "BulletDrop",
    "drop",
    "Drop",
    "gravityAccel",
    "GravityAccel",
}

local function pickNumber(tbl, keys)
    if type(tbl) ~= "table" then
        return nil
    end
    for _, k in ipairs(keys) do
        local v = tbl[k]
        if type(v) == "number" and v ~= 0 then
            return v
        end
    end
    return nil
end

function Ballistics.normalizeGravity(g, wsGravity)
    wsGravity = wsGravity or workspace.Gravity
    if type(g) ~= "number" then
        return wsGravity
    end
    local mag = math.abs(g)
    if mag <= 0 then
        return wsGravity
    end
    -- Small values are usually multipliers of workspace gravity.
    if mag < 50 then
        return mag * wsGravity
    end
    return mag
end

function Ballistics.solveAim(origin, targetPos, targetVel, speed, gravityMag, iterations)
    if typeof(origin) ~= "Vector3" or typeof(targetPos) ~= "Vector3" then
        return targetPos
    end
    targetVel = typeof(targetVel) == "Vector3" and targetVel or Vector3.zero
    speed = math.max(tonumber(speed) or 1000, 50)
    gravityMag = math.max(Ballistics.normalizeGravity(gravityMag), 0)
    iterations = iterations or 14

    local g = Vector3.new(0, -gravityMag, 0)
    local aim = targetPos
    local t = 0.15

    for _ = 1, iterations do
        local future = targetPos + targetVel * t
        local flat = Vector3.new(future.X - origin.X, 0, future.Z - origin.Z)
        local horiz = flat.Magnitude
        t = math.max(horiz / speed, 0.02)
        future = targetPos + targetVel * t
        local neededVel = (future - origin - 0.5 * g * t * t)
        local needSpeed = neededVel.Magnitude
        if needSpeed > 1e-3 then
            t = needSpeed / speed
            future = targetPos + targetVel * t
            neededVel = future - origin - 0.5 * g * t * t
            if neededVel.Magnitude > 1e-3 then
                aim = origin + neededVel
            else
                aim = future
            end
        else
            aim = future
        end
    end

    return aim
end

function Ballistics.tryGameSolver(mod, origin, targetPos, targetVel, weaponId, speed, gravityMag)
    if type(mod) ~= "table" then
        return nil
    end
    local names = {
        "getAimPosition",
        "getAimPoint",
        "aimPoint",
        "aimPosition",
        "predict",
        "solve",
        "lead",
        "computeAim",
    }
    for _, name in ipairs(names) do
        local fn = mod[name]
        if type(fn) == "function" then
            local ok, res = pcall(fn, origin, targetPos, targetVel, weaponId)
            if ok and typeof(res) == "Vector3" then
                return res
            end
            ok, res = pcall(fn, origin, targetPos, weaponId)
            if ok and typeof(res) == "Vector3" then
                return res
            end
            ok, res = pcall(fn, origin, targetPos, targetVel, speed, gravityMag)
            if ok and typeof(res) == "Vector3" then
                return res
            end
        end
    end
    return nil
end

function Ballistics.profileFromStats(statsMod, weaponId, wsGravity)
    local speed = 1200
    local gravityMag = wsGravity or workspace.Gravity

    if type(statsMod) ~= "table" or type(weaponId) ~= "string" or weaponId == "" then
        return { weaponId = weaponId, speed = speed, gravity = gravityMag }
    end

    local raw
    if type(statsMod.get) == "function" then
        pcall(function()
            raw = statsMod.get(weaponId)
        end)
    end
    if not raw and type(statsMod.stats) == "function" then
        pcall(function()
            raw = statsMod.stats(weaponId)
        end)
    end
    if not raw and type(statsMod.forWeapon) == "function" then
        pcall(function()
            raw = statsMod.forWeapon(weaponId)
        end)
    end
    if not raw and type(statsMod[weaponId]) == "table" then
        raw = statsMod[weaponId]
    end
    if type(raw) == "table" then
        local s = pickNumber(raw, SPEED_KEYS)
        if s then
            speed = s
        end
        local g = pickNumber(raw, GRAV_KEYS)
        if g then
            gravityMag = Ballistics.normalizeGravity(g, wsGravity)
        end
    end

    return {
        weaponId = weaponId,
        speed = speed,
        gravity = gravityMag,
    }
end

return Ballistics]=],
	["Games/Dropzone/Features/LootEsp.lua"] = [=[
local LootEsp = {}
LootEsp.__index = LootEsp

local FOLDER_NAME = "HiveLineDzLootEsp"

function LootEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
        _folder = nil,
        _labels = {},
    }, LootEsp)
end

function LootEsp:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function LootEsp:_ensureFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return nil
    end
    local old = pg:FindFirstChild(FOLDER_NAME)
    if old then
        old:Destroy()
    end
    local folder = Instance.new("Folder")
    folder.Name = FOLDER_NAME
    folder.Parent = pg
    self._folder = folder
    return folder
end

function LootEsp:_makeBillboard()
    local bb = Instance.new("BillboardGui")
    bb.Name = "LootTag"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(140, 36)
    bb.StudsOffset = Vector3.new(0, 2.2, 0)
    bb.MaxDistance = 2000

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Size = UDim2.fromScale(1, 1)
    root.Parent = bb

    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Position = UDim2.fromOffset(0, 4)
    icon.Size = UDim2.fromOffset(28, 28)
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Parent = root

    local name = Instance.new("TextLabel")
    name.Name = "Title"
    name.BackgroundTransparency = 1
    name.Position = UDim2.fromOffset(32, 2)
    name.Size = UDim2.new(1, -32, 0, 18)
    name.Font = Enum.Font.GothamBold
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextColor3 = Color3.fromRGB(255, 255, 255)
    name.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    name.TextStrokeTransparency = 0.35
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.Text = ""
    name.Parent = root

    local dist = Instance.new("TextLabel")
    dist.Name = "Dist"
    dist.BackgroundTransparency = 1
    dist.Position = UDim2.fromOffset(32, 18)
    dist.Size = UDim2.new(1, -32, 0, 14)
    dist.Font = Enum.Font.Gotham
    dist.TextSize = 11
    dist.TextXAlignment = Enum.TextXAlignment.Left
    dist.TextColor3 = Color3.fromRGB(200, 210, 220)
    dist.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    dist.TextStrokeTransparency = 0.4
    dist.Text = ""
    dist.Parent = root

    return bb
end

function LootEsp:_clear()
    for _, bb in pairs(self._labels) do
        pcall(function()
            bb:Destroy()
        end)
    end
    self._labels = {}
end

function LootEsp:_anchorPart(entry)
    if entry.model then
        if entry.model:IsA("BasePart") then
            return entry.model
        end
        if entry.model:IsA("Model") then
            return entry.model.PrimaryPart or entry.model:FindFirstChildWhichIsA("BasePart", true)
        end
    end
    return nil
end

function LootEsp:_refreshSec()
    local cfg = self.app.config.lootEsp or {}
    local sec = tonumber(cfg.refreshSec)
    if sec then
        return math.clamp(sec, 1, 30)
    end
    -- legacy saves used refreshHz; treat small values as seconds (old code treated them as Hz)
    local hz = tonumber(cfg.refreshHz)
    if hz and hz >= 1 and hz <= 30 then
        return hz
    end
    return 3
end

function LootEsp:_tick()
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.lootEsp
    if not cfg or not cfg.enabled then
        self:_clear()
        return
    end
    local api = self.app.gameApi
    if api and api.refreshWorldLootIndex then
        pcall(function()
            api:refreshWorldLootIndex()
        end)
    end
    local folder = self:_ensureFolder()
    if not folder then
        return
    end
    local root = self.app.player:root()
    if not root then
        return
    end
    if not api then
        return
    end

    local loot = api:collectLoot(root.Position, cfg.maxDistance or 250)
    local maxLabels = cfg.maxLabels or 80
    local cats = cfg.categories
    local used = {}
    local shown = 0

    for i = 1, #loot do
        if shown >= maxLabels then
            break
        end
        local entry = loot[i]
        local cat = entry.category or "Other"
        if not (cats and cats[cat] == false) then
            shown += 1
            local key = entry.uid
            used[key] = true
            local bb = self._labels[key]
            if not bb or not bb.Parent then
                bb = self:_makeBillboard()
                bb.Parent = folder
                self._labels[key] = bb
            end
            local part = self:_anchorPart(entry)
            if part then
                bb.Adornee = part
            else
                if not bb:FindFirstChild("Anchor") then
                    local anchor = Instance.new("Part")
                    anchor.Name = "Anchor"
                    anchor.Anchored = true
                    anchor.CanCollide = false
                    anchor.CanQuery = false
                    anchor.CanTouch = false
                    anchor.Transparency = 1
                    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
                    anchor.Parent = folder
                    bb.Adornee = anchor
                end
                local anchor = bb.Adornee
                if anchor and anchor:IsA("BasePart") then
                    anchor.CFrame = CFrame.new(entry.pos)
                end
            end
            bb.Enabled = true
            local rootFrame = bb:FindFirstChild("Root")
            if not rootFrame then
                return
            end
            local nameLbl = rootFrame:FindFirstChild("Title")
            local distLbl = rootFrame:FindFirstChild("Dist")
            local icon = rootFrame:FindFirstChild("Icon")
            if nameLbl then
                if cfg.showName ~= false then
                    nameLbl.Text = entry.name or entry.itemId
                    nameLbl.Visible = true
                else
                    nameLbl.Visible = false
                end
            end
            if distLbl then
                if cfg.showDistance ~= false then
                    distLbl.Text = string.format("%dm · %s", math.floor(entry.distance + 0.5), tostring(entry.category or entry.itemId))
                    distLbl.Visible = true
                else
                    distLbl.Visible = false
                end
            end
            if icon then
                if cfg.showIcon ~= false and entry.icon then
                    icon.Image = entry.icon
                    icon.Visible = true
                    if nameLbl then
                        nameLbl.Position = UDim2.fromOffset(36, 2)
                    end
                    if distLbl then
                        distLbl.Position = UDim2.fromOffset(36, 18)
                    end
            else
                icon.Visible = false
                if nameLbl then
                    nameLbl.Position = UDim2.fromOffset(0, 2)
                end
                if distLbl then
                    distLbl.Position = UDim2.fromOffset(0, 18)
                end
            end
            end
        end
    end

    for key, bb in pairs(self._labels) do
        if not used[key] then
            pcall(function()
                local a = bb.Adornee
                if a and a.Parent == folder then
                    a:Destroy()
                end
                bb:Destroy()
            end)
            self._labels[key] = nil
        end
    end
end

function LootEsp:start()
    self:stop()
    self._acc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        if not self:_alive() then
            return
        end
        local interval = self:_refreshSec()
        self._acc += dt
        if self._acc < interval then
            return
        end
        self._acc = 0
        local ok, err = pcall(function()
            self:_tick()
        end)
        if not ok then
            local msg = tostring(err)
            if msg:find("memory", 1, true) then
                if self._conn then
                    self._conn:Disconnect()
                    self._conn = nil
                end
                warn("[HiveLine/Dropzone] LootEsp paused (low memory)")
                return
            end
            local t = os.clock()
            if not self._warnAt or t - self._warnAt > 3 then
                self._warnAt = t
                warn("[HiveLine/Dropzone] LootEsp", err)
            end
        end
    end)
end

function LootEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_clear()
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
end

return LootEsp
]=],
	["Games/Dropzone/Features/PlayerEsp.lua"] = [=[
local PlayerEsp = {}
PlayerEsp.__index = PlayerEsp

local FOLDER_NAME = "HiveLineDzPlayerEsp"

local BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

local COLOR_PRESETS = {
    White = Color3.fromRGB(255, 255, 255),
    Red = Color3.fromRGB(255, 70, 70),
    Orange = Color3.fromRGB(255, 160, 60),
    Yellow = Color3.fromRGB(255, 220, 80),
    Green = Color3.fromRGB(80, 220, 120),
    Cyan = Color3.fromRGB(80, 210, 255),
    Magenta = Color3.fromRGB(255, 90, 200),
    Purple = Color3.fromRGB(170, 110, 255),
}

function PlayerEsp.new(app)
    local DrawingUtil = app.import and app.import("Games/Dropzone/Core/DrawingUtil.lua")
    return setmetatable({
        app = app,
        DrawingUtil = DrawingUtil,
        _conn = nil,
        _folder = nil,
        _labels = {},
        _chams = {},
        _chamsByKey = {},
        _draw = {},
        _myTeam = nil,
        _extraConns = {},
    }, PlayerEsp)
end

function PlayerEsp:_modelRoot(model)
    if not model then
        return nil
    end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then
        return hrp
    end
    local head = model:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        return head
    end
    if model.PrimaryPart and model.PrimaryPart:IsA("BasePart") then
        return model.PrimaryPart
    end
    return model:FindFirstChildWhichIsA("BasePart", true)
end

function PlayerEsp:_liveFolder()
    local ws = self.app.services.Workspace
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    return live or ws:FindFirstChild("Live")
end

function PlayerEsp:_modelKey(model)
    if not model then
        return nil
    end
    local uid = model:GetAttribute("UserId")
    if type(uid) == "number" then
        return "u:" .. tostring(uid)
    end
    return "n:" .. model.Name
end

function PlayerEsp:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function PlayerEsp:_du()
    if self.DrawingUtil then
        return self.DrawingUtil
    end
    if self.app.import then
        self.DrawingUtil = self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return self.DrawingUtil
end

function PlayerEsp:_ensureFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return nil
    end
    local old = pg:FindFirstChild(FOLDER_NAME)
    if old then
        old:Destroy()
    end
    local folder = Instance.new("Folder")
    folder.Name = FOLDER_NAME
    folder.Parent = pg
    self._folder = folder
    return folder
end

function PlayerEsp:_makeBillboard()
    local bb = Instance.new("BillboardGui")
    bb.Name = "PlayerTag"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(180, 40)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.MaxDistance = 4000

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Size = UDim2.fromScale(1, 1)
    root.Parent = bb

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(0, 0)
    title.Size = UDim2.new(1, 0, 0, 18)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Center
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    title.TextStrokeTransparency = 0.35
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = root

    local info = Instance.new("TextLabel")
    info.Name = "Info"
    info.BackgroundTransparency = 1
    info.Position = UDim2.fromOffset(0, 18)
    info.Size = UDim2.new(1, 0, 0, 16)
    info.Font = Enum.Font.Gotham
    info.TextSize = 11
    info.TextXAlignment = Enum.TextXAlignment.Center
    info.TextColor3 = Color3.fromRGB(210, 220, 230)
    info.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    info.TextStrokeTransparency = 0.4
    info.TextTruncate = Enum.TextTruncate.AtEnd
    info.Parent = root

    return bb
end

function PlayerEsp:_teamColor(teamId)
    if teamId == nil then
        return Color3.fromRGB(255, 255, 255)
    end
    local n = tonumber(teamId) or 0
    return Color3.fromHSV((n * 0.17) % 1, 0.65, 1)
end

function PlayerEsp:_resolveColor(cfg, teamId)
    if cfg.teamColor ~= false then
        return self:_teamColor(teamId)
    end
    return COLOR_PRESETS[cfg.colorPreset] or COLOR_PRESETS.White
end

function PlayerEsp:_drawAlpha(cfg)
    local t = tonumber(cfg.drawTransparency) or 0
    return math.clamp(t / 100, 0, 0.95)
end

function PlayerEsp:_refreshSec()
    local cfg = self.app.config.playerEsp or {}
    local sec = tonumber(cfg.refreshSec)
    if sec then
        return math.clamp(sec, 1, 30)
    end
    return 3
end

function PlayerEsp:_chamsOnlyMode(cfg)
    if not cfg or cfg.chams ~= true then
        return false
    end
    local tagsOn = cfg.showTags ~= false
        and (
            cfg.showName ~= false
            or cfg.showDistance ~= false
            or cfg.showHealth ~= false
            or cfg.showWeapon ~= false
            or cfg.showTeam ~= false
        )
    return not tagsOn and not cfg.skeleton and not cfg.box and not cfg.tracers and not cfg.healthBar
end

function PlayerEsp:_collectModels(localPlayer)
    local out = {}
    local seenInst = {}
    local seenKey = {}
    local live = self:_liveFolder()
    local Players = self.app.services.Players

    local function add(m)
        if not m or not m:IsA("Model") then
            return
        end
        if seenInst[m] then
            return
        end
        if localPlayer and (m.Name == localPlayer.Name or m:GetAttribute("UserId") == localPlayer.UserId) then
            return
        end
        local key = self:_modelKey(m)
        if key and seenKey[key] then
            return
        end
        seenInst[m] = true
        if key then
            seenKey[key] = m
        end
        out[#out + 1] = m
    end

    local byUserId = {}
    if live then
        for _, c in ipairs(live:GetChildren()) do
            if c:IsA("Model") then
                add(c)
                local uid = c:GetAttribute("UserId")
                if type(uid) == "number" then
                    byUserId[uid] = c
                end
            end
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= localPlayer then
            local fromLive = byUserId[plr.UserId]
            if not fromLive and live then
                fromLive = live:FindFirstChild(plr.Name)
            end
            if fromLive and fromLive:IsA("Model") then
                add(fromLive)
            end
            if plr.Character then
                add(plr.Character)
            end
        end
    end

    return out
end

function PlayerEsp:_chamEligible(model, cfg, localPlayer, myTeam)
    if not model or not model:IsA("Model") then
        return nil, true
    end
    if localPlayer and (model.Name == localPlayer.Name or model:GetAttribute("UserId") == localPlayer.UserId) then
        return nil, true
    end
    local hrp = self:_modelRoot(model)
    if not hrp then
        return nil, true
    end
    local isBot = model:GetAttribute("IsBot") == true
    if isBot and cfg.showBots == false then
        return nil, true
    end
    local teamId = model:GetAttribute("TeamId")
    if cfg.hideTeammates == true and myTeam ~= nil and teamId ~= nil and teamId == myTeam then
        return nil, true
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        return nil, true
    end
    return hrp, false
end

function PlayerEsp:_sortModelsByDistance(models, origin)
    if typeof(origin) ~= "Vector3" then
        return models
    end
    table.sort(models, function(a, b)
        local pa = self:_modelRoot(a)
        local pb = self:_modelRoot(b)
        if not pa then
            return false
        end
        if not pb then
            return true
        end
        return (pa.Position - origin).Magnitude < (pb.Position - origin).Magnitude
    end)
    return models
end

function PlayerEsp:_myTeamId()
    local lp = self.app.services.Players.LocalPlayer
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if not lp or not live then
        return nil
    end
    local me = live:FindFirstChild(lp.Name)
    if me then
        return me:GetAttribute("TeamId")
    end
    return nil
end

function PlayerEsp:_ensureDrawPack(model, color, cfg)
    local du = self:_du()
    local pack = self._draw[model]
    if not pack then
        pack = { skeleton = {}, box = {}, tracer = nil, hpBg = nil, hpFill = nil }
        self._draw[model] = pack
    end
    if not du or not du.available() then
        return pack
    end
    local alpha = self:_drawAlpha(cfg)
    if cfg.skeleton then
        while #pack.skeleton < #BONES do
            local line = du.line({ Thickness = cfg.skeletonThickness or 1.5, Color = color, Transparency = alpha })
            if not line then
                break
            end
            pack.skeleton[#pack.skeleton + 1] = line
        end
    end
    local boxNeed = (cfg.boxStyle == "Corners") and 8 or 4
    if cfg.box then
        while #pack.box < boxNeed do
            local line = du.line({ Thickness = cfg.boxThickness or 1.5, Color = color, Transparency = alpha })
            if not line then
                break
            end
            pack.box[#pack.box + 1] = line
        end
    end
    if cfg.tracers and not pack.tracer then
        pack.tracer = du.line({ Thickness = cfg.tracerThickness or 1.2, Color = color, Transparency = alpha })
    end
    if cfg.healthBar then
        if not pack.hpBg then
            pack.hpBg = du.square({ Filled = true, Color = Color3.fromRGB(20, 20, 24), Transparency = 0.25 })
        end
        if not pack.hpFill then
            pack.hpFill = du.square({ Filled = true, Color = Color3.fromRGB(80, 220, 120), Transparency = 0.05 })
        end
    end
    return pack
end

function PlayerEsp:_hideDraw(pack)
    if not pack then
        return
    end
    for _, line in ipairs(pack.skeleton) do
        line.Visible = false
    end
    for _, line in ipairs(pack.box) do
        line.Visible = false
    end
    if pack.tracer then
        pack.tracer.Visible = false
    end
    if pack.hpBg then
        pack.hpBg.Visible = false
    end
    if pack.hpFill then
        pack.hpFill.Visible = false
    end
end

function PlayerEsp:_destroyDraw(model)
    local pack = self._draw[model]
    if not pack then
        return
    end
    local du = self:_du()
    local function kill(obj)
        if du then
            du.destroy(obj)
        end
    end
    for _, line in ipairs(pack.skeleton) do
        kill(line)
    end
    for _, line in ipairs(pack.box) do
        kill(line)
    end
    kill(pack.tracer)
    kill(pack.hpBg)
    kill(pack.hpFill)
    self._draw[model] = nil
end

function PlayerEsp:_updateSkeleton(model, pack, camera, color, thickness, alpha)
    local du = self:_du()
    if not du then
        return
    end
    local si = 0
    for _, pair in ipairs(BONES) do
        local a = model:FindFirstChild(pair[1])
        local b = model:FindFirstChild(pair[2])
        if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
            si += 1
            local line = pack.skeleton[si]
            if line then
                local p1, o1 = du.worldToScreen(camera, a.Position)
                local p2, o2 = du.worldToScreen(camera, b.Position)
                if p1 and p2 and (o1 or o2) then
                    line.From = p1
                    line.To = p2
                    line.Color = color
                    line.Thickness = thickness or 1.5
                    line.Transparency = alpha or 0
                    line.Visible = true
                else
                    line.Visible = false
                end
            end
        end
    end
    for i = si + 1, #pack.skeleton do
        pack.skeleton[i].Visible = false
    end
end

function PlayerEsp:_boxCornersWorld(model, camera)
    local hrp = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild("Head")
    local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
    if not hrp then
        return nil
    end
    local top = (head and head.Position) or (hrp.Position + Vector3.new(0, 2.2, 0))
    local bottom = hrp.Position - Vector3.new(0, 2.5, 0)
    if torso then
        bottom = Vector3.new(hrp.Position.X, math.min(hrp.Position.Y, torso.Position.Y) - 2.2, hrp.Position.Z)
    end
    local mid = (top + bottom) * 0.5
    local height = math.max((top - bottom).Magnitude, 3)
    local width = height * 0.45
    local right = camera.CFrame.RightVector * (width * 0.5)
    return {
        mid + Vector3.new(0, height * 0.5, 0) - right,
        mid + Vector3.new(0, height * 0.5, 0) + right,
        mid - Vector3.new(0, height * 0.5, 0) + right,
        mid - Vector3.new(0, height * 0.5, 0) - right,
    }, height, width
end

function PlayerEsp:_updateBox(model, pack, camera, color, thickness, alpha, style)
    local du = self:_du()
    if not du then
        return
    end
    local corners = self:_boxCornersWorld(model, camera)
    if not corners then
        for _, line in ipairs(pack.box) do
            line.Visible = false
        end
        return
    end
    local pts = {}
    local any = false
    for i = 1, 4 do
        local p, on = du.worldToScreen(camera, corners[i])
        pts[i] = p
        if p and on then
            any = true
        end
    end
    if not any then
        for _, line in ipairs(pack.box) do
            line.Visible = false
        end
        return
    end

    local function setLine(line, a, b)
        if line and a and b then
            line.From = a
            line.To = b
            line.Color = color
            line.Thickness = thickness or 1.5
            line.Transparency = alpha or 0
            line.Visible = true
        elseif line then
            line.Visible = false
        end
    end

    if style == "Corners" then
        -- 8 short corner segments
        local function lerp(a, b, t)
            return a and b and (a + (b - a) * t) or nil
        end
        local segs = {
            { pts[1], lerp(pts[1], pts[2], 0.28) },
            { pts[1], lerp(pts[1], pts[4], 0.28) },
            { pts[2], lerp(pts[2], pts[1], 0.28) },
            { pts[2], lerp(pts[2], pts[3], 0.28) },
            { pts[3], lerp(pts[3], pts[2], 0.28) },
            { pts[3], lerp(pts[3], pts[4], 0.28) },
            { pts[4], lerp(pts[4], pts[3], 0.28) },
            { pts[4], lerp(pts[4], pts[1], 0.28) },
        }
        for i = 1, 8 do
            setLine(pack.box[i], segs[i][1], segs[i][2])
        end
        for i = 9, #pack.box do
            pack.box[i].Visible = false
        end
    else
        local edges = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 } }
        for i, e in ipairs(edges) do
            setLine(pack.box[i], pts[e[1]], pts[e[2]])
        end
        for i = 5, #pack.box do
            pack.box[i].Visible = false
        end
    end
    return pts
end

function PlayerEsp:_updateTracer(pack, camera, cfg, color, alpha, targetPos)
    if not pack.tracer then
        return
    end
    local du = self:_du()
    if not du then
        return
    end
    local screen, on = du.worldToScreen(camera, targetPos)
    if not screen or not on then
        pack.tracer.Visible = false
        return
    end
    local vs = camera.ViewportSize
    local from
    local mode = cfg.tracerFrom or "Bottom"
    if mode == "Center" then
        from = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    elseif mode == "Top" then
        from = Vector2.new(vs.X * 0.5, 8)
    else
        from = Vector2.new(vs.X * 0.5, vs.Y - 4)
    end
    pack.tracer.From = from
    pack.tracer.To = screen
    pack.tracer.Color = color
    pack.tracer.Thickness = cfg.tracerThickness or 1.2
    pack.tracer.Transparency = alpha or 0
    pack.tracer.Visible = true
end

function PlayerEsp:_updateHealthBar(pack, pts, hum)
    if not pack.hpBg or not pack.hpFill or not pts or not pts[1] or not pts[2] or not pts[3] or not pts[4] then
        if pack.hpBg then
            pack.hpBg.Visible = false
        end
        if pack.hpFill then
            pack.hpFill.Visible = false
        end
        return
    end
    local left = math.min(pts[1].X, pts[4].X)
    local top = math.min(pts[1].Y, pts[2].Y)
    local bottom = math.max(pts[3].Y, pts[4].Y)
    local h = math.max(bottom - top, 8)
    local barW = 3
    local x = left - 6
    pack.hpBg.Position = Vector2.new(x, top)
    pack.hpBg.Size = Vector2.new(barW, h)
    pack.hpBg.Visible = true

    local ratio = 1
    if hum and hum.MaxHealth > 0 then
        ratio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
    end
    local fillH = h * ratio
    pack.hpFill.Position = Vector2.new(x, top + (h - fillH))
    pack.hpFill.Size = Vector2.new(barW, fillH)
    pack.hpFill.Color = Color3.fromRGB(255 * (1 - ratio), 80 + 140 * ratio, 70)
    pack.hpFill.Visible = true
end

function PlayerEsp:_updateChams(model, color, cfg)
    if not cfg.chams then
        return
    end
    local key = self:_modelKey(model) or tostring(model)
    local rec = self._chamsByKey[key]
    if rec and rec.model ~= model then
        pcall(function()
            if rec.highlight then
                rec.highlight:Destroy()
            end
        end)
        rec = nil
        self._chamsByKey[key] = nil
    end

    local h = rec and rec.highlight
    if not h or not h.Parent or h.Parent ~= model then
        local existing = model:FindFirstChild("HiveLineChams")
        if existing and existing:IsA("Highlight") then
            h = existing
        else
            h = Instance.new("Highlight")
            h.Name = "HiveLineChams"
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Parent = model
        end
        self._chamsByKey[key] = { highlight = h, model = model }
        self._chams[model] = h
    end

    local t = (tonumber(cfg.chamsTransparency) or 55) / 100
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = math.clamp(t, 0.1, 0.95)
    h.OutlineTransparency = math.clamp(t * 0.4, 0, 0.8)
    h.Enabled = true
end

function PlayerEsp:_applyChamsRoster(cfg, localPlayer, origin, myTeam)
    local usedKeys = {}
    local maxDistSq = (cfg.maxDistance or 600) ^ 2
    local models = self:_sortModelsByDistance(self:_collectModels(localPlayer), origin)
    for _, model in ipairs(models) do
        local hrp, skip = self:_chamEligible(model, cfg, localPlayer, myTeam)
        if not skip and hrp then
            local d = hrp.Position - origin
            if d.X * d.X + d.Y * d.Y + d.Z * d.Z <= maxDistSq then
                local key = self:_modelKey(model) or tostring(model)
                usedKeys[key] = true
                local teamId = model:GetAttribute("TeamId")
                self:_updateChams(model, self:_resolveColor(cfg, teamId), cfg)
            end
        end
    end
    return usedKeys
end

function PlayerEsp:_cleanupChams(usedKeys)
    for key, rec in pairs(self._chamsByKey) do
        if not usedKeys[key] then
            pcall(function()
                if rec.highlight then
                    rec.highlight:Destroy()
                end
            end)
            if rec.model then
                self._chams[rec.model] = nil
            end
            self._chamsByKey[key] = nil
        end
    end
    for model, h in pairs(self._chams) do
        if not model or not model.Parent then
            pcall(function()
                h:Destroy()
            end)
            self._chams[model] = nil
        end
    end
end

function PlayerEsp:_clear()
    for _, bb in pairs(self._labels) do
        pcall(function()
            bb:Destroy()
        end)
    end
    self._labels = {}
    for _, h in pairs(self._chams) do
        pcall(function()
            h:Destroy()
        end)
    end
    self._chams = {}
    self._chamsByKey = {}
    for model in pairs(self._draw) do
        self:_destroyDraw(model)
    end
end

function PlayerEsp:_tick()
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.playerEsp
    if not cfg or not cfg.enabled then
        self:_clear()
        return
    end
    local folder = self:_ensureFolder()
    local localPlayer = self.app.services.Players.LocalPlayer
    local myRoot = self.app.player:root()
    local camera = self.app.services.Workspace.CurrentCamera
    if not folder or not camera then
        return
    end
    local origin = myRoot and myRoot.Position or camera.CFrame.Position

    local myTeam = self:_myTeamId()
    local maxDist = cfg.maxDistance or 600
    local maxDistSq = maxDist * maxDist
    local maxLabels = cfg.maxLabels or 60
    local alpha = self:_drawAlpha(cfg)
    local tagAlpha = math.clamp((tonumber(cfg.tagTransparency) or 20) / 100, 0, 0.95)
    local textSize = tonumber(cfg.textSize) or 12
    local chamsOnly = self:_chamsOnlyMode(cfg)
    local usedKeys = self:_applyChamsRoster(cfg, localPlayer, origin, myTeam)

    if chamsOnly then
        self:_cleanupChams(usedKeys)
        return
    end

    local used = {}
    local count = 0
    local labelCap = maxLabels

    local models = self:_sortModelsByDistance(self:_collectModels(localPlayer), origin)
    for _, model in ipairs(models) do
        if count >= labelCap then
            break
        end
        if model:IsA("Model") then
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hrp, skip = self:_chamEligible(model, cfg, localPlayer, myTeam)
            local head = model:FindFirstChild("Head")
            local isBot = model:GetAttribute("IsBot") == true
            local teamId = model:GetAttribute("TeamId")
            if not skip then
                local delta = hrp.Position - origin
                local distSq = delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z
                if distSq <= maxDistSq then
                    local dist = math.sqrt(distSq)
                    count += 1
                    used[model] = true
                    local color = self:_resolveColor(cfg, teamId)

                    local wantTags = cfg.showTags ~= false
                        and (
                            cfg.showName ~= false
                            or cfg.showDistance ~= false
                            or cfg.showHealth ~= false
                            or cfg.showWeapon ~= false
                            or cfg.showTeam ~= false
                        )
                    if wantTags then
                        local bb = self._labels[model]
                        if not bb or not bb.Parent then
                            bb = self:_makeBillboard()
                            bb.Parent = folder
                            self._labels[model] = bb
                        end
                        bb.Adornee = head or hrp
                        bb.Enabled = true
                        local rootFrame = bb:FindFirstChild("Root")
                        if rootFrame then
                            rootFrame.BackgroundTransparency = 1
                        end
                        local titleLbl = rootFrame and rootFrame:FindFirstChild("Title")
                        local infoLbl = rootFrame and rootFrame:FindFirstChild("Info")
                        local strokeFade = math.clamp(0.3 + tagAlpha * 0.5, 0.3, 0.85)
                        if titleLbl then
                            titleLbl.TextStrokeTransparency = strokeFade
                        end
                        if infoLbl then
                            infoLbl.TextStrokeTransparency = math.clamp(strokeFade + 0.05, 0.3, 0.9)
                        end
                        if titleLbl then
                            titleLbl.TextColor3 = color
                            titleLbl.TextSize = textSize
                            local title = ""
                            if cfg.showName ~= false then
                                title = model.Name
                                if isBot then
                                    title = title .. " [BOT]"
                                end
                            end
                            titleLbl.Text = title
                        end
                        local bits = {}
                        if cfg.showDistance ~= false then
                            bits[#bits + 1] = string.format("%dm", math.floor(dist + 0.5))
                        end
                        if cfg.showHealth ~= false then
                            bits[#bits + 1] = string.format("%dhp", math.floor(hum.Health + 0.5))
                        end
                        if cfg.showWeapon ~= false then
                            local eq = model:GetAttribute("Equipped")
                            if eq then
                                bits[#bits + 1] = tostring(eq)
                            end
                        end
                        if cfg.showTeam ~= false and teamId ~= nil then
                            bits[#bits + 1] = "T" .. tostring(teamId)
                        end
                        if infoLbl then
                            infoLbl.TextSize = math.max(textSize - 1, 9)
                            infoLbl.Text = table.concat(bits, " · ")
                        end
                    else
                        local bb = self._labels[model]
                        if bb then
                            bb.Enabled = false
                        end
                    end

                    local pack = self:_ensureDrawPack(model, color, cfg)
                    if cfg.skeleton then
                        self:_updateSkeleton(model, pack, camera, color, cfg.skeletonThickness, alpha)
                    else
                        for _, line in ipairs(pack.skeleton) do
                            line.Visible = false
                        end
                    end

                    local boxPts = nil
                    if cfg.box then
                        boxPts = self:_updateBox(
                            model,
                            pack,
                            camera,
                            color,
                            cfg.boxThickness,
                            alpha,
                            cfg.boxStyle or "Full"
                        )
                    else
                        for _, line in ipairs(pack.box) do
                            line.Visible = false
                        end
                    end

                    if cfg.tracers then
                        self:_updateTracer(pack, camera, cfg, color, alpha, (head and head.Position) or hrp.Position)
                    elseif pack.tracer then
                        pack.tracer.Visible = false
                    end

                    if cfg.healthBar then
                        if not boxPts then
                            -- compute pts even if box off
                            local corners = self:_boxCornersWorld(model, camera)
                            if corners then
                                local du = self:_du()
                                boxPts = {}
                                for i = 1, 4 do
                                    local p = du and select(1, du.worldToScreen(camera, corners[i]))
                                    boxPts[i] = p
                                end
                            end
                        end
                        self:_updateHealthBar(pack, boxPts, hum)
                    else
                        if pack.hpBg then
                            pack.hpBg.Visible = false
                        end
                        if pack.hpFill then
                            pack.hpFill.Visible = false
                        end
                    end

                    if not cfg.chams then
                        local key = self:_modelKey(model)
                        if key and self._chamsByKey[key] then
                            pcall(function()
                                self._chamsByKey[key].highlight:Destroy()
                            end)
                            self._chamsByKey[key] = nil
                            self._chams[model] = nil
                        end
                    end
                end
            end
        end
    end

    self:_cleanupChams(usedKeys)

    for model, bb in pairs(self._labels) do
        if not used[model] then
            pcall(function()
                bb:Destroy()
            end)
            self._labels[model] = nil
            self:_destroyDraw(model)
            local ch = self._chams[model]
            if ch then
                pcall(function()
                    ch:Destroy()
                end)
                self._chams[model] = nil
            end
        end
    end
    for model, ch in pairs(self._chams) do
        if not used[model] then
            pcall(function()
                ch:Destroy()
            end)
            self._chams[model] = nil
        end
    end
end

function PlayerEsp:_hookRoster(runTick)
    local Players = self.app.services.Players
    self._extraConns[#self._extraConns + 1] = Players.PlayerAdded:Connect(function(plr)
        self._extraConns[#self._extraConns + 1] = plr.CharacterAdded:Connect(function()
            task.defer(runTick)
        end)
        task.defer(runTick)
    end)
    for _, plr in ipairs(Players:GetPlayers()) do
        self._extraConns[#self._extraConns + 1] = plr.CharacterAdded:Connect(function()
            task.defer(runTick)
        end)
    end
    local live = self:_liveFolder()
    if live then
        self._extraConns[#self._extraConns + 1] = live.ChildAdded:Connect(function()
            task.defer(runTick)
        end)
        self._extraConns[#self._extraConns + 1] = live.ChildRemoved:Connect(function()
            task.defer(runTick)
        end)
    end
end

function PlayerEsp:start()
    self:stop()
    local cfg = self.app.config.playerEsp or {}
    local rs = self.app.services.RunService

    local function runTick()
        local ok, err = pcall(function()
            self:_tick()
        end)
        if not ok then
            local msg = tostring(err)
            if msg:find("memory", 1, true) then
                if self._conn then
                    self._conn:Disconnect()
                    self._conn = nil
                end
                warn("[HiveLine/Dropzone] PlayerEsp paused (low memory)")
                return
            end
            local t = os.clock()
            if not self._warnAt or t - self._warnAt > 3 then
                self._warnAt = t
                warn("[HiveLine/Dropzone] PlayerEsp", err)
            end
        end
    end

    self:_hookRoster(runTick)

    if self:_chamsOnlyMode(cfg) then
        self._conn = rs.Heartbeat:Connect(function()
            if not self:_alive() then
                return
            end
            runTick()
        end)
        task.defer(runTick)
    else
        self._conn = rs.RenderStepped:Connect(function()
            if not self:_alive() then
                return
            end
            runTick()
        end)
        task.defer(runTick)
    end
end

function PlayerEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for _, c in ipairs(self._extraConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._extraConns = {}
    self:_clear()
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
end

return PlayerEsp
]=],
	["Games/Dropzone/Features/CombatFeed.lua"] = [=[
local CombatFeed = {}
CombatFeed.__index = CombatFeed

local GUI_NAME = "HiveLineDzCombatFeed"

function CombatFeed.new(app)
    return setmetatable({
        app = app,
        _lines = {},
        _conns = {},
        _gui = nil,
        _list = nil,
    }, CombatFeed)
end

function CombatFeed:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function CombatFeed:_ensureGui()
    if self._gui and self._gui.Parent then
        return
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return
    end
    local old = pg:FindFirstChild(GUI_NAME)
    if old then
        old:Destroy()
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = GUI_NAME
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = pg

    local list = Instance.new("Frame")
    list.Name = "List"
    list.BackgroundTransparency = 1
    list.Position = UDim2.new(1, -280, 0, 80)
    list.Size = UDim2.fromOffset(260, 220)
    list.Parent = gui
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.Padding = UDim.new(0, 4)
    layout.Parent = list

    self._gui = gui
    self._list = list
end

function CombatFeed:_push(text, color)
    local cfg = self.app.config.combat
    if not cfg then
        return
    end
    self:_ensureGui()
    if not self._list then
        return
    end
    local maxFeed = cfg.maxFeed or 8
    local row = Instance.new("TextLabel")
    row.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, 0, 0, 22)
    row.Font = Enum.Font.Gotham
    row.TextSize = 12
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.TextColor3 = color or Color3.fromRGB(240, 240, 240)
    row.Text = "  " .. tostring(text)
    row.Parent = self._list
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)
    table.insert(self._lines, 1, row)
    while #self._lines > maxFeed do
        local old = table.remove(self._lines)
        if old then
            old:Destroy()
        end
    end
end

function CombatFeed:_stringify(payload)
    if type(payload) == "string" then
        return payload
    end
    if type(payload) ~= "table" then
        return tostring(payload)
    end
    local parts = {}
    for k, v in pairs(payload) do
        if typeof(v) ~= "Instance" and type(v) ~= "table" then
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
            if #parts >= 6 then
                break
            end
        elseif typeof(v) == "Instance" then
            parts[#parts + 1] = tostring(k) .. "=" .. v.Name
            if #parts >= 6 then
                break
            end
        end
    end
    return table.concat(parts, " ")
end

function CombatFeed:start()
    self:stop()
    local api = self.app.gameApi
    if not api then
        return
    end

    local function hook(name, enabledKey, color)
        local ev = api:remote(name)
        if not ev or not ev.OnClientEvent then
            return
        end
        local conn = ev.OnClientEvent:Connect(function(...)
            if not self:_alive() then
                return
            end
            local cfg = self.app.config.combat
            if not cfg or cfg[enabledKey] == false then
                return
            end
            local args = { ... }
            local text
            if #args == 1 then
                text = self:_stringify(args[1])
            else
                local bits = {}
                for i, a in ipairs(args) do
                    bits[i] = self:_stringify(a)
                end
                text = table.concat(bits, " | ")
            end
            self:_push(name .. ": " .. text:sub(1, 120), color)
        end)
        self._conns[#self._conns + 1] = conn
    end

    hook("KillFeed", "killFeed", Color3.fromRGB(255, 170, 80))
    hook("DamageTaken", "damageLog", Color3.fromRGB(255, 90, 90))
    hook("HitConfirm", "damageLog", Color3.fromRGB(120, 220, 120))
end

function CombatFeed:stop()
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}
    self._lines = {}
    if self._gui then
        pcall(function()
            self._gui:Destroy()
        end)
        self._gui = nil
        self._list = nil
    end
end

return CombatFeed
]=],
	["Games/Dropzone/Features/CombatAssist.lua"] = [=[
local CombatAssist = {}
CombatAssist.__index = CombatAssist

local ACCENT = Color3.fromRGB(80, 180, 90)
local BIND_NAME = "HiveLineDzAim"

local function mouseMoveRel(dx, dy)
    if typeof(mousemoverel) == "function" then
        pcall(mousemoverel, dx, dy)
        return true
    end
    if typeof(MouseMoveRel) == "function" then
        pcall(MouseMoveRel, dx, dy)
        return true
    end
    return false
end

local function resolveKeyCode(name)
    if not name or name == "" or name == "None" then
        return nil
    end
    local ok, key = pcall(function()
        return Enum.KeyCode[name]
    end)
    if ok and key then
        return key
    end
    return nil
end

function CombatAssist.new(app)
    return setmetatable({
        app = app,
        DrawingUtil = nil,
        _conn = nil,
        _bound = false,
        _inputConns = {},
        _fovRing = nil,
        _targetModel = nil,
        _stickyTarget = nil,
        _stickyNeedRelease = false,
        _aimToggleOn = false,
    }, CombatAssist)
end

function CombatAssist:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function CombatAssist:_du()
    if self.DrawingUtil then
        return self.DrawingUtil
    end
    if self.app.import then
        self.DrawingUtil = self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return self.DrawingUtil
end

function CombatAssist:_ensureFovRing()
    if self._fovRing then
        return self._fovRing
    end
    if not self.app.import then
        return nil
    end
    local FovRing = self.app.import("Games/Dropzone/Core/FovRing.lua")
    self._fovRing = FovRing.new(self.app, "HiveLineDzFovAim", Color3.fromRGB(90, 225, 115))
    return self._fovRing
end

function CombatAssist:_destroyVisuals()
    if self._fovRing then
        self._fovRing:destroy()
        self._fovRing = nil
    end
end

function CombatAssist:_myTeamId()
    local lp = self.app.services.Players.LocalPlayer
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if not lp or not live then
        return nil
    end
    local me = live:FindFirstChild(lp.Name)
    if me then
        return me:GetAttribute("TeamId")
    end
    return nil
end

function CombatAssist:_aimPart(model, partName)
    partName = partName or "Head"
    local part = model:FindFirstChild(partName)
    if part and part:IsA("BasePart") then
        return part
    end
    if partName ~= "Head" then
        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            return head
        end
    end
    return model:FindFirstChild("HumanoidRootPart")
end

function CombatAssist:_isVisible(camera, fromPos, targetModel, aimPart)
    if not camera or not aimPart or not targetModel then
        return false
    end
    local origin = fromPos or camera.CFrame.Position
    local target = aimPart.Position
    local delta = target - origin
    if delta.Magnitude < 0.05 then
        return true
    end

    local lp = self.app.services.Players.LocalPlayer
    local myChar = lp and lp.Character
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    local myLive = live and lp and live:FindFirstChild(lp.Name)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = {}
    if myChar then
        filter[#filter + 1] = myChar
    end
    if myLive and myLive ~= myChar then
        filter[#filter + 1] = myLive
    end
    params.FilterDescendantsInstances = filter
    params.IgnoreWater = true

    local result = self.app.services.Workspace:Raycast(origin, delta.Unit * (delta.Magnitude + 1.5), params)
    if not result or not result.Instance then
        return true
    end
    if result.Instance:IsDescendantOf(targetModel) then
        return true
    end
    return (result.Position - target).Magnitude <= 3.5
end

function CombatAssist:_pickTarget(cfg, camera, myRoot, myTeam)
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    local lp = self.app.services.Players.LocalPlayer
    if not live or not camera or not myRoot or not lp then
        return nil
    end
    local fov = cfg.aimFov or 120
    local best, bestScore = nil, fov + 1
    local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
    local camPos = camera.CFrame.Position
    local needVis = cfg.aimVisibleOnly == true

    for _, model in ipairs(live:GetChildren()) do
        if model:IsA("Model") and model.Name ~= lp.Name then
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hrp = model:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local teamOk = true
                if cfg.aimTeamCheck ~= false and myTeam ~= nil then
                    local tid = model:GetAttribute("TeamId")
                    if tid ~= nil and tid == myTeam then
                        teamOk = false
                    end
                end
                if teamOk then
                    local part = self:_aimPart(model, cfg.aimPart)
                    if part then
                        local v, onScreen = camera:WorldToViewportPoint(part.Position)
                        if onScreen and v.Z > 0 then
                            local screen = Vector2.new(v.X, v.Y)
                            local dist = (screen - center).Magnitude
                            if dist <= fov and dist < bestScore then
                                if not (needVis and not self:_isVisible(camera, camPos, model, part)) then
                                    bestScore = dist
                                    best = model
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

function CombatAssist:_targetAlive(model)
    if not model or not model.Parent then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        return false
    end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    return hrp ~= nil
end

function CombatAssist:_stickyAllowed(model, cfg, myTeam)
    if not self:_targetAlive(model) then
        return false
    end
    local lp = self.app.services.Players.LocalPlayer
    if lp and model.Name == lp.Name then
        return false
    end
    if cfg.aimTeamCheck ~= false and myTeam ~= nil then
        local tid = model:GetAttribute("TeamId")
        if tid ~= nil and tid == myTeam then
            return false
        end
    end
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if live and model.Parent ~= live then
        return false
    end
    return true
end

function CombatAssist:_resolveTarget(cfg, camera, myRoot, myTeam)
    if cfg.aimSticky == true then
        if self._stickyNeedRelease then
            return nil
        end
        if self._stickyTarget and self:_stickyAllowed(self._stickyTarget, cfg, myTeam) then
            return self._stickyTarget
        end
        if self._stickyTarget then
            self._stickyTarget = nil
            self._stickyNeedRelease = true
            return nil
        end
        local picked = self:_pickTarget(cfg, camera, myRoot, myTeam)
        if picked then
            self._stickyTarget = picked
        end
        return picked
    end
    self._stickyTarget = nil
    self._stickyNeedRelease = false
    return self:_pickTarget(cfg, camera, myRoot, myTeam)
end

function CombatAssist:_keyIsDown(cfg)
    local name = cfg.aimKey
    if not name or name == "None" then
        return true
    end
    local services = self.app.services
    if not services then
        return true
    end
    if name == "MouseButton2" then
        return services.mousePressed(Enum.UserInputType.MouseButton2)
    end
    if name == "MouseButton1" then
        return services.mousePressed(Enum.UserInputType.MouseButton1)
    end
    if name == "MouseButton3" then
        return services.mousePressed(Enum.UserInputType.MouseButton3)
    end
    local key = resolveKeyCode(name)
    if key then
        return services.keyDown(key)
    end
    return true
end

function CombatAssist:_aimWanted(cfg)
    if cfg.aimlock ~= true then
        return false
    end
    local mode = cfg.aimKeyMode or "Hold"
    local name = cfg.aimKey
    if not name or name == "None" then
        return true
    end
    if mode == "Toggle" then
        return self._aimToggleOn == true
    end
    return self:_keyIsDown(cfg)
end

function CombatAssist:_applyAim(cfg, dt, camera, target)
    if not camera or not target then
        return
    end
    local part = self:_aimPart(target, cfg.aimPart)
    if not part then
        return
    end
    if cfg.aimVisibleOnly == true and not self:_isVisible(camera, camera.CFrame.Position, target, part) then
        return
    end

    -- aimSmooth: 0 = hard 1-lock, 1 = max smoothing
    local smoothAmt = math.clamp(tonumber(cfg.aimSmooth) or 0.65, 0, 1)
    local screen, onScreen = camera:WorldToViewportPoint(part.Position)
    local goal = CFrame.lookAt(camera.CFrame.Position, part.Position)

    if smoothAmt <= 0 then
        if onScreen and screen.Z > 0 then
            local vs = camera.ViewportSize
            local dx = screen.X - vs.X * 0.5
            local dy = screen.Y - vs.Y * 0.5
            if mouseMoveRel(dx, dy) then
                return
            end
        end
        pcall(function()
            camera.CFrame = goal
        end)
        return
    end

    local strength = 1 - smoothAmt
    if onScreen and screen.Z > 0 then
        local vs = camera.ViewportSize
        local dx = screen.X - vs.X * 0.5
        local dy = screen.Y - vs.Y * 0.5
        local sens = 0.12 + strength * 0.88
        if mouseMoveRel(dx * sens, dy * sens) then
            return
        end
    end

    local alpha = 1 - math.pow(1 - strength, math.clamp(dt * 60, 0.1, 4))
    pcall(function()
        camera.CFrame = camera.CFrame:Lerp(goal, alpha)
    end)
end

function CombatAssist:_drawFov(cfg, camera, active)
    local ring = self:_ensureFovRing()
    if cfg.aimShowFov == false or cfg.aimlock ~= true then
        if ring then
            ring:hide()
        end
        return
    end
    if not ring or not camera then
        return
    end

    local color
    if not active then
        color = Color3.fromRGB(170, 175, 195)
    elseif self._targetModel then
        color = Color3.fromRGB(255, 65, 65)
    else
        color = Color3.fromRGB(90, 225, 115)
    end
    ring:update(camera, cfg.aimFov or 120, color, true)
end

function CombatAssist:_tick(dt)
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.combat
    if not cfg or cfg.aimlock ~= true then
        self._targetModel = nil
        self._stickyTarget = nil
        self._stickyNeedRelease = false
        if self._fovRing then
            self._fovRing:hide()
        end
        return
    end

    local camera = self.app.services.Workspace.CurrentCamera
    local myRoot = self.app.player:root()
    local aimActive = self:_aimWanted(cfg)

    if aimActive then
        local myTeam = self:_myTeamId()
        self._targetModel = self:_resolveTarget(cfg, camera, myRoot, myTeam)
        if self._targetModel then
            self:_applyAim(cfg, dt, camera, self._targetModel)
        end
        self:_drawFov(cfg, camera, true)
    else
        self._targetModel = nil
        self._stickyTarget = nil
        self._stickyNeedRelease = false
        self:_drawFov(cfg, camera, false)
    end
end

function CombatAssist:_bindInputs()
    for _, c in ipairs(self._inputConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._inputConns = {}
    local uis = self.app.services and self.app.services.inputService and self.app.services.inputService()
    if not uis then
        return
    end
    self._inputConns[#self._inputConns + 1] = uis.InputBegan:Connect(function(input, gp)
        if gp or not self:_alive() then
            return
        end
        local cfg = self.app.config.combat
        if not cfg or (cfg.aimKeyMode or "Hold") ~= "Toggle" then
            return
        end
        local name = cfg.aimKey
        if not name or name == "None" then
            return
        end
        local hit = false
        if input.UserInputType == Enum.UserInputType.Keyboard and resolveKeyCode(name) == input.KeyCode then
            hit = true
        elseif name == "MouseButton2" and input.UserInputType == Enum.UserInputType.MouseButton2 then
            hit = true
        elseif name == "MouseButton3" and input.UserInputType == Enum.UserInputType.MouseButton3 then
            hit = true
        end
        if hit then
            self._aimToggleOn = not self._aimToggleOn
        end
    end)
end

function CombatAssist:start()
    self:stop()
    self:_bindInputs()
    local rs = self.app.services.RunService
    local function step(dt)
        if not self:_alive() then
            return
        end
        local ok, err = pcall(function()
            self:_tick(dt)
        end)
        if not ok then
            warn("[HiveLine/Dropzone] CombatAssist", err)
        end
    end
    local priority = (Enum.RenderPriority.Camera.Value or 200) + 25
    pcall(function()
        rs:BindToRenderStep(BIND_NAME, priority, step)
        self._bound = true
    end)
    if not self._bound then
        self._conn = rs.RenderStepped:Connect(step)
    end
end

function CombatAssist:stop()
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
    for _, c in ipairs(self._inputConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._inputConns = {}
    self._targetModel = nil
    self._stickyTarget = nil
    self._stickyNeedRelease = false
    self._aimToggleOn = false
    self:_destroyVisuals()
end

function CombatAssist:sync()
    local cfg = self.app.config.combat
    if cfg and cfg.aimlock then
        if not self._bound and not self._conn then
            self:start()
        else
            self:_bindInputs()
        end
    else
        self:stop()
    end
end

return CombatAssist
]=],
	["Games/Dropzone/Features/ViewmodelChanger.lua"] = [=[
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
]=],
	["Games/Dropzone/Features/Lunge.lua"] = [=[
local Lunge = {}
Lunge.__index = Lunge

local GUI_NAME = "HiveLineDzLunge"
local ACCENT = Color3.fromRGB(80, 180, 90)

local function resolveKeyCode(name)
    if not name or name == "" or name == "None" then
        return nil
    end
    local ok, key = pcall(function()
        return Enum.KeyCode[name]
    end)
    if ok and key then
        return key
    end
    return nil
end

local function inputMatchesKey(input, name)
    if not name or name == "None" then
        return false
    end
    if name == "MouseButton1" and input.UserInputType == Enum.UserInputType.MouseButton1 then
        return true
    end
    if name == "MouseButton2" and input.UserInputType == Enum.UserInputType.MouseButton2 then
        return true
    end
    if name == "MouseButton3" and input.UserInputType == Enum.UserInputType.MouseButton3 then
        return true
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        local key = resolveKeyCode(name)
        return key ~= nil and input.KeyCode == key
    end
    return false
end

function Lunge.new(app)
    return setmetatable({
        app = app,
        _conns = {},
        _tickConn = nil,
        _cooldownUntil = 0,
        _burstConn = nil,
        _gui = nil,
        _label = nil,
        _barFill = nil,
    }, Lunge)
end

function Lunge:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function Lunge:_cfg()
    return self.app.config and self.app.config.lunge
end

function Lunge:_myRoot()
    local lp = self.app.services.Players.LocalPlayer
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if live and lp then
        local me = live:FindFirstChild(lp.Name)
        if me and me:IsA("Model") then
            local hrp = me:FindFirstChild("HumanoidRootPart")
            if hrp then
                return hrp
            end
        end
    end
    return self.app.player:root()
end

function Lunge:_cooldownSec()
    local cfg = self:_cfg()
    return math.max(0.1, tonumber(cfg and cfg.cooldownSec) or 5)
end

function Lunge:_ready()
    return tick() >= (self._cooldownUntil or 0)
end

function Lunge:_remaining()
    return math.max(0, (self._cooldownUntil or 0) - tick())
end

function Lunge:_destroyGui()
    if self._gui then
        pcall(function()
            self._gui:Destroy()
        end)
    end
    self._gui = nil
    self._label = nil
    self._barFill = nil
end

function Lunge:_ensureGui()
    if self._gui and self._gui.Parent then
        return
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return
    end
    local old = pg:FindFirstChild(GUI_NAME)
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = GUI_NAME
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 210
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = pg

    local frame = Instance.new("Frame")
    frame.Name = "Cooldown"
    frame.AnchorPoint = Vector2.new(0.5, 1)
    frame.Position = UDim2.new(0.5, 0, 1, -120)
    frame.Size = UDim2.fromOffset(200, 44)
    frame.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
    frame.BackgroundTransparency = 0.25
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel")
    label.Name = "Text"
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 0, 22)
    label.Position = UDim2.fromOffset(0, 4)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Text = "Lunge"
    label.Parent = frame

    local barBack = Instance.new("Frame")
    barBack.Name = "BarBack"
    barBack.BackgroundColor3 = Color3.fromRGB(40, 44, 52)
    barBack.BorderSizePixel = 0
    barBack.Position = UDim2.new(0, 10, 1, -14)
    barBack.Size = UDim2.new(1, -20, 0, 6)
    barBack.Parent = frame
    Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)

    local barFill = Instance.new("Frame")
    barFill.Name = "Fill"
    barFill.BackgroundColor3 = ACCENT
    barFill.BorderSizePixel = 0
    barFill.Size = UDim2.new(1, 0, 1, 0)
    barFill.Parent = barBack
    Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

    self._gui = gui
    self._frame = frame
    self._label = label
    self._barFill = barFill
end

function Lunge:_updateHud()
    local cfg = self:_cfg()
    if not cfg or cfg.enabled == false or cfg.showCooldown == false then
        if self._frame then
            self._frame.Visible = false
        end
        return
    end
    self:_ensureGui()
    if not self._frame or not self._label then
        return
    end

    local cd = self:_cooldownSec()
    local rem = self:_remaining()
    local ready = rem <= 0.05

    self._frame.Visible = true
    if ready then
        self._label.Text = "Lunge — Ready"
        if self._barFill then
            self._barFill.BackgroundColor3 = ACCENT
            self._barFill.Size = UDim2.new(1, 0, 1, 0)
        end
    else
        self._label.Text = string.format("Lunge  %.1fs", rem)
        if self._barFill then
            self._barFill.BackgroundColor3 = Color3.fromRGB(200, 90, 90)
            self._barFill.Size = UDim2.new(math.clamp(rem / cd, 0, 1), 0, 1, 0)
        end
    end
end

function Lunge:_cancelBurst()
    if self._burstConn then
        self._burstConn:Disconnect()
        self._burstConn = nil
    end
end

function Lunge:_stopBurst(root)
    if not root or not root.Parent then
        return
    end
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
    end)
end

function Lunge:_runBurst(dir, speed, durationMs)
    self:_cancelBurst()
    local rs = self.app.services.RunService
    local vel = dir * speed
    local endAt = tick() + math.max(0.05, (tonumber(durationMs) or 100) / 1000)

    self._burstConn = rs.Heartbeat:Connect(function()
        if not self:_alive() or tick() >= endAt then
            self:_cancelBurst()
            local r = self:_myRoot()
            self:_stopBurst(r)
            return
        end
        local root = self:_myRoot()
        if root then
            pcall(function()
                root.AssemblyLinearVelocity = vel
            end)
        end
    end)
end

function Lunge:_tryLunge()
    local cfg = self:_cfg()
    if not cfg or cfg.enabled == false or not self:_ready() then
        return
    end
    if not self.app.player:alive() then
        return
    end

    local root = self:_myRoot()
    local camera = self.app.services.Workspace.CurrentCamera
    if not root or not camera then
        return
    end

    local dir = camera.CFrame.LookVector
    if dir.Magnitude < 0.001 then
        return
    end
    dir = dir.Unit

    local speed = tonumber(cfg.speed) or 100
    self:_runBurst(dir, speed, cfg.durationMs or 100)

    self._cooldownUntil = tick() + self:_cooldownSec()
    self:_updateHud()
end

function Lunge:_bindInput()
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}

    local uis = self.app.services.inputService and self.app.services.inputService()
    if not uis then
        return
    end

    self._conns[#self._conns + 1] = uis.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed or not self:_alive() then
            return
        end
        local cfg = self:_cfg()
        if not cfg or cfg.enabled ~= true then
            return
        end
        if inputMatchesKey(input, cfg.key or "V") then
            self:_tryLunge()
        end
    end)
end

function Lunge:start()
    self:stop()
    local cfg = self:_cfg()
    if not cfg or cfg.enabled == false then
        return
    end
    self:_bindInput()
    self:_ensureGui()
    self:_updateHud()
    local rs = self.app.services.RunService
    self._tickConn = rs.RenderStepped:Connect(function()
        if not self:_alive() then
            return
        end
        self:_updateHud()
    end)
end

function Lunge:stop()
    self:_cancelBurst()
    if self._tickConn then
        self._tickConn:Disconnect()
        self._tickConn = nil
    end
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}
    self:_destroyGui()
end

function Lunge:sync()
    local cfg = self:_cfg()
    if cfg and cfg.enabled ~= false then
        if not self._tickConn then
            self:start()
        else
            self:_bindInput()
        end
    else
        self:stop()
    end
end

return Lunge]=],
	["Games/Dropzone/UI/App.lua"] = [=[
local UI = {}

local ACCENT = Color3.fromRGB(80, 180, 90)

local LOOT_CATS = {
    { "Weapon", "Weapons" },
    { "Heal", "Heals" },
    { "Ammo", "Ammo" },
    { "Attachment", "Attachments" },
    { "Helmet", "Helmets" },
    { "Vest", "Vests" },
    { "Backpack", "Backpacks" },
    { "Throwable", "Throwables" },
    { "Boost", "Boosts" },
    { "Fuel", "Fuel" },
    { "Other", "Other" },
}

local LOOT_PRESETS = {
    All = function()
        return {
            Weapon = true,
            Heal = true,
            Ammo = true,
            Attachment = true,
            Helmet = true,
            Vest = true,
            Backpack = true,
            Throwable = true,
            Boost = true,
            Fuel = true,
            Other = true,
        }
    end,
    Combat = function()
        return {
            Weapon = true,
            Heal = true,
            Ammo = true,
            Attachment = true,
            Helmet = false,
            Vest = false,
            Backpack = false,
            Throwable = true,
            Boost = false,
            Fuel = false,
            Other = false,
        }
    end,
    Gear = function()
        return {
            Weapon = false,
            Heal = true,
            Ammo = false,
            Attachment = false,
            Helmet = true,
            Vest = true,
            Backpack = true,
            Throwable = false,
            Boost = true,
            Fuel = false,
            Other = false,
        }
    end,
    Guns = function()
        return {
            Weapon = true,
            Heal = false,
            Ammo = true,
            Attachment = true,
            Helmet = false,
            Vest = false,
            Backpack = false,
            Throwable = false,
            Boost = false,
            Fuel = false,
            Other = false,
        }
    end,
}

local function loadKontraUi()
    local read = readfile or (syn and syn.readfile)
    local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"
    local src = read(ROOT .. "/UI/KontraVapeV3.lua") or read("HiveLine/UI/KontraVapeV3.lua")
    return loadstring(src, "KontraVapeV3")()
end

function UI.build(ctx)
    local state = ctx.state
    local VapeV3 = loadKontraUi()
    local Library = { Unloaded = false }
    local versionTag = getgenv().HIVELINE_VERSION or "?"
    local playerGui = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")

    local kontra = VapeV3.new({
        parent = playerGui,
        name = "HiveLineKontra",
        title = "HiveLine",
        subtitle = versionTag .. " · DROPZONE",
        accent = ACCENT,
        size = Vector2.new(500, 420),
        toggleKey = Enum.KeyCode.Delete,
        menuKeys = { Enum.KeyCode.Delete },
        startHidden = false,
    })
    Library._kontra = kontra

    function Library:Notify(msg)
        kontra:notify("HiveLine", tostring(msg or ""))
    end
    function Library:Toggle(v)
        kontra:setMenuVisible(type(v) == "boolean" and v or not kontra.visible)
    end
    function Library:Unload()
        kontra:destroy()
    end

    local function unloadScript()
        Library.Unloaded = true
        getgenv().HiveLineAlive = false
        if state then
            state.alive = false
        end
        pcall(function()
            local kill = rawget(getgenv(), "HiveLineUnload")
            if type(kill) == "function" then
                kill()
            elseif ctx.onUnload then
                ctx.onUnload()
            end
        end)
        pcall(function()
            Library:Unload()
        end)
    end

    local function syncLoot()
        if not state.lootEsp then
            return
        end
        if state.config.lootEsp.enabled then
            state.lootEsp:start()
        else
            state.lootEsp:stop()
        end
    end
    local function syncPlayers()
        if not state.playerEsp then
            return
        end
        if state.config.playerEsp.enabled then
            state.playerEsp:start()
        else
            state.playerEsp:stop()
        end
    end
    local function syncCombat()
        if state.combatFeed then
            if state.config.combat.killFeed or state.config.combat.damageLog then
                state.combatFeed:start()
            else
                state.combatFeed:stop()
            end
        end
        if state.combatAssist and state.combatAssist.sync then
            state.combatAssist:sync()
        end
    end
    local function syncViewmodel()
        if state.viewmodel and state.viewmodel.sync then
            state.viewmodel:sync()
        end
    end
    local function syncLunge()
        if state.lunge and state.lunge.sync then
            state.lunge:sync()
        end
    end

    local pe = state.config.playerEsp
    local le = state.config.lootEsp
    local cb = state.config.combat
    local vm = state.config.viewmodel or {}
    state.config.viewmodel = vm
    local lg = state.config.lunge or {}
    state.config.lunge = lg
    if not le.categories then
        le.categories = LOOT_PRESETS.All()
    end

    -- ── Home ──────────────────────────────────────────────
    local Home = kontra:addTab("Home")
    Home:Label("Quick switches · Delete toggles menu")
    Home:Label("Config auto-saves to workspace every ~2.5s")
    Home:Toggle("Player ESP", pe.enabled == true, function(v)
        pe.enabled = v == true
        if v then
            pe.chams = true
        end
        syncPlayers()
    end)
    Home:Toggle("Loot ESP", le.enabled == true, function(v)
        le.enabled = v == true
        syncLoot()
    end)
    Home:Toggle("Aimbot", cb.aimlock == true, function(v)
        cb.aimlock = v == true
        syncCombat()
    end)
    Home:Toggle("Anti-AFK", state.config.qol.antiAfk ~= false, function(v)
        state.config.qol.antiAfk = v == true
        if state.antiAfk then
            if v then
                state.antiAfk:start()
            else
                state.antiAfk:stop()
            end
        end
    end)
    Home:Label("Place " .. tostring(game.PlaceId))
    Home:Button("Unload script", unloadScript)

    -- ── Visuals (chams) ───────────────────────────────────
    local Esp = kontra:addTab("Visuals")
    Esp:Label("Player chams")
    Esp:Toggle("Enabled", pe.enabled == true, function(v)
        pe.enabled = v == true
        pe.chams = v == true
        syncPlayers()
    end)
    Esp:Slider("Distance", 50, 2000, pe.maxDistance or 600, function(v)
        pe.maxDistance = tonumber(v) or 600
    end, 0)
    Esp:Slider("Fade", 10, 90, pe.chamsTransparency or 45, function(v)
        pe.chamsTransparency = tonumber(v) or 45
    end, 0)
    Esp:Label("Chams refresh: every Heartbeat")
    Esp:Toggle("Team colors", pe.teamColor ~= false, function(v)
        pe.teamColor = v == true
    end)
    Esp:Dropdown(
        "Color",
        { "White", "Red", "Orange", "Yellow", "Green", "Cyan", "Magenta", "Purple" },
        pe.colorPreset or "Red",
        function(v)
            pe.colorPreset = tostring(v)
        end
    )
    Esp:Toggle("Hide teammates", pe.hideTeammates == true, function(v)
        pe.hideTeammates = v == true
    end)
    Esp:Toggle("Show bots", pe.showBots ~= false, function(v)
        pe.showBots = v == true
    end)

    -- ── Viewmodel ─────────────────────────────────────────
    local Vm = kontra:addTab("Viewmodel")
    Vm:Label("FP arms · needs first-person viewmodel")
    Vm:Toggle("Enabled", vm.enabled ~= false, function(v)
        vm.enabled = v == true
        syncViewmodel()
    end)
    Vm:Toggle("Keep applied", vm.keepApplied ~= false, function(v)
        vm.keepApplied = v == true
        syncViewmodel()
    end)
    do
        local toneLabels = { "Default" }
        if state.viewmodel and state.viewmodel.listToneLabels then
            toneLabels = state.viewmodel:listToneLabels()
        end
        local curTone = "Default"
        local idx = tonumber(vm.skinToneIndex) or 0
        if idx > 0 then
            curTone = "Tone " .. tostring(idx)
        end
        Vm:Dropdown("Skin tone", toneLabels, curTone, function(v)
            local n = tostring(v or "")
            if n == "Default" then
                vm.skinToneIndex = 0
            else
                vm.skinToneIndex = tonumber(n:match("%d+")) or 1
            end
            if state.viewmodel then
                state.viewmodel._lastTone = nil
                state.viewmodel:applyNow()
            end
        end)
    end
    do
        local outfitLabels = { "Default (none)" }
        if state.viewmodel and state.viewmodel.listOutfitLabels then
            outfitLabels = state.viewmodel:listOutfitLabels()
        end
        Vm:Dropdown("Outfit / sleeves", outfitLabels, vm.outfitLabel or "Default (none)", function(v)
            vm.outfitLabel = tostring(v or "Default (none)")
            if state.viewmodel then
                state.viewmodel._lastOutfit = nil
                state.viewmodel:applyNow()
            end
        end)
    end
    do
        local mats = { "Default" }
        local cols = { "Default" }
        if state.viewmodel then
            if state.viewmodel.listMaterialLabels then
                mats = state.viewmodel:listMaterialLabels()
            end
            if state.viewmodel.listColorLabels then
                cols = state.viewmodel:listColorLabels()
            end
        end
        Vm:Label("Hands")
        Vm:Dropdown("Hand material", mats, vm.handMaterial or "Default", function(v)
            vm.handMaterial = tostring(v or "Default")
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end)
        Vm:Dropdown("Hand color", cols, vm.handColor or "Default", function(v)
            vm.handColor = tostring(v or "Default")
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end)
        Vm:Slider("Hand see-through", 0, 100, vm.handTransparency or 0, function(v)
            vm.handTransparency = tonumber(v) or 0
            if vm.handTransparency > 0 then
                vm._handTActive = true
            end
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end, 0)
        Vm:Label("Weapon")
        Vm:Dropdown("Weapon material", mats, vm.weaponMaterial or "Default", function(v)
            vm.weaponMaterial = tostring(v or "Default")
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end)
        Vm:Dropdown("Weapon color", cols, vm.weaponColor or "Default", function(v)
            vm.weaponColor = tostring(v or "Default")
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end)
        Vm:Slider("Weapon see-through", 0, 100, vm.weaponTransparency or 0, function(v)
            vm.weaponTransparency = tonumber(v) or 0
            if vm.weaponTransparency > 0 then
                vm._weapTActive = true
            end
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end, 0)
        Vm:Toggle("Strip surfaces", vm.stripSurfaces ~= false, function(v)
            vm.stripSurfaces = v == true
            if state.viewmodel then
                state.viewmodel:applyNow()
            end
        end)
    end
    Vm:Button("Apply now", function()
        if state.viewmodel then
            local ok, err = state.viewmodel:applyNow()
            if ok == false then
                Library:Notify(tostring(err or "no viewmodel"))
            else
                Library:Notify("Viewmodel applied")
            end
        end
    end)

    -- ── Loot ──────────────────────────────────────────────
    local Loot = kontra:addTab("Loot")
    Loot:Toggle("Enabled", le.enabled == true, function(v)
        le.enabled = v == true
        syncLoot()
    end)
    Loot:Slider("Distance", 50, 800, le.maxDistance or 250, function(v)
        le.maxDistance = tonumber(v) or 250
    end, 0)
    Loot:Slider("Refresh (sec)", 1, 15, le.refreshSec or le.refreshHz or 3, function(v)
        le.refreshSec = tonumber(v) or 3
        le.refreshHz = nil
    end, 0)
    Loot:Toggle("Names", le.showName ~= false, function(v)
        le.showName = v == true
    end)
    Loot:Toggle("Icons", le.showIcon ~= false, function(v)
        le.showIcon = v == true
    end)
    Loot:Toggle("Distance text", le.showDistance ~= false, function(v)
        le.showDistance = v == true
    end)

    local catToggles = {}
    local function applyCats(map)
        for k, v in pairs(map) do
            le.categories[k] = v == true
            local ctl = catToggles[k]
            if ctl and ctl.Set then
                -- Set fires callback; temporarily ok
                ctl:Set(v == true)
            end
        end
    end

    Loot:Dropdown("Preset", { "All", "Combat", "Gear", "Guns" }, "All", function(name)
        local maker = LOOT_PRESETS[tostring(name)]
        if maker then
            applyCats(maker())
        end
    end)

    local cats = Loot:Fold("Categories", false)
    for _, row in ipairs(LOOT_CATS) do
        local key, label = row[1], row[2]
        if le.categories[key] == nil then
            le.categories[key] = true
        end
        catToggles[key] = cats:Toggle(label, le.categories[key] ~= false, function(v)
            le.categories[key] = v == true
        end)
    end

    -- ── Combat ────────────────────────────────────────────
    local Combat = kontra:addTab("Combat")

    local aimbotFold = Combat:Fold("Aimbot (camera lock)", true)
    aimbotFold:Toggle("Enabled", cb.aimlock == true, function(v)
        cb.aimlock = v == true
        syncCombat()
    end)
    aimbotFold:Keybind("Aim key", cb.aimKey or "E", function(v)
        cb.aimKey = tostring(v or "None")
    end)
    aimbotFold:Dropdown("Key mode", { "Hold", "Toggle" }, cb.aimKeyMode or "Hold", function(v)
        cb.aimKeyMode = tostring(v)
    end)
    aimbotFold:Toggle("Sticky target", cb.aimSticky == true, function(v)
        cb.aimSticky = v == true
    end)
    aimbotFold:Slider("Aimbot FOV", 40, 400, cb.aimFov or 120, function(v)
        cb.aimFov = tonumber(v) or 120
    end, 0)
    aimbotFold:Toggle("Show aimbot FOV", cb.aimShowFov ~= false, function(v)
        cb.aimShowFov = v == true
    end)
    aimbotFold:Slider("Smooth (0=lock)", 0, 100, math.floor((cb.aimSmooth or 0.65) * 100 + 0.5), function(v)
        cb.aimSmooth = (tonumber(v) or 0) / 100
    end, 0)
    aimbotFold:Dropdown("Aim part", { "Head", "HumanoidRootPart", "Torso" }, cb.aimPart or "Head", function(v)
        cb.aimPart = tostring(v)
    end)
    aimbotFold:Toggle("Visible check", cb.aimVisibleOnly ~= false, function(v)
        cb.aimVisibleOnly = v == true
    end)

    Combat:Toggle("Team check", cb.aimTeamCheck ~= false, function(v)
        cb.aimTeamCheck = v == true
    end)

    local feed = Combat:Fold("Feed HUD", false)
    feed:Toggle("Kill feed", cb.killFeed ~= false, function(v)
        cb.killFeed = v == true
        syncCombat()
    end)
    feed:Toggle("Damage log", cb.damageLog ~= false, function(v)
        cb.damageLog = v == true
        syncCombat()
    end)

    local Move = kontra:addTab("Movement")
    Move:Toggle("Lunge", lg.enabled ~= false, function(v)
        lg.enabled = v == true
        syncLunge()
    end)
    Move:Keybind("Lunge key", lg.key or "V", function(v)
        lg.key = tostring(v or "None")
    end)
    Move:Slider("Lunge speed", 40, 250, lg.speed or 100, function(v)
        lg.speed = tonumber(v) or 100
    end, 0)
    Move:Slider("Burst (ms)", 50, 300, lg.durationMs or 100, function(v)
        lg.durationMs = tonumber(v) or 100
    end, 0)
    Move:Slider("Cooldown (s)", 1, 15, lg.cooldownSec or 5, function(v)
        lg.cooldownSec = tonumber(v) or 5
    end, 0)
    Move:Toggle("Show lunge HUD", lg.showCooldown ~= false, function(v)
        lg.showCooldown = v == true
        syncLunge()
    end)

    return {
        library = Library,
        syncLoot = syncLoot,
        syncPlayers = syncPlayers,
        syncCombat = syncCombat,
    }
end

return UI
]=],
	["Core/Services.lua"] = [=[
local cloneref = cloneref or clonereference or function(x)
    return x
end

local function fetchInputService()
    local ok, uis = pcall(function()
        return cloneref(game:GetService("UserInputService"))
    end)
    if ok and typeof(uis) == "Instance" and uis:IsA("UserInputService") then
        return uis
    end
    return nil
end

local Services = {
    Players = cloneref(game:GetService("Players")),
    RunService = cloneref(game:GetService("RunService")),
    TweenService = cloneref(game:GetService("TweenService")),
    UserInputService = fetchInputService(),
    CollectionService = cloneref(game:GetService("CollectionService")),
    ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage")),
    Workspace = cloneref(workspace),
    VirtualUser = cloneref(game:GetService("VirtualUser")),
    PathfindingService = cloneref(game:GetService("PathfindingService")),
}

-- Dot-call input (avoids broken __namecall chains when silent-aim hooks game).
function Services.inputService()
    local uis = fetchInputService()
    if uis then
        Services.UserInputService = uis
    end
    return uis or Services.UserInputService
end

function Services.mousePressed(inputType)
    local uis = Services.inputService()
    if not uis or typeof(uis) ~= "Instance" then
        return false
    end
    local ok, pressed = pcall(uis.IsMouseButtonPressed, uis, inputType)
    return ok and pressed == true
end

function Services.keyDown(keyCode)
    local uis = Services.inputService()
    if not uis or not keyCode then
        return false
    end
    local ok, down = pcall(uis.IsKeyDown, uis, keyCode)
    return ok and down == true
end

return Services]=],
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

-- Sole teleport primitive: HumanoidRootPart only (no fake pads / hitboxes).
function PlayerUtil:teleportHrp(cf)
    local root = self:root()
    if not root or typeof(cf) ~= "CFrame" then
        return false
    end
    root.CFrame = cf
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
    return true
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

local function deepClone(tbl)
    if type(tbl) ~= "table" then
        return tbl
    end
    local out = {}
    for k, v in pairs(tbl) do
        out[k] = deepClone(v)
    end
    return out
end

local function deepMerge(base, patch)
    if type(patch) ~= "table" then
        return patch
    end
    local out = type(base) == "table" and deepClone(base) or {}
    for k, v in pairs(patch) do
        if type(v) == "table" and type(out[k]) == "table" then
            out[k] = deepMerge(out[k], v)
        else
            out[k] = v
        end
    end
    return out
end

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
    local Toggles = getgenv().Toggles
    local Options = getgenv().Options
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

    local Toggles = getgenv().Toggles
    local Options = getgenv().Options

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

function ConfigStore:packAutosaveName(packId)
    local slug = tostring(packId or "default"):gsub("[^%w_%-]", ""):lower()
    if slug == "" then
        slug = "default"
    end
    return slug .. "_autosave"
end

function ConfigStore:sanitizePackConfig(cfg)
    if type(cfg) ~= "table" then
        return cfg
    end
    local copy = deepClone(cfg)
    if type(copy.viewmodel) == "table" then
        copy.viewmodel._handTActive = nil
        copy.viewmodel._weapTActive = nil
    end
    return copy
end

function ConfigStore:savePackConfig(packId, configTable)
    local name = self:packAutosaveName(packId)
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local payload = {
        version = 1,
        pack = packId,
        savedAt = os.time(),
        config = self:sanitizePackConfig(configTable),
    }
    local encodedOk, encoded = pcall(function()
        return self:_encode(payload)
    end)
    if not encodedOk or type(encoded) ~= "string" then
        return false, "encode failed"
    end
    writefile(self:filePath(name), encoded)
    return true
end

function ConfigStore:loadPackInto(packId, defaults)
    local merged = deepClone(defaults or {})
    local ok, err = self:ensure()
    if not ok then
        return merged, err
    end
    local path = self:filePath(self:packAutosaveName(packId))
    if not isfile(path) then
        return merged, nil
    end
    local decodeOk, data = pcall(function()
        return self:_decode(readfile(path))
    end)
    if decodeOk and type(data) == "table" and type(data.config) == "table" then
        merged = deepMerge(merged, data.config)
    end
    return merged, nil
end

return ConfigStore]=],
	["Core/RouteStore.lua"] = [=[
local RouteStore = {}
RouteStore.__index = RouteStore

function RouteStore.new(folder)
    return setmetatable({
        folder = folder or "HiveLine/routes",
        _known = {}, -- in-memory names (listfiles is flaky on some executors)
    }, RouteStore)
end

function RouteStore:hasFilesystem()
    return isfolder and makefolder and writefile and readfile and isfile
end

function RouteStore:ensure()
    if not self:hasFilesystem() then
        return false, "filesystem API missing"
    end
    if not isfolder("HiveLine") then
        makefolder("HiveLine")
    end
    if not isfolder(self.folder) then
        makefolder(self.folder)
    end
    return true
end

function RouteStore:sanitizeName(name)
    if type(name) ~= "string" then
        return nil
    end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("%s+", "_"):gsub("[^%w_%-]", "")
    if name == "" then
        return nil
    end
    return name
end

function RouteStore:filePath(name)
    local clean = self:sanitizeName(name)
    if not clean then
        return nil
    end
    return self.folder .. "/" .. clean .. ".json"
end

function RouteStore:normalizePoints(points)
    local out = {}
    if type(points) ~= "table" then
        return out
    end
    for _, p in ipairs(points) do
        if typeof(p) == "CFrame" then
            local pos, lv = p.Position, p.LookVector
            out[#out + 1] = { x = pos.X, y = pos.Y, z = pos.Z, lx = lv.X, ly = lv.Y, lz = lv.Z }
        elseif typeof(p) == "Vector3" then
            out[#out + 1] = { x = p.X, y = p.Y, z = p.Z, lx = 0, ly = 0, lz = -1 }
        elseif type(p) == "table" and p.x and p.y and p.z then
            out[#out + 1] = {
                x = tonumber(p.x) or 0,
                y = tonumber(p.y) or 0,
                z = tonumber(p.z) or 0,
                lx = tonumber(p.lx) or 0,
                ly = tonumber(p.ly) or 0,
                lz = tonumber(p.lz) or -1,
            }
        end
    end
    return out
end

function RouteStore:toWaypoints(encoded)
    local out = {}
    if type(encoded) ~= "table" then
        return out
    end
    for _, p in ipairs(encoded) do
        if type(p) == "table" then
            local pos = Vector3.new(tonumber(p.x) or 0, tonumber(p.y) or 0, tonumber(p.z) or 0)
            local lv = Vector3.new(tonumber(p.lx) or 0, tonumber(p.ly) or 0, tonumber(p.lz) or -1)
            if lv.Magnitude < 0.05 then
                lv = Vector3.new(0, 0, -1)
            else
                lv = lv.Unit
            end
            out[#out + 1] = {
                position = pos,
                look = lv,
                cframe = CFrame.lookAt(pos, pos + lv),
            }
        end
    end
    return out
end

function RouteStore:toVectors(encoded)
    local wps = self:toWaypoints(encoded)
    local out = {}
    for _, wp in ipairs(wps) do
        out[#out + 1] = wp.position
    end
    return out
end

function RouteStore:_encode(points, fieldName)
    local norm = self:normalizePoints(points)
    return game:GetService("HttpService"):JSONEncode({
        version = 3,
        field = fieldName or "",
        count = #norm,
        savedAt = os.time(),
        points = norm,
    })
end

function RouteStore:_decode(raw)
    return game:GetService("HttpService"):JSONDecode(raw)
end

function RouteStore:_basename(path)
    local s = tostring(path or ""):gsub("\\", "/")
    local base = s:match("([^/]+)%.json$")
    if base then
        return base
    end
    base = s:match("([^/]+)$")
    if base and base:lower():sub(-5) == ".json" then
        return base:sub(1, -6)
    end
    return nil
end

function RouteStore:_scanDisk()
    local found = {}
    if type(listfiles) ~= "function" then
        return found
    end
    local ok, listed = pcall(listfiles, self.folder)
    if not ok or type(listed) ~= "table" then
        ok, listed = pcall(listfiles, self.folder .. "/")
    end
    if not ok or type(listed) ~= "table" then
        return found
    end
    for _, path in ipairs(listed) do
        local base = self:_basename(path)
        if base and base ~= "" then
            found[base] = true
        end
    end
    return found
end

function RouteStore:list()
    local ok, err = self:ensure()
    if not ok then
        return {}, err
    end

    local set = {}
    for name in pairs(self._known) do
        local path = self:filePath(name)
        if path and isfile(path) then
            set[name] = true
        else
            self._known[name] = nil
        end
    end
    for name in pairs(self:_scanDisk()) do
        set[name] = true
        self._known[name] = true
    end

    local names = {}
    for name in pairs(set) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names, nil
end

function RouteStore:listForField(_fieldName)
    return self:list()
end

function RouteStore:readRecord(name)
    name = self:sanitizeName(name)
    if not name then
        return nil, "invalid name"
    end
    local ok, err = self:ensure()
    if not ok then
        return nil, err
    end
    local path = self:filePath(name)
    if not path or not isfile(path) then
        return nil, "missing"
    end
    local decodeOk, data = pcall(function()
        return self:_decode(readfile(path))
    end)
    if not decodeOk or type(data) ~= "table" then
        return nil, "decode failed"
    end
    return data, nil
end

function RouteStore:info(name)
    local data = self:readRecord(name)
    if not data then
        return nil
    end
    local pts = data.points
    return {
        name = self:sanitizeName(name),
        field = data.field or "",
        count = (type(pts) == "table" and #pts) or (tonumber(data.count) or 0),
        version = data.version or 1,
    }
end

function RouteStore:save(name, points, fieldName)
    name = self:sanitizeName(name)
    if not name then
        return false, "invalid route name"
    end
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local norm = self:normalizePoints(points)
    if #norm < 2 then
        return false, "need 2+ points"
    end
    local path = self:filePath(name)
    local payload = self:_encode(points, fieldName)
    local writeOk, writeErr = pcall(writefile, path, payload)
    if not writeOk then
        return false, tostring(writeErr)
    end
    if not isfile(path) then
        return false, "write did not create file"
    end
    self._known[name] = true
    return true, name
end

function RouteStore:load(name)
    local data, err = self:readRecord(name)
    if not data then
        return nil, err
    end
    return self:toVectors(data.points), nil
end

function RouteStore:loadWaypoints(name)
    local data, err = self:readRecord(name)
    if not data then
        return nil, err
    end
    return self:toWaypoints(data.points), nil
end

function RouteStore:delete(name)
    name = self:sanitizeName(name)
    if not name then
        return false, "invalid name"
    end
    local path = self:filePath(name)
    self._known[name] = nil
    if not path or not isfile(path) then
        return false, "missing"
    end
    if type(delfile) ~= "function" then
        return false, "delfile unavailable"
    end
    local ok, err = pcall(delfile, path)
    if not ok then
        return false, tostring(err)
    end
    return true
end

function RouteStore:getField(name)
    local data = self:readRecord(name)
    return data and data.field or ""
end

return RouteStore
]=],
	["Core/HomeStore.lua"] = [=[
local HomeStore = {}
HomeStore.__index = HomeStore

function HomeStore.new(path)
    return setmetatable({
        file = path or "HiveLine/home.json",
        _cf = nil,
    }, HomeStore)
end

function HomeStore:hasFilesystem()
    return writefile and readfile and isfile and isfolder and makefolder
end

function HomeStore:ensure()
    if not self:hasFilesystem() then
        return false
    end
    if not isfolder("HiveLine") then
        makefolder("HiveLine")
    end
    return true
end

function HomeStore:encode(cf)
    local p, lv = cf.Position, cf.LookVector
    return game:GetService("HttpService"):JSONEncode({
        x = p.X,
        y = p.Y,
        z = p.Z,
        lx = lv.X,
        ly = lv.Y,
        lz = lv.Z,
    })
end

function HomeStore:decode(raw)
    local data = game:GetService("HttpService"):JSONDecode(raw)
    if type(data) ~= "table" then
        return nil
    end
    local p = Vector3.new(tonumber(data.x) or 0, tonumber(data.y) or 0, tonumber(data.z) or 0)
    local lv = Vector3.new(tonumber(data.lx) or 0, tonumber(data.ly) or 0, tonumber(data.lz) or -1)
    if lv.Magnitude < 0.01 then
        lv = Vector3.new(0, 0, -1)
    end
    return CFrame.lookAt(p, p + lv.Unit)
end

function HomeStore:get()
    if self._cf then
        return self._cf
    end
    if not self:hasFilesystem() or not isfile(self.file) then
        return nil
    end
    local ok, cf = pcall(function()
        return self:decode(readfile(self.file))
    end)
    if ok and cf then
        self._cf = cf
        return cf
    end
    return nil
end

function HomeStore:set(cf)
    if not cf then
        return false, "no cframe"
    end
    self._cf = cf
    if not self:ensure() then
        return true
    end
    pcall(function()
        writefile(self.file, self:encode(cf))
    end)
    return true
end

function HomeStore:setFromRoot(root)
    if not root then
        return false
    end
    return self:set(root.CFrame)
end

return HomeStore]=],
	["Config/Default.lua"] = [=[
return {
    movement = {
        walkSpeed = 50,
        jumpPower = 50,
        overrideWalkSpeed = true,
        overrideJumpPower = false,
        useCframeSteps = false,
    },
    harvest = {
        enabled = true,
        onlyOnField = true,
        interval = 0.05,
        bursts = 2,
    },
    routes = {
        active = "",
        recordMinStuds = 5,
    },
    home = {
        label = "Field home (return after convert)",
    },
    zoneFarm = {
        enabled = false,
        field = "Auto",
        routeMode = "Custom",
        pattern = "ZigZag",
        spacing = 12,
        flowerSpacing = 10,
        flowerStride = 2,
        maxFlowers = 900,
        margin = 8,
        dwell = 0.38,
        arriveStuds = 6,
        stuckSkipSeconds = 2.5,
        loopRoute = true,
        usePathfind = true,
    },
    tokenFarm = {
        enabled = false,
        vacuumRadius = 32,
        maxPerPulse = 45,
        pulseInterval = 0.08,
    },
    honeyConvert = {
        enabled = false,
        minFillRatio = 0.93,
        minPollenLeft = 0,
        minDrop = 50,
        maxWait = 90,
        pollInterval = 0.25,
        hiveSettle = 0.35,
        returnToHome = true,
        ePresses = 1,
        holdStuds = 4,
        walkArriveStuds = 6,
        walkTimeout = 120,
        usePathfind = true,
    },
    visual = {
        routeMarkers = true,
        honeyTheme = true,
    },
    qol = {
        antiAfk = true,
        antiAfkInterval = 90,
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

function FieldZones:standOnField(fieldName, gridPoint, hipHeight)
    hipHeight = hipHeight or 2.5
    local part = self:getPlatform(fieldName)
    if part and part:IsA("BasePart") then
        local topY = part.Position.Y + part.Size.Y * 0.5 + hipHeight
        return CFrame.new(gridPoint.X, topY, gridPoint.Z)
    end
    return CFrame.new(gridPoint)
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
	["Game/FieldFlowers.lua"] = [=[
--[[ Real BSS flowers: Workspace.Flowers parts inside FlowerZones field bounds. ]]

local FieldFlowers = {}
FieldFlowers.__index = FieldFlowers

function FieldFlowers.new(services, fieldZones)
    return setmetatable({
        services = services,
        fieldZones = fieldZones,
        _cache = {},
        _cacheAt = {},
    }, FieldFlowers)
end

function FieldFlowers:_fieldPart(fieldName)
    if self.fieldZones and self.fieldZones.getPlatform then
        return self.fieldZones:getPlatform(fieldName)
    end
    local fz = self.services.Workspace:FindFirstChild("FlowerZones")
    return fz and fz:FindFirstChild(fieldName)
end

function FieldFlowers:flowersInField(fieldName, maxCount)
    local now = os.clock()
    local cached = self._cache[fieldName]
    if cached and now - (self._cacheAt[fieldName] or 0) < 8 then
        return cached
    end

    local part = self:_fieldPart(fieldName)
    local folder = self.services.Workspace:FindFirstChild("Flowers")
    if not part or not part:IsA("BasePart") or not folder then
        return {}
    end

    local pos, size = part.Position, part.Size
    local minX, maxX = pos.X - size.X * 0.5, pos.X + size.X * 0.5
    local minZ, maxZ = pos.Z - size.Z * 0.5, pos.Z + size.Z * 0.5

    local list = {}
    for _, flower in ipairs(folder:GetChildren()) do
        if flower:IsA("BasePart") then
            local p = flower.Position
            if p.X >= minX and p.X <= maxX and p.Z >= minZ and p.Z <= maxZ then
                list[#list + 1] = flower
            end
        end
        if maxCount and #list >= maxCount then
            break
        end
    end

    self._cache[fieldName] = list
    self._cacheAt[fieldName] = now
    return list
end

function FieldFlowers:buildVisitRoute(fieldName, opts)
    opts = opts or {}
    local flowers = self:flowersInField(fieldName, opts.maxFlowers or 1200)
    if #flowers == 0 then
        return {}
    end

    local part = self:_fieldPart(fieldName)
    local origin = part and part.Position or flowers[1].Position
    local spacing = opts.spacing or 8

    table.sort(flowers, function(a, b)
        local pa, pb = a.Position, b.Position
        local ra, ca = math.floor((pa.X - origin.X) / spacing), math.floor((pa.Z - origin.Z) / spacing)
        local rb, cb = math.floor((pb.X - origin.X) / spacing), math.floor((pb.Z - origin.Z) / spacing)
        if ca ~= cb then
            return ca < cb
        end
        if ca % 2 == 1 then
            return ra > rb
        end
        return ra < rb
    end)

    local stride = math.max(math.floor(opts.stride or 1), 1)
    local route = {}
    for i = 1, #flowers, stride do
        route[#route + 1] = flowers[i]
    end
    return route
end

return FieldFlowers]=],
	["Features/Movement.lua"] = [=[
local Movement = {}
Movement.__index = Movement

function Movement.new(app)
    local self = setmetatable({
        app = app,
        _charConn = nil,
        _hbConn = nil,
        _wsConn = nil,
        _jpConn = nil,
        _hum = nil,
    }, Movement)
    app.player:rememberDefaults()
    return self
end

function Movement:_disconnectHumHooks()
    if self._wsConn then
        self._wsConn:Disconnect()
        self._wsConn = nil
    end
    if self._jpConn then
        self._jpConn:Disconnect()
        self._jpConn = nil
    end
    self._hum = nil
end

function Movement:_bindHum(hum)
    if self._hum == hum then
        return
    end
    self:_disconnectHumHooks()
    self._hum = hum
    if not hum then
        return
    end
    self._wsConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        local cfg = self.app.config.movement
        if cfg and cfg.overrideWalkSpeed and hum.Parent then
            local want = cfg.walkSpeed or 16
            if hum.WalkSpeed ~= want then
                hum.WalkSpeed = want
            end
        end
    end)
    self._jpConn = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
        local cfg = self.app.config.movement
        if cfg and cfg.overrideJumpPower and hum.Parent then
            local want = cfg.jumpPower or 50
            if hum.JumpPower ~= want then
                hum.JumpPower = want
            end
        end
    end)
end

function Movement:apply(cfg)
    cfg = cfg or self.app.config.movement
    local hum = self.app.player:humanoid()
    if not hum or hum.Health <= 0 then
        return
    end
    self:_bindHum(hum)
    if cfg.overrideWalkSpeed then
        hum.WalkSpeed = cfg.walkSpeed
    end
    if cfg.overrideJumpPower then
        hum.JumpPower = cfg.jumpPower
    end
end

function Movement:restore()
    self.app.player:restoreDefaults()
end

function Movement:start()
    self:stop()
    local player = self.app.services.Players.LocalPlayer
    local services = self.app.services

    self._charConn = player.CharacterAdded:Connect(function()
        task.defer(function()
            self.app.player:rememberDefaults()
            self:apply()
        end)
    end)

    -- Keep forcing while overrides are on so bee/field boosts can't change speed.
    self._hbConn = services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.movement
        if not cfg then
            return
        end
        if not cfg.overrideWalkSpeed and not cfg.overrideJumpPower then
            return
        end
        local hum = self.app.player:humanoid()
        if not hum or hum.Health <= 0 then
            return
        end
        self:_bindHum(hum)
        if cfg.overrideWalkSpeed and hum.WalkSpeed ~= cfg.walkSpeed then
            hum.WalkSpeed = cfg.walkSpeed
        end
        if cfg.overrideJumpPower and hum.JumpPower ~= cfg.jumpPower then
            hum.JumpPower = cfg.jumpPower
        end
    end)

    task.defer(function()
        self:apply()
    end)
end

function Movement:stop()
    if self._charConn then
        self._charConn:Disconnect()
        self._charConn = nil
    end
    if self._hbConn then
        self._hbConn:Disconnect()
        self._hbConn = nil
    end
    self:_disconnectHumHooks()
end

return Movement
]=],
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

function ToolHooks:ensureCollectionStarted()
    local lc = self:_getLocalCollect()
    if not lc then
        return false
    end
    self:hookLocalCollect()
    self:_runAsGame(function()
        if not self._collectionStarted and type(lc.StartCollection) == "function" then
            pcall(lc.StartCollection)
            self._collectionStarted = true
        end
    end)
    return true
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
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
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
    if self._charConn then
        self._charConn:Disconnect()
        self._charConn = nil
    end
    for tool, conn in pairs(self._toolConns) do
        pcall(function()
            conn:Disconnect()
        end)
        self._toolConns[tool] = nil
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
	["Features/PathWalk.lua"] = [=[
local PathWalk = {}
PathWalk.__index = PathWalk

local STEER_KEYS = {
    Enum.KeyCode.W,
    Enum.KeyCode.A,
    Enum.KeyCode.S,
    Enum.KeyCode.D,
    Enum.KeyCode.Space,
}

function PathWalk.new(app)
    return setmetatable({
        app = app,
        _waypoints = nil,
        _wpIdx = 1,
        _pathGoalKey = "",
        _finalGoal = nil,
        _keyDown = {},
    }, PathWalk)
end

function PathWalk:usesCframe(cfg)
    local mov = self.app.config.movement or {}
    return (cfg and cfg.useCframeSteps == true) or mov.useCframeSteps == true
end

function PathWalk:horizontalDist(a, b)
    return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

function PathWalk:_vim()
    local ok, vim = pcall(function()
        return game:GetService("VirtualInputManager")
    end)
    if ok then
        return vim
    end
    return nil
end

function PathWalk:_setVirtualKey(vim, keyCode, down)
    local prev = self._keyDown[keyCode]
    if prev == down then
        return
    end
    self._keyDown[keyCode] = down
    if vim then
        pcall(vim.SendKeyEvent, vim, down, keyCode, false, game)
    end
end

function PathWalk:releaseInputs()
    local hum = self.app.player:humanoid()
    if hum then
        pcall(function()
            hum.PlatformStand = false
            hum:Move(Vector3.zero, false)
        end)
    end
    local vim = self:_vim()
    for _, kc in ipairs(STEER_KEYS) do
        self:_setVirtualKey(vim, kc, false)
    end
end

function PathWalk:clearPath()
    self._waypoints = nil
    self._wpIdx = 1
    self._pathGoalKey = ""
    self._finalGoal = nil
end

function PathWalk:_rebuildPath(rootPos, goal, cfg)
    local goalKey = string.format("%.0f,%.0f,%.0f", goal.X, goal.Y, goal.Z)
    if self._pathGoalKey == goalKey and self._waypoints and #self._waypoints > 0 then
        return
    end
    self._pathGoalKey = goalKey
    self._wpIdx = 1
    local api = self.app.gameApi
    if cfg.usePathfind ~= false and api and api.computePath then
        self._waypoints = api:computePath(rootPos, goal)
    else
        self._waypoints = { goal }
    end
    if not self._waypoints or #self._waypoints == 0 then
        self._waypoints = { goal }
    end
end

function PathWalk:_cameraBasis()
    local cam = workspace.CurrentCamera
    if not cam then
        return Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
    end
    local look = cam.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude < 0.05 then
        flatLook = Vector3.new(0, 0, -1)
    else
        flatLook = flatLook.Unit
    end
    local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)
    return flatLook, flatRight
end

function PathWalk:_simulatedStep(root, hum, target, cfg)
    local arrive = cfg.walkArriveStuds or cfg.arriveStuds or 6
    local flatTarget = Vector3.new(target.X, root.Position.Y, target.Z)
    if self:horizontalDist(root.Position, flatTarget) <= math.max(3, arrive * 0.65) then
        return true
    end

    local wish = flatTarget - root.Position
    wish = Vector3.new(wish.X, 0, wish.Z)
    if wish.Magnitude < 0.05 then
        return true
    end
    wish = wish.Unit

    hum.PlatformStand = false
    local flatLook, flatRight = self:_cameraBasis()
    local fwd = wish:Dot(flatLook)
    local right = wish:Dot(flatRight)
    local t = 0.12
    local wantW = fwd > t
    local wantS = fwd < -t
    local wantD = right > t
    local wantA = right < -t

    local camMove = Vector3.new(right, 0, -fwd)
    if camMove.Magnitude > 0.05 then
        hum:Move(camMove.Unit, true)
    else
        hum:Move(Vector3.zero, false)
    end

    local vim = self:_vim()
    self:_setVirtualKey(vim, Enum.KeyCode.W, wantW)
    self:_setVirtualKey(vim, Enum.KeyCode.S, wantS)
    self:_setVirtualKey(vim, Enum.KeyCode.D, wantD)
    self:_setVirtualKey(vim, Enum.KeyCode.A, wantA)
    self:_setVirtualKey(vim, Enum.KeyCode.Space, false)
    return false
end

function PathWalk:_cframeStep(root, hum, target, cfg)
    self:releaseInputs()
    local speed = hum.WalkSpeed or 16
    local step = math.clamp(speed * 0.12, 0.75, 10)
    local arrive = cfg.walkArriveStuds or cfg.arriveStuds or 6
    local flatTarget = Vector3.new(target.X, root.Position.Y, target.Z)
    local delta = flatTarget - root.Position
    local dist = delta.Magnitude
    if dist <= arrive then
        return true
    end
    local move = delta.Unit * math.min(step, dist)
    local newPos = root.Position + move
    local api = self.app.gameApi
    if api and api.snapPositionOnGround then
        local g = api:snapPositionOnGround(newPos)
        newPos = Vector3.new(newPos.X, g.Y + 3, newPos.Z)
    end
    root.CFrame = CFrame.new(newPos, newPos + delta.Unit)
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
    return false
end

function PathWalk:tickToward(root, hum, goal, cfg)
    cfg = cfg or {}
    if not root or not hum or hum.Health <= 0 then
        return false
    end

    if self._finalGoal and (self._finalGoal - goal).Magnitude > 2 then
        self:clearPath()
    end
    self._finalGoal = goal

    local arrive = cfg.walkArriveStuds or cfg.arriveStuds or 6
    if self:horizontalDist(root.Position, goal) <= arrive then
        self:releaseInputs()
        self:clearPath()
        return true
    end

    self:_rebuildPath(root.Position, goal, cfg)
    local wp = self._waypoints[self._wpIdx] or goal
    if self:horizontalDist(root.Position, wp) < 5 and self._wpIdx < #self._waypoints then
        self._wpIdx += 1
        wp = self._waypoints[self._wpIdx] or goal
    end

    local stepFn = self.usesCframe(cfg) and self._cframeStep or self._simulatedStep
    local wpDone = stepFn(self, root, hum, wp, cfg)
    if wpDone and self._wpIdx < #self._waypoints then
        self._wpIdx += 1
    end

    if self:horizontalDist(root.Position, goal) <= arrive then
        self:releaseInputs()
        self:clearPath()
        return true
    end
    return false
end

function PathWalk:_alive()
    local app = self.app
    if not app then
        return false
    end
    if type(app.isAlive) == "function" then
        return app:isAlive()
    end
    return app.alive ~= false and getgenv().HiveLineAlive ~= false
end

function PathWalk:walkTo(goal, cfg)
    cfg = cfg or {}
    local timeout = cfg.walkTimeout or 120
    local started = os.clock()
    self:clearPath()
    while os.clock() - started < timeout do
        if not self:_alive() then
            self:releaseInputs()
            self:clearPath()
            return false
        end
        local root = self.app.player:root()
        local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
        if not root or not hum then
            self:releaseInputs()
            return false
        end
        if self:tickToward(root, hum, goal, cfg) then
            return true
        end
        task.wait(0.08)
    end
    self:releaseInputs()
    local root = self.app.player:root()
    if not root then
        return false
    end
    return self:horizontalDist(root.Position, goal) <= (cfg.walkArriveStuds or cfg.arriveStuds or 8)
end

function PathWalk:stop()
    self:releaseInputs()
    self:clearPath()
end

return PathWalk]=],
	["Features/TokenFarm.lua"] = [=[
local TokenFarm = {}
TokenFarm.__index = TokenFarm

function TokenFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, TokenFarm)
end

function TokenFarm:blocksFarming()
    return false
end

function TokenFarm:setAnchor(_cf)
end

function TokenFarm:getAnchor()
    return nil
end

function TokenFarm:start()
    self:stop()
    local services = self.app.services
    self._acc = 0
    self._conn = services.RunService.Heartbeat:Connect(function(dt)
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.tokenFarm
        if not cfg or cfg.enabled ~= true then
            return
        end

        self._acc += dt
        local interval = cfg.pulseInterval or 0.08
        if self._acc < interval then
            return
        end
        self._acc = 0

        -- Never touch pathing / movement — route farm keeps full control.
        local root = self.app.player:root()
        if not root or not self.app.player:alive() then
            return
        end

        local api = self.app.gameApi
        local radius = cfg.vacuumRadius or 32
        local maxCount = cfg.maxPerPulse or 45
        pcall(function()
            api:pulseTouchTokensInRadius(root.Position, radius, root, maxCount)
        end)
    end)
end

function TokenFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._acc = 0
    -- Do not touch pathWalk / zoneFarm — toggling tokens must not break routes.
end

return TokenFarm]=],
	["Features/ZoneFarm.lua"] = [=[
local ZoneFarm = {}
ZoneFarm.__index = ZoneFarm

function ZoneFarm.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _route = nil,
        _routeKey = "",
        _field = nil,
        _idx = 1,
        _dwellUntil = 0,
        _lcStarted = false,
        _walkGoal = nil,
        _lastMoveIssue = 0,
        _stuckSince = nil,
        _stuckBest = nil,
    }, ZoneFarm)
end

function ZoneFarm:_ensureLocalCollect()
    local th = self.app.toolHooks
    if not th then
        return
    end
    if not self._lcStarted then
        pcall(function()
            th:applyGatherPatch()
            th:ensureCollectionStarted()
        end)
        self._lcStarted = true
    end
end

function ZoneFarm:_harvestBurst()
    local th = self.app.toolHooks
    if th and th.autoHarvest then
        pcall(function()
            th:autoHarvest()
        end)
    end
end

function ZoneFarm:_routeCacheKey(fieldName, cfg)
    local custom = (self.app.config.routes and self.app.config.routes.active) or ""
    return table.concat({
        fieldName,
        cfg.routeMode or "Custom",
        custom,
        cfg.pattern or "",
        tostring(cfg.spacing or ""),
    }, "|")
end

function ZoneFarm:_pointsFromParts(parts)
    local out = {}
    for _, part in ipairs(parts or {}) do
        if typeof(part) == "Vector3" then
            out[#out + 1] = part
        elseif typeof(part) == "Instance" and part:IsA("BasePart") and part.Parent then
            out[#out + 1] = part.Position
        end
    end
    return out
end

function ZoneFarm:_rebuildRoute(fieldName)
    local cfg = self.app.config.zoneFarm or {}
    local mode = cfg.routeMode or "Custom"
    self._route = {}

    if mode == "Custom" then
        local name = self.app.config.routes and self.app.config.routes.active
        local store = self.app.routeStore
        if store and type(name) == "string" and name ~= "" and name ~= "—" then
            local pts = store:load(name)
            if type(pts) == "table" then
                self._route = pts
            end
        end
    elseif mode == "Grid" then
        local fz = self.app.fieldZones
        if fz then
            local points = fz:buildRoute(fieldName, {
                pattern = cfg.pattern or "ZigZag",
                spacing = cfg.spacing or 12,
                margin = cfg.margin or 8,
            })
            self._route = self:_pointsFromParts(points)
        end
    else
        local ff = self.app.fieldFlowers
        if ff then
            local parts = ff:buildVisitRoute(fieldName, {
                spacing = cfg.flowerSpacing or cfg.spacing or 10,
                stride = cfg.flowerStride or 2,
                maxFlowers = cfg.maxFlowers or 900,
            })
            self._route = self:_pointsFromParts(parts)
        end
    end

    self._field = fieldName
    self._idx = 1
    self._dwellUntil = 0
    self._walkGoal = nil
    self._stuckSince = nil
    self._stuckBest = nil
    self._routeKey = self:_routeCacheKey(fieldName, cfg)
    if self.app.pathWalk then
        self.app.pathWalk:clearPath()
    end
end

function ZoneFarm:_advance()
    local cfg = self.app.config.zoneFarm or {}
    local route = self._route
    if not route or #route == 0 then
        return
    end
    self._idx += 1
    if self._idx > #route then
        if cfg.loopRoute ~= false then
            self._idx = 1
        else
            self._idx = #route
        end
    end
    self._walkGoal = nil
    self._stuckSince = nil
    self._stuckBest = nil
    if self.app.pathWalk then
        self.app.pathWalk:clearPath()
    end
end

function ZoneFarm:_goalPos(target)
    local raw
    if typeof(target) == "Vector3" then
        raw = target
    elseif typeof(target) == "CFrame" then
        raw = target.Position
    elseif type(target) == "table" and target.position then
        raw = target.position
    elseif typeof(target) == "Instance" and target:IsA("BasePart") then
        raw = target.Position
    end
    if not raw then
        return nil
    end
    return Vector3.new(raw.X, raw.Y, raw.Z)
end

function ZoneFarm:_horizontalDist(a, b)
    return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

function ZoneFarm:_steerToward(root, hum, goal)
    local pw = self.app.pathWalk
    local cfg = self.app.config.zoneFarm or {}
    if pw then
        return pw:tickToward(root, hum, goal, cfg)
    end
    if hum and hum.Health > 0 then
        hum:MoveTo(goal)
    end
    return false
end

function ZoneFarm:_checkStuck(dist, now, cfg)
    if self._stuckBest == nil or dist < self._stuckBest - 0.5 then
        self._stuckBest = dist
        self._stuckSince = now
        return false
    end
    local stuckFor = now - (self._stuckSince or now)
    if stuckFor > (cfg.stuckSkipSeconds or 2.5) and dist > (cfg.arriveStuds or 6) then
        return true
    end
    return false
end

function ZoneFarm:start()
    self:stop()
    self._lcStarted = false
    local services = self.app.services
    self._conn = services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.zoneFarm
        if not cfg or not cfg.enabled then
            return
        end

        self:_ensureLocalCollect()

        local root = self.app.player:root()
        local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then
            return
        end

        if self.app.honeyConvert and self.app.honeyConvert:blocksFarming() then
            if self.app.pathWalk then
                self.app.pathWalk:releaseInputs()
            else
                hum:MoveTo(root.Position)
            end
            return
        end

        local fieldName = self.app.fieldZones:resolveFieldName(cfg.field or "Auto", root.Position)
        if not fieldName or fieldName == "" then
            return
        end

        local key = self:_routeCacheKey(fieldName, cfg)
        if self._routeKey ~= key or not self._route or #self._route == 0 then
            self:_rebuildRoute(fieldName)
        end
        if not self._route or #self._route == 0 then
            return
        end

        local now = os.clock()
        if now < self._dwellUntil then
            if self.app.pathWalk then
                self.app.pathWalk:releaseInputs()
            else
                hum:MoveTo(root.Position)
            end
            if now >= self._dwellUntil - (cfg.dwell or 0.35) + 0.05 then
                self:_harvestBurst()
            end
            return
        end

        local target = self._route[self._idx]
        local goal = self:_goalPos(target)
        if not goal then
            self:_advance()
            return
        end

        local arrive = cfg.arriveStuds or 6
        local dist = self:_horizontalDist(root.Position, goal)

        if dist > arrive then
            self._walkGoal = goal
            self:_steerToward(root, hum, goal)
            if self:_checkStuck(dist, now, cfg) then
                self:_advance()
            end
            return
        end

        if self.app.pathWalk then
            self.app.pathWalk:releaseInputs()
        else
            hum:MoveTo(root.Position)
        end
        self:_harvestBurst()
        self._dwellUntil = now + (cfg.dwell or 0.35)
        self:_advance()
    end)
end

function ZoneFarm:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    local root = self.app.player:root()
    local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
    if self.app.pathWalk then
        self.app.pathWalk:releaseInputs()
        self.app.pathWalk:clearPath()
    elseif hum then
        hum.PlatformStand = false
        pcall(function()
            hum:MoveTo(root.Position)
        end)
    end
    self._route = nil
    self._routeKey = ""
    self._field = nil
    self._idx = 1
    self._lcStarted = false
    self._walkGoal = nil
end

function ZoneFarm:invalidateRoute()
    self._routeKey = ""
end

return ZoneFarm]=],
	["Features/HoneyConvert.lua"] = [=[
local HoneyConvert = {}
HoneyConvert.__index = HoneyConvert

function HoneyConvert.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _busy = false,
        _runId = 0,
        _lastDestLabel = nil,
    }, HoneyConvert)
end

function HoneyConvert:_alive()
    local app = self.app
    if not app then
        return false
    end
    if type(app.isAlive) == "function" then
        return app:isAlive()
    end
    return app.alive ~= false and getgenv().HiveLineAlive ~= false
end

function HoneyConvert:blocksFarming()
    return self._busy == true and self:_alive()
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
    if not self:_alive() then
        return false
    end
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

function HoneyConvert:_homeCFrame()
    local store = self.app.homeStore
    if store then
        return store:get()
    end
    return nil
end

-- Primary: claimed Honeycombs stand via HRP-oriented CFrame.
-- Secondary: optional manual override from convertStore.
function HoneyConvert:_convertDestination()
    local api = self.app.gameApi
    local cf, ok, hive, stand = api:getHiveStandCFrame(nil)
    if ok and cf then
        local label = string.format(
            "hive %s/%s",
            hive and hive.Name or "?",
            stand and stand.Name or "?"
        )
        return cf, label, stand
    end

    local store = self.app.convertStore
    if store then
        local override = store:get()
        if override then
            return override, "override spot", nil
        end
    end
    return nil, nil, nil
end

function HoneyConvert:_teleportTo(cf)
    if not self:_alive() then
        return false
    end
    local root = self.app.player:root()
    if not root or typeof(cf) ~= "CFrame" then
        return false
    end
    if self.app.pathWalk then
        self.app.pathWalk:releaseInputs()
        self.app.pathWalk:clearPath()
    end
    if self.app.gameApi and self.app.gameApi.teleportHrp then
        return self.app.gameApi:teleportHrp(root, cf)
    end
    return self.app.player:teleportHrp(cf)
end

function HoneyConvert:_pressE()
    if not self:_alive() then
        return
    end
    local vim
    pcall(function()
        vim = game:GetService("VirtualInputManager")
    end)
    if vim then
        pcall(function()
            vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        end)
        task.wait(0.03)
        if not self:_alive() then
            return
        end
        pcall(function()
            vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
        return
    end
    if keypress and keyrelease then
        pcall(keypress, 0x45)
        task.wait(0.03)
        pcall(keyrelease, 0x45)
        return
    end
    pcall(function()
        local vu = self.app.services.VirtualUser
        if vu and vu.TypeKey then
            vu:TypeKey("e")
        end
    end)
end

function HoneyConvert:_waitUntilEmpty(cfg, destCf, runId)
    local api = self.app.gameApi
    local timeout = cfg.maxWait or 90
    local started = os.clock()
    local holdStuds = cfg.holdStuds or 4

    while os.clock() - started < timeout do
        if not self:_alive() or self._runId ~= runId then
            return false
        end
        task.wait(cfg.pollInterval or 0.25)
        if not self:_alive() or self._runId ~= runId then
            return false
        end
        local snap = api:readHiveSnapshot()
        local pollen = snap and snap.pollen or 0
        if pollen <= 0 then
            return true
        end

        local root = self.app.player:root()
        if root and destCf then
            local a = root.Position
            local b = destCf.Position
            local dist = (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
            if dist > holdStuds then
                self:_teleportTo(destCf)
            end
        end
    end
    return false
end

function HoneyConvert:_runConvert(runId)
    local cfg = self.app.config.honeyConvert
    local root = self.app.player:root()
    if not root or not cfg or not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    local zf = self.app.zoneFarm
    local wasZone = self.app.config.zoneFarm and self.app.config.zoneFarm.enabled
    if zf then
        zf:stop()
    end
    if self.app.pathWalk then
        self.app.pathWalk:releaseInputs()
        self.app.pathWalk:clearPath()
    end

    local lib = self.app.ui and self.app.ui.library
    local destCf, destLabel = self:_convertDestination()
    self._lastDestLabel = destLabel
    if not destCf then
        self._busy = false
        if lib and self:_alive() then
            lib:Notify("Claim a hive (Honeycombs) — no convert destination", 5)
        end
        if wasZone and zf and self:_alive() and self.app.config.zoneFarm and self.app.config.zoneFarm.enabled then
            zf:start()
        end
        return
    end

    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib then
        lib:Notify("HRP → " .. tostring(destLabel), 2)
    end

    self:_teleportTo(destCf)
    task.wait(cfg.hiveSettle or 0.35)
    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib then
        lib:Notify("Press E once — convert…", 2)
    end
    self:_pressE()
    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib then
        lib:Notify("Waiting for pollen → 0 (no more E)…", 2)
    end
    local emptied = self:_waitUntilEmpty(cfg, destCf, runId)
    if not self:_alive() or self._runId ~= runId then
        self._busy = false
        return
    end

    if lib and not emptied then
        lib:Notify("Convert timed out — pollen still left", 4)
    end

    root = self.app.player:root()
    if root and cfg.returnToHome ~= false then
        local homeCf = self:_homeCFrame()
        if homeCf then
            if lib then
                lib:Notify("HRP → home", 2)
            end
            self:_teleportTo(homeCf)
        elseif lib then
            lib:Notify("Set home (Hive tab) so farm resumes there", 4)
        end
    end

    self._busy = false
    if wasZone and zf and self:_alive() and self.app.config.zoneFarm and self.app.config.zoneFarm.enabled then
        zf:start()
    end

    if lib and self:_alive() then
        lib:Notify(emptied and "Convert done" or "Convert finished (timeout)", 2)
    end
end

function HoneyConvert:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if not self:_alive() then
            return
        end
        if not self:_shouldConvert() then
            return
        end
        self._busy = true
        local runId = self._runId
        task.spawn(function()
            local ok, err = pcall(function()
                self:_runConvert(runId)
            end)
            if not ok then
                self._busy = false
                warn("[HiveLine] convert failed:", err)
            end
        end)
    end)
end

function HoneyConvert:stop()
    self._runId = (self._runId or 0) + 1
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self._busy = false
    if self.app and self.app.pathWalk then
        pcall(function()
            self.app.pathWalk:releaseInputs()
            self.app.pathWalk:clearPath()
        end)
    end
end

return HoneyConvert
]=],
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
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        local cfg = self.app.config.qol
        if not cfg or not cfg.antiAfk then
            return
        end
        self:_pulse()
    end)

    local acc = 0
    self._pulseConn = rs.Heartbeat:Connect(function(dt)
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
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
	["Features/RouteRecorder.lua"] = [=[
local RouteRecorder = {}
RouteRecorder.__index = RouteRecorder

function RouteRecorder.new(app)
    return setmetatable({
        app = app,
        _recording = false,
        _points = {}, -- CFrame list
        _conn = nil,
        _lastPos = nil,
        _onChange = nil,
    }, RouteRecorder)
end

function RouteRecorder:onChange(fn)
    self._onChange = fn
end

function RouteRecorder:_fire()
    if self._onChange then
        pcall(self._onChange, self:pointCount(), self._recording)
    end
    if self.app.routeVisual then
        self.app.routeVisual._lastKey = ""
    end
end

function RouteRecorder:isRecording()
    return self._recording == true
end

function RouteRecorder:pointCount()
    return #(self._points or {})
end

function RouteRecorder:getPoints()
    return self._points
end

function RouteRecorder:clear()
    self._points = {}
    self._lastPos = nil
    self:_fire()
end

function RouteRecorder:_capture(root)
    return root.CFrame
end

function RouteRecorder:addWaypoint()
    local root = self.app.player:root()
    if not root then
        return false
    end
    local cf = self:_capture(root)
    self._points[#self._points + 1] = cf
    self._lastPos = cf.Position
    self:_fire()
    return true
end

function RouteRecorder:start()
    self:stop()
    self._recording = true
    self._points = {}
    self._lastPos = nil
    self:addWaypoint()
    local minStuds = (self.app.config.routes and self.app.config.routes.recordMinStuds) or 5
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            self:stop()
            return
        end
        if not self._recording then
            return
        end
        local root = self.app.player:root()
        if not root then
            return
        end
        local cf = self:_capture(root)
        local pos = cf.Position
        if not self._lastPos or (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(self._lastPos.X, 0, self._lastPos.Z)).Magnitude >= minStuds then
            self._points[#self._points + 1] = cf
            self._lastPos = pos
            self:_fire()
        end
    end)
    self:_fire()
end

function RouteRecorder:stop()
    self._recording = false
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_fire()
    return self._points
end

return RouteRecorder
]=],
	["Features/RouteVisual.lua"] = [=[
local RouteVisual = {}
RouteVisual.__index = RouteVisual

local GHOST_FOLDER = "HiveLineRouteGhosts"
local MAX_GHOSTS = 36

function RouteVisual.new(app)
    return setmetatable({
        app = app,
        _folder = nil,
        _parts = {},
        _enabled = true,
        _current = 1,
        _lastKey = "",
        _template = nil,
        _templateKey = "",
    }, RouteVisual)
end

function RouteVisual:_getFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    local existing = workspace:FindFirstChild(GHOST_FOLDER)
    if existing then
        existing:Destroy()
    end
    local f = Instance.new("Folder")
    f.Name = GHOST_FOLDER
    f.Parent = workspace
    self._folder = f
    return f
end

function RouteVisual:setEnabled(on)
    self._enabled = on ~= false
    if not self._enabled then
        self:clear()
    end
end

function RouteVisual:clear()
    for _, p in ipairs(self._parts) do
        pcall(function()
            p:Destroy()
        end)
    end
    self._parts = {}
end

function RouteVisual:_stripClone(model)
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.CanQuery = false
            d.CanTouch = false
            d.CastShadow = false
            d.Massless = true
            d.AssemblyLinearVelocity = Vector3.zero
            d.AssemblyAngularVelocity = Vector3.zero
            if d.Transparency < 1 then
                d.LocalTransparencyModifier = 0
                d.Transparency = 0.62
            end
        elseif d:IsA("Decal") or d:IsA("Texture") then
            d.Transparency = math.max(d.Transparency, 0.55)
        elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
            d:Destroy()
        elseif d:IsA("Humanoid") then
            d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
            d.PlatformStand = true
            d.WalkSpeed = 0
            d.JumpPower = 0
            pcall(function()
                d:ChangeState(Enum.HumanoidStateType.Physics)
            end)
        elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
            d.Enabled = false
        end
    end
    for _, child in ipairs(model:GetChildren()) do
        if child:IsA("Tool") then
            child:Destroy()
        end
    end
end

function RouteVisual:_tintModel(model, color, transparency)
    transparency = transparency or 0.62
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 1 then
            d.Color = color
            d.Transparency = transparency
            d.Material = Enum.Material.SmoothPlastic
        end
    end
end

function RouteVisual:_ensureTemplate()
    local char = self.app.player:character()
    if not char then
        return nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local key = tostring(char) .. ":" .. tostring(hum and hum.RigType)
    if self._template and self._template.Parent == nil and self._templateKey == key then
        return self._template
    end
    if self._template then
        pcall(function()
            self._template:Destroy()
        end)
        self._template = nil
    end
    local ok, clone = pcall(function()
        return char:Clone()
    end)
    if not ok or not clone then
        return nil
    end
    clone.Name = "GhostTemplate"
    self:_stripClone(clone)
    self._template = clone
    self._templateKey = key
    return clone
end

function RouteVisual:_fallbackGhost(cf, color)
    local model = Instance.new("Model")
    model.Name = "RouteGhost"
    local function part(name, size, offset)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Material = Enum.Material.SmoothPlastic
        p.Color = color
        p.Transparency = 0.55
        p.CFrame = cf * offset
        p.Parent = model
        return p
    end
    local torso = part("Torso", Vector3.new(2, 2, 1), CFrame.new())
    model.PrimaryPart = torso
    part("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.5, 0))
    part("Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0))
    part("Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0))
    part("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0))
    part("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0))
    return model
end

function RouteVisual:_placeGhost(cf, color, label, emphasize)
    local template = self:_ensureTemplate()
    local model
    if template then
        local ok, clone = pcall(function()
            return template:Clone()
        end)
        if ok and clone then
            model = clone
            self:_tintModel(model, color, emphasize and 0.4 or 0.65)
            local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
            if root then
                pcall(function()
                    model:PivotTo(cf)
                end)
            else
                model:Destroy()
                model = nil
            end
        end
    end
    if not model then
        model = self:_fallbackGhost(cf, color)
    end
    model.Name = "RouteGhost_" .. tostring(label or "")
    model.Parent = self:_getFolder()
    self._parts[#self._parts + 1] = model

    if emphasize then
        local anchor = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
        if anchor then
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.fromOffset(28, 16)
            bb.StudsOffset = Vector3.new(0, 3.4, 0)
            bb.AlwaysOnTop = true
            bb.Parent = anchor
            local t = Instance.new("TextLabel")
            t.BackgroundTransparency = 1
            t.Size = UDim2.fromScale(1, 1)
            t.Font = Enum.Font.GothamBold
            t.TextSize = 13
            t.TextColor3 = color
            t.TextStrokeTransparency = 0.5
            t.Text = tostring(label or "")
            t.Parent = bb
        end
    end
    return model
end

function RouteVisual:_waypointCFrame(entry, nextEntry)
    if typeof(entry) == "CFrame" then
        return entry
    end
    if type(entry) == "table" and entry.cframe then
        return entry.cframe
    end
    if type(entry) == "table" and entry.position then
        local look = entry.look or Vector3.new(0, 0, -1)
        return CFrame.lookAt(entry.position, entry.position + look)
    end
    local pos
    if typeof(entry) == "Vector3" then
        pos = entry
    elseif typeof(entry) == "Instance" and entry:IsA("BasePart") then
        pos = entry.Position
    end
    if not pos then
        return nil
    end
    local lookTarget = pos + Vector3.new(0, 0, -1)
    if nextEntry then
        local np = typeof(nextEntry) == "CFrame" and nextEntry.Position
            or (type(nextEntry) == "table" and nextEntry.position)
            or (typeof(nextEntry) == "Vector3" and nextEntry)
        if typeof(np) == "Vector3" then
            local flat = Vector3.new(np.X - pos.X, 0, np.Z - pos.Z)
            if flat.Magnitude > 0.2 then
                lookTarget = pos + flat.Unit
            end
        end
    end
    return CFrame.lookAt(pos, lookTarget)
end

function RouteVisual:_shouldShowIndex(i, n, current, stride)
    if i == 1 or i == n or i == current then
        return true
    end
    if math.abs(i - current) <= 1 then
        return true
    end
    return (i % stride) == 0
end

function RouteVisual:show(points, currentIndex)
    self:clear()
    if not self._enabled or type(points) ~= "table" or #points == 0 then
        return
    end
    self._current = tonumber(currentIndex) or 1
    local n = #points
    local stride = 1
    if n > MAX_GHOSTS then
        stride = math.ceil(n / MAX_GHOSTS)
    end

    for i, entry in ipairs(points) do
        if self:_shouldShowIndex(i, n, self._current, stride) then
            local cf = self:_waypointCFrame(entry, points[i + 1])
            if cf then
                local color = Color3.fromRGB(140, 200, 255)
                local emphasize = false
                if i == self._current then
                    color = Color3.fromRGB(255, 215, 80)
                    emphasize = true
                elseif i == 1 then
                    color = Color3.fromRGB(100, 230, 150)
                    emphasize = true
                elseif i == n then
                    color = Color3.fromRGB(255, 110, 120)
                    emphasize = true
                end
                self:_placeGhost(cf, color, i, emphasize)
            end
        end
    end
end

function RouteVisual:refreshFromState()
    if not self._enabled then
        return
    end
    local points = {}
    local idx = 1
    local zf = self.app.zoneFarm
    local rec = self.app.routeRecorder
    local store = self.app.routeStore
    local routes = self.app.config.routes

    if rec and rec:isRecording() then
        points = rec:getPoints()
    elseif zf and zf._route and #zf._route > 0 then
        points = zf._route
        idx = zf._idx or 1
    elseif routes and routes.active ~= "" and routes.active ~= "—" and store then
        points = store:loadWaypoints(routes.active) or store:load(routes.active) or {}
    end

    local p1 = points[1]
    local p1x, p1z = 0, 0
    if typeof(p1) == "CFrame" then
        p1x, p1z = p1.Position.X, p1.Position.Z
    elseif typeof(p1) == "Vector3" then
        p1x, p1z = p1.X, p1.Z
    elseif type(p1) == "table" and p1.position then
        p1x, p1z = p1.position.X, p1.position.Z
    end
    local key = table.concat({
        tostring(#points),
        tostring(idx),
        string.format("%.1f,%.1f", p1x, p1z),
        tostring(routes and routes.active or ""),
        tostring(rec and rec:isRecording()),
    }, "|")
    if key == self._lastKey then
        return
    end
    self._lastKey = key
    self:show(points, idx)
end

function RouteVisual:start()
    self:stop()
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            return
        end
        self:refreshFromState()
    end)
end

function RouteVisual:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:clear()
    if self._template then
        pcall(function()
            self._template:Destroy()
        end)
        self._template = nil
        self._templateKey = ""
    end
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
    local leftover = workspace:FindFirstChild(GHOST_FOLDER)
    if leftover then
        pcall(function()
            leftover:Destroy()
        end)
    end
    -- Also clear old disc folder if present
    local old = workspace:FindFirstChild("HiveLineRouteMarkers")
    if old then
        pcall(function()
            old:Destroy()
        end)
    end
end

return RouteVisual
]=],
	["UI/ConfigSection.lua"] = [=[
local ConfigSection = {}

function ConfigSection.build(box, library, store, afterLoad, optionsRegistry)
    local Options = optionsRegistry or {}

    if not store:hasFilesystem() then
        box:AddLabel("This executor cannot save files (writefile + isfolder).")
        return box
    end

    local names, listErr = store:list()
    if listErr then
        box:AddLabel("Config folder error: " .. tostring(listErr))
    end

    box:AddLabel("HiveLine/settings — saves toggles & sliders.")

    local configName = "default"
    box:AddInput("ConfigName", {
        Text = "Config name",
        Default = "default",
    })
    if Options.ConfigName then
        configName = Options.ConfigName.Value
        Options.ConfigName:OnChanged(function()
            configName = Options.ConfigName.Value
        end)
    end

    local listValues = names or {}
    local selected = listValues[1] or "—"
    if #listValues > 0 then
        box:AddDropdown("ConfigPick", {
            Text = "Saved configs",
            Values = listValues,
            Default = selected,
        })
        if Options.ConfigPick then
            selected = Options.ConfigPick.Value
            Options.ConfigPick:OnChanged(function()
                selected = Options.ConfigPick.Value
                configName = selected
            end)
        end
    end

    local autoloadName = store:getAutoload()
    local autoloadLbl = box:AddLabel(
        autoloadName and ("Autoload: " .. autoloadName) or "Autoload: none"
    )

    local function refreshList()
        local n, err = store:list()
        if err then
            library:Notify("List failed: " .. tostring(err), 4)
            return
        end
        if Options.ConfigPick and Options.ConfigPick.SetValues then
            Options.ConfigPick:SetValues((#n > 0 and n) or { "—" })
        end
        if n[1] then
            selected = n[1]
            configName = n[1]
            if Options.ConfigPick then
                Options.ConfigPick:SetValue(n[1])
            end
            if Options.ConfigName then
                Options.ConfigName:SetValue(n[1])
            end
        end
        library:Notify((#n > 0) and ("Configs: " .. table.concat(n, ", ")) or "No configs yet", 4)
    end

    box:AddButton({
        Text = "Save new",
        Func = function()
            if Options.ConfigName then
                configName = Options.ConfigName.Value
            end
            local name = configName
            if not name or name == "" then
                return library:Notify("Type a config name", 2)
            end
            local ok, err = store:save(name)
            if not ok then
                return library:Notify("Save failed: " .. tostring(err), 4)
            end
            library:Notify(("Saved config %q"):format(name), 3)
            refreshList()
        end,
    })

    box:AddButton({
        Text = "Load selected",
        Func = function()
            if Options.ConfigName then
                configName = Options.ConfigName.Value
            end
            if Options.ConfigPick then
                selected = Options.ConfigPick.Value
            end
            local name = (selected and selected ~= "—") and selected or configName
            local ok, err = store:load(name, afterLoad)
            if not ok then
                return library:Notify("Load failed: " .. tostring(err), 4)
            end
            library:Notify(("Loaded config %q"):format(name), 3)
        end,
    })

    box:AddButton({
        Text = "Overwrite selected",
        Func = function()
            if Options.ConfigPick then
                selected = Options.ConfigPick.Value
            end
            local name = (selected and selected ~= "—") and selected or configName
            if not name or name == "" or name == "—" then
                return library:Notify("Pick or type a config name", 2)
            end
            local ok, err = store:save(name)
            if not ok then
                return library:Notify("Overwrite failed: " .. tostring(err), 4)
            end
            library:Notify(("Updated config %q"):format(name), 3)
            refreshList()
        end,
    })

    box:AddButton({ Text = "Refresh list", Func = refreshList })

    box:AddButton({
        Text = "Set autoload",
        Func = function()
            if Options.ConfigName then
                configName = Options.ConfigName.Value
            end
            if Options.ConfigPick then
                selected = Options.ConfigPick.Value
            end
            local name = (selected and selected ~= "—") and selected or configName
            if not name or name == "" then
                return library:Notify("Pick or type a config name", 2)
            end
            local ok, err = store:setAutoload(name)
            if not ok then
                return library:Notify("Autoload failed: " .. tostring(err), 4)
            end
            autoloadLbl:SetText("Autoload: " .. name)
            library:Notify(("Autoload set to %q"):format(name), 3)
        end,
    })

    box:AddButton({
        Text = "Test save (diagnostic)",
        Func = function()
            local ok, err = store:save("_diag_test")
            library:Notify(
                ok and "Wrote HiveLine/settings/_diag_test.json" or ("Test save failed: " .. tostring(err)),
                4
            )
            refreshList()
        end,
    })

    return box
end

return ConfigSection]=],
	["UI/KontraVapeV3.lua"] = [=[
--[[ Vape v3–inspired UI (original implementation for Kontra audit). ]]

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local VapeV3 = {}
VapeV3.__index = VapeV3

local TWEEN_OPEN = TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_FAST = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_HOVER = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local DEFAULT_ACCENT = Color3.fromRGB(44, 120, 224)
local BG_MAIN = Color3.fromRGB(30, 30, 30)
local BG_CARD = Color3.fromRGB(34, 34, 34)
local BG_CARD_HOVER = Color3.fromRGB(37, 37, 37)
local TEXT_DIM = Color3.fromRGB(150, 150, 150)
local TEXT_TITLE = Color3.fromRGB(68, 68, 68)

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 5)
    c.Parent = parent
    return c
end

local function draggable(dragTarget, moveFrame)
    local dragging, dragStart, startPos, dragInput
    local function update(input)
        local delta = input.Position - dragStart
        moveFrame.Position =
            UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    dragTarget.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = moveFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    dragTarget.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            update(input)
        end
    end)
end

function VapeV3.new(opts)
    opts = opts or {}
    local self = setmetatable({
        accent = opts.accent or DEFAULT_ACCENT,
        toggleKey = opts.toggleKey or Enum.KeyCode.Insert,
        _menuKeys = opts.menuKeys,
        screenGui = nil,
        main = nil,
        tabHold = nil,
        tabFolder = nil,
        firstTab = true,
        visible = true,
        _tabs = {},
        _guiTeardown = opts._guiTeardown,
    }, VapeV3)

    local host = opts.guiHost
    local ownsScreenGui = false
    local gui

    if host and host.parent then
        gui = host.screenGui
        ownsScreenGui = host.ownsScreenGui == true
        self.guiHost = host
        self.toastParent = host.parent
    elseif opts.parent then
        gui = Instance.new("ScreenGui")
        gui.Name = opts.name or "Settings"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 120
        gui.Parent = opts.parent
        ownsScreenGui = true
        self.toastParent = gui
    else
        error("[KontraAudit] VapeV3 requires guiHost or parent (no gethui)")
    end

    self.screenGui = gui
    self._ownsScreenGui = ownsScreenGui

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.Size = UDim2.new(0, 0, 0, 0)
    main.BackgroundColor3 = BG_MAIN
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.ZIndex = 20
    local mountParent = (host and host.parent) or gui
    main.Parent = mountParent
    self.toastParent = self.toastParent or mountParent
    corner(main, 6)
    self.main = main
    self._openDropdown = nil

    local drag = Instance.new("Frame")
    drag.Name = "Drag"
    drag.BackgroundTransparency = 1
    drag.Size = UDim2.new(1, 0, 0, 40)
    drag.Parent = main
    draggable(drag, main)

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 19, 0, 16)
    title.Size = UDim2.new(0, 220, 0, 20)
    title.Font = Enum.Font.GothamSemibold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = TEXT_TITLE
    title.Text = string.upper(opts.title or "Kontra")
    title.Parent = main

    local subtitle = Instance.new("TextLabel")
    subtitle.Name = "Subtitle"
    subtitle.BackgroundTransparency = 1
    subtitle.Position = UDim2.new(0, 19, 0, 30)
    subtitle.Size = UDim2.new(0, 200, 0, 16)
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextSize = 11
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.TextColor3 = TEXT_DIM
    subtitle.Text = opts.subtitle or "security audit"
    subtitle.Parent = main

    local tabHold = Instance.new("Frame")
    tabHold.Name = "TabHold"
    tabHold.BackgroundTransparency = 1
    tabHold.Position = UDim2.new(0, 19, 0, 52)
    tabHold.Size = UDim2.new(0, 112, 0, 280)
    tabHold.Parent = main
    self.tabHold = tabHold

    local tabList = Instance.new("UIListLayout")
    tabList.Padding = UDim.new(0, 11)
    tabList.SortOrder = Enum.SortOrder.LayoutOrder
    tabList.Parent = tabHold

    local tabFolder = Instance.new("Folder")
    tabFolder.Name = "TabFolder"
    tabFolder.Parent = main
    self.tabFolder = tabFolder

    local targetSize = opts.size or Vector2.new(580, 360)
    self._targetSize = targetSize
    local startHidden = opts.startHidden ~= false
    local collapsed = startHidden
    self.visible = not collapsed

    local menuKeys = self._menuKeys
    if type(menuKeys) ~= "table" or #menuKeys == 0 then
        menuKeys = { self.toggleKey }
    end
    self._menuKeys = menuKeys

    local function keyIsMenu(key)
        for _, mk in ipairs(menuKeys) do
            if mk == key then
                return true
            end
        end
        return false
    end

    main.Size = startHidden and UDim2.fromOffset(0, 0) or UDim2.fromOffset(targetSize.X, targetSize.Y)
    main.Visible = not startHidden
    if ownsScreenGui and gui then
        gui.Enabled = true
    end

    local function setMenuOpen(open)
        collapsed = not open
        self.visible = open
        if not open then
            TweenService:Create(main, TWEEN_OPEN, { Size = UDim2.fromOffset(0, 0) }):Play()
            task.delay(0.45, function()
                if collapsed then
                    main.Visible = false
                end
            end)
        else
            main.Visible = true
            if ownsScreenGui and gui then
                gui.Enabled = true
            end
            TweenService:Create(main, TWEEN_OPEN, { Size = UDim2.fromOffset(targetSize.X, targetSize.Y) }):Play()
        end
    end

    self._inputConn = UserInputService.InputBegan:Connect(function(io, _processed)
        if self._destroyed then
            return
        end
        if io.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if not keyIsMenu(io.KeyCode) then
            return
        end
        setMenuOpen(collapsed)
    end)

    function self:setMenuVisible(open)
        if self._destroyed then
            return
        end
        setMenuOpen(open == true)
    end

    return self
end

function VapeV3:setAccent(color)
    self.accent = color
end

function VapeV3:_refreshCanvas(scroll)
    local layout = scroll:FindFirstChildOfClass("UIListLayout")
    if layout then
        task.defer(function()
            scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
        end)
    end
end

function VapeV3:_selectTab(tabBtn, tabFrame, tabTitle, indicator)
    for _, child in self.tabFolder:GetChildren() do
        if child:IsA("ScrollingFrame") then
            child.Visible = child == tabFrame
        end
    end
    for _, btn in self.tabHold:GetChildren() do
        if btn:IsA("TextButton") and btn:FindFirstChild("TabTitle") then
            local ind = btn:FindFirstChild("TabBtnIndicator")
            local ttl = btn.TabTitle
            TweenService:Create(ttl, TWEEN_HOVER, {
                TextColor3 = btn == tabBtn and Color3.new(1, 1, 1) or TEXT_DIM,
            }):Play()
            if ind then
                local goal = btn == tabBtn and UDim2.new(0, 14, 0, 2) or UDim2.new(0, 0, 0, 2)
                TweenService:Create(ind, TWEEN_FAST, { Size = goal }):Play()
            end
        end
    end
    indicator.BackgroundColor3 = self.accent
end

function VapeV3:addTab(name)
    local tabBtn = Instance.new("TextButton")
    tabBtn.Name = "TabBtn"
    tabBtn.BackgroundTransparency = 1
    tabBtn.Size = UDim2.new(1, 0, 0, 22)
    tabBtn.Text = ""
    tabBtn.Parent = self.tabHold

    local tabTitle = Instance.new("TextLabel")
    tabTitle.Name = "TabTitle"
    tabTitle.BackgroundTransparency = 1
    tabTitle.Size = UDim2.new(1, 0, 1, 0)
    tabTitle.Font = Enum.Font.Gotham
    tabTitle.TextSize = 14
    tabTitle.TextXAlignment = Enum.TextXAlignment.Left
    tabTitle.Text = name
    tabTitle.TextColor3 = TEXT_DIM
    tabTitle.Parent = tabBtn

    local indicator = Instance.new("Frame")
    indicator.Name = "TabBtnIndicator"
    indicator.BorderSizePixel = 0
    indicator.Position = UDim2.new(0, 0, 1, -2)
    indicator.Size = UDim2.new(0, 0, 0, 2)
    indicator.BackgroundColor3 = self.accent
    indicator.Parent = tabBtn
    corner(indicator, 2)

    local tab = Instance.new("ScrollingFrame")
    tab.Name = "Tab"
    tab.BackgroundTransparency = 1
    tab.BorderSizePixel = 0
    tab.Position = UDim2.new(0, 148, 0, 52)
    tab.Size = UDim2.new(1, -164, 1, -64)
    tab.ScrollBarThickness = 3
    tab.ScrollBarImageColor3 = self.accent
    tab.CanvasSize = UDim2.new()
    tab.ClipsDescendants = true
    tab.Visible = false
    tab.Parent = self.tabFolder

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = tab
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        self:_refreshCanvas(tab)
    end)

    if self.firstTab then
        self.firstTab = false
        tab.Visible = true
        tabTitle.TextColor3 = Color3.new(1, 1, 1)
        indicator.Size = UDim2.new(0, 14, 0, 2)
    end

    tabBtn.MouseButton1Click:Connect(function()
        self:_selectTab(tabBtn, tab, tabTitle, indicator)
    end)

    local api = { _scroll = tab, _ui = self, _mount = tab }

    function api:Label(text)
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, -4, 0, 18)
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextColor3 = TEXT_DIM
        lbl.Text = text
        lbl.Parent = self._mount
        self._ui:_refreshCanvas(tab)
        return lbl
    end

    function api:Button(text, callback)
        local btn = Instance.new("TextButton")
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = BG_CARD
        btn.Size = UDim2.new(1, -4, 0, 42)
        btn.Text = ""
        btn.Parent = self._mount
        corner(btn, 5)

        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Size = UDim2.new(1, -16, 1, 0)
        t.Position = UDim2.new(0, 12, 0, 0)
        t.Font = Enum.Font.Gotham
        t.TextSize = 14
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextColor3 = Color3.new(1, 1, 1)
        t.Text = text
        t.Parent = btn

        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TWEEN_HOVER, { BackgroundColor3 = BG_CARD_HOVER }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TWEEN_HOVER, { BackgroundColor3 = BG_CARD }):Play()
        end)
        btn.MouseButton1Click:Connect(function()
            pcall(callback)
        end)
        self._ui:_refreshCanvas(tab)
        return btn
    end

    function api:Toggle(text, default, callback)
        local on = default == true
        local row = Instance.new("TextButton")
        row.AutoButtonColor = false
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Text = ""
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.7, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local track = Instance.new("Frame")
        track.Name = "Track"
        track.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        track.Position = UDim2.new(1, -52, 0.5, -9)
        track.Size = UDim2.new(0, 37, 0, 18)
        track.Parent = row
        corner(track, 9)

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = self._ui.accent
        fill.BackgroundTransparency = on and 0 or 1
        fill.Size = UDim2.fromScale(1, 1)
        fill.Parent = track
        corner(fill, 9)

        local knob = Instance.new("Frame")
        knob.BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(50, 50, 50)
        knob.Position = on and UDim2.new(0.58, 0, 0.22, 0) or UDim2.new(0.13, 0, 0.22, 0)
        knob.Size = UDim2.new(0, 10, 0, 10)
        knob.Parent = track
        corner(knob, 5)

        local function paintVisual()
            fill.BackgroundColor3 = self._ui.accent
            TweenService:Create(fill, TWEEN_HOVER, { BackgroundTransparency = on and 0 or 1 }):Play()
            TweenService:Create(knob, TWEEN_FAST, {
                Position = on and UDim2.new(0.58, 0, 0.22, 0) or UDim2.new(0.13, 0, 0.22, 0),
                BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(50, 50, 50),
            }):Play()
        end

        local function fireChange()
            pcall(callback, on)
        end

        row.MouseButton1Click:Connect(function()
            on = not on
            paintVisual()
            fireChange()
        end)

        paintVisual()

        self._ui:_refreshCanvas(tab)
        return {
            Set = function(_, value)
                local nextOn = value == true
                if nextOn == on then
                    return
                end
                on = nextOn
                paintVisual()
                fireChange()
            end,
            Get = function()
                return on
            end,
        }
    end

    function api:Slider(text, min, max, default, callback, decimals)
        min = min or 0
        max = max or 100
        decimals = tonumber(decimals) or 0
        local value = math.clamp(tonumber(default) or min, min, max)

        local function formatVal(v)
            if decimals > 0 then
                return string.format("%." .. decimals .. "f", v)
            end
            return tostring(math.floor(v + 0.5))
        end

        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 52)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 4)
        ttl.Size = UDim2.new(0.65, 0, 0, 18)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 13
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local valLbl = Instance.new("TextLabel")
        valLbl.BackgroundTransparency = 1
        valLbl.Position = UDim2.new(1, -48, 0, 4)
        valLbl.Size = UDim2.new(0, 40, 0, 18)
        valLbl.Font = Enum.Font.GothamMedium
        valLbl.TextSize = 13
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.TextColor3 = self._ui.accent
        valLbl.Text = formatVal(value)
        valLbl.Parent = row

        -- Visible track
        local track = Instance.new("Frame")
        track.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        track.Position = UDim2.new(0, 12, 0, 30)
        track.Size = UDim2.new(1, -24, 0, 6)
        track.Parent = row
        corner(track, 3)

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = self._ui.accent
        fill.Size = UDim2.new((value - min) / math.max(max - min, 0.001), 0, 1, 0)
        fill.Parent = track
        corner(fill, 3)

        local knob = Instance.new("Frame")
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.Size = UDim2.fromOffset(14, 14)
        knob.Position = UDim2.new((value - min) / math.max(max - min, 0.001), 0, 0.5, 0)
        knob.Parent = track
        corner(knob, 7)

        -- Tall invisible hit target so drag isn't fiddly
        local hit = Instance.new("TextButton")
        hit.AutoButtonColor = false
        hit.Text = ""
        hit.BackgroundTransparency = 1
        hit.Position = UDim2.new(0, 8, 0, 20)
        hit.Size = UDim2.new(1, -16, 0, 28)
        hit.ZIndex = 2
        hit.Parent = row

        local function setValue(v, fire)
            value = math.clamp(v, min, max)
            if decimals > 0 then
                local m = 10 ^ decimals
                value = math.floor(value * m + 0.5) / m
            else
                value = math.floor(value + 0.5)
            end
            value = math.clamp(value, min, max)
            local alpha = (value - min) / math.max(max - min, 0.001)
            fill.Size = UDim2.new(alpha, 0, 1, 0)
            knob.Position = UDim2.new(alpha, 0, 0.5, 0)
            valLbl.Text = formatVal(value)
            if fire then
                pcall(callback, value)
            end
        end

        local function valueFromX(x)
            local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            return min + (max - min) * rel
        end

        local dragging = false
        hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                setValue(valueFromX(input.Position.X), true)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        -- Global move so drag keeps working when cursor leaves the thin bar
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                setValue(valueFromX(input.Position.X), true)
            end
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Set = function(_, v)
                setValue(v, false)
            end,
            Get = function()
                return value
            end,
        }
    end

    function api:Dropdown(text, values, default, callback)
        values = values or {}
        local selected = default or values[1] or "—"
        local open = false

        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.55, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local pickBtn = Instance.new("TextButton")
        pickBtn.AutoButtonColor = false
        pickBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        pickBtn.Position = UDim2.new(1, -148, 0.5, -12)
        pickBtn.Size = UDim2.new(0, 136, 0, 24)
        pcall(function()
            pickBtn.TextTruncate = Enum.TextTruncate.AtEnd
        end)
        pickBtn.Font = Enum.Font.GothamMedium
        pickBtn.TextSize = 12
        pickBtn.TextColor3 = Color3.new(1, 1, 1)
        pickBtn.Text = tostring(selected)
        pickBtn.Parent = row
        corner(pickBtn, 5)

        -- Float outside the clipped window so options aren't covered by rows below.
        local floatParent = self._ui.toastParent or self._ui.screenGui or row
        local list = Instance.new("ScrollingFrame")
        list.Name = "DropdownList"
        list.Visible = false
        list.BackgroundColor3 = BG_CARD
        list.BorderSizePixel = 0
        list.Position = UDim2.fromOffset(0, 0)
        list.Size = UDim2.fromOffset(120, 0)
        list.ScrollBarThickness = 2
        list.ZIndex = 500
        list.ClipsDescendants = true
        list.Parent = floatParent
        corner(list, 5)

        local function positionList()
            local parentAbs = floatParent.AbsolutePosition
            local btnAbs = pickBtn.AbsolutePosition
            local btnSize = pickBtn.AbsoluteSize
            local ox = btnAbs.X - parentAbs.X
            local oy = btnAbs.Y - parentAbs.Y + btnSize.Y + 2
            list.Position = UDim2.fromOffset(ox, oy)
            list.Size = UDim2.fromOffset(math.max(btnSize.X, 160), list.Size.Y.Offset)
        end

        local function closeList()
            open = false
            list.Visible = false
            if self._ui._openDropdown == closeList then
                self._ui._openDropdown = nil
            end
        end

        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 0)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = list

        local function setListItems(items)
            for _, c in ipairs(list:GetChildren()) do
                if c:IsA("TextButton") then
                    c:Destroy()
                end
            end
            values = items or {}
            if not table.find(values, selected) and values[1] then
                selected = values[1]
                pickBtn.Text = tostring(selected)
            end
            local h = 0
            for _, v in ipairs(values) do
                local opt = Instance.new("TextButton")
                opt.AutoButtonColor = false
                opt.BackgroundColor3 = BG_CARD_HOVER
                opt.BackgroundTransparency = 1
                opt.Size = UDim2.new(1, 0, 0, 22)
                opt.Font = Enum.Font.Gotham
                opt.TextSize = 11
                opt.TextColor3 = Color3.new(1, 1, 1)
                opt.Text = tostring(v)
                opt.ZIndex = 202
                opt.Parent = list
                opt.MouseButton1Click:Connect(function()
                    selected = v
                    pickBtn.Text = tostring(v)
                    closeList()
                    pcall(callback, v)
                end)
                h += 22
            end
            list.CanvasSize = UDim2.new(0, 0, 0, h)
            list.Size = UDim2.fromOffset(math.max(pickBtn.AbsoluteSize.X, 160), math.min(h, 180))
        end

        setListItems(values)

        pickBtn.MouseButton1Click:Connect(function()
            if open then
                closeList()
                return
            end
            if self._ui._openDropdown and self._ui._openDropdown ~= closeList then
                self._ui._openDropdown()
            end
            open = true
            positionList()
            list.Visible = #values > 0
            if #values == 0 then
                list.Visible = false
                open = false
            end
            self._ui._openDropdown = closeList
        end)

        tab:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            if open then
                closeList()
            end
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Set = function(_, v)
                selected = v
                pickBtn.Text = tostring(v)
            end,
            Get = function()
                return selected
            end,
            SetValues = function(_, items)
                setListItems(items)
            end,
        }
    end

    function api:Keybind(text, defaultKey, callback)
        local keyName = tostring(defaultKey or "None")
        if typeof(defaultKey) == "EnumItem" then
            keyName = defaultKey.Name
        end
        if keyName == "" or keyName == "Unknown" then
            keyName = "None"
        end
        local listening = false

        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.55, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local btn = Instance.new("TextButton")
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        btn.Position = UDim2.new(1, -148, 0.5, -12)
        btn.Size = UDim2.new(0, 136, 0, 24)
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 12
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Text = keyName
        btn.Parent = row
        corner(btn, 5)

        local function setKey(name, fire)
            keyName = name or "None"
            btn.Text = keyName
            btn.TextColor3 = Color3.new(1, 1, 1)
            listening = false
            if fire then
                pcall(callback, keyName)
            end
        end

        btn.MouseButton1Click:Connect(function()
            if listening then
                setKey("None", true)
                return
            end
            listening = true
            btn.Text = "…"
            btn.TextColor3 = self._ui.accent
        end)

        UserInputService.InputBegan:Connect(function(input, gp)
            if not listening then
                return
            end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Escape then
                    setKey("None", true)
                    return
                end
                setKey(input.KeyCode.Name, true)
            elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                setKey("MouseButton2", true)
            elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
                setKey("MouseButton3", true)
            end
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Get = function()
                return keyName
            end,
            Set = function(_, name)
                setKey(tostring(name or "None"), false)
            end,
        }
    end

    function api:Fold(title, defaultOpen)
        local open = defaultOpen == true
        local wrap = Instance.new("Frame")
        wrap.Name = "Fold"
        wrap.BackgroundTransparency = 1
        wrap.Size = UDim2.new(1, -4, 0, 36)
        wrap.ClipsDescendants = true
        wrap.Parent = self._mount

        local header = Instance.new("TextButton")
        header.AutoButtonColor = false
        header.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        header.Size = UDim2.new(1, 0, 0, 34)
        header.Text = ""
        header.Parent = wrap
        corner(header, 5)

        local chevron = Instance.new("TextLabel")
        chevron.BackgroundTransparency = 1
        chevron.Position = UDim2.fromOffset(10, 0)
        chevron.Size = UDim2.new(0, 18, 1, 0)
        chevron.Font = Enum.Font.GothamBold
        chevron.TextSize = 12
        chevron.TextColor3 = self._ui.accent
        chevron.Text = open and "▾" or "▸"
        chevron.Parent = header

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.fromOffset(30, 0)
        ttl.Size = UDim2.new(1, -40, 1, 0)
        ttl.Font = Enum.Font.GothamMedium
        ttl.TextSize = 13
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.fromRGB(220, 220, 220)
        ttl.Text = tostring(title or "More")
        ttl.Parent = header

        local body = Instance.new("Frame")
        body.Name = "Body"
        body.BackgroundTransparency = 1
        body.Position = UDim2.fromOffset(0, 36)
        body.Size = UDim2.new(1, 0, 0, 0)
        body.Visible = open
        body.Parent = wrap

        local bodyLayout = Instance.new("UIListLayout")
        bodyLayout.Padding = UDim.new(0, 6)
        bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
        bodyLayout.Parent = body

        local function syncSize()
            local h = open and bodyLayout.AbsoluteContentSize.Y or 0
            body.Size = UDim2.new(1, 0, 0, h)
            body.Visible = open
            wrap.Size = UDim2.new(1, -4, 0, 36 + (open and (h + 2) or 0))
            chevron.Text = open and "▾" or "▸"
            self._ui:_refreshCanvas(tab)
        end

        bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if open then
                syncSize()
            end
        end)

        header.MouseButton1Click:Connect(function()
            open = not open
            syncSize()
        end)

        self._ui:_refreshCanvas(tab)
        return setmetatable({
            _scroll = tab,
            _ui = self._ui,
            _mount = body,
            _wrap = wrap,
            _sync = syncSize,
        }, { __index = api })
    end

    function api:Textbox(text, default, callback)
        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.45, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local box = Instance.new("TextBox")
        box.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        box.Position = UDim2.new(1, -148, 0.5, -12)
        box.Size = UDim2.new(0, 136, 0, 24)
        box.Font = Enum.Font.Gotham
        box.TextSize = 12
        box.TextColor3 = Color3.new(1, 1, 1)
        box.Text = tostring(default or "")
        box.ClearTextOnFocus = false
        box.Parent = row
        corner(box, 5)

        -- Always sync — previously only fired when Enter was pressed, so Save never saw typed names.
        box.FocusLost:Connect(function()
            pcall(callback, box.Text)
        end)
        box:GetPropertyChangedSignal("Text"):Connect(function()
            pcall(callback, box.Text)
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Get = function()
                return box.Text
            end,
            Set = function(_, v)
                box.Text = tostring(v or "")
                pcall(callback, box.Text)
            end,
        }
    end

    return api
end

function VapeV3:notify(title, desc)
    local hold = Instance.new("TextButton")
    hold.BackgroundTransparency = 1
    hold.Size = UDim2.fromScale(1, 1)
    hold.Text = ""
    hold.ZIndex = 100
    hold.Parent = self.toastParent or self.screenGui

    local frame = Instance.new("Frame")
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.new(0.5, 0, 0.5, 0)
    frame.Size = UDim2.fromOffset(320, 0)
    frame.BackgroundColor3 = BG_CARD
    frame.Parent = hold
    corner(frame, 6)

    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Position = UDim2.new(0, 14, 0, 12)
    t.Size = UDim2.new(1, -28, 0, 20)
    t.Font = Enum.Font.GothamSemibold
    t.TextSize = 14
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = Color3.new(1, 1, 1)
    t.Text = title
    t.Parent = frame

    local d = Instance.new("TextLabel")
    d.BackgroundTransparency = 1
    d.Position = UDim2.new(0, 14, 0, 34)
    d.Size = UDim2.new(1, -28, 0, 40)
    d.Font = Enum.Font.Gotham
    d.TextSize = 13
    d.TextWrapped = true
    d.TextXAlignment = Enum.TextXAlignment.Left
    d.TextYAlignment = Enum.TextYAlignment.Top
    d.TextColor3 = TEXT_DIM
    d.Text = desc
    d.Parent = frame

    TweenService:Create(frame, TWEEN_OPEN, { Size = UDim2.fromOffset(320, 120) }):Play()
    task.delay(4, function()
        if hold.Parent then
            hold:Destroy()
        end
    end)
    hold.MouseButton1Click:Connect(function()
        hold:Destroy()
    end)
end

function VapeV3:destroy()
    self._destroyed = true
    self.visible = false
    if self._inputConn then
        self._inputConn:Disconnect()
        self._inputConn = nil
    end
    if self._openDropdown then
        pcall(self._openDropdown)
        self._openDropdown = nil
    end
    local teardown = self._guiTeardown
    if teardown then
        pcall(teardown, self.guiHost)
        return
    end
    if self.main then
        pcall(function()
            self.main:Destroy()
        end)
        self.main = nil
    end
    if self.guiHost and self.guiHost.layerRoot then
        pcall(function()
            self.guiHost.layerRoot:Destroy()
        end)
    elseif self._ownsScreenGui and self.screenGui then
        pcall(function()
            self.screenGui:Destroy()
        end)
        self.screenGui = nil
    end
end

return VapeV3]=],
	["UI/App.lua"] = [=[
local UI = {}

local ACCENT = Color3.fromRGB(52, 132, 235)
local HONEY = Color3.fromRGB(255, 176, 32)

local function loadKontraUi()
    local read = readfile or (syn and syn.readfile)
    local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"
    local src = read(ROOT .. "/UI/KontraVapeV3.lua") or read("HiveLine/UI/KontraVapeV3.lua")
    return loadstring(src, "KontraVapeV3")()
end

function UI.build(ctx)
    local state = ctx.state
    local ConfigSection = ctx.configSection
    local ConfigStoreMod = ctx.configStore
    local VapeV3 = loadKontraUi()
    local Library = { Unloaded = false }
    local Toggles, Options = {}, {}
    local toggleHooks, optionHooks = {}, {}
    local toggleHandles, optionHandles = {}, {}

    local versionTag = getgenv().HIVELINE_VERSION or "?"
    local playerGui = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")
    local kontra = VapeV3.new({
        parent = playerGui,
        name = "HiveLineKontra",
        title = "HiveLine",
        subtitle = versionTag .. " · routes + convert",
        accent = state.config.visual.honeyTheme ~= false and HONEY or ACCENT,
        size = Vector2.new(560, 420),
        toggleKey = Enum.KeyCode.Delete,
        menuKeys = { Enum.KeyCode.Delete },
        startHidden = false,
    })
    Library._kontra = kontra

    function Library:Notify(msg)
        kontra:notify("HiveLine", tostring(msg or ""))
    end
    function Library:Toggle(v)
        kontra:setMenuVisible(type(v) == "boolean" and v or not kontra.visible)
    end
    function Library:Unload()
        kontra:destroy()
    end
    function Library:OnUnload(fn)
        Library._onUnload = fn
    end

    local function unloadScript()
        -- Hard kill even if button is clicked twice / GUI already dying.
        Library.Unloaded = true
        getgenv().HiveLineAlive = false
        if state then
            state.alive = false
        end
        pcall(function()
            local kill = rawget(getgenv(), "HiveLineUnload")
            if type(kill) == "function" then
                kill()
            elseif Library._onUnload then
                Library._onUnload()
            elseif ctx.onUnload then
                ctx.onUnload()
            end
        end)
        pcall(function()
            Library:Unload()
        end)
        for _, child in ipairs(playerGui:GetChildren()) do
            if child.Name == "HiveLineKontra" or tostring(child.Name):find("HiveLine") then
                pcall(function()
                    child:Destroy()
                end)
            end
        end
        getgenv().Toggles = nil
        getgenv().Options = nil
        pcall(function()
            _G.Toggles = nil
            _G.Options = nil
        end)
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "HiveLine",
                Text = "Unloaded — all processes stopped",
                Duration = 4,
            })
        end)
    end

    local function wrapSection(tabApi)
        local box = {}
        function box:AddLabel(text)
            local lbl = tabApi:Label(tostring(text or " "))
            return { SetText = function(_, t)
                lbl.Text = tostring(t or "")
            end }
        end
        function box:AddToggle(name, opts)
            toggleHooks[name] = {}
            Toggles[name] = {
                Type = "Toggle",
                Value = opts.Default == true,
                SetValue = function(_, v)
                    local h = toggleHandles[name]
                    if h then
                        h:Set(v == true)
                    end
                end,
                OnChanged = function(_, fn)
                    toggleHooks[name][#toggleHooks[name] + 1] = fn
                end,
            }
            toggleHandles[name] = tabApi:Toggle(opts.Text, opts.Default == true, function(v)
                Toggles[name].Value = v
                for _, fn in ipairs(toggleHooks[name]) do
                    task.spawn(fn)
                end
            end)
            return box
        end
        function box:AddSlider(name, opts)
            local dec = opts.Rounding or 0
            local start = opts.Default or opts.Min
            optionHooks[name] = {}
            Options[name] = {
                Type = "Slider",
                Value = start,
                SetValue = function(_, v)
                    local h = optionHandles[name]
                    if h then
                        h:Set(tonumber(v) or start)
                    end
                    Options[name].Value = tonumber(v) or start
                    for _, fn in ipairs(optionHooks[name]) do
                        task.spawn(fn)
                    end
                end,
                OnChanged = function(_, fn)
                    optionHooks[name][#optionHooks[name] + 1] = fn
                end,
            }
            optionHandles[name] = tabApi:Slider(opts.Text, opts.Min, opts.Max, start, function(v)
                Options[name].Value = v
                for _, fn in ipairs(optionHooks[name]) do
                    task.spawn(fn)
                end
            end, dec)
            return box
        end
        function box:AddDropdown(name, opts)
            local values = opts.Values or {}
            optionHooks[name] = {}
            Options[name] = {
                Type = "Dropdown",
                Value = opts.Default or values[1],
                SetValue = function(_, v)
                    local h = optionHandles[name]
                    if h then
                        h:Set(v)
                    end
                    Options[name].Value = v
                    for _, fn in ipairs(optionHooks[name]) do
                        task.spawn(fn)
                    end
                end,
                SetValues = function(_, v)
                    local h = optionHandles[name]
                    if h and h.SetValues then
                        h:SetValues(v)
                    end
                end,
                OnChanged = function(_, fn)
                    optionHooks[name][#optionHooks[name] + 1] = fn
                end,
            }
            optionHandles[name] = tabApi:Dropdown(opts.Text, values, Options[name].Value, function(v)
                Options[name].Value = v
                for _, fn in ipairs(optionHooks[name]) do
                    task.spawn(fn)
                end
            end)
            return box
        end
        function box:AddInput(name, opts)
            optionHooks[name] = {}
            Options[name] = {
                Type = "Input",
                Value = opts.Default or "",
                SetValue = function(_, v)
                    local h = optionHandles[name]
                    if h then
                        h:Set(v)
                    end
                    Options[name].Value = v
                    for _, fn in ipairs(optionHooks[name]) do
                        task.spawn(fn)
                    end
                end,
                OnChanged = function(_, fn)
                    optionHooks[name][#optionHooks[name] + 1] = fn
                end,
            }
            optionHandles[name] = tabApi:Textbox(opts.Text, opts.Default or "", function(v)
                Options[name].Value = v
                for _, fn in ipairs(optionHooks[name]) do
                    task.spawn(fn)
                end
            end)
            return box
        end
        function box:AddButton(textOrOpts, func)
            local text, cb = textOrOpts, func
            if type(textOrOpts) == "table" then
                text, cb = textOrOpts.Text, textOrOpts.Func
            end
            tabApi:Button(text, cb)
            return box
        end
        return box
    end

    local function tabProxy(tab)
        return {
            AddLeftGroupbox = function(_, title)
                tab:Label("— " .. title)
                return wrapSection(tab)
            end,
        }
    end

    local Farm = tabProxy(kontra:addTab("Farm"))
    local Routes = tabProxy(kontra:addTab("Routes"))
    local Character = tabProxy(kontra:addTab("Character"))
    local Hive = tabProxy(kontra:addTab("Hive"))
    local Tokens = tabProxy(kontra:addTab("Tokens"))
    local Settings = tabProxy(kontra:addTab("Settings"))

    local zoneFieldNames = { "Auto" }
    for _, n in ipairs(state.fieldZones:fieldNames()) do
        zoneFieldNames[#zoneFieldNames + 1] = n
    end

    local routeNames = { "—" }
    local savedRoutes = select(1, state.routeStore:list()) or {}
    for _, n in ipairs(savedRoutes) do
        routeNames[#routeNames + 1] = n
    end

    local function toggleVal(name, fb)
        local e = Toggles[name]
        return e and e.Value or fb
    end
    local function optVal(name, fb)
        local e = Options[name]
        return e and e.Value or fb
    end

    local function syncMovement()
        local mv = state.config.movement
        mv.walkSpeed = optVal("WalkSpeed", mv.walkSpeed)
        mv.jumpPower = optVal("JumpPower", mv.jumpPower)
        mv.overrideWalkSpeed = toggleVal("OverrideWalkSpeed", mv.overrideWalkSpeed ~= false)
        mv.overrideJumpPower = toggleVal("OverrideJumpPower", mv.overrideJumpPower == true)
        mv.useCframeSteps = toggleVal("UseCframeSteps", mv.useCframeSteps == true)
        if mv.overrideWalkSpeed or mv.overrideJumpPower then
            state.movement:apply(mv)
        else
            state.movement:restore()
        end
    end

    local function syncHarvest()
        state.config.harvest.enabled = toggleVal("HarvestEnabled", state.config.harvest.enabled ~= false)
    end

    local function syncZoneFarm()
        local zf = state.config.zoneFarm
        zf.enabled = toggleVal("ZoneFarmEnabled", zf.enabled == true)
        zf.field = optVal("ZoneFarmField", zf.field or "Auto")
        zf.routeMode = optVal("ZoneFarmRouteMode", zf.routeMode or "Custom")
        zf.pattern = optVal("ZoneFarmPattern", zf.pattern or "ZigZag")
        zf.spacing = optVal("ZoneFarmSpacing", zf.spacing or 12)
        local dwellCs = optVal("ZoneFarmDwell", math.floor((zf.dwell or 0.38) * 100))
        zf.dwell = math.clamp(dwellCs / 100, 0.1, 1.2)
        local routes = state.config.routes
        local picked = optVal("ActiveRouteName", routes.active or "")
        if picked and picked ~= "—" then
            routes.active = picked
        end
        routes.recordMinStuds = optVal("RouteRecordSpacing", routes.recordMinStuds or 5)
        state.zoneFarm:invalidateRoute()
        if zf.enabled then
            state.zoneFarm:start()
        else
            state.zoneFarm:stop()
        end
    end

    local applyRoute
    local routeStatus
    local homeLbl

    local function syncActiveRouteOnly()
        local routes = state.config.routes
        routes.recordMinStuds = optVal("RouteRecordSpacing", routes.recordMinStuds or 5)
        local picked = optVal("ActiveRouteName", routes.active or "")
        if picked and picked ~= "—" and applyRoute then
            applyRoute(picked, false)
        end
    end

    local function syncTokenFarm()
        local tf = state.config.tokenFarm
        local on = toggleVal("TokenFarmEnabled", tf.enabled == true)
        tf.vacuumRadius = optVal("TokenVacuumRadius", tf.vacuumRadius or 32)
        tf.maxPerPulse = optVal("TokenMaxPerPulse", tf.maxPerPulse or 45)
        tf.enabled = on
        if on then
            state.tokenFarm:start()
        else
            state.tokenFarm:stop()
        end
    end

    local function syncConvert()
        local hc = state.config.honeyConvert
        hc.enabled = toggleVal("HoneyConvertEnabled", hc.enabled == true)
        hc.minFillRatio = (optVal("ConvertFillPct", 93)) / 100
        if hc.enabled then
            state.honeyConvert:start()
        else
            state.honeyConvert:stop()
        end
    end

    local function syncVisual()
        state.config.visual.routeMarkers = toggleVal("RouteMarkers", state.config.visual.routeMarkers ~= false)
        state.routeVisual:setEnabled(state.config.visual.routeMarkers)
        if state.config.visual.routeMarkers then
            state.routeVisual:start()
        else
            state.routeVisual:stop()
        end
        kontra:setAccent(toggleVal("HoneyTheme", state.config.visual.honeyTheme ~= false) and HONEY or ACCENT)
    end

    local function resyncAll()
        syncMovement()
        syncHarvest()
        syncZoneFarm()
        syncTokenFarm()
        syncConvert()
        syncVisual()
    end

    local function readInput(name, fallback)
        local h = optionHandles[name]
        if h and h.Get then
            local v = h:Get()
            if type(v) == "string" and v ~= "" then
                Options[name].Value = v
                return v
            end
        end
        return optVal(name, fallback)
    end

    local function refreshRouteDropdown(announce)
        local names, err = state.routeStore:list()
        names = names or {}
        local vals = (#names > 0 and names) or { "—" }
        if Options.ActiveRouteName then
            Options.ActiveRouteName:SetValues(vals)
            local active = state.config.routes.active
            if active ~= "" and active ~= "—" and table.find(vals, active) then
                Options.ActiveRouteName.Value = active
                local h = optionHandles.ActiveRouteName
                if h then
                    h:Set(active)
                end
            else
                Options.ActiveRouteName.Value = vals[1]
                local h = optionHandles.ActiveRouteName
                if h then
                    h:Set(vals[1])
                end
                if vals[1] ~= "—" then
                    state.config.routes.active = vals[1]
                end
            end
        end
        if announce then
            if err then
                Library:Notify("List error: " .. tostring(err))
            elseif #names == 0 then
                Library:Notify("No saved routes found")
            else
                Library:Notify(#names .. " route(s): " .. table.concat(names, ", "))
            end
        end
        if routeStatus then
            routeStatus:SetText(#names == 0 and "Saved routes: none" or ("Saved routes: " .. #names))
        end
        return vals, names
    end

    applyRoute = function(name, announce)
        if not name or name == "" or name == "—" then
            return false
        end
        local pts, err = state.routeStore:load(name)
        if type(pts) ~= "table" or #pts < 2 then
            if announce then
                Library:Notify("Can't load " .. tostring(name) .. (err and (": " .. err) or ""))
            end
            return false
        end
        state.config.routes.active = name
        state.config.zoneFarm.routeMode = "Custom"
        if Options.ZoneFarmRouteMode then
            Options.ZoneFarmRouteMode.Value = "Custom"
            local h = optionHandles.ZoneFarmRouteMode
            if h then
                h:Set("Custom")
            end
        end
        if Options.ActiveRouteName then
            Options.ActiveRouteName.Value = name
            local h = optionHandles.ActiveRouteName
            if h then
                h:Set(name)
            end
        end
        state.zoneFarm:invalidateRoute()
        if state.routeVisual then
            state.routeVisual._lastKey = ""
            state.routeVisual:setEnabled(state.config.visual.routeMarkers ~= false)
            state.routeVisual:refreshFromState()
        end
        if routeStatus then
            routeStatus:SetText(string.format("Active: %s (%d pts)", name, #pts))
        end
        if announce then
            Library:Notify("Using route “" .. name .. "” · " .. #pts .. " pts")
        end
        return true
    end

    local F = Farm:AddLeftGroupbox("Farm")
    F:AddLabel("Select a route below, turn on ghosts, then Run farm.")
    F:AddToggle("ZoneFarmEnabled", { Text = "Run farm", Default = state.config.zoneFarm.enabled == true })
    F:AddToggle("HarvestEnabled", { Text = "Harvest on stops", Default = state.config.harvest.enabled ~= false })
    F:AddToggle("RouteMarkers", { Text = "Show ghost path", Default = state.config.visual.routeMarkers ~= false })
    F:AddDropdown("ActiveRouteName", {
        Text = "Route",
        Values = routeNames,
        Default = state.config.routes.active ~= "" and state.config.routes.active or "—",
    })
    F:AddButton({
        Text = "Refresh routes",
        Func = function()
            refreshRouteDropdown(true)
        end,
    })
    F:AddButton({
        Text = "Use selected route",
        Func = function()
            local name = Options.ActiveRouteName and Options.ActiveRouteName.Value
            applyRoute(name, true)
        end,
    })
    F:AddDropdown("ZoneFarmRouteMode", {
        Text = "Path source",
        Values = { "Custom", "Grid", "Flowers" },
        Default = state.config.zoneFarm.routeMode or "Custom",
    })
    F:AddDropdown("ZoneFarmField", {
        Text = "Field tag",
        Values = zoneFieldNames,
        Default = state.config.zoneFarm.field or "Auto",
    })
    F:AddSlider("ZoneFarmDwell", {
        Text = "Stop time (cs)",
        Default = (state.config.zoneFarm.dwell or 0.38) * 100,
        Min = 10,
        Max = 120,
        Rounding = 0,
    })

    local Adv = Farm:AddLeftGroupbox("Grid / flowers")
    Adv:AddDropdown("ZoneFarmPattern", {
        Text = "Grid pattern",
        Values = { "ZigZag", "Spiral", "BreakBurst" },
        Default = state.config.zoneFarm.pattern or "ZigZag",
    })
    Adv:AddSlider("ZoneFarmSpacing", {
        Text = "Grid spacing",
        Default = state.config.zoneFarm.spacing or 12,
        Min = 6,
        Max = 24,
        Rounding = 0,
    })

    local B = Routes:AddLeftGroupbox("Record & save")
    B:AddLabel("Walk → Start recording → Stop → type a name → Save")
    routeStatus = B:AddLabel("Saved routes: …")
    B:AddInput("RouteSaveName", { Text = "Name", Default = "field_route" })
    B:AddSlider("RouteRecordSpacing", {
        Text = "Point spacing",
        Default = state.config.routes.recordMinStuds or 5,
        Min = 3,
        Max = 16,
        Rounding = 0,
    })
    B:AddButton({
        Text = "Start recording",
        Func = function()
            if state.config.visual.routeMarkers ~= false then
                state.routeVisual:setEnabled(true)
                state.routeVisual:start()
            end
            state.routeRecorder:start()
            Library:Notify("Recording")
        end,
    })
    B:AddButton({
        Text = "Stop recording",
        Func = function()
            state.routeRecorder:stop()
            Library:Notify("Stopped · " .. state.routeRecorder:pointCount() .. " points")
        end,
    })
    B:AddButton({
        Text = "Add point here",
        Func = function()
            state.routeRecorder:addWaypoint()
        end,
    })
    B:AddButton({
        Text = "Clear draft",
        Func = function()
            state.routeRecorder:clear()
            if state.routeVisual then
                state.routeVisual._lastKey = ""
                state.routeVisual:clear()
            end
            Library:Notify("Draft cleared")
        end,
    })
    B:AddButton({
        Text = "Save route",
        Func = function()
            local name = readInput("RouteSaveName", "field_route")
            local pts = state.routeRecorder:getPoints()
            if #pts < 2 then
                return Library:Notify("Need 2+ points — record first")
            end
            local field = optVal("ZoneFarmField", "Auto")
            local ok, result = state.routeStore:save(name, pts, field)
            if not ok then
                return Library:Notify("Save failed: " .. tostring(result))
            end
            local clean = result or state.routeStore:sanitizeName(name) or name
            local vals = refreshRouteDropdown(false)
            applyRoute(clean, false)
            routeStatus:SetText("Saved “" .. clean .. "” · " .. #pts .. " pts · list " .. tostring(#vals))
            Library:Notify("Saved “" .. clean .. "” (" .. #pts .. " pts)")
        end,
    })
    B:AddButton({
        Text = "Delete selected",
        Func = function()
            local name = Options.ActiveRouteName and Options.ActiveRouteName.Value
            if not name or name == "—" then
                return Library:Notify("Pick a route on Farm tab first")
            end
            local ok, err = state.routeStore:delete(name)
            if not ok then
                return Library:Notify("Delete failed: " .. tostring(err))
            end
            if state.config.routes.active == name then
                state.config.routes.active = ""
            end
            refreshRouteDropdown(false)
            if state.routeVisual then
                state.routeVisual._lastKey = ""
                state.routeVisual:clear()
            end
            Library:Notify("Deleted “" .. name .. "”")
        end,
    })

    state.routeRecorder:onChange(function(count, recording)
        if not routeStatus then
            return
        end
        if recording then
            routeStatus:SetText("Recording… " .. tostring(count) .. " points")
        else
            local names = select(1, state.routeStore:list()) or {}
            routeStatus:SetText(string.format("Draft %d · saved %d", count, #names))
        end
    end)

    local C = Character:AddLeftGroupbox("Movement")
    C:AddLabel("Lock walk speed so bee/field boosts cannot change it.")
    C:AddToggle("OverrideWalkSpeed", {
        Text = "Lock walk speed",
        Default = state.config.movement.overrideWalkSpeed ~= false,
    })
    C:AddSlider("WalkSpeed", {
        Text = "Walk speed",
        Default = state.config.movement.walkSpeed,
        Min = 16,
        Max = 150,
        Rounding = 0,
    })
    C:AddToggle("OverrideJumpPower", {
        Text = "Override jump power",
        Default = state.config.movement.overrideJumpPower == true,
    })
    C:AddSlider("JumpPower", {
        Text = "Jump power",
        Default = state.config.movement.jumpPower,
        Min = 50,
        Max = 200,
        Rounding = 0,
    })
    C:AddToggle("UseCframeSteps", {
        Text = "Use CFrame steps (pathing)",
        Default = state.config.movement.useCframeSteps == true,
    })

    local T = Tokens:AddLeftGroupbox("Passive collect")
    T:AddLabel("Touches tokens near you while you keep farming the route. No teleports.")
    T:AddToggle("TokenFarmEnabled", {
        Text = "Collect tokens on route",
        Default = state.config.tokenFarm.enabled == true,
    })
    T:AddSlider("TokenVacuumRadius", {
        Text = "Pickup radius",
        Default = state.config.tokenFarm.vacuumRadius or 32,
        Min = 10,
        Max = 80,
        Rounding = 0,
    })
    T:AddSlider("TokenMaxPerPulse", {
        Text = "Max tokens / pulse",
        Default = state.config.tokenFarm.maxPerPulse or 45,
        Min = 8,
        Max = 80,
        Rounding = 0,
    })

    local H = Hive:AddLeftGroupbox("Home & convert")
    H:AddLabel("Convert = claimed Honeycombs stand (HRP). Home = field resume after convert.")
    homeLbl = H:AddLabel("Home: not set")
    local hiveLbl = H:AddLabel("Hive: …")
    local overrideLbl = H:AddLabel("Override: off (use claimed hive)")
    local function refreshHomeLbl()
        local cf = state.homeStore:get()
        if cf then
            local p = cf.Position
            homeLbl:SetText(string.format("Home: %.0f, %.0f, %.0f", p.X, p.Y, p.Z))
        else
            homeLbl:SetText("Home: not set — stand on field and tap Set home")
        end
    end
    local function refreshHiveLbl()
        if state.gameApi and state.gameApi.describeOwnedHive then
            hiveLbl:SetText(state.gameApi:describeOwnedHive())
        else
            hiveLbl:SetText("Hive: ?")
        end
        local cf = state.convertStore and state.convertStore:get()
        if cf then
            local p = cf.Position
            overrideLbl:SetText(string.format("Override: %.0f, %.0f, %.0f (manual)", p.X, p.Y, p.Z))
        else
            overrideLbl:SetText("Override: off (use claimed hive)")
        end
    end
    refreshHomeLbl()
    refreshHiveLbl()
    H:AddButton({
        Text = "Set home (current HRP)",
        Func = function()
            local root = state.player:root()
            if root and state.homeStore:setFromRoot(root) then
                refreshHomeLbl()
                Library:Notify("Home saved for return after convert")
            end
        end,
    })
    H:AddButton({
        Text = "Teleport to claimed hive",
        Func = function()
            local root = state.player:root()
            if root and state.gameApi:teleportToHive(nil, root) then
                refreshHiveLbl()
                Library:Notify("HRP → claimed hive stand")
            else
                Library:Notify("No claimed hive found")
            end
        end,
    })
    H:AddButton({
        Text = "Override convert (current HRP)",
        Func = function()
            local root = state.player:root()
            if root and state.convertStore:setFromRoot(root) then
                refreshHiveLbl()
                Library:Notify("Manual convert override saved (secondary)")
            end
        end,
    })
    H:AddButton({
        Text = "Clear override (use hive)",
        Func = function()
            state.convertStore._cf = nil
            if isfile and delfile and isfile("HiveLine/convert_spot.json") then
                pcall(delfile, "HiveLine/convert_spot.json")
            end
            refreshHiveLbl()
            Library:Notify("Using claimed hive for convert")
        end,
    })
    H:AddButton({
        Text = "Teleport to home",
        Func = function()
            local root = state.player:root()
            local cf = state.homeStore:get()
            if root and cf and state.player:teleportHrp(cf) then
                Library:Notify("HRP → home")
            else
                Library:Notify("Set home first")
            end
        end,
    })
    H:AddToggle("HoneyConvertEnabled", {
        Text = "Auto convert when bag full",
        Default = state.config.honeyConvert.enabled == true,
    })
    H:AddSlider("ConvertFillPct", {
        Text = "Convert at bag %",
        Default = math.floor((state.config.honeyConvert.minFillRatio or 0.93) * 100),
        Min = 70,
        Max = 100,
        Rounding = 0,
    })

    local S = Settings:AddLeftGroupbox("Menu")
    S:AddButton("Unload", unloadScript)
    S:AddToggle("HoneyTheme", { Text = "Honey accent", Default = state.config.visual.honeyTheme ~= false })
    ConfigSection.build(S, Library, ConfigStoreMod.new("HiveLine/settings"), resyncAll, Options)

    local function bindT(n, fn)
        if Toggles[n] then
            Toggles[n]:OnChanged(fn)
        end
    end
    local function bindO(n, fn)
        if Options[n] then
            Options[n]:OnChanged(fn)
        end
    end
    bindT("ZoneFarmEnabled", syncZoneFarm)
    bindT("HarvestEnabled", syncHarvest)
    bindT("RouteMarkers", syncVisual)
    bindT("TokenFarmEnabled", syncTokenFarm)
    bindO("TokenVacuumRadius", syncTokenFarm)
    bindO("TokenMaxPerPulse", syncTokenFarm)
    bindT("HoneyConvertEnabled", syncConvert)
    bindT("HoneyTheme", syncVisual)
    bindO("ZoneFarmRouteMode", syncZoneFarm)
    bindO("ZoneFarmField", function()
        syncZoneFarm()
        refreshRouteDropdown()
    end)
    bindO("ZoneFarmPattern", syncZoneFarm)
    bindO("ZoneFarmSpacing", syncZoneFarm)
    bindO("ZoneFarmDwell", syncZoneFarm)
    bindO("ActiveRouteName", syncActiveRouteOnly)
    bindO("RouteRecordSpacing", syncActiveRouteOnly)
    bindT("OverrideWalkSpeed", syncMovement)
    bindT("OverrideJumpPower", syncMovement)
    bindT("UseCframeSteps", syncMovement)
    bindO("WalkSpeed", syncMovement)
    bindO("JumpPower", syncMovement)
    bindO("ConvertFillPct", syncConvert)

    getgenv().Toggles = Toggles
    getgenv().Options = Options
    _G.Toggles = Toggles
    _G.Options = Options
    resyncAll()
    refreshRouteDropdown()

    Library:OnUnload(function()
        if ctx.onUnload then
            ctx.onUnload()
        end
    end)

    return { library = Library }
end

return UI]=],
}
local function ensure(p)
	if not isfolder(p) then makefolder(p) end
end
ensure(ROOT)
for path, src in pairs(files) do
	local parts = {}
	for seg in string.gmatch(path, "[^/]+") do
		parts[#parts + 1] = seg
	end
	for i = 1, #parts - 1 do
		ensure(ROOT .. "/" .. table.concat(parts, "/", 1, i))
	end
	local full = ROOT .. "/" .. path
	writefile(full, src)
	print("[HiveLine] wrote", full)
end
writefile(ROOT .. "/VERSION.txt", "v139")
getgenv().BSS_ROOT = ROOT
local chunk = loadstring(files["init.lua"], ROOT .. "/init.lua")
if chunk then
    local ok, err = pcall(chunk)
    if not ok then
        warn("[HiveLine] init failed:", err)
    end
end