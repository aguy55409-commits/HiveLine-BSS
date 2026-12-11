-- Hard-kill any previous HiveLine session (all packs share getgenv().HiveLine*).
return function()
    getgenv().HiveLineAlive = false
    local prevUnload = rawget(getgenv(), "HiveLineUnload")
    if type(prevUnload) == "function" then
        pcall(prevUnload)
    end
    local prev = rawget(getgenv(), "HiveLine")
    if type(prev) == "table" then
        pcall(function()
            prev.alive = false
            if type(prev.shutdown) == "function" then
                prev:shutdown()
            end
        end)
        pcall(function()
            if prev.ui and prev.ui.library then
                if prev.ui.library._onUnload then
                    prev.ui.library._onUnload()
                end
                if prev.ui.library.Unload then
                    prev.ui.library:Unload()
                end
            end
        end)
    end
    getgenv().HiveLine = nil
    getgenv().HiveLineUnload = nil
    getgenv().Toggles = nil
    getgenv().Options = nil
    pcall(function()
        local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, child in ipairs(pg:GetChildren()) do
                if child.Name == "HiveLineKontra" or tostring(child.Name):find("HiveLine") then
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
end
