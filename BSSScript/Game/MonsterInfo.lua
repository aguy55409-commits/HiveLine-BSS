--[[ MonsterTypes.Stats — AttackRadius / TargetingDistance (live BSS). ]]

local MonsterInfo = {}
MonsterInfo.__index = MonsterInfo

function MonsterInfo.new(services)
    return setmetatable({
        services = services,
        _cache = {},
    }, MonsterInfo)
end

local function normalizeName(name)
    return string.lower(tostring(name):gsub("%s+", ""))
end

function MonsterInfo:statsForModel(model)
    if not model or not model:IsA("Model") then
        return nil
    end
    local key = normalizeName(model.Name)
    if self._cache[key] then
        return self._cache[key]
    end

    local rs = self.services.ReplicatedStorage
    local types = rs:FindFirstChild("MonsterTypes")
    if not types then
        return nil
    end

    local def
    for _, mod in ipairs(types:GetChildren()) do
        if mod:IsA("ModuleScript") and normalizeName(mod.Name) == key then
            local ok, loaded = pcall(require, mod)
            if ok then
                def = loaded
            end
            break
        end
    end

    if not def and types:FindFirstChild(model.Name) then
        local ok, loaded = pcall(require, types[model.Name])
        if ok then
            def = loaded
        end
    end

    local stats = def and def.Stats
    if type(stats) ~= "table" then
        return nil
    end

    local out = {
        attackRadius = tonumber(stats.AttackRadius) or 10,
        targetingDistance = tonumber(stats.TargetingDistance) or 16,
    }
    self._cache[key] = out
    return out
end

function MonsterInfo:standoffDistance(mobPart, extraPad)
    extraPad = extraPad or 4
    local model = mobPart and mobPart:FindFirstAncestorOfClass("Model")
    local stats = model and self:statsForModel(model)
    local hitR = 4
    if model and model:IsA("Model") then
        local ok, size = pcall(function()
            local _, s = model:GetBoundingBox()
            return s
        end)
        if ok and typeof(size) == "Vector3" then
            hitR = math.max(size.X, size.Z) * 0.5
        end
    end
    local attackR = stats and stats.attackRadius or 10
    return hitR + attackR + extraPad
end

function MonsterInfo:aggroDistance(mobPart)
    local model = mobPart and mobPart:FindFirstAncestorOfClass("Model")
    local stats = model and self:statsForModel(model)
    return (stats and stats.targetingDistance) or 28
end

return MonsterInfo