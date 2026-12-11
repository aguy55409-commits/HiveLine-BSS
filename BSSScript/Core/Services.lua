local cloneref = cloneref or clonereference or function(x)
    return x
end

return {
    Players = cloneref(game:GetService("Players")),
    RunService = cloneref(game:GetService("RunService")),
    TweenService = cloneref(game:GetService("TweenService")),
    UserInputService = cloneref(game:GetService("UserInputService")),
    CollectionService = cloneref(game:GetService("CollectionService")),
    ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage")),
    Workspace = cloneref(workspace),
    VirtualUser = cloneref(game:GetService("VirtualUser")),
    PathfindingService = cloneref(game:GetService("PathfindingService")),
}