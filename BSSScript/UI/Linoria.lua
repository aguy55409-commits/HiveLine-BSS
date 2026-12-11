local UI = {}

local KONTRA_ACCENT = Color3.fromRGB(52, 132, 235)
local HONEY_ACCENT = Color3.fromRGB(255, 176, 32)

local function loadKontraUi()
    local read = readfile or (syn and syn.readfile)
    local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"
    local src
    if read then
        src = read(ROOT .. "/UI/KontraVapeV3.lua") or read("HiveLine/UI/KontraVapeV3.lua")
    end
    if type(src) ~= "string" or src == "" then
        error("[HiveLine] missing bundled UI/KontraVapeV3.lua")
    end
    local chunk = loadstring(src, "KontraVapeV3")
    if not chunk then
        error("[HiveLine] failed to compile Kontra UI")
    end
    return chunk()
end

function UI.build(ctx)
    local state = ctx.state
    local ConfigSection = ctx.configSection
    local ConfigStoreMod = ctx.configStore
    if not ConfigSection or not ConfigStoreMod then
        error("[HiveLine] UI.build missing configSection or configStore")
    end
    local VapeV3 = loadKontraUi()
    local Library = { Unloaded = false }
    local Toggles = {}
    local Options = {}
    local signalBuckets = {}
    local toggleHooks = {}
    local optionHooks = {}
    local toggleHandles = {}
    local optionHandles = {}

    local function resolveBuildTag()
        local tag = getgenv().HIVELINE_VERSION
        if type(tag) == "string" and tag ~= "" then
            return tag
        end
        if readfile and isfile and isfile("HiveLine/VERSION.txt") then
            local disk = readfile("HiveLine/VERSION.txt")
            if type(disk) == "string" and disk ~= "" then
                return disk
            end
        end
        return "stale — run entry.lua"
    end

    local versionTag = resolveBuildTag()

    local playerGui = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")
    local kontra = VapeV3.new({
        parent = playerGui,
        name = "HiveLineKontra",
        title = "HiveLine",
        subtitle = tostring(versionTag) .. " · private server",
        accent = state.config.visual and state.config.visual.honeyTheme ~= false and HONEY_ACCENT or KONTRA_ACCENT,
        size = Vector2.new(600, 420),
        toggleKey = Enum.KeyCode.Delete,
        startHidden = false,
        menuKeys = { Enum.KeyCode.Delete },
    })
    Library._kontra = kontra
    Library._root = kontra.screenGui

    function Library:Notify(msg, _duration)
        kontra:notify("HiveLine", tostring(msg or ""))
    end

    function Library:Toggle(value)
        if type(value) == "boolean" then
            kontra:setMenuVisible(value)
            return
        end
        kontra:setMenuVisible(not kontra.visible)
    end

    function Library:Unload()
        kontra:destroy()
    end

    local WindowHolder = kontra.main

    local function unloadScript()
        if Library.Unloaded then
            return
        end
        Library.Unloaded = true
        if Library._onUnload then
            pcall(Library._onUnload)
        end
        pcall(function()
            Library:Unload()
        end)
    end

    local function wrapSection(tabApi)
        local box = {}
        function box:AddLabel(text, _)
            local lbl = tabApi:Label(tostring(text or " "))
            return {
                SetText = function(_, t)
                    lbl.Text = tostring(t or "")
                end,
            }
        end
        function box:AddDivider()
            tabApi:Label(" ")
        end
        function box:AddToggle(name, opts)
            local default = opts.Default == true
            toggleHooks[name] = {}
            Toggles[name] = {
                Type = "Toggle",
                Value = default,
                SetValue = function(_, v)
                    local handle = toggleHandles[name]
                    if handle then
                        handle:Set(v == true)
                    else
                        Toggles[name].Value = v == true
                        for _, fn in ipairs(toggleHooks[name]) do
                            task.spawn(fn)
                        end
                    end
                end,
                OnChanged = function(_, fn)
                    toggleHooks[name][#toggleHooks[name] + 1] = fn
                end,
            }
            toggleHandles[name] = tabApi:Toggle(opts.Text, default, function(v)
                Toggles[name].Value = v
                for _, fn in ipairs(toggleHooks[name]) do
                    task.spawn(fn)
                end
            end)
            return box
        end
        function box:AddSlider(name, opts)
            local decimals = tonumber(opts.Rounding) or 0
            local start = tonumber(opts.Default) or opts.Min
            optionHooks[name] = {}
            Options[name] = {
                Type = "Slider",
                Value = start,
                SetValue = function(_, v)
                    local handle = optionHandles[name]
                    if handle then
                        handle:Set(tonumber(v) or start)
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
                Options[name].Value = tonumber(v) or v
                for _, fn in ipairs(optionHooks[name]) do
                    task.spawn(fn)
                end
            end, decimals)
            return box
        end
        function box:AddDropdown(name, opts)
            local values = opts.Values or opts.list or {}
            local default = opts.Default or values[1]
            optionHooks[name] = {}
            Options[name] = {
                Type = "Dropdown",
                Value = default,
                SetValue = function(_, v)
                    local handle = optionHandles[name]
                    if handle then
                        handle:Set(v)
                    end
                    Options[name].Value = v
                    for _, fn in ipairs(optionHooks[name]) do
                        task.spawn(fn)
                    end
                end,
                SetValues = function(_, v)
                    local handle = optionHandles[name]
                    if handle and handle.SetValues then
                        handle:SetValues(v)
                    end
                    if type(v) == "table" and v[1] then
                        Options[name].Value = v[1]
                    end
                end,
                OnChanged = function(_, fn)
                    optionHooks[name][#optionHooks[name] + 1] = fn
                end,
            }
            optionHandles[name] = tabApi:Dropdown(opts.Text, values, default, function(v)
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
                    local handle = optionHandles[name]
                    if handle then
                        handle:Set(v)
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
            local text, callback
            if type(textOrOpts) == "table" then
                text = textOrOpts.Text
                callback = textOrOpts.Func
            else
                text = textOrOpts
                callback = func
            end
            tabApi:Button(text, callback)
            return box
        end
        function box:AddKeyPicker(name, opts)
            local keyName = opts.Default
            local key = (type(keyName) == "string" and Enum.KeyCode[keyName]) or keyName or Enum.KeyCode.End
            Options[name] = { Value = key.Name }
            if not opts.NoUI then
                tabApi:Label((opts.Text or name) .. ": " .. key.Name)
            end
            return opts.NoUI and Options[name] or box
        end
        return box
    end

    local function tabProxy(tabApi)
        return {
            AddLeftGroupbox = function(_, title)
                tabApi:Label("— " .. title)
                return wrapSection(tabApi)
            end,
            AddRightGroupbox = function(_, title)
                tabApi:Label("— " .. title)
                return wrapSection(tabApi)
            end,
        }
    end

    local Tabs = {
        Farm = tabProxy(kontra:addTab("Farm")),
        Tokens = tabProxy(kontra:addTab("Tokens")),
        Zone = tabProxy(kontra:addTab("Zone")),
        Visuals = tabProxy(kontra:addTab("Visuals")),
        Hive = tabProxy(kontra:addTab("Hive")),
        Travel = tabProxy(kontra:addTab("Travel")),
        Extras = tabProxy(kontra:addTab("Extras")),
        Settings = tabProxy(kontra:addTab("Settings")),
    }
    Tabs.Main = Tabs.Farm
    Tabs.Rage = Tabs.Farm
    Tabs.Mobs = Tabs.Farm
    Tabs.Quests = Tabs.Zone
    Tabs.Teleport = Tabs.Travel
    Tabs.QoL = Tabs.Extras
    Tabs.Stats = Tabs.Extras
    Tabs["UI Settings"] = Tabs.Settings

    local wmGui = Instance.new("ScreenGui")
    wmGui.Name = "HiveLineWatermark"
    wmGui.ResetOnSpawn = false
    wmGui.IgnoreGuiInset = true
    wmGui.DisplayOrder = 20
    wmGui.Parent = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")
    local wmLabel = Instance.new("TextLabel")
    wmLabel.BackgroundTransparency = 0.35
    wmLabel.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
    wmLabel.BorderSizePixel = 0
    wmLabel.Position = UDim2.new(0.5, -260, 0, 6)
    wmLabel.Size = UDim2.new(0, 520, 0, 22)
    wmLabel.Font = Enum.Font.GothamMedium
    wmLabel.TextSize = 13
    wmLabel.TextColor3 = Color3.fromRGB(200, 220, 245)
    wmLabel.Text = ""
    wmLabel.Visible = true
    wmLabel.Parent = wmGui

    function Library:SetWatermark(line)
        wmLabel.Text = tostring(line or "")
    end

    function Library:SetWatermarkVisibility(show)
        wmLabel.Visible = show ~= false
    end

    function Library:GiveSignal(conn)
        signalBuckets[#signalBuckets + 1] = conn
    end

    function Library:OnUnload(fn)
        Library._onUnload = fn
    end

    local MainUnload = Tabs.Farm:AddLeftGroupbox("HiveLine")
    MainUnload:AddLabel("Private server · " .. tostring(versionTag), true)
    MainUnload:AddButton({
        Text = "Unload",
        Func = unloadScript,
    })

    local QuickBox = Tabs.Farm:AddLeftGroupbox("Quick start")
    QuickBox:AddLabel("One mode at a time — zone walk or token snap.", true)
    QuickBox:AddButton({
        Text = "Start zone flower farm",
        Func = function()
            if Toggles.TokenTpEnabled then
                Toggles.TokenTpEnabled:SetValue(false)
            end
            if Toggles.ZoneFarmEnabled then
                Toggles.ZoneFarmEnabled:SetValue(true)
            end
            Library:Notify("Zone farm on · token farm off", 3)
        end,
    }):AddButton({
        Text = "Start token snap farm",
        Func = function()
            if Toggles.ZoneFarmEnabled then
                Toggles.ZoneFarmEnabled:SetValue(false)
            end
            if Toggles.TokenTpEnabled then
                Toggles.TokenTpEnabled:SetValue(true)
            end
            Library:Notify("Token farm on · zone farm off", 3)
        end,
    })
    QuickBox:AddButton({
        Text = "Stop all farming",
        Func = function()
            if Toggles.TokenTpEnabled then
                Toggles.TokenTpEnabled:SetValue(false)
            end
            if Toggles.ZoneFarmEnabled then
                Toggles.ZoneFarmEnabled:SetValue(false)
            end
            if Toggles.AutoCollect then
                Toggles.AutoCollect:SetValue(false)
            end
            Library:Notify("Farming stopped", 2)
        end,
    })

    local MovementBox = Tabs.Farm:AddLeftGroupbox("Movement")
    MovementBox:AddSlider("WalkSpeed", {
        Text = "Walk speed",
        Default = state.config.movement.walkSpeed,
        Min = 16,
        Max = 150,
        Rounding = 0,
        Suffix = " studs/s",
    })
    MovementBox:AddSlider("JumpPower", {
        Text = "Jump power",
        Default = state.config.movement.jumpPower,
        Min = 50,
        Max = 200,
        Rounding = 0,
    })

    local VisualBox = Tabs.Visuals:AddLeftGroupbox("ESP")
    VisualBox:AddToggle("TokenEsp", {
        Text = "Token ESP",
        Default = state.config.visual.tokenEsp,
    })
    VisualBox:AddToggle("MobEsp", {
        Text = "Mob ESP",
        Default = state.config.visual.mobEsp == true,
    })
    VisualBox:AddToggle("PriorityEspColors", {
        Text = "Priority ESP colors",
        Default = state.config.visual.priorityEspColors ~= false,
    })
    VisualBox:AddToggle("TokenBeams", {
        Text = "Beam to best token",
        Default = state.config.visual.tokenBeams == true,
    })
    VisualBox:AddToggle("MobRadar", {
        Text = "Mob radar",
        Default = state.config.visual.mobRadar ~= false,
    })
    VisualBox:AddToggle("FarmAlerts", {
        Text = "Rare token alerts",
        Default = state.config.visual.farmAlerts ~= false,
    })
    VisualBox:AddToggle("DebugOverlay", {
        Text = "Debug strip",
        Default = state.config.visual.debugOverlay == true,
    })
    VisualBox:AddSlider("EspMaxTokens", {
        Text = "ESP max tokens",
        Default = state.config.visual.espMaxTokens or 55,
        Min = 15,
        Max = 120,
        Rounding = 0,
    })
    VisualBox:AddSlider("EspScanCap", {
        Text = "ESP scan cap",
        Default = state.config.visual.espScanCap or 350,
        Min = 80,
        Max = 800,
        Rounding = 0,
        Suffix = " studs",
    })

    local ThemeBox = Tabs.Visuals:AddRightGroupbox("Menu look")
    ThemeBox:AddToggle("HoneyTheme", {
        Text = "Honey theme",
        Default = state.config.visual.honeyTheme ~= false,
    })
    ThemeBox:AddToggle("SessionHud", {
        Text = "Watermark honey/pollen",
        Default = state.config.visual.sessionHud ~= false,
    })

    local TokenTpBox = Tabs.Tokens:AddLeftGroupbox("Token snap farm")
    TokenTpBox:AddLabel("Teleports to tokens, chains pickups, returns to your spot.", true)
    TokenTpBox:AddToggle("TokenTpEnabled", {
        Text = "Enable token farm",
        Default = state.config.tokenFarm.enabled,
    })
    TokenTpBox:AddToggle("TokenPerfectMode", {
        Text = "Smart collect",
        Default = state.config.tokenFarm.perfectMode ~= false,
        Tooltip = "Wider scan, longer chains, retries — recommended.",
    })
    TokenTpBox:AddToggle("TokenReturnSpot", {
        Text = "Return after chain",
        Default = state.config.tokenFarm.returnToSpot ~= false,
    })
    TokenTpBox:AddLabel('Token pick: Nearest (fixed)', true)
    TokenTpBox:AddSlider("TokenScanRadius", {
        Text = "Scan radius",
        Default = state.config.tokenFarm.scanRadius or 140,
        Min = 40,
        Max = 600,
        Rounding = 0,
        Suffix = " studs",
    })
    TokenTpBox:AddSlider("TokenChainCount", {
        Text = "Tokens per trip",
        Default = state.config.tokenFarm.chainCount or 8,
        Min = 1,
        Max = 12,
        Rounding = 0,
    })

    local FarmAdvanced = Tabs.Tokens:AddLeftGroupbox("Tuning")
    FarmAdvanced:AddToggle("TokenMobAvoid", {
        Text = "Avoid mobs while snapping",
        Default = state.config.tokenFarm.mobAvoid,
    })
    FarmAdvanced:AddToggle("TokenAntiPositionReset", {
        Text = "Anti position reset",
        Default = state.config.tokenFarm.antiPositionReset == true,
        Tooltip = "Locks PlatformStand during token TP only.",
    })
    FarmAdvanced:AddSlider("TokenActionInterval", {
        Text = "Delay between trips",
        Default = state.config.tokenFarm.actionInterval or 0.045,
        Min = 0.01,
        Max = 0.5,
        Rounding = 2,
        Suffix = " s",
    })
    FarmAdvanced:AddSlider("TokenCollectHold", {
        Text = "Stay on token",
        Default = state.config.tokenFarm.collectHold or 0.16,
        Min = 0.01,
        Max = 3,
        Rounding = 2,
        Suffix = " s",
    })
    FarmAdvanced:AddSlider("TokenCandidates", {
        Text = "Priority pool size",
        Default = state.config.tokenFarm.tokenCandidates or 56,
        Min = 8,
        Max = 120,
        Rounding = 0,
    })
    FarmAdvanced:AddSlider("TokenRetryCount", {
        Text = "Collect retries",
        Default = state.config.tokenFarm.retryCount or 3,
        Min = 0,
        Max = 6,
        Rounding = 0,
    })
    FarmAdvanced:AddSlider("TokenMobRadius", {
        Text = "Mob avoid radius",
        Default = state.config.tokenFarm.mobRadius or 28,
        Min = 10,
        Max = 60,
        Rounding = 0,
        Suffix = " studs",
    })

    local FarmPlus = Tabs.Tokens:AddLeftGroupbox("Filters")
    FarmPlus:AddLabel("Optional — leave defaults for most private testing.", true)
    FarmPlus:AddToggle("TokenNearestField", {
        Text = "Current field only",
        Default = state.config.tokenFarm.nearestFieldOnly ~= false,
    })
    FarmPlus:AddToggle("TokenFieldOnly", {
        Text = "Inside a field zone",
        Default = state.config.tokenFarm.fieldOnly == true,
    })
    FarmPlus:AddToggle("TokenPauseOnMob", {
        Text = "Pause if mob near",
        Default = state.config.tokenFarm.pauseOnMob ~= false,
    })
    FarmPlus:AddToggle("TokenAutoSafeSnap", {
        Text = "Safe snap when mob close",
        Default = state.config.tokenFarm.autoSafeSnap ~= false,
    })
    FarmPlus:AddSlider("TokenMinPriority", {
        Text = "Min token priority",
        Default = state.config.tokenFarm.minPriority or 0,
        Min = 0,
        Max = 95,
        Rounding = 0,
    })
    FarmPlus:AddInput("TokenAllowFilter", {
        Text = "Allow (comma keywords)",
        Default = state.config.tokenFarm.allowFilter or "",
    })
    FarmPlus:AddInput("TokenDenyFilter", {
        Text = "Deny (comma keywords)",
        Default = state.config.tokenFarm.denyFilter or "bomb,boost",
    })
    FarmPlus:AddSlider("TokenFailCooldown", {
        Text = "Miss cooldown per spot",
        Default = state.config.tokenFarm.failCooldown or 8,
        Min = 2,
        Max = 30,
        Rounding = 0,
        Suffix = " s",
    })

    local HarvestBox = Tabs.Farm:AddLeftGroupbox("Auto harvest")
    HarvestBox:AddLabel("LocalCollect swings while on a field.", true)
    HarvestBox:AddToggle("HarvestEnabled", {
        Text = "Auto harvest",
        Default = state.config.harvest.enabled ~= false,
    })
    HarvestBox:AddToggle("HarvestOnlyOnField", {
        Text = "Harvest only on fields",
        Default = state.config.harvest.onlyOnField ~= false,
    })

    local HudBox = Tabs.Hive:AddLeftGroupbox("In-game hive card")
    HudBox:AddLabel("Rendered in PlayerGui — honey, pollen bar, farm mode.", true)
    HudBox:AddToggle("HiveHudEnabled", {
        Text = "Show hive stats card",
        Default = state.config.hiveHud.enabled ~= false,
    })
    HudBox:AddToggle("HiveHudCompact", {
        Text = "Compact card",
        Default = state.config.hiveHud.compact == true,
    })

    local ConvertBox = Tabs.Hive:AddLeftGroupbox("Auto convert")
    ConvertBox:AddLabel("Hive TP when pollen is full; then restore your exact pre-TP spot.", true)
    ConvertBox:AddToggle("HoneyConvertEnabled", {
        Text = "Auto convert at hive",
        Default = state.config.honeyConvert.enabled == true,
    })
    ConvertBox:AddSlider("HoneyConvertFill", {
        Text = "Trigger fill %",
        Default = math.floor((state.config.honeyConvert.minFillRatio or 0.93) * 100),
        Min = 70,
        Max = 100,
        Rounding = 0,
        Suffix = "%",
    })

    local CodeBox = Tabs.Hive:AddRightGroupbox("Promo codes")
    CodeBox:AddLabel("Fires PromoCodeEvent — invalid/expired codes are harmless.", true)
    CodeBox:AddToggle("PromoAutoLoad", {
        Text = "Redeem on script load",
        Default = state.config.promoCodes.autoOnLoad == true,
    })
    CodeBox:AddToggle("PromoUseDefaults", {
        Text = "Include default code list",
        Default = state.config.promoCodes.useDefaultList ~= false,
    })
    CodeBox:AddInput("PromoExtraCodes", {
        Text = "Extra codes (comma)",
        Default = state.config.promoCodes.extraCodes or "",
    })
    CodeBox:AddInput("PromoSingleCode", {
        Text = "Redeem one",
        Default = "",
    })
    CodeBox:AddButton({
        Text = "Redeem entered code",
        Func = function()
            local code = Options.PromoSingleCode and Options.PromoSingleCode.Value
            if not code or code:gsub("%s", "") == "" then
                return Library:Notify("Type a code first", 2)
            end
            if state.promoCodes:redeemOne(code) then
                Library:Notify("Fired code: " .. code, 3)
            else
                Library:Notify("PromoCodeEvent missing", 3)
            end
        end,
    }):AddButton({
        Text = "Redeem all",
        Func = function()
            local pc = state.config.promoCodes
            pc.autoOnLoad = toggleVal("PromoAutoLoad", pc.autoOnLoad == true)
            pc.useDefaultList = toggleVal("PromoUseDefaults", pc.useDefaultList ~= false)
            pc.extraCodes = optVal("PromoExtraCodes", pc.extraCodes or "")
            state.promoCodes:redeemAllConfigured()
            Library:Notify("Redeeming code list…", 3)
        end,
    })

    local MobKiteBox = Tabs.Tokens:AddLeftGroupbox("Mob orbit")
    MobKiteBox:AddLabel("Orbit outside MonsterTypes AttackRadius. Returns to your save spot.", true)
    MobKiteBox:AddToggle("MobKiteEnabled", {
        Text = "Mob orbit avoid",
        Default = state.config.mobKite.enabled,
    })
    MobKiteBox:AddSlider("MobKiteTrigger", {
        Text = "Start when mob within",
        Default = state.config.mobKite.triggerRadius or 28,
        Min = 10,
        Max = 60,
        Rounding = 0,
        Suffix = " studs",
    })
    MobKiteBox:AddSlider("MobKiteClear", {
        Text = "Stop when mob away from saved spot",
        Default = state.config.mobKite.clearRadius or 28,
        Min = 15,
        Max = 80,
        Rounding = 0,
        Suffix = " studs",
    })
    MobKiteBox:AddSlider("MobKiteOrbit", {
        Text = "Orbit radius around mob",
        Default = state.config.mobKite.orbitRadius or 16,
        Min = 8,
        Max = 40,
        Rounding = 0,
        Suffix = " studs",
    })
    MobKiteBox:AddToggle("MobKiteLockGround", {
        Text = "Orbit at saved ground height",
        Default = state.config.mobKite.lockGroundHeight ~= false,
    })

    local AnchorBox = Tabs.Tokens:AddLeftGroupbox("Safe spot")
    AnchorBox:AddLabel("Optional return / avoid point for token farm.", true)
    AnchorBox:AddButton({
        Text = "Set safe spot",
        Func = function()
            local root = state.player:root()
            if root then
                state.rageFarm:setAnchor(root.CFrame)
                Library:Notify("Safe spot saved", 2)
            end
        end,
    })
    AnchorBox:AddButton({
        Text = "Teleport to safe spot",
        Func = function()
            local root = state.player:root()
            local anchor = state.rageFarm:getAnchor()
            if root and anchor then
                root.CFrame = anchor
            end
        end,
    })
    AnchorBox:AddButton({
        Text = "Clear anchor",
        Func = function()
            state.rageFarm:clearAnchor()
            Library:Notify("Anchor cleared", 2)
        end,
    })

    local SoftBox = Tabs.Farm:AddLeftGroupbox("Soft collect")
    SoftBox:AddToggle("AutoCollect", {
        Text = "Soft auto collect",
        Default = state.config.farm.autoCollect,
        Tooltip = "Slow drift toward tokens — off while Token TP is on.",
    })
    SoftBox:AddSlider("CollectRadius", {
        Text = "Soft radius",
        Default = state.config.farm.collectRadius,
        Min = 8,
        Max = 60,
        Rounding = 0,
    })

    local zoneFieldNames = { "Auto" }
    for _, name in ipairs(state.fieldZones:fieldNames()) do
        zoneFieldNames[#zoneFieldNames + 1] = name
    end

    local ZoneBox = Tabs.Zone:AddLeftGroupbox("Flower route")
    ZoneBox:AddLabel("Route: Flowers (real blooms), Grid (zigzag/spiral), or Custom saved path.", true)
    ZoneBox:AddToggle("ZoneFarmEnabled", {
        Text = "Zone route farm",
        Default = state.config.zoneFarm.enabled == true,
    })
    ZoneBox:AddDropdown("ZoneFarmRouteMode", {
        Text = "Route type",
        Values = { "Flowers", "Grid", "Custom" },
        Default = state.config.zoneFarm.routeMode or "Flowers",
    })
    ZoneBox:AddDropdown("ZoneFarmField", {
        Text = "Field",
        Values = zoneFieldNames,
        Default = state.config.zoneFarm.field or "Auto",
    })
    ZoneBox:AddDropdown("ZoneFarmPattern", {
        Text = "Pattern",
        Values = { "ZigZag", "Spiral", "BreakBurst" },
        Default = state.config.zoneFarm.pattern or "ZigZag",
    })
    ZoneBox:AddSlider("ZoneFarmSpacing", {
        Text = "Grid spacing",
        Default = state.config.zoneFarm.spacing or 12,
        Min = 6,
        Max = 24,
        Rounding = 0,
    })
    ZoneBox:AddSlider("ZoneFarmDwell", {
        Text = "Dwell per cell",
        Default = (state.config.zoneFarm.dwell or 0.38) * 100,
        Min = 10,
        Max = 120,
        Rounding = 0,
        Suffix = " cs",
    })
    ZoneBox:AddToggle("ZoneFarmMobAvoid", {
        Text = "Orbit mobs while farming",
        Default = state.config.zoneFarm.mobAvoid ~= false,
    })
    ZoneBox:AddToggle("ZoneFarmSnag", {
        Text = "Snag nearby token each cell",
        Default = state.config.zoneFarm.snagToken ~= false,
    })

    local routeNames = { "—" }
    if state.routeStore then
        local names = state.routeStore:list()
        for _, n in ipairs(names or {}) do
            routeNames[#routeNames + 1] = n
        end
    end
    local RouteBox = Tabs.Zone:AddLeftGroupbox("Route builder")
    RouteBox:AddLabel("Record a walk path → save → set Route type: Custom + zone farm on.", true)
    RouteBox:AddInput("RouteSaveName", {
        Text = "Route name",
        Default = state.config.routes.active or "my_route",
    })
    RouteBox:AddDropdown("ActiveRouteName", {
        Text = "Saved routes",
        Values = routeNames,
        Default = state.config.routes.active ~= "" and state.config.routes.active or routeNames[2] or "—",
    })
    RouteBox:AddSlider("RouteRecordSpacing", {
        Text = "Auto record every",
        Default = state.config.routes.recordMinStuds or 5,
        Min = 3,
        Max = 16,
        Rounding = 0,
        Suffix = " studs",
    })
    local routeStatus = RouteBox:AddLabel("Waypoints: 0", true)
    RouteBox:AddButton({
        Text = "Add waypoint (here)",
        Func = function()
            if state.routeRecorder:addWaypoint() then
                routeStatus:SetText("Waypoints: " .. tostring(state.routeRecorder:pointCount()))
                Library:Notify("Waypoint added", 2)
            end
        end,
    })
    RouteBox:AddButton({
        Text = "Start recording",
        Func = function()
            state.routeRecorder:start()
            routeStatus:SetText("Recording… walk the field")
            Library:Notify("Route recording — walk your path", 3)
        end,
    })
    RouteBox:AddButton({
        Text = "Stop recording",
        Func = function()
            state.routeRecorder:stop()
            routeStatus:SetText("Waypoints: " .. tostring(state.routeRecorder:pointCount()))
            Library:Notify("Stopped · " .. state.routeRecorder:pointCount() .. " points", 3)
        end,
    })
    RouteBox:AddButton({
        Text = "Save route to disk",
        Func = function()
            local name = Options.RouteSaveName and Options.RouteSaveName.Value or "my_route"
            name = name:gsub("%s+", "_")
            local pts = state.routeRecorder:getPoints()
            if #pts < 2 then
                return Library:Notify("Need at least 2 waypoints", 3)
            end
            local ok, err = state.routeStore:save(name, pts)
            if not ok then
                return Library:Notify("Save failed: " .. tostring(err), 4)
            end
            state.config.routes.active = name
            if Options.ActiveRouteName then
                local all = state.routeStore:list()
                Options.ActiveRouteName:SetValues((#all > 0 and all) or { "—" })
                Options.ActiveRouteName:SetValue(name)
            end
            Options.RouteSaveName:SetValue(name)
            if state.zoneFarm then
                state.zoneFarm:invalidateRoute()
            end
            Library:Notify("Saved route " .. name, 3)
        end,
    })
    RouteBox:AddButton({
        Text = "Use selected route + start zone farm",
        Func = function()
            local picked = Options.ActiveRouteName and Options.ActiveRouteName.Value
            if not picked or picked == "—" then
                picked = Options.RouteSaveName and Options.RouteSaveName.Value
            end
            if not picked or picked == "" then
                return Library:Notify("Pick or name a route", 2)
            end
            state.config.routes.active = picked
            state.config.zoneFarm.routeMode = "Custom"
            if Options.ZoneFarmRouteMode then
                Options.ZoneFarmRouteMode:SetValue("Custom")
            end
            if Toggles.ZoneFarmEnabled then
                Toggles.ZoneFarmEnabled:SetValue(true)
            end
            if state.zoneFarm then
                state.zoneFarm:invalidateRoute()
            end
            syncZoneFarm()
            Library:Notify("Custom route: " .. picked, 3)
        end,
    })
    RouteBox:AddButton({
        Text = "Refresh route list",
        Func = function()
            local all = state.routeStore:list()
            if Options.ActiveRouteName then
                Options.ActiveRouteName:SetValues((#all > 0 and all) or { "—" })
            end
            Library:Notify((#all > 0) and ("Routes: " .. table.concat(all, ", ")) or "No saved routes", 4)
        end,
    })

    local QuestBox = Tabs.Zone:AddRightGroupbox("Quest helper")
    QuestBox:AddLabel("Live ClientStatCache progress (gained / amount).", true)
    local QuestSummary = QuestBox:AddLabel("Refresh to scan.", true)
    QuestBox:AddToggle("QuestAssistEnabled", {
        Text = "Live poll + progress",
        Default = state.config.questAssist.enabled ~= false,
    })
    QuestBox:AddToggle("QuestAutoField", {
        Text = "Auto-set zone farm field",
        Default = state.config.questAssist.autoApplyField ~= false,
    })
    local function refreshQuestUi()
        if state.quests then
            local lines = select(1, state.quests:summaries())
            QuestSummary:SetText(table.concat(lines, "\n"))
        end
    end
    QuestBox:AddButton({
        Text = "Refresh quest list",
        Func = refreshQuestUi,
    })
    QuestBox:AddButton({
        Text = "Apply best field to zone farm",
        Func = function()
            if state.questAssist then
                local field = state.questAssist:applyQuestField()
                if field and Options.ZoneFarmField then
                    Options.ZoneFarmField:SetValue(field)
                    Library:Notify("Zone field → " .. field, 3)
                    syncZoneFarm()
                else
                    Library:Notify("No field hint from quests", 3)
                end
            end
            refreshQuestUi()
        end,
    })
    task.spawn(function()
        while true do
            task.wait(2)
            if not state.ui then
                break
            end
            local qa = state.config.questAssist
            if qa and qa.enabled ~= false then
                refreshQuestUi()
            end
        end
    end)

    local TpBox = Tabs.Travel:AddLeftGroupbox("Fields")
    TpBox:AddButton({
        Text = "Refresh field list (from game)",
        Func = function()
            state.gameApi:refreshFields()
            local fields = state.gameApi:fieldNames()
            Options.FieldSelect:SetValues(fields)
            Library:Notify("Fields refreshed · " .. tostring(fields[1] or "?"), 3)
        end,
    })
    TpBox:AddDropdown("FieldSelect", {
        Values = state.gameApi:fieldNames(),
        Default = state.config.teleport.field,
        Text = "Field",
    })
    TpBox:AddButton({
        Text = "Teleport to hive",
        Func = function()
            local root = state.player:root()
            if root and state.gameApi:teleportToHive(nil, root) then
                Library:Notify("Teleported to hive", 3)
            end
        end,
    })
    TpBox:AddButton({
        Text = "Teleport to spawn",
        Func = function()
            local root = state.player:root()
            if root and state.gameApi:teleportToSpawn(root) then
                Library:Notify("Teleported to spawn", 3)
            end
        end,
    })
    TpBox:AddButton({
        Text = "Teleport to field (ground snap)",
        Func = function()
            local field = Options.FieldSelect.Value
            local root = state.player:root()
            if root and state.gameApi:teleportToField(field, root) then
                Library:Notify("Teleported to " .. field, 3)
            else
                Library:Notify("Could not teleport", 3)
            end
        end,
    })

    local BmBox = Tabs.Travel:AddRightGroupbox("Bookmarks")
    BmBox:AddLabel("Saved in memory for this session.", true)
    local function saveBookmark(slot)
        local root = state.player:root()
        if not root then
            return
        end
        local p = root.Position
        state.config.bookmarks.slots[slot] = { p.X, p.Y, p.Z }
        Library:Notify("Bookmark " .. slot .. " saved", 2)
    end
    local function goBookmark(slot)
        local root = state.player:root()
        local packed = state.config.bookmarks.slots[slot]
        if not root or not packed then
            return Library:Notify("Bookmark empty", 2)
        end
        root.CFrame = CFrame.new(packed[1], packed[2], packed[3] + 3)
        Library:Notify("Bookmark " .. slot, 2)
    end
    for i = 1, 3 do
        BmBox:AddButton({
            Text = "Save spot " .. i,
            Func = function()
                saveBookmark(i)
            end,
        }):AddButton({
            Text = "Go " .. i,
            Func = function()
                goBookmark(i)
            end,
        })
    end

    local StatsTab = Tabs.Extras:AddLeftGroupbox("Session stats")
    StatsTab:AddLabel("Token farm successes and misses.", true)
    local StatsTabLabel = StatsTab:AddLabel("tokens 0 | miss 0", true)
    StatsTab:AddButton({
        Text = "Reset stats",
        Func = function()
            if state.sessionStats then
                state.sessionStats:reset()
                StatsTabLabel:SetText(state.sessionStats:summary())
            end
            Library:Notify("Session stats reset", 2)
        end,
    })

    local QoLBox = Tabs.Extras:AddRightGroupbox("Character")
    QoLBox:AddLabel("Client-side helpers for private testing.", true)
    QoLBox:AddToggle("NoClip", {
        Text = "Noclip",
        Default = state.config.qol.noclip == true,
    })
    QoLBox:AddToggle("InfiniteJump", {
        Text = "Infinite jump",
        Default = state.config.qol.infiniteJump == true,
    })
    QoLBox:AddToggle("AntiAfk", {
        Text = "Anti AFK",
        Default = state.config.qol.antiAfk ~= false,
        Tooltip = "VirtualUser pulse + idle kick bypass when available.",
    })

    local MenuGroup = Tabs["UI Settings"]:AddRightGroupbox("Menu")
    MenuGroup:AddButton("Unload", unloadScript)
    MenuGroup:AddLabel("Menu toggle: Delete key", true)

    local InputService = state.services.UserInputService
    local RenderStepped = state.services.RunService.RenderStepped
    local keepGameMouse = false
    local keepMouseGeneration = 0

    local function stopKeepGameMouse()
        keepGameMouse = false
        keepMouseGeneration += 1
    end

    local function startKeepGameMouse()
        keepGameMouse = true
        keepMouseGeneration += 1
        local generation = keepMouseGeneration
        task.spawn(function()
            while keepGameMouse and generation == keepMouseGeneration and not Library.Unloaded do
                if Library._kontra and not Library._kontra.visible then
                    InputService.MouseIconEnabled = true
                end
                RenderStepped:Wait()
            end
        end)
    end

    local function hideMenuKeepCursor()
        if not Library._kontra or not Library._kontra.visible then
            return
        end
        Library:Toggle()
        startKeepGameMouse()
        task.delay(0.25, function()
            if keepGameMouse and not Library.Unloaded then
                InputService.MouseIconEnabled = true
            end
        end)
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(input, processed)
        if processed or Library.Unloaded then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if input.KeyCode == Enum.KeyCode.Home then
            hideMenuKeepCursor()
        end
    end))

    local configStore = ConfigStoreMod.new("HiveLine/settings")

    local function optVal(name, fallback)
        local entry = Options[name]
        if entry and entry.Value ~= nil then
            return entry.Value
        end
        return fallback
    end

    local function toggleVal(name, fallback)
        local entry = Toggles[name]
        if entry and entry.Value ~= nil then
            return entry.Value
        end
        return fallback
    end

    local function bindOpt(name, handler)
        local entry = Options[name]
        if entry then
            entry:OnChanged(handler)
        end
    end

    local function bindToggle(name, handler)
        local entry = Toggles[name]
        if entry then
            entry:OnChanged(handler)
        end
    end

    local function syncMovement()
        state.config.movement.walkSpeed = optVal("WalkSpeed", state.config.movement.walkSpeed)
        state.config.movement.jumpPower = optVal("JumpPower", state.config.movement.jumpPower)
        state.movement:apply(state.config.movement)
    end

    local function syncVisual()
        local vis = state.config.visual
        vis.tokenEsp = toggleVal("TokenEsp", vis.tokenEsp)
        vis.mobEsp = toggleVal("MobEsp", vis.mobEsp == true)
        vis.sessionHud = toggleVal("SessionHud", vis.sessionHud ~= false)
        vis.priorityEspColors = toggleVal("PriorityEspColors", vis.priorityEspColors ~= false)
        vis.tokenBeams = toggleVal("TokenBeams", vis.tokenBeams == true)
        vis.honeyTheme = toggleVal("HoneyTheme", vis.honeyTheme ~= false)
        vis.mobRadar = toggleVal("MobRadar", vis.mobRadar ~= false)
        vis.farmAlerts = toggleVal("FarmAlerts", vis.farmAlerts ~= false)
        vis.debugOverlay = toggleVal("DebugOverlay", vis.debugOverlay == true)
        vis.espMaxTokens = optVal("EspMaxTokens", vis.espMaxTokens or 55)
        vis.espScanCap = optVal("EspScanCap", vis.espScanCap or 350)
        if kontra then
            kontra:setAccent(vis.honeyTheme ~= false and HONEY_ACCENT or KONTRA_ACCENT)
        end
        if state.tokenEsp then
            if vis.tokenEsp then
                if not state.tokenEsp._conn then
                    state.tokenEsp:start()
                end
                state.tokenEsp:setEnabled(true)
            else
                state.tokenEsp:setEnabled(false)
            end
        end

        if state.mobEsp then
            if vis.mobEsp then
                if not state.mobEsp._conn then
                    state.mobEsp:start()
                end
                state.mobEsp:setEnabled(true)
            else
                state.mobEsp:setEnabled(false)
            end
        end

        if state.tokenBeams then
            if vis.tokenBeams then
                if not state.tokenBeams._conn then
                    state.tokenBeams:start()
                end
                state.tokenBeams:setEnabled(true)
            else
                state.tokenBeams:setEnabled(false)
                state.tokenBeams:stop()
            end
        end

        if state.tokenEsp and state.tokenEsp._conn then
            state.tokenEsp:sync()
        end

        if state.mobRadar then
            if vis.mobRadar then
                if not state.mobRadar._conn then
                    state.mobRadar:start()
                end
                state.mobRadar:setEnabled(true)
            else
                state.mobRadar:setEnabled(false)
            end
        end
    end

    local function syncHarvest()
        local h = state.config.harvest
        h.enabled = toggleVal("HarvestEnabled", h.enabled ~= false)
        h.onlyOnField = toggleVal("HarvestOnlyOnField", h.onlyOnField ~= false)
    end

    local function syncQoL()
        local q = state.config.qol
        q.noclip = toggleVal("NoClip", q.noclip == true)
        q.infiniteJump = toggleVal("InfiniteJump", q.infiniteJump == true)
        q.antiAfk = toggleVal("AntiAfk", q.antiAfk ~= false)
        if state.qol and not state.qol._hb then
            state.qol:start()
        end
        if state.antiAfk then
            if q.antiAfk then
                state.antiAfk:start()
            else
                state.antiAfk:stop()
            end
        end
    end

    local function syncTokenFarm()
        local tf = state.config.tokenFarm
        tf.enabled = toggleVal("TokenTpEnabled", tf.enabled)
        tf.perfectMode = toggleVal("TokenPerfectMode", tf.perfectMode ~= false)
        tf.returnToSpot = toggleVal("TokenReturnSpot", tf.returnToSpot ~= false)
        if tf.perfectMode then
            tf.scanRadius = math.max(tf.scanRadius or 140, 120)
            tf.chainCount = math.max(tf.chainCount or 8, 6)
            tf.retryCount = math.max(tf.retryCount or 5, 4)
            tf.vacuumRadius = tf.vacuumRadius or 12
            tf.tokenCandidates = math.max(tf.tokenCandidates or 56, 40)
        end
        tf.mobAvoid = toggleVal("TokenMobAvoid", tf.mobAvoid)
        tf.antiPositionReset = toggleVal("TokenAntiPositionReset", tf.antiPositionReset == true)
        tf.scanRadius = optVal("TokenScanRadius", tf.scanRadius or 50)
        tf.actionInterval = optVal("TokenActionInterval", tf.actionInterval or 0.12)
        tf.collectHold = optVal("TokenCollectHold", tf.collectHold or 0.1)
        tf.tokenPick = "Nearest"
        state.config.tokenFarm.tokenPick = "Nearest"
        tf.tokenCandidates = optVal("TokenCandidates", tf.tokenCandidates or 24)
        tf.chainCount = optVal("TokenChainCount", tf.chainCount or 4)
        tf.retryCount = optVal("TokenRetryCount", tf.retryCount or 2)
        tf.mobRadius = optVal("TokenMobRadius", tf.mobRadius or 28)
        tf.nearestFieldOnly = toggleVal("TokenNearestField", tf.nearestFieldOnly ~= false)
        tf.fieldOnly = toggleVal("TokenFieldOnly", tf.fieldOnly == true)
        tf.pauseOnMob = toggleVal("TokenPauseOnMob", tf.pauseOnMob ~= false)
        tf.autoSafeSnap = toggleVal("TokenAutoSafeSnap", tf.autoSafeSnap ~= false)
        tf.minPriority = optVal("TokenMinPriority", tf.minPriority or 0)
        tf.allowFilter = optVal("TokenAllowFilter", tf.allowFilter or "")
        tf.denyFilter = optVal("TokenDenyFilter", tf.denyFilter or "")
        tf.failCooldown = optVal("TokenFailCooldown", tf.failCooldown or 8)

        if tf.enabled then
            state.collector:stop()
            if toggleVal("AutoCollect", false) and Toggles.AutoCollect then
                Toggles.AutoCollect:SetValue(false)
            end
            if state.config.zoneFarm then
                state.config.zoneFarm.enabled = false
                if Toggles.ZoneFarmEnabled then
                    Toggles.ZoneFarmEnabled:SetValue(false)
                end
                if state.zoneFarm then
                    state.zoneFarm:stop()
                end
            end
            state.rageFarm:start()
        else
            state.rageFarm:stop()
        end
    end

    local function syncMobKite()
        local mk = state.config.mobKite
        mk.enabled = toggleVal("MobKiteEnabled", mk.enabled)
        mk.triggerRadius = optVal("MobKiteTrigger", mk.triggerRadius or 28)
        mk.clearRadius = optVal("MobKiteClear", mk.clearRadius or 28)
        mk.orbitRadius = optVal("MobKiteOrbit", mk.orbitRadius or 16)
        mk.lockGroundHeight = toggleVal("MobKiteLockGround", mk.lockGroundHeight ~= false)
        if not state.mobKite._conn then
            state.mobKite:start()
        end
    end

    local function syncZoneFarm()
        local zf = state.config.zoneFarm
        if not zf then
            return
        end
        zf.enabled = toggleVal("ZoneFarmEnabled", zf.enabled == true)
        zf.field = optVal("ZoneFarmField", zf.field or "Auto")
        zf.routeMode = optVal("ZoneFarmRouteMode", zf.routeMode or "Flowers")
        zf.pattern = optVal("ZoneFarmPattern", zf.pattern or "ZigZag")
        local routes = state.config.routes or {}
        local picked = optVal("ActiveRouteName", routes.active or "")
        if picked and picked ~= "—" then
            routes.active = picked
        end
        routes.recordMinStuds = optVal("RouteRecordSpacing", routes.recordMinStuds or 5)
        state.config.routes = routes
        if state.zoneFarm then
            state.zoneFarm:invalidateRoute()
        end
        zf.spacing = optVal("ZoneFarmSpacing", zf.spacing or 12)
        local dwellCs = optVal("ZoneFarmDwell", math.floor((zf.dwell or 0.38) * 100))
        zf.dwell = math.clamp((tonumber(dwellCs) or 38) / 100, 0.1, 1.2)
        zf.mobAvoid = toggleVal("ZoneFarmMobAvoid", zf.mobAvoid ~= false)
        zf.snagToken = toggleVal("ZoneFarmSnag", zf.snagToken == true)
        if not state.zoneFarm then
            return
        end
        if zf.enabled then
            if toggleVal("TokenTpEnabled", false) and Toggles.TokenTpEnabled then
                Toggles.TokenTpEnabled:SetValue(false)
            end
            state.zoneFarm:start()
        else
            state.zoneFarm:stop()
        end
    end

    local function syncQuestAssist()
        local qa = state.config.questAssist
        if not qa then
            return
        end
        qa.enabled = toggleVal("QuestAssistEnabled", qa.enabled ~= false)
        qa.autoApplyField = toggleVal("QuestAutoField", qa.autoApplyField ~= false)
        if state.questAssist then
            if qa.enabled then
                state.questAssist:start()
            else
                state.questAssist:stop()
            end
        end
    end

    local function syncSoftFarm()
        state.config.farm.autoCollect = toggleVal("AutoCollect", state.config.farm.autoCollect)
        state.config.farm.collectRadius = optVal("CollectRadius", state.config.farm.collectRadius)
        if state.config.farm.autoCollect and not state.config.tokenFarm.enabled then
            state.collector:start()
        else
            state.collector:stop()
        end
    end

    local function syncHiveHud()
        local hud = state.config.hiveHud
        hud.enabled = toggleVal("HiveHudEnabled", hud.enabled ~= false)
        hud.compact = toggleVal("HiveHudCompact", hud.compact == true)
        if not state.hiveHud then
            return
        end
        if hud.enabled then
            if not state.hiveHud._conn then
                state.hiveHud:start()
            end
            state.hiveHud:setEnabled(true)
        else
            state.hiveHud:stop()
        end
    end

    local function syncHoneyConvert()
        local hc = state.config.honeyConvert
        hc.enabled = toggleVal("HoneyConvertEnabled", hc.enabled == true)
        local pct = optVal("HoneyConvertFill", math.floor((hc.minFillRatio or 0.93) * 100))
        hc.minFillRatio = math.clamp((tonumber(pct) or 93) / 100, 0.7, 1)
        if state.honeyConvert then
            if hc.enabled then
                state.honeyConvert:start()
            else
                state.honeyConvert:stop()
            end
        end
    end

    local function syncPromoConfig()
        local pc = state.config.promoCodes
        pc.autoOnLoad = toggleVal("PromoAutoLoad", pc.autoOnLoad == true)
        pc.useDefaultList = toggleVal("PromoUseDefaults", pc.useDefaultList ~= false)
        pc.extraCodes = optVal("PromoExtraCodes", pc.extraCodes or "")
    end

    local function resyncAll()
        syncMovement()
        syncVisual()
        syncTokenFarm()
        syncMobKite()
        syncHarvest()
        syncZoneFarm()
        syncQuestAssist()
        syncQoL()
        syncSoftFarm()
        syncHiveHud()
        syncHoneyConvert()
        syncPromoConfig()
    end

    local settingsBox = Tabs.Settings:AddLeftGroupbox("Configuration")
    ConfigSection.build(settingsBox, Library, configStore, resyncAll, Options)

    bindOpt("WalkSpeed", syncMovement)
    bindOpt("JumpPower", syncMovement)
    bindToggle("TokenEsp", syncVisual)
    bindToggle("MobEsp", syncVisual)
    bindToggle("SessionHud", syncVisual)
    bindToggle("PriorityEspColors", syncVisual)
    bindToggle("TokenBeams", syncVisual)
    bindToggle("HoneyTheme", syncVisual)
    bindToggle("MobRadar", syncVisual)
    bindToggle("FarmAlerts", syncVisual)
    bindToggle("DebugOverlay", syncVisual)
    bindOpt("EspMaxTokens", syncVisual)
    bindOpt("EspScanCap", syncVisual)
    bindToggle("HarvestEnabled", syncHarvest)
    bindToggle("HarvestOnlyOnField", syncHarvest)
    bindToggle("NoClip", syncQoL)
    bindToggle("InfiniteJump", syncQoL)
    bindToggle("AntiAfk", syncQoL)
    bindToggle("TokenTpEnabled", syncTokenFarm)
    bindToggle("TokenPerfectMode", syncTokenFarm)
    bindToggle("TokenReturnSpot", syncTokenFarm)
    bindToggle("TokenMobAvoid", syncTokenFarm)
    bindToggle("TokenAntiPositionReset", syncTokenFarm)
    bindOpt("TokenScanRadius", syncTokenFarm)
    bindOpt("TokenActionInterval", syncTokenFarm)
    bindOpt("TokenCollectHold", syncTokenFarm)
    bindOpt("TokenCandidates", syncTokenFarm)
    bindOpt("TokenChainCount", syncTokenFarm)
    bindOpt("TokenRetryCount", syncTokenFarm)
    bindOpt("TokenMobRadius", syncTokenFarm)
    bindToggle("TokenNearestField", syncTokenFarm)
    bindToggle("TokenFieldOnly", syncTokenFarm)
    bindToggle("TokenPauseOnMob", syncTokenFarm)
    bindToggle("TokenAutoSafeSnap", syncTokenFarm)
    bindOpt("TokenMinPriority", syncTokenFarm)
    bindOpt("TokenAllowFilter", syncTokenFarm)
    bindOpt("TokenDenyFilter", syncTokenFarm)
    bindOpt("TokenFailCooldown", syncTokenFarm)

    bindToggle("MobKiteEnabled", syncMobKite)
    bindOpt("MobKiteTrigger", syncMobKite)
    bindOpt("MobKiteClear", syncMobKite)
    bindOpt("MobKiteOrbit", syncMobKite)
    bindToggle("MobKiteLockGround", syncMobKite)

    bindToggle("ZoneFarmEnabled", syncZoneFarm)
    bindOpt("ZoneFarmRouteMode", syncZoneFarm)
    bindOpt("ActiveRouteName", syncZoneFarm)
    bindOpt("RouteRecordSpacing", syncZoneFarm)
    bindOpt("ZoneFarmField", syncZoneFarm)
    bindOpt("ZoneFarmPattern", syncZoneFarm)
    bindOpt("ZoneFarmSpacing", syncZoneFarm)
    bindOpt("ZoneFarmDwell", syncZoneFarm)
    bindToggle("ZoneFarmMobAvoid", syncZoneFarm)
    bindToggle("ZoneFarmSnag", syncZoneFarm)
    bindToggle("QuestAssistEnabled", syncQuestAssist)
    bindToggle("QuestAutoField", syncQuestAssist)

    bindToggle("AutoCollect", syncSoftFarm)
    bindOpt("CollectRadius", syncSoftFarm)
    bindToggle("HiveHudEnabled", syncHiveHud)
    bindToggle("HiveHudCompact", syncHiveHud)
    bindToggle("HoneyConvertEnabled", syncHoneyConvert)
    bindOpt("HoneyConvertFill", syncHoneyConvert)
    bindToggle("PromoAutoLoad", syncPromoConfig)
    bindToggle("PromoUseDefaults", syncPromoConfig)
    bindOpt("PromoExtraCodes", syncPromoConfig)

    getgenv().Toggles = Toggles
    getgenv().Options = Options
    if rawget(_G, "Toggles") ~= Toggles then
        _G.Toggles = Toggles
        _G.Options = Options
    end
    resyncAll()

    Library:SetWatermarkVisibility(true)
    local frameTimer = tick()
    local frameCounter = 0
    local fps = 60
    local watermarkConn = state.services.RunService.RenderStepped:Connect(function()
        frameCounter += 1
        if tick() - frameTimer >= 1 then
            fps = frameCounter
            frameTimer = tick()
            frameCounter = 0
        end
        local ping = 0
        pcall(function()
            ping = math.floor(
                game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
            )
        end)
        local tag = "idle"
        if toggleVal("ZoneFarmEnabled", false) then
            tag = "zone farm"
        elseif toggleVal("TokenTpEnabled", false) then
            tag = "token farm"
        elseif toggleVal("HarvestEnabled", state.config.harvest.enabled ~= false) then
            tag = "harvest"
        end
        local fieldTag = ""
        local root = state.player:root()
        if root and state.fieldZones then
            fieldTag = state.fieldZones:nearestField(root.Position) or "?"
            fieldTag = " @ " .. fieldTag
        end
        local build = getgenv().HIVELINE_VERSION or (isfile and isfile("HiveLine/VERSION.txt") and readfile("HiveLine/VERSION.txt")) or "?"
        local line = ("HiveLine %s | %s%s | %d fps | %d ms"):format(
            tostring(build),
            tag,
            fieldTag,
            math.floor(fps),
            ping
        )
        if toggleVal("SessionHud", state.config.visual.sessionHud ~= false) then
            local honey, pollen = state.gameApi:readCoreStats()
            if honey and pollen then
                line = line
                    .. (" | honey %s | pollen %s"):format(
                        tostring(math.floor(honey)),
                        tostring(math.floor(pollen))
                    )
            end
            if state.sessionStats then
                line = line .. " | " .. state.sessionStats:summary()
                local summary = state.sessionStats:summary()
                pcall(function()
                    StatsTabLabel:SetText(summary)
                end)
            end
        end
        Library:SetWatermark(line)
    end)

    Library:OnUnload(function()
        stopKeepGameMouse()
        InputService.MouseIconEnabled = true
        watermarkConn:Disconnect()
        if wmGui then
            wmGui:Destroy()
        end
        for _, c in ipairs(signalBuckets) do
            pcall(function()
                c:Disconnect()
            end)
        end
        if ctx.onUnload then
            ctx.onUnload()
        end
    end)

    task.defer(function()
        state.toolHooks:start()
        resyncAll()
        task.wait(0.15)
        local loaded, err = configStore:loadAutoload(resyncAll)
        if loaded then
            Library:Notify("Autoloaded HiveLine config", 3)
        elseif err and err ~= "no autoload" then
            Library:Notify("Autoload skipped: " .. tostring(err), 4)
        end
        Library:Notify(
            "HiveLine "
                .. tostring(getgenv().HIVELINE_VERSION or "?")
                .. " — Hive tab: convert + codes",
            6
        )
    end)

    return {
        library = Library,
        window = WindowHolder,
    }
end

return UI