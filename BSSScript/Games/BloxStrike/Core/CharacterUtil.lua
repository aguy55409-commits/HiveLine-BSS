-- BloxStrike uses MovementV2 shells (often no Humanoid on the model).
local CharacterUtil = {}

local _resolver = nil
local _presentation = nil

local function resolver()
    if _resolver ~= nil then
        return _resolver or nil
    end
    local ok, mod = pcall(function()
        return require(game:GetService("ReplicatedStorage").Components.Common.CharacterResolver)
    end)
    _resolver = ok and mod or false
    return _resolver ~= false and _resolver or nil
end

local function presentation()
    if _presentation ~= nil then
        return _presentation or nil
    end
    local ok, mod = pcall(function()
        return require(game:GetService("ReplicatedStorage").Components.Common.CharacterPresentationDescriptor)
    end)
    _presentation = ok and mod or false
    return _presentation ~= false and _presentation or nil
end

function CharacterUtil.localCharacter(player)
    local r = resolver()
    if r and r.getLocalCharacter and player == game:GetService("Players").LocalPlayer then
        local ok, char = pcall(r.getLocalCharacter)
        if ok and char then
            return char
        end
    end
    return player and player.Character or nil
end

function CharacterUtil.playerCharacter(player)
    return player and player.Character or nil
end

function CharacterUtil.isAlive(model)
    if not model then
        return false
    end
    local r = resolver()
    if r and r.isAliveCharacter then
        local ok, alive = pcall(r.isAliveCharacter, model)
        if ok then
            return alive == true
        end
    end
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        return hum.Health > 0
    end
    local vis = presentation()
    if vis and vis.VisibleAttribute then
        local v = model:GetAttribute(vis.VisibleAttribute)
        if v == false then
            return false
        end
    end
    return true
end

-- Chams / ESP: show everyone with a valid body, not only PVS-visible shells.
function CharacterUtil.isEspTarget(model)
    if not model or not model.Parent then
        return false
    end
    if not model:FindFirstChild("HumanoidRootPart") then
        return false
    end
    if model:GetAttribute("Dead") == true then
        return false
    end
    if CharacterUtil.isAlive(model) then
        return true
    end
    local parent = model.Parent.Name
    if parent == "Characters" or parent == "_PVS_CulledCharacters" then
        return true
    end
    return false
end

return CharacterUtil