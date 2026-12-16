local Visibility = {}

function Visibility.rayVisible(origin, targetPos, ignoreList)
    local delta = targetPos - origin
    local dist = delta.Magnitude
    if dist < 0.05 then
        return true
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList or {}
    params.IgnoreWater = true
    local hit = workspace:Raycast(origin, delta, params)
    if not hit then
        return true
    end
    return (hit.Position - origin).Magnitude >= dist - 1.25
end

function Visibility.canSeePartFromCamera(localChar, targetChar, targetPart)
    local cam = workspace.CurrentCamera
    if not cam or not targetChar or not targetPart then
        return false
    end
    local ignore = { targetChar, cam }
    for _, child in ipairs(cam:GetChildren()) do
        ignore[#ignore + 1] = child
    end
    if localChar then
        ignore[#ignore + 1] = localChar
    end
    return Visibility.rayVisible(cam.CFrame.Position, targetPart.Position, ignore)
end

return Visibility