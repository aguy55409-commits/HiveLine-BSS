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
end