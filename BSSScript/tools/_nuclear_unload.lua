-- Standalone: paste or execute via Potassium (no HiveLine required).
pcall(function()
    getgenv().HiveLineAlive = false
    local function stopFeat(f)
        if type(f) == "table" and type(f.stop) == "function" then
            pcall(function()
                f:stop()
            end)
        end
    end
    local h = rawget(getgenv(), "HiveLine")
    if type(h) == "table" then
        h.alive = false
        if h.config and h.config.combat then
            h.config.combat.silentAim = false
            h.config.combat.rapidFire = false
            h.config.combat.instantReload = false
            h.config.combat.wallbang = false
            h.config.combat.aimlock = false
        end
        if h.config then
            if h.config.playerEsp then
                h.config.playerEsp.enabled = false
            end
            if h.config.lootEsp then
                h.config.lootEsp.enabled = false
            end
        end
        for _, k in ipairs({
            "weaponMods",
            "silentAim",
            "playerEsp",
            "lootEsp",
            "combatAssist",
            "combatFeed",
            "viewmodel",
            "lunge",
            "antiAfk",
        }) do
            stopFeat(h[k])
        end
        if h.gameApi and h.gameApi.disconnect then
            pcall(function()
                h.gameApi:disconnect()
            end)
        end
        if type(h._connections) == "table" then
            for _, conn in ipairs(h._connections) do
                pcall(function()
                    conn:Disconnect()
                end)
            end
            h._connections = {}
        end
        pcall(function()
            if h.ui and h.ui.library then
                if h.ui.library.Unload then
                    h.ui.library:Unload()
                end
            end
        end)
        if type(h.shutdown) == "function" then
            pcall(function()
                h:shutdown()
            end)
        end
    end
    local u = rawget(getgenv(), "HiveLineUnload")
    if type(u) == "function" then
        pcall(u)
    end
    getgenv().HiveLine = nil
    getgenv().HiveLineUnload = nil
    getgenv().HiveLineAlive = false
    getgenv().HiveLineSessionId = nil
    getgenv().Toggles = nil
    getgenv().Options = nil
    pcall(function()
        local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, child in ipairs(pg:GetChildren()) do
                local n = tostring(child.Name)
                if n == "HiveLineKontra" or n:find("HiveLine", 1, true) then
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
end)
print("[HiveLine] nuclear unload complete @ " .. os.clock())