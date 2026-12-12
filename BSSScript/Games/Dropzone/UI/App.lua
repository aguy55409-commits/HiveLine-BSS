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
        if state.silentAim and state.silentAim.sync then
            state.silentAim:sync()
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
    Home:Toggle("Silent aim", cb.silentAim == true, function(v)
        cb.silentAim = v == true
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

    local silentFold = Combat:Fold("Silent aim (WeaponFire)", false)
    silentFold:Toggle("Enabled", cb.silentAim == true, function(v)
        cb.silentAim = v == true
        syncCombat()
    end)
    silentFold:Slider("Silent FOV", 40, 400, cb.silentFov or 120, function(v)
        cb.silentFov = tonumber(v) or 120
    end, 0)
    silentFold:Toggle("Show silent FOV", cb.silentShowFov ~= false, function(v)
        cb.silentShowFov = v == true
    end)
    silentFold:Toggle("Sticky target", cb.silentSticky == true, function(v)
        cb.silentSticky = v == true
    end)
    silentFold:Toggle("Only while firing", cb.silentWhileFiring ~= false, function(v)
        cb.silentWhileFiring = v == true
    end)
    silentFold:Dropdown("Silent part", { "Head", "HumanoidRootPart", "Torso" }, cb.silentPart or "Head", function(v)
        cb.silentPart = tostring(v)
    end)
    silentFold:Toggle("Visible check", cb.silentVisibleOnly == true, function(v)
        cb.silentVisibleOnly = v == true
    end)
    silentFold:Toggle("Ballistic correction", cb.silentBallistics ~= false, function(v)
        cb.silentBallistics = v == true
    end)
    silentFold:Toggle("Redirect gun raycasts", cb.silentRaycast ~= false, function(v)
        cb.silentRaycast = v == true
    end)

    Combat:Toggle("Team check (both)", cb.aimTeamCheck ~= false, function(v)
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
