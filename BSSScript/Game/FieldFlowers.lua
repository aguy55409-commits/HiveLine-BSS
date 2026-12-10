--[[ Real BSS flowers: Workspace.Flowers parts inside FlowerZones field bounds. ]]

local FieldFlowers = {}
FieldFlowers.__index = FieldFlowers

function FieldFlowers.new(services, fieldZones)
    return setmetatable({
        services = services,
        fieldZones = fieldZones,
        _cache = {},
        _cacheAt = {},
    }, FieldFlowers)
end

function FieldFlowers:_fieldPart(fieldName)
    if self.fieldZones and self.fieldZones.getPlatform then
        return self.fieldZones:getPlatform(fieldName)
    end
    local fz = self.services.Workspace:FindFirstChild("FlowerZones")
    return fz and fz:FindFirstChild(fieldName)
end

function FieldFlowers:flowersInField(fieldName, maxCount)
    local now = os.clock()
    local cached = self._cache[fieldName]
    if cached and now - (self._cacheAt[fieldName] or 0) < 8 then
        return cached
    end

    local part = self:_fieldPart(fieldName)
    local folder = self.services.Workspace:FindFirstChild("Flowers")
    if not part or not part:IsA("BasePart") or not folder then
        return {}
    end

    local pos, size = part.Position, part.Size
    local minX, maxX = pos.X - size.X * 0.5, pos.X + size.X * 0.5
    local minZ, maxZ = pos.Z - size.Z * 0.5, pos.Z + size.Z * 0.5

    local list = {}
    for _, flower in ipairs(folder:GetChildren()) do
        if flower:IsA("BasePart") then
            local p = flower.Position
            if p.X >= minX and p.X <= maxX and p.Z >= minZ and p.Z <= maxZ then
                list[#list + 1] = flower
            end
        end
        if maxCount and #list >= maxCount then
            break
        end
    end

    self._cache[fieldName] = list
    self._cacheAt[fieldName] = now
    return list
end

function FieldFlowers:buildVisitRoute(fieldName, opts)
    opts = opts or {}
    local flowers = self:flowersInField(fieldName, opts.maxFlowers or 1200)
    if #flowers == 0 then
        return {}
    end

    local part = self:_fieldPart(fieldName)
    local origin = part and part.Position or flowers[1].Position
    local spacing = opts.spacing or 8

    table.sort(flowers, function(a, b)
        local pa, pb = a.Position, b.Position
        local ra, ca = math.floor((pa.X - origin.X) / spacing), math.floor((pa.Z - origin.Z) / spacing)
        local rb, cb = math.floor((pb.X - origin.X) / spacing), math.floor((pb.Z - origin.Z) / spacing)
        if ca ~= cb then
            return ca < cb
        end
        if ca % 2 == 1 then
            return ra > rb
        end
        return ra < rb
    end)

    local stride = math.max(math.floor(opts.stride or 1), 1)
    local route = {}
    for i = 1, #flowers, stride do
        route[#route + 1] = flowers[i]
    end
    return route
end

return FieldFlowers