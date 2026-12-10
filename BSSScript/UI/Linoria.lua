local LINORIA = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

local function httpGet(url)
    if game.HttpGet then
        return game:HttpGet(url)
    end
    return game:HttpGetAsync(url)
end

local UI = {}

function UI.build(ctx)
    local state = ctx.state
    local ConfigSection = ctx.configSection
    local ConfigStoreMod = ctx.configStore
    if not ConfigSection or not ConfigStoreMod then
        error("[HiveLine] UI.build missing configSection or configStore")
    end
    local Library = loadstring(httpGet(LINORIA .. "Library.lua"))()
    local ThemeManager = loadstring(httpGet(LINORIA .. "addons/ThemeManager.lua"))()
    local SaveManager = loadstring(httpGet(LINORIA .. "addons/SaveManager.lua"))()

    local function unloadScript()
        pcall(function()
            Library:Unload()
        end)
    end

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
    local Window = Library:CreateWindow({
        Title = "HiveLine  ·  " .. tostring(versionTag),
        Center = true,
        AutoShow = true,
        TabPadding = 10,
        MenuFadeTime = 0.15,
    })

    local function applyHoneyTheme()
        pcall(function()
            Library.AccentColor = Color3.fromRGB(255, 186, 72)
            Library.AccentColorDark = Color3.fromRGB(210, 140, 45)
            Library.OutlineColor = Color3.fromRGB(48, 44, 54)
            Library.MainColor = Color3.fromRGB(26, 24, 32)
            Library.BackgroundColor = Color3.fromRGB(14, 12, 18)
            Library.FontColor = Color3.fromRGB(246, 242, 235)
            if Library.UpdateColorsUsingRegistry then
                Library:UpdateColorsUsingRegistry()
            end
        end)
    end
    if state.config.visual.honeyTheme ~= false then
        applyHoneyTheme()
    end

    -- Old saved configs may lack newer tables — never index nil in UI defaults.
    if type(state.config.tokenHitbox) ~= "table" then
        state.config.tokenHitbox = {
            enabled = true,
            scale = 4,
            maxSize = 48,
            includeChildC = true,
            showBox = true,
        }
    end
    local thCfg = state.config.tokenHitbox
    if tonumber(thCfg.maxSize) and thCfg.maxSize < 20 then
        thCfg.maxSize = 28
    end

    local Tabs = {
        Farm = Window:AddTab("Farm"),
        Visuals = Window:AddTab("Visuals"),
        Mobs = Window:AddTab("Mobs"),
        Zone = Window:AddTab("Zone"),
        Quests = Window:AddTab("Quests"),
        Hive = Window:AddTab("Hive"),
        Teleport = Window:AddTab("Teleport"),
        QoL = Window:AddTab("QoL"),
        Stats = Window:AddTab("Stats"),
        Settings = Window:AddTab("Settings"),
    }
    -- Aliases so older group wiring keeps working
    Tabs.Main = Tabs.Farm
    Tabs.Rage = Tabs.Farm
    Tabs["Mob avoid"] = Tabs.Mobs
    Tabs["Zone farm"] = Tabs.Zone
    Tabs["UI Settings"] = Tabs.Settings

    local MainUnload = Tabs.Farm:AddLeftGroupbox("HiveLine")
    MainUnload:AddLabel("Private test build · " .. tostring(versionTag), true)
    MainUnload:AddButton({
        Text = "Unload",
        Func = unloadScript,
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

    -- Hitbox first on Visuals so it is not buried under ESP.
    local HitboxBox = Tabs.Visuals:AddLeftGroupbox("Token hitbox expander")
    HitboxBox:AddLabel("Huge cube range — walk in and it magnet-collects.", true)
    HitboxBox:AddToggle("TokenHitboxEnabled", {
        Text = "Enable expander",
        Default = thCfg.enabled ~= false,
    })
    HitboxBox:AddToggle("TokenHitboxShow", {
        Text = "Show cyan cube",
        Default = thCfg.showBox ~= false,
    })
    HitboxBox:AddToggle("TokenHitboxVacuum", {
        Text = "Walk-in collect",
        Default = thCfg.vacuum ~= false,
    })
    HitboxBox:AddSlider("TokenHitboxScale", {
        Text = "Cube scale",
        Default = thCfg.scale or 4,
        Min = 1,
        Max = 10,
        Rounding = 1,
        Suffix = "x",
    })
    HitboxBox:AddSlider("TokenHitboxMax", {
        Text = "Cube max",
        Default = thCfg.maxSize or 28,
        Min = 10,
        Max = 80,
        Rounding = 0,
        Suffix = " studs",
    })

    local VisualBox = Tabs.Visuals:AddRightGroupbox("ESP")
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

    local ThemeBox = Tabs.Visuals:AddRightGroupbox("Look")
    ThemeBox:AddToggle("HoneyTheme", {
        Text = "Honey theme",
        Default = state.config.visual.honeyTheme ~= false,
    })
    ThemeBox:AddToggle("SessionHud", {
        Text = "Watermark honey/pollen",
        Default = state.config.visual.sessionHud ~= false,
    })

    local StatsBox = Tabs.Stats:AddRightGroupbox("Quick reset")
    local StatsLabel = StatsBox:AddLabel("tokens 0 | miss 0", true)
    StatsBox:AddButton({
        Text = "Reset session stats",
        Func = function()
            if state.sessionStats then
                state.sessionStats:reset()
                StatsLabel:SetText(state.sessionStats:summary())
            end
            Library:Notify("Session stats reset", 2)
        end,
    })

    local TokenTpBox = Tabs.Farm:AddLeftGroupbox("Token TP")
    TokenTpBox:AddLabel("Snap → claim chain → optional return. Hitboxes live under Visuals.", true)
    TokenTpBox:AddToggle("TokenTpEnabled", {
        Text = "Token TP farm",
        Default = state.config.tokenFarm.enabled,
    })
    TokenTpBox:AddToggle("TokenPerfectMode", {
        Text = "Perfect mode",
        Default = state.config.tokenFarm.perfectMode ~= false,
        Tooltip = "Chain + vacuum + retries; skip stuck boosts after a few seconds.",
    })
    TokenTpBox:AddToggle("TokenReturnSpot", {
        Text = "Return after chain",
        Default = state.config.tokenFarm.returnToSpot ~= false,
    })
    TokenTpBox:AddToggle("TokenMobAvoid", {
        Text = "Pause/orbit on mobs",
        Default = state.config.tokenFarm.mobAvoid,
    })
    TokenTpBox:AddToggle("TokenAntiPositionReset", {
        Text = "Anti position reset",
        Default = state.config.tokenFarm.antiPositionReset == true,
        Tooltip = "Locks PlatformStand during token TP only.",
    })
    TokenTpBox:AddSlider("TokenScanRadius", {
        Text = "Scan radius",
        Default = state.config.tokenFarm.scanRadius or 50,
        Min = 15,
        Max = 5000,
        Rounding = 0,
        Suffix = " studs",
    })
    TokenTpBox:AddSlider("TokenActionInterval", {
        Text = "Time between runs",
        Default = state.config.tokenFarm.actionInterval or 0.12,
        Min = 0.01,
        Max = 0.5,
        Rounding = 2,
        Suffix = " s",
    })
    TokenTpBox:AddSlider("TokenCollectHold", {
        Text = "Hang on token",
        Default = state.config.tokenFarm.collectHold or 0.1,
        Min = 0.01,
        Max = 3,
        Rounding = 2,
        Suffix = " s",
        Tooltip = "How long you stay snapped on the token before returning.",
    })
    TokenTpBox:AddDropdown("TokenPickMode", {
        Text = "Token pick mode",
        Values = { "Priority", "Nearest" },
        Default = state.config.tokenFarm.tokenPick or "Priority",
    })
    TokenTpBox:AddSlider("TokenCandidates", {
        Text = "Priority scan pool",
        Default = state.config.tokenFarm.tokenCandidates or 24,
        Min = 1,
        Max = 120,
        Rounding = 0,
        Tooltip = "How many tokens to rank when using Priority (more = smarter, slightly heavier).",
    })
    TokenTpBox:AddSlider("TokenChainCount", {
        Text = "Chain per run",
        Default = state.config.tokenFarm.chainCount or 4,
        Min = 1,
        Max = 12,
        Rounding = 0,
        Tooltip = "Collect this many tokens before returning (same trip).",
    })
    TokenTpBox:AddSlider("TokenRetryCount", {
        Text = "Collect retries",
        Default = state.config.tokenFarm.retryCount or 2,
        Min = 0,
        Max = 4,
        Rounding = 0,
    })
    TokenTpBox:AddSlider("TokenMobRadius", {
        Text = "Mob avoid radius",
        Default = state.config.tokenFarm.mobRadius or 28,
        Min = 10,
        Max = 60,
        Rounding = 0,
        Suffix = " studs",
    })

    local FarmPlus = Tabs.Farm:AddRightGroupbox("Token filters")
    FarmPlus:AddLabel("Shared Collectibles cache — keep filters light.", true)
    FarmPlus:AddToggle("TokenNearestField", {
        Text = "Only tokens on your current field",
        Default = state.config.tokenFarm.nearestFieldOnly ~= false,
    })
    FarmPlus:AddToggle("TokenFieldOnly", {
        Text = "Must be inside any field zone",
        Default = state.config.tokenFarm.fieldOnly == true,
    })
    FarmPlus:AddToggle("TokenPauseOnMob", {
        Text = "Pause farm while mob nearby",
        Default = state.config.tokenFarm.pauseOnMob ~= false,
    })
    FarmPlus:AddToggle("TokenAutoSafeSnap", {
        Text = "Auto safe snap on mob (uses anchor)",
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

    local HarvestBox = Tabs.Farm:AddRightGroupbox("Auto harvest")
    HarvestBox:AddLabel("LocalCollect swings while on a field.", true)
    HarvestBox:AddToggle("HarvestEnabled", {
        Text = "Auto harvest",
        Default = state.config.harvest.enabled ~= false,
    })
    HarvestBox:AddToggle("HarvestOnlyOnField", {
        Text = "Harvest only on fields",
        Default = state.config.harvest.onlyOnField ~= false,
    })

    local StatsTab = Tabs.Stats:AddLeftGroupbox("Session")
    StatsTab:AddLabel("Token TP success / misses.", true)
    StatsTab:AddLabel("Shared scans reduce CPU vs per-feature loops.", true)
    local StatsTabLabel = StatsTab:AddLabel("tokens 0 | miss 0", true)
    StatsTab:AddButton({
        Text = "Reset stats",
        Func = function()
            if state.sessionStats then
                state.sessionStats:reset()
                StatsTabLabel:SetText(state.sessionStats:summary())
            end
        end,
    })

    Tabs.Stats:AddRightGroupbox("Perf tips"):AddLabel(
        "Lower ESP max, widen scan cap carefully, chain 3–5 tokens.",
        true
    )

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

    local MobKiteBox = Tabs.Mobs:AddLeftGroupbox("Orbit avoid")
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

    local AnchorBox = Tabs.Mobs:AddRightGroupbox("Safe snap")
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

    local SoftBox = Tabs.Farm:AddRightGroupbox("Soft collect")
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
    ZoneBox:AddLabel("Walks real Workspace.Flowers in the field + LocalCollect.", true)
    ZoneBox:AddToggle("ZoneFarmEnabled", {
        Text = "Zone grid farm",
        Default = state.config.zoneFarm.enabled == true,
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
        Default = state.config.zoneFarm.snagToken == true,
    })

    local QuestBox = Tabs.Quests:AddLeftGroupbox("Quest helper")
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

    local TpBox = Tabs.Teleport:AddLeftGroupbox("Fields")
    TpBox:AddButton({
        Text = "Refresh field list (from game)",
        Func = function()
            state.gameApi:refreshFields()
            Options.FieldSelect:SetValues(state.gameApi:fieldNames())
            Library:Notify("Fields refreshed from FlowerZones", 2)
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

    local BmBox = Tabs.Teleport:AddRightGroupbox("Bookmarks")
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

    local QoLBox = Tabs.QoL:AddLeftGroupbox("Character")
    QoLBox:AddLabel("Client-side only — use on your own risk in public servers.", true)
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

    local QoLInfo = Tabs.QoL:AddRightGroupbox("Probe notes")
    QoLInfo:AddLabel("Live scan saw ~590 field tokens + 23 FlowerZones.", true)
    QoLInfo:AddLabel("Priority favors Sprout/Gift/Star over plain pollen.", true)

    local MenuGroup = Tabs["UI Settings"]:AddRightGroupbox("Menu")
    MenuGroup:AddButton("Unload", unloadScript)
    MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {
        Default = "End",
        NoUI = true,
        Text = "Menu keybind",
    })
    Library.ToggleKeybind = Options.MenuKeybind
    MenuGroup:AddLabel("Hide menu but keep the normal game mouse visible.", true)
    MenuGroup:AddLabel("Hide menu bind"):AddKeyPicker("HideMenuKeybind", {
        Default = "Home",
        NoUI = true,
        Text = "Hide menu keep cursor",
    })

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
                local holder = Window.Holder
                if holder and not holder.Visible then
                    InputService.MouseIconEnabled = true
                end
                RenderStepped:Wait()
            end
        end)
    end

    local function hideMenuKeepCursor()
        local holder = Window.Holder
        if not holder or not holder.Visible then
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

    local nativeToggle = Library.Toggle
    function Library.Toggle()
        nativeToggle()
        if Window.Holder and Window.Holder.Visible then
            stopKeepGameMouse()
        end
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(input, processed)
        if processed or Library.Unloaded then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        local pick = Options.HideMenuKeybind
        if not pick or input.KeyCode.Name ~= pick.Value then
            return
        end
        hideMenuKeepCursor()
    end))

    ThemeManager:SetLibrary(Library)
    SaveManager:SetLibrary(Library)
    SaveManager:IgnoreThemeSettings()
    ThemeManager:SetFolder("HiveLine")
    SaveManager:SetFolder("HiveLine/bss")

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
        if vis.honeyTheme then
            applyHoneyTheme()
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
        tf.tokenPick = optVal("TokenPickMode", tf.tokenPick or "Priority")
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

    local function syncTokenHitbox()
        if type(state.config.tokenHitbox) ~= "table" then
            state.config.tokenHitbox = {
                enabled = true,
                scale = 4,
                maxSize = 28,
                includeChildC = true,
                showBox = true,
            }
        end
        local th = state.config.tokenHitbox
        th.enabled = toggleVal("TokenHitboxEnabled", th.enabled ~= false)
        th.showBox = toggleVal("TokenHitboxShow", th.showBox ~= false)
        th.vacuum = toggleVal("TokenHitboxVacuum", th.vacuum ~= false)
        th.scale = optVal("TokenHitboxScale", th.scale or 4)
        th.maxSize = optVal("TokenHitboxMax", th.maxSize or 28)
        th.includeChildC = true
        if not state.tokenHitbox then
            return
        end
        state.tokenHitbox:stop()
        if th.enabled then
            state.tokenHitbox:start()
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
        zf.pattern = optVal("ZoneFarmPattern", zf.pattern or "ZigZag")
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
        syncTokenHitbox()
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

    ConfigSection.build(Tabs["UI Settings"], Library, configStore, resyncAll)
    ThemeManager:ApplyToTab(Tabs["UI Settings"])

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
    bindToggle("TokenHitboxEnabled", syncTokenHitbox)
    bindToggle("TokenHitboxShow", syncTokenHitbox)
    bindToggle("TokenHitboxVacuum", syncTokenHitbox)
    bindOpt("TokenHitboxScale", syncTokenHitbox)
    bindOpt("TokenHitboxMax", syncTokenHitbox)
    bindToggle("TokenMobAvoid", syncTokenFarm)
    bindToggle("TokenAntiPositionReset", syncTokenFarm)
    bindOpt("TokenScanRadius", syncTokenFarm)
    bindOpt("TokenActionInterval", syncTokenFarm)
    bindOpt("TokenCollectHold", syncTokenFarm)
    bindOpt("TokenPickMode", syncTokenFarm)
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
        local tag = toggleVal("TokenTpEnabled", false) and "token TP" or "harvest"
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
                    StatsLabel:SetText(summary)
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
        if ctx.onUnload then
            ctx.onUnload()
        end
        Library.Unloaded = true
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
        window = Window,
    }
end

return UI