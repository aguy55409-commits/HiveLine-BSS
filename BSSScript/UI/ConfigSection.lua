local ConfigSection = {}

function ConfigSection.build(box, library, store, afterLoad, optionsRegistry)
    local Options = optionsRegistry or {}

    if not store:hasFilesystem() then
        box:AddLabel("This executor cannot save files (writefile + isfolder).")
        return box
    end

    local names, listErr = store:list()
    if listErr then
        box:AddLabel("Config folder error: " .. tostring(listErr))
    end

    box:AddLabel("HiveLine/settings — saves toggles & sliders.")

    local configName = "default"
    box:AddInput("ConfigName", {
        Text = "Config name",
        Default = "default",
    })
    if Options.ConfigName then
        configName = Options.ConfigName.Value
        Options.ConfigName:OnChanged(function()
            configName = Options.ConfigName.Value
        end)
    end

    local listValues = names or {}
    local selected = listValues[1] or "—"
    if #listValues > 0 then
        box:AddDropdown("ConfigPick", {
            Text = "Saved configs",
            Values = listValues,
            Default = selected,
        })
        if Options.ConfigPick then
            selected = Options.ConfigPick.Value
            Options.ConfigPick:OnChanged(function()
                selected = Options.ConfigPick.Value
                configName = selected
            end)
        end
    end

    local autoloadName = store:getAutoload()
    local autoloadLbl = box:AddLabel(
        autoloadName and ("Autoload: " .. autoloadName) or "Autoload: none"
    )

    local function refreshList()
        local n, err = store:list()
        if err then
            library:Notify("List failed: " .. tostring(err), 4)
            return
        end
        if Options.ConfigPick and Options.ConfigPick.SetValues then
            Options.ConfigPick:SetValues((#n > 0 and n) or { "—" })
        end
        if n[1] then
            selected = n[1]
            configName = n[1]
            if Options.ConfigPick then
                Options.ConfigPick:SetValue(n[1])
            end
            if Options.ConfigName then
                Options.ConfigName:SetValue(n[1])
            end
        end
        library:Notify((#n > 0) and ("Configs: " .. table.concat(n, ", ")) or "No configs yet", 4)
    end

    box:AddButton({
        Text = "Save new",
        Func = function()
            if Options.ConfigName then
                configName = Options.ConfigName.Value
            end
            local name = configName
            if not name or name == "" then
                return library:Notify("Type a config name", 2)
            end
            local ok, err = store:save(name)
            if not ok then
                return library:Notify("Save failed: " .. tostring(err), 4)
            end
            library:Notify(("Saved config %q"):format(name), 3)
            refreshList()
        end,
    })

    box:AddButton({
        Text = "Load selected",
        Func = function()
            if Options.ConfigName then
                configName = Options.ConfigName.Value
            end
            if Options.ConfigPick then
                selected = Options.ConfigPick.Value
            end
            local name = (selected and selected ~= "—") and selected or configName
            local ok, err = store:load(name, afterLoad)
            if not ok then
                return library:Notify("Load failed: " .. tostring(err), 4)
            end
            library:Notify(("Loaded config %q"):format(name), 3)
        end,
    })

    box:AddButton({
        Text = "Overwrite selected",
        Func = function()
            if Options.ConfigPick then
                selected = Options.ConfigPick.Value
            end
            local name = (selected and selected ~= "—") and selected or configName
            if not name or name == "" or name == "—" then
                return library:Notify("Pick or type a config name", 2)
            end
            local ok, err = store:save(name)
            if not ok then
                return library:Notify("Overwrite failed: " .. tostring(err), 4)
            end
            library:Notify(("Updated config %q"):format(name), 3)
            refreshList()
        end,
    })

    box:AddButton({ Text = "Refresh list", Func = refreshList })

    box:AddButton({
        Text = "Set autoload",
        Func = function()
            if Options.ConfigName then
                configName = Options.ConfigName.Value
            end
            if Options.ConfigPick then
                selected = Options.ConfigPick.Value
            end
            local name = (selected and selected ~= "—") and selected or configName
            if not name or name == "" then
                return library:Notify("Pick or type a config name", 2)
            end
            local ok, err = store:setAutoload(name)
            if not ok then
                return library:Notify("Autoload failed: " .. tostring(err), 4)
            end
            autoloadLbl:SetText("Autoload: " .. name)
            library:Notify(("Autoload set to %q"):format(name), 3)
        end,
    })

    box:AddButton({
        Text = "Test save (diagnostic)",
        Func = function()
            local ok, err = store:save("_diag_test")
            library:Notify(
                ok and "Wrote HiveLine/settings/_diag_test.json" or ("Test save failed: " .. tostring(err)),
                4
            )
            refreshList()
        end,
    })

    return box
end

return ConfigSection