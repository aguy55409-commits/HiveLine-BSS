local cloneref = cloneref or clonereference or function(x)
    return x
end

local function fetchInputService()
    local ok, uis = pcall(function()
        return cloneref(game:GetService("UserInputService"))
    end)
    if ok and typeof(uis) == "Instance" and uis:IsA("UserInputService") then
        return uis
    end
    return nil
end

local Services = {
    Players = cloneref(game:GetService("Players")),
    RunService = cloneref(game:GetService("RunService")),
    TweenService = cloneref(game:GetService("TweenService")),
    UserInputService = fetchInputService(),
    CollectionService = cloneref(game:GetService("CollectionService")),
    ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage")),
    Workspace = cloneref(workspace),
    VirtualUser = cloneref(game:GetService("VirtualUser")),
    PathfindingService = cloneref(game:GetService("PathfindingService")),
}

-- Dot-call input (avoids broken __namecall chains when silent-aim hooks game).
function Services.inputService()
    local uis = fetchInputService()
    if uis then
        Services.UserInputService = uis
    end
    return uis or Services.UserInputService
end

function Services.mousePressed(inputType)
    local uis = Services.inputService()
    if not uis or typeof(uis) ~= "Instance" then
        return false
    end
    local ok, pressed = pcall(uis.IsMouseButtonPressed, uis, inputType)
    return ok and pressed == true
end

function Services.keyDown(keyCode)
    local uis = Services.inputService()
    if not uis or not keyCode then
        return false
    end
    local ok, down = pcall(uis.IsKeyDown, uis, keyCode)
    return ok and down == true
end

return Services