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
end