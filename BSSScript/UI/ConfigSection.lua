local ConfigSection = {}

function ConfigSection.build(tab, library, store, afterLoad)
    local section = tab:AddLeftGroupbox("Configuration")

    if not store:hasFilesystem() then
        section:AddLabel("This executor cannot save files (need writefile + isfolder).", true)
        return section
    end

    local names, listErr = store:list()
    if listErr then
        section:AddLabel("Config folder error: " .. tostring(listErr), true)
    end

    section:AddLabel("HiveLine/settings — saves every toggle & slider.", true)
    section:AddInput("HiveLine_ConfigName", { Text = "Config name", Default = "default" })
    section:AddDropdown("HiveLine_ConfigList", {
        Text = "Saved configs",
        Values = names,
        AllowNull = true,
    })

    local function refreshList()
        local n = store:list()
        Options.HiveLine_ConfigList:SetValues(n)
        Options.HiveLine_ConfigList:SetValue(nil)
    end

    section:AddDivider()

    section:AddButton("Save new", function()
        local name = Options.HiveLine_ConfigName.Value
        local ok, err = store:save(name)
        if not ok then
            return library:Notify("Save failed: " .. tostring(err), 4)
        end
        library:Notify(("Saved config %q"):format(name), 3)
        refreshList()
    end):AddButton("Load", function()
        local name = Options.HiveLine_ConfigList.Value or Options.HiveLine_ConfigName.Value
        local ok, err = store:load(name, afterLoad)
        if not ok then
            return library:Notify("Load failed: " .. tostring(err), 4)
        end
        library:Notify(("Loaded config %q"):format(name), 3)
    end)

    section:AddButton("Overwrite selected", function()
        local name = Options.HiveLine_ConfigList.Value
        if not name then
            return library:Notify("Pick a config from the list", 2)
        end
        local ok, err = store:save(name)
        if not ok then
            return library:Notify("Overwrite failed: " .. tostring(err), 4)
        end
        library:Notify(("Updated config %q"):format(name), 3)
        refreshList()
    end)

    section:AddButton("Refresh list", refreshList)

    section:AddButton("Set autoload", function()
        local name = Options.HiveLine_ConfigList.Value or Options.HiveLine_ConfigName.Value
        if not name or name == "" then
            return library:Notify("Pick or type a config name", 2)
        end
        local ok, err = store:setAutoload(name)
        if not ok then
            return library:Notify("Autoload failed: " .. tostring(err), 4)
        end
        autoloadLabel:SetText("Autoload: " .. name)
        library:Notify(("Autoload set to %q"):format(name), 3)
    end)

    local autoloadName = store:getAutoload()
    local autoloadLabel = section:AddLabel(
        autoloadName and ("Autoload: " .. autoloadName) or "Autoload: none",
        true
    )

    section:AddButton("Test save (diagnostic)", function()
        local ok, err = store:save("_diag_test")
        library:Notify(
            ok and "Wrote HiveLine/settings/_diag_test.json" or ("Test save failed: " .. tostring(err)),
            4
        )
        refreshList()
    end)

    return section
end

return ConfigSection