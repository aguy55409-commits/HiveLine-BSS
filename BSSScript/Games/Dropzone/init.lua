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
    local SilentAim = import("Games/Dropzone/Features/SilentAim.lua")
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
        silentAim = nil,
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
    state.silentAim = SilentAim.new(state)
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
                state.config.combat.silentAim = false
            end
            if state.config.viewmodel then
                state.config.viewmodel.enabled = false
            end
            if state.config.lunge then
                state.config.lunge.enabled = false
            end
        end

        for _, key in ipairs({ "lootEsp", "playerEsp", "combatFeed", "combatAssist", "silentAim", "viewmodel", "lunge", "antiAfk" }) do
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
    if state.config.combat.silentAim then
        state.silentAim:start()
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
