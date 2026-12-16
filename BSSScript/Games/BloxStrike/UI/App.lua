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

return UI