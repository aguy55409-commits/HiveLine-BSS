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

return UI