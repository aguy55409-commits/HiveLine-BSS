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
