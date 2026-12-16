local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatInput = {}

local _gameState = nil

local function gameState()
    if _gameState ~= nil then
        return _gameState or nil
    end
    local ok, mod = pcall(function()
        return require(ReplicatedStorage.Components.Common.GameState)
    end)
    _gameState = ok and mod or false
    return _gameState ~= false and _gameState or nil
end

function CombatInput.canFireInRound()
    local gs = gameState()
    if not gs or not gs.GetState then
        return true
    end
    local ok, st = pcall(gs.GetState)
    if not ok or not st then
        return true
    end
    return st ~= "Buy Period"
end

local FAKE_MOUSE = {
    UserInputType = Enum.UserInputType.MouseButton1,
    KeyCode = Enum.KeyCode.Unknown,
}

function CombatInput.holdingFire()
    return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

function CombatInput.shouldRageFire(cfg)
    if not cfg or cfg.autoFire == false then
        return false
    end
    if cfg.holdRmb ~= false then
        return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end
    return true
end

function CombatInput.requestFire(api, _aimWorldPos)
    if not api then
        return false
    end
    local eq = api:equippedWeapon()
    if eq and type(eq.shoot) == "function" then
        local ok = pcall(function()
            eq:shoot()
        end)
        if ok then
            return true
        end
    end
    local fire = api:fireAction()
    if fire and type(fire.Callback) == "function" then
        local ok = pcall(function()
            fire.Callback(Enum.UserInputState.Begin, FAKE_MOUSE)
        end)
        if ok then
            task.delay(0.04, function()
                pcall(function()
                    fire.Callback(Enum.UserInputState.End, FAKE_MOUSE)
                end)
            end)
            return true
        end
    end
    return false
end

function CombatInput.requestReload(api)
    if not api then
        return false
    end
    local reload = api:reloadAction()
    if reload and type(reload.Callback) == "function" then
        return pcall(function()
            reload.Callback(Enum.UserInputState.Begin, FAKE_MOUSE)
            task.defer(function()
                reload.Callback(Enum.UserInputState.End, FAKE_MOUSE)
            end)
        end)
    end
    local eq = api:equippedWeapon()
    if eq and type(eq.reload) == "function" then
        return pcall(function()
            eq:reload()
        end)
    end
    return false
end

return CombatInput