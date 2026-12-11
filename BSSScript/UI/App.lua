local UI = {}

local ACCENT = Color3.fromRGB(52, 132, 235)
local HONEY = Color3.fromRGB(255, 176, 32)

local function loadKontraUi()
    local read = readfile or (syn and syn.readfile)
    local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"
    local src = read(ROOT .. "/UI/KontraVapeV3.lua") or read("HiveLine/UI/KontraVapeV3.lua")
    return loadstring(src, "KontraVapeV3")()
end

function UI.build(ctx)
    local state = ctx.state
    local ConfigSection = ctx.configSection
    local ConfigStoreMod = ctx.configStore
    local VapeV3 = loadKontraUi()
    local Library = { Unloaded = false }
    local Toggles, Options = {}, {}
    local toggleHooks, optionHooks = {}, {}
    local toggleHandles, optionHandles = {}, {}

    local versionTag = getgenv().HIVELINE_VERSION or "?"
    local playerGui = state.services.Players.LocalPlayer:WaitForChild("PlayerGui")
    local kontra = VapeV3.new({
        parent = playerGui,
        name = "HiveLineKontra",
        title = "HiveLine",
        subtitle = versionTag .. " · routes + convert",
        accent = state.config.visual.honeyTheme ~= false and HONEY or ACCENT,
        size = Vector2.new(560, 420),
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
    function Library:OnUnload(fn)
        Library._onUnload = fn
    end

    local function unloadScript()
        -- Hard kill even if button is clicked twice / GUI already dying.
        Library.Unloaded = true
        getgenv().HiveLineAlive = false
        if state then
            state.alive = false
        end
        pcall(function()
            local kill = rawget(getgenv(), "HiveLineUnload")
            if type(kill) == "function" then
                kill()
            elseif Library._onUnload then
                Library._onUnload()
            elseif ctx.onUnload then
                ctx.onUnload()
            end
        end)
        pcall(function()
            Library:Unload()
        end)
        for _, child in ipairs(playerGui:GetChildren()) do
            if child.Name == "HiveLineKontra" or tostring(child.Name):find("HiveLine") then
                pcall(function()
                    child:Destroy()
                end)
            end
        end
        getgenv().Toggles = nil
        getgenv().Options = nil
        pcall(function()
            _G.Toggles = nil
            _G.Options = nil
        end)
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "HiveLine",
                Text = "Unloaded — all processes stopped",
                Duration = 4,
            })
        end)
    end

    local function wrapSection(tabApi)
        local box = {}
        function box:AddLabel(text)
            local lbl = tabApi:Label(tostring(text or " "))
            return { SetText = function(_, t)
                lbl.Text = tostring(t or "")
            end }
        end
        function box:AddToggle(name, opts)
            toggleHooks[name] = {}
            Toggles[name] = {
                Type = "Toggle",
                Value = opts.Default == true,
                SetValue = function(_, v)
                    local h = toggleHandles[name]
                    if h then
                        h:Set(v == true)
                    end
                end,
                OnChanged = function(_, fn)
                    toggleHooks[name][#toggleHooks[name] + 1] = fn
                end,
            }
            toggleHandles[name] = tabApi:Toggle(opts.Text, opts.Default == true, function(v)
                Toggles[name].Value = v
                for _, fn in ipairs(toggleHooks[name]) do
                    task.spawn(fn)
                end
            end)
            return box
        end
        function box:AddSlider(name, opts)
            local dec = opts.Rounding or 0
            local start = opts.Default or opts.Min
            optionHooks[name] = {}
            Options[name] = {
                Type = "Slider",
                Value = start,
                SetValue = function(_, v)
                    local h = optionHandles[name]
                    if h then
                        h:Set(tonumber(v) or start)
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
                Options[name].Value = v
                for _, fn in ipairs(optionHooks[name]) do
                    task.spawn(fn)
                end
            end, dec)
            return box
        end
        function box:AddDropdown(name, opts)
            local values = opts.Values or {}
            optionHooks[name] = {}
            Options[name] = {
                Type = "Dropdown",
                Value = opts.Default or values[1],
                SetValue = function(_, v)
                    local h = optionHandles[name]
                    if h then
                        h:Set(v)
                    end
                    Options[name].Value = v
                    for _, fn in ipairs(optionHooks[name]) do
                        task.spawn(fn)
                    end
                end,
                SetValues = function(_, v)
                    local h = optionHandles[name]
                    if h and h.SetValues then
                        h:SetValues(v)
                    end
                end,
                OnChanged = function(_, fn)
                    optionHooks[name][#optionHooks[name] + 1] = fn
                end,
            }
            optionHandles[name] = tabApi:Dropdown(opts.Text, values, Options[name].Value, function(v)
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
                    local h = optionHandles[name]
                    if h then
                        h:Set(v)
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
            local text, cb = textOrOpts, func
            if type(textOrOpts) == "table" then
                text, cb = textOrOpts.Text, textOrOpts.Func
            end
            tabApi:Button(text, cb)
            return box
        end
        return box
    end

    local function tabProxy(tab)
        return {
            AddLeftGroupbox = function(_, title)
                tab:Label("— " .. title)
                return wrapSection(tab)
            end,
        }
    end

    local Farm = tabProxy(kontra:addTab("Farm"))
    local Routes = tabProxy(kontra:addTab("Routes"))
    local Character = tabProxy(kontra:addTab("Character"))
    local Hive = tabProxy(kontra:addTab("Hive"))
    local Tokens = tabProxy(kontra:addTab("Tokens"))
    local Settings = tabProxy(kontra:addTab("Settings"))

    local zoneFieldNames = { "Auto" }
    for _, n in ipairs(state.fieldZones:fieldNames()) do
        zoneFieldNames[#zoneFieldNames + 1] = n
    end

    local routeNames = { "—" }
    local savedRoutes = select(1, state.routeStore:list()) or {}
    for _, n in ipairs(savedRoutes) do
        routeNames[#routeNames + 1] = n
    end

    local function toggleVal(name, fb)
        local e = Toggles[name]
        return e and e.Value or fb
    end
    local function optVal(name, fb)
        local e = Options[name]
        return e and e.Value or fb
    end

    local function syncMovement()
        local mv = state.config.movement
        mv.walkSpeed = optVal("WalkSpeed", mv.walkSpeed)
        mv.jumpPower = optVal("JumpPower", mv.jumpPower)
        mv.overrideWalkSpeed = toggleVal("OverrideWalkSpeed", mv.overrideWalkSpeed ~= false)
        mv.overrideJumpPower = toggleVal("OverrideJumpPower", mv.overrideJumpPower == true)
        mv.useCframeSteps = toggleVal("UseCframeSteps", mv.useCframeSteps == true)
        if mv.overrideWalkSpeed or mv.overrideJumpPower then
            state.movement:apply(mv)
        else
            state.movement:restore()
        end
    end

    local function syncHarvest()
        state.config.harvest.enabled = toggleVal("HarvestEnabled", state.config.harvest.enabled ~= false)
    end

    local function syncZoneFarm()
        local zf = state.config.zoneFarm
        zf.enabled = toggleVal("ZoneFarmEnabled", zf.enabled == true)
        zf.field = optVal("ZoneFarmField", zf.field or "Auto")
        zf.routeMode = optVal("ZoneFarmRouteMode", zf.routeMode or "Custom")
        zf.pattern = optVal("ZoneFarmPattern", zf.pattern or "ZigZag")
        zf.spacing = optVal("ZoneFarmSpacing", zf.spacing or 12)
        local dwellCs = optVal("ZoneFarmDwell", math.floor((zf.dwell or 0.38) * 100))
        zf.dwell = math.clamp(dwellCs / 100, 0.1, 1.2)
        local routes = state.config.routes
        local picked = optVal("ActiveRouteName", routes.active or "")
        if picked and picked ~= "—" then
            routes.active = picked
        end
        routes.recordMinStuds = optVal("RouteRecordSpacing", routes.recordMinStuds or 5)
        state.zoneFarm:invalidateRoute()
        if zf.enabled then
            state.zoneFarm:start()
        else
            state.zoneFarm:stop()
        end
    end

    local applyRoute
    local routeStatus
    local homeLbl

    local function syncActiveRouteOnly()
        local routes = state.config.routes
        routes.recordMinStuds = optVal("RouteRecordSpacing", routes.recordMinStuds or 5)
        local picked = optVal("ActiveRouteName", routes.active or "")
        if picked and picked ~= "—" and applyRoute then
            applyRoute(picked, false)
        end
    end

    local function syncTokenFarm()
        local tf = state.config.tokenFarm
        local on = toggleVal("TokenFarmEnabled", tf.enabled == true)
        tf.vacuumRadius = optVal("TokenVacuumRadius", tf.vacuumRadius or 32)
        tf.maxPerPulse = optVal("TokenMaxPerPulse", tf.maxPerPulse or 45)
        tf.enabled = on
        if on then
            state.tokenFarm:start()
        else
            state.tokenFarm:stop()
        end
    end

    local function syncConvert()
        local hc = state.config.honeyConvert
        hc.enabled = toggleVal("HoneyConvertEnabled", hc.enabled == true)
        hc.minFillRatio = (optVal("ConvertFillPct", 93)) / 100
        if hc.enabled then
            state.honeyConvert:start()
        else
            state.honeyConvert:stop()
        end
    end

    local function syncVisual()
        state.config.visual.routeMarkers = toggleVal("RouteMarkers", state.config.visual.routeMarkers ~= false)
        state.routeVisual:setEnabled(state.config.visual.routeMarkers)
        if state.config.visual.routeMarkers then
            state.routeVisual:start()
        else
            state.routeVisual:stop()
        end
        kontra:setAccent(toggleVal("HoneyTheme", state.config.visual.honeyTheme ~= false) and HONEY or ACCENT)
    end

    local function resyncAll()
        syncMovement()
        syncHarvest()
        syncZoneFarm()
        syncTokenFarm()
        syncConvert()
        syncVisual()
    end

    local function readInput(name, fallback)
        local h = optionHandles[name]
        if h and h.Get then
            local v = h:Get()
            if type(v) == "string" and v ~= "" then
                Options[name].Value = v
                return v
            end
        end
        return optVal(name, fallback)
    end

    local function refreshRouteDropdown(announce)
        local names, err = state.routeStore:list()
        names = names or {}
        local vals = (#names > 0 and names) or { "—" }
        if Options.ActiveRouteName then
            Options.ActiveRouteName:SetValues(vals)
            local active = state.config.routes.active
            if active ~= "" and active ~= "—" and table.find(vals, active) then
                Options.ActiveRouteName.Value = active
                local h = optionHandles.ActiveRouteName
                if h then
                    h:Set(active)
                end
            else
                Options.ActiveRouteName.Value = vals[1]
                local h = optionHandles.ActiveRouteName
                if h then
                    h:Set(vals[1])
                end
                if vals[1] ~= "—" then
                    state.config.routes.active = vals[1]
                end
            end
        end
        if announce then
            if err then
                Library:Notify("List error: " .. tostring(err))
            elseif #names == 0 then
                Library:Notify("No saved routes found")
            else
                Library:Notify(#names .. " route(s): " .. table.concat(names, ", "))
            end
        end
        if routeStatus then
            routeStatus:SetText(#names == 0 and "Saved routes: none" or ("Saved routes: " .. #names))
        end
        return vals, names
    end

    applyRoute = function(name, announce)
        if not name or name == "" or name == "—" then
            return false
        end
        local pts, err = state.routeStore:load(name)
        if type(pts) ~= "table" or #pts < 2 then
            if announce then
                Library:Notify("Can't load " .. tostring(name) .. (err and (": " .. err) or ""))
            end
            return false
        end
        state.config.routes.active = name
        state.config.zoneFarm.routeMode = "Custom"
        if Options.ZoneFarmRouteMode then
            Options.ZoneFarmRouteMode.Value = "Custom"
            local h = optionHandles.ZoneFarmRouteMode
            if h then
                h:Set("Custom")
            end
        end
        if Options.ActiveRouteName then
            Options.ActiveRouteName.Value = name
            local h = optionHandles.ActiveRouteName
            if h then
                h:Set(name)
            end
        end
        state.zoneFarm:invalidateRoute()
        if state.routeVisual then
            state.routeVisual._lastKey = ""
            state.routeVisual:setEnabled(state.config.visual.routeMarkers ~= false)
            state.routeVisual:refreshFromState()
        end
        if routeStatus then
            routeStatus:SetText(string.format("Active: %s (%d pts)", name, #pts))
        end
        if announce then
            Library:Notify("Using route “" .. name .. "” · " .. #pts .. " pts")
        end
        return true
    end

    local F = Farm:AddLeftGroupbox("Farm")
    F:AddLabel("Select a route below, turn on ghosts, then Run farm.")
    F:AddToggle("ZoneFarmEnabled", { Text = "Run farm", Default = state.config.zoneFarm.enabled == true })
    F:AddToggle("HarvestEnabled", { Text = "Harvest on stops", Default = state.config.harvest.enabled ~= false })
    F:AddToggle("RouteMarkers", { Text = "Show ghost path", Default = state.config.visual.routeMarkers ~= false })
    F:AddDropdown("ActiveRouteName", {
        Text = "Route",
        Values = routeNames,
        Default = state.config.routes.active ~= "" and state.config.routes.active or "—",
    })
    F:AddButton({
        Text = "Refresh routes",
        Func = function()
            refreshRouteDropdown(true)
        end,
    })
    F:AddButton({
        Text = "Use selected route",
        Func = function()
            local name = Options.ActiveRouteName and Options.ActiveRouteName.Value
            applyRoute(name, true)
        end,
    })
    F:AddDropdown("ZoneFarmRouteMode", {
        Text = "Path source",
        Values = { "Custom", "Grid", "Flowers" },
        Default = state.config.zoneFarm.routeMode or "Custom",
    })
    F:AddDropdown("ZoneFarmField", {
        Text = "Field tag",
        Values = zoneFieldNames,
        Default = state.config.zoneFarm.field or "Auto",
    })
    F:AddSlider("ZoneFarmDwell", {
        Text = "Stop time (cs)",
        Default = (state.config.zoneFarm.dwell or 0.38) * 100,
        Min = 10,
        Max = 120,
        Rounding = 0,
    })

    local Adv = Farm:AddLeftGroupbox("Grid / flowers")
    Adv:AddDropdown("ZoneFarmPattern", {
        Text = "Grid pattern",
        Values = { "ZigZag", "Spiral", "BreakBurst" },
        Default = state.config.zoneFarm.pattern or "ZigZag",
    })
    Adv:AddSlider("ZoneFarmSpacing", {
        Text = "Grid spacing",
        Default = state.config.zoneFarm.spacing or 12,
        Min = 6,
        Max = 24,
        Rounding = 0,
    })

    local B = Routes:AddLeftGroupbox("Record & save")
    B:AddLabel("Walk → Start recording → Stop → type a name → Save")
    routeStatus = B:AddLabel("Saved routes: …")
    B:AddInput("RouteSaveName", { Text = "Name", Default = "field_route" })
    B:AddSlider("RouteRecordSpacing", {
        Text = "Point spacing",
        Default = state.config.routes.recordMinStuds or 5,
        Min = 3,
        Max = 16,
        Rounding = 0,
    })
    B:AddButton({
        Text = "Start recording",
        Func = function()
            if state.config.visual.routeMarkers ~= false then
                state.routeVisual:setEnabled(true)
                state.routeVisual:start()
            end
            state.routeRecorder:start()
            Library:Notify("Recording")
        end,
    })
    B:AddButton({
        Text = "Stop recording",
        Func = function()
            state.routeRecorder:stop()
            Library:Notify("Stopped · " .. state.routeRecorder:pointCount() .. " points")
        end,
    })
    B:AddButton({
        Text = "Add point here",
        Func = function()
            state.routeRecorder:addWaypoint()
        end,
    })
    B:AddButton({
        Text = "Clear draft",
        Func = function()
            state.routeRecorder:clear()
            if state.routeVisual then
                state.routeVisual._lastKey = ""
                state.routeVisual:clear()
            end
            Library:Notify("Draft cleared")
        end,
    })
    B:AddButton({
        Text = "Save route",
        Func = function()
            local name = readInput("RouteSaveName", "field_route")
            local pts = state.routeRecorder:getPoints()
            if #pts < 2 then
                return Library:Notify("Need 2+ points — record first")
            end
            local field = optVal("ZoneFarmField", "Auto")
            local ok, result = state.routeStore:save(name, pts, field)
            if not ok then
                return Library:Notify("Save failed: " .. tostring(result))
            end
            local clean = result or state.routeStore:sanitizeName(name) or name
            local vals = refreshRouteDropdown(false)
            applyRoute(clean, false)
            routeStatus:SetText("Saved “" .. clean .. "” · " .. #pts .. " pts · list " .. tostring(#vals))
            Library:Notify("Saved “" .. clean .. "” (" .. #pts .. " pts)")
        end,
    })
    B:AddButton({
        Text = "Delete selected",
        Func = function()
            local name = Options.ActiveRouteName and Options.ActiveRouteName.Value
            if not name or name == "—" then
                return Library:Notify("Pick a route on Farm tab first")
            end
            local ok, err = state.routeStore:delete(name)
            if not ok then
                return Library:Notify("Delete failed: " .. tostring(err))
            end
            if state.config.routes.active == name then
                state.config.routes.active = ""
            end
            refreshRouteDropdown(false)
            if state.routeVisual then
                state.routeVisual._lastKey = ""
                state.routeVisual:clear()
            end
            Library:Notify("Deleted “" .. name .. "”")
        end,
    })

    state.routeRecorder:onChange(function(count, recording)
        if not routeStatus then
            return
        end
        if recording then
            routeStatus:SetText("Recording… " .. tostring(count) .. " points")
        else
            local names = select(1, state.routeStore:list()) or {}
            routeStatus:SetText(string.format("Draft %d · saved %d", count, #names))
        end
    end)

    local C = Character:AddLeftGroupbox("Movement")
    C:AddLabel("Lock walk speed so bee/field boosts cannot change it.")
    C:AddToggle("OverrideWalkSpeed", {
        Text = "Lock walk speed",
        Default = state.config.movement.overrideWalkSpeed ~= false,
    })
    C:AddSlider("WalkSpeed", {
        Text = "Walk speed",
        Default = state.config.movement.walkSpeed,
        Min = 16,
        Max = 150,
        Rounding = 0,
    })
    C:AddToggle("OverrideJumpPower", {
        Text = "Override jump power",
        Default = state.config.movement.overrideJumpPower == true,
    })
    C:AddSlider("JumpPower", {
        Text = "Jump power",
        Default = state.config.movement.jumpPower,
        Min = 50,
        Max = 200,
        Rounding = 0,
    })
    C:AddToggle("UseCframeSteps", {
        Text = "Use CFrame steps (pathing)",
        Default = state.config.movement.useCframeSteps == true,
    })

    local T = Tokens:AddLeftGroupbox("Passive collect")
    T:AddLabel("Touches tokens near you while you keep farming the route. No teleports.")
    T:AddToggle("TokenFarmEnabled", {
        Text = "Collect tokens on route",
        Default = state.config.tokenFarm.enabled == true,
    })
    T:AddSlider("TokenVacuumRadius", {
        Text = "Pickup radius",
        Default = state.config.tokenFarm.vacuumRadius or 32,
        Min = 10,
        Max = 80,
        Rounding = 0,
    })
    T:AddSlider("TokenMaxPerPulse", {
        Text = "Max tokens / pulse",
        Default = state.config.tokenFarm.maxPerPulse or 45,
        Min = 8,
        Max = 80,
        Rounding = 0,
    })

    local H = Hive:AddLeftGroupbox("Home & convert")
    H:AddLabel("Convert = claimed Honeycombs stand (HRP). Home = field resume after convert.")
    homeLbl = H:AddLabel("Home: not set")
    local hiveLbl = H:AddLabel("Hive: …")
    local overrideLbl = H:AddLabel("Override: off (use claimed hive)")
    local function refreshHomeLbl()
        local cf = state.homeStore:get()
        if cf then
            local p = cf.Position
            homeLbl:SetText(string.format("Home: %.0f, %.0f, %.0f", p.X, p.Y, p.Z))
        else
            homeLbl:SetText("Home: not set — stand on field and tap Set home")
        end
    end
    local function refreshHiveLbl()
        if state.gameApi and state.gameApi.describeOwnedHive then
            hiveLbl:SetText(state.gameApi:describeOwnedHive())
        else
            hiveLbl:SetText("Hive: ?")
        end
        local cf = state.convertStore and state.convertStore:get()
        if cf then
            local p = cf.Position
            overrideLbl:SetText(string.format("Override: %.0f, %.0f, %.0f (manual)", p.X, p.Y, p.Z))
        else
            overrideLbl:SetText("Override: off (use claimed hive)")
        end
    end
    refreshHomeLbl()
    refreshHiveLbl()
    H:AddButton({
        Text = "Set home (current HRP)",
        Func = function()
            local root = state.player:root()
            if root and state.homeStore:setFromRoot(root) then
                refreshHomeLbl()
                Library:Notify("Home saved for return after convert")
            end
        end,
    })
    H:AddButton({
        Text = "Teleport to claimed hive",
        Func = function()
            local root = state.player:root()
            if root and state.gameApi:teleportToHive(nil, root) then
                refreshHiveLbl()
                Library:Notify("HRP → claimed hive stand")
            else
                Library:Notify("No claimed hive found")
            end
        end,
    })
    H:AddButton({
        Text = "Override convert (current HRP)",
        Func = function()
            local root = state.player:root()
            if root and state.convertStore:setFromRoot(root) then
                refreshHiveLbl()
                Library:Notify("Manual convert override saved (secondary)")
            end
        end,
    })
    H:AddButton({
        Text = "Clear override (use hive)",
        Func = function()
            state.convertStore._cf = nil
            if isfile and delfile and isfile("HiveLine/convert_spot.json") then
                pcall(delfile, "HiveLine/convert_spot.json")
            end
            refreshHiveLbl()
            Library:Notify("Using claimed hive for convert")
        end,
    })
    H:AddButton({
        Text = "Teleport to home",
        Func = function()
            local root = state.player:root()
            local cf = state.homeStore:get()
            if root and cf and state.player:teleportHrp(cf) then
                Library:Notify("HRP → home")
            else
                Library:Notify("Set home first")
            end
        end,
    })
    H:AddToggle("HoneyConvertEnabled", {
        Text = "Auto convert when bag full",
        Default = state.config.honeyConvert.enabled == true,
    })
    H:AddSlider("ConvertFillPct", {
        Text = "Convert at bag %",
        Default = math.floor((state.config.honeyConvert.minFillRatio or 0.93) * 100),
        Min = 70,
        Max = 100,
        Rounding = 0,
    })

    local S = Settings:AddLeftGroupbox("Menu")
    S:AddButton("Unload", unloadScript)
    S:AddToggle("HoneyTheme", { Text = "Honey accent", Default = state.config.visual.honeyTheme ~= false })
    ConfigSection.build(S, Library, ConfigStoreMod.new("HiveLine/settings"), resyncAll, Options)

    local function bindT(n, fn)
        if Toggles[n] then
            Toggles[n]:OnChanged(fn)
        end
    end
    local function bindO(n, fn)
        if Options[n] then
            Options[n]:OnChanged(fn)
        end
    end
    bindT("ZoneFarmEnabled", syncZoneFarm)
    bindT("HarvestEnabled", syncHarvest)
    bindT("RouteMarkers", syncVisual)
    bindT("TokenFarmEnabled", syncTokenFarm)
    bindO("TokenVacuumRadius", syncTokenFarm)
    bindO("TokenMaxPerPulse", syncTokenFarm)
    bindT("HoneyConvertEnabled", syncConvert)
    bindT("HoneyTheme", syncVisual)
    bindO("ZoneFarmRouteMode", syncZoneFarm)
    bindO("ZoneFarmField", function()
        syncZoneFarm()
        refreshRouteDropdown()
    end)
    bindO("ZoneFarmPattern", syncZoneFarm)
    bindO("ZoneFarmSpacing", syncZoneFarm)
    bindO("ZoneFarmDwell", syncZoneFarm)
    bindO("ActiveRouteName", syncActiveRouteOnly)
    bindO("RouteRecordSpacing", syncActiveRouteOnly)
    bindT("OverrideWalkSpeed", syncMovement)
    bindT("OverrideJumpPower", syncMovement)
    bindT("UseCframeSteps", syncMovement)
    bindO("WalkSpeed", syncMovement)
    bindO("JumpPower", syncMovement)
    bindO("ConvertFillPct", syncConvert)

    getgenv().Toggles = Toggles
    getgenv().Options = Options
    _G.Toggles = Toggles
    _G.Options = Options
    resyncAll()
    refreshRouteDropdown()

    Library:OnUnload(function()
        if ctx.onUnload then
            ctx.onUnload()
        end
    end)

    return { library = Library }
end

return UI