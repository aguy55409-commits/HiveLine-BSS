local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AimSolve = {}

local _cc = nil

function AimSolve.clearCache()
    _cc = nil
end

local function cameraController()
    if _cc ~= nil then
        return _cc or nil
    end
    local ok, mod = pcall(function()
        return require(ReplicatedStorage.Controllers.CameraController)
    end)
    _cc = ok and mod or false
    return _cc ~= false and _cc or nil
end

function AimSolve.partWorldPos(part)
    if not part or not part:IsA("BasePart") then
        return nil
    end
    return part.Position
end

function AimSolve.fireOrigin(fallback)
    local CC = cameraController()
    if CC and CC.toWeaponFirePosition then
        local ok, pos = pcall(CC.toWeaponFirePosition)
        if ok and typeof(pos) == "Vector3" then
            return pos
        end
    end
    return fallback
end

function AimSolve.eyeFromCharacter(hrp)
    if not hrp then
        return nil
    end
    return hrp.Position + Vector3.new(0, 1.45, 0)
end

function AimSolve.lookCFrameAt(origin, worldPos)
    if not origin or not worldPos then
        return nil
    end
    return CFrame.lookAt(origin, worldPos)
end

function AimSolve.aimWorldPoint(worldPos, fallbackOrigin)
    if not worldPos then
        return false
    end
    local CC = cameraController()
    if not CC then
        return false
    end

    local origin = AimSolve.fireOrigin(fallbackOrigin) or fallbackOrigin
    if not origin then
        return false
    end

    local cf = AimSolve.lookCFrameAt(origin, worldPos)
    if not cf then
        return false
    end

    if CC.setForceLockOverride then
        pcall(CC.setForceLockOverride, cf)
    end
    pcall(function()
        CC.setBaseCameraCFrame(cf)
    end)
    pcall(function()
        CC.updateCamera(1 / 60)
    end)
    return true
end

function AimSolve.releaseLock()
    local CC = cameraController()
    if CC and CC.resetForceLockOverride then
        pcall(CC.resetForceLockOverride)
    end
end

return AimSolve