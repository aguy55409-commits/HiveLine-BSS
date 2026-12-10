local FieldZones = {}
FieldZones.__index = FieldZones

local DEFAULT_RADIUS = 72

function FieldZones.new(services)
    return setmetatable({
        services = services,
        _zones = {},
        _refreshedAt = 0,
        _refreshInterval = 10,
    }, FieldZones)
end

function FieldZones:_zoneEntry(zone)
    if zone:IsA("BasePart") then
        local sz = zone.Size
        local r = math.max(sz.X, sz.Z) * 0.55
        return zone.Position, math.max(r, 40)
    end
    if zone:IsA("Model") then
        local cf, size = zone:GetBoundingBox()
        local r = math.max(size.X, size.Z) * 0.5
        return cf.Position, math.max(r, DEFAULT_RADIUS)
    end
    local part = zone:FindFirstChildWhichIsA("BasePart", true)
    if part then
        return part.Position, DEFAULT_RADIUS
    end
    return nil, nil
end

function FieldZones:refresh(force)
    local now = os.clock()
    if not force and now - self._refreshedAt < self._refreshInterval then
        return
    end
    self._refreshedAt = now
    self._zones = {}

    local function ingest(folder)
        if not folder then
            return
        end
        for _, zone in ipairs(folder:GetChildren()) do
            local center, radius = self:_zoneEntry(zone)
            if center then
                self._zones[zone.Name] = { center = center, radius = radius }
            end
        end
    end

    local ws = self.services.Workspace
    ingest(ws:FindFirstChild("FlowerZones"))
    local map = ws:FindFirstChild("Map")
    if map then
        ingest(map:FindFirstChild("FlowerZones"))
    end
end

function FieldZones:nearestField(position)
    self:refresh()
    local bestName, bestDist = nil, math.huge
    for name, z in pairs(self._zones) do
        local d = (z.center - position).Magnitude
        if d < bestDist then
            bestDist = d
            bestName = name
        end
    end
    return bestName, bestDist
end

function FieldZones:isInField(fieldName, position)
    self:refresh()
    local z = self._zones[fieldName]
    if not z then
        return false
    end
    local flat = Vector3.new(position.X, z.center.Y, position.Z)
    return (flat - z.center).Magnitude <= z.radius
end

function FieldZones:isInAnyField(position)
    self:refresh()
    for name, z in pairs(self._zones) do
        local flat = Vector3.new(position.X, z.center.Y, position.Z)
        if (flat - z.center).Magnitude <= z.radius then
            return true, name
        end
    end
    return false, nil
end

function FieldZones:fieldNames()
    self:refresh(true)
    local names = {}
    for name in pairs(self._zones) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

function FieldZones:_flowerFolder()
    return self.services.Workspace:FindFirstChild("FlowerZones")
end

function FieldZones:getPlatform(fieldName)
    local folder = self:_flowerFolder()
    if not folder then
        return nil
    end
    local part = folder:FindFirstChild(fieldName)
    if part and part:IsA("BasePart") then
        return part
    end
    return nil
end

function FieldZones:resolveFieldName(preferred, position)
    if type(preferred) == "string" and preferred ~= "" and preferred ~= "Auto" then
        return preferred
    end
    return self:nearestField(position)
end

function FieldZones:standOnField(fieldName, gridPoint, hipHeight)
    hipHeight = hipHeight or 2.5
    local part = self:getPlatform(fieldName)
    if part and part:IsA("BasePart") then
        local topY = part.Position.Y + part.Size.Y * 0.5 + hipHeight
        return CFrame.new(gridPoint.X, topY, gridPoint.Z)
    end
    return CFrame.new(gridPoint)
end

function FieldZones:buildRoute(fieldName, opts)
    opts = opts or {}
    local part = self:getPlatform(fieldName)
    if not part then
        return {}, nil
    end

    local spacing = math.max(opts.spacing or 12, 6)
    local margin = math.max(opts.margin or 6, 2)
    local pattern = opts.pattern or "ZigZag"
    local pos = part.Position
    local size = part.Size

    local minX = pos.X - size.X / 2 + margin
    local maxX = pos.X + size.X / 2 - margin
    local minZ = pos.Z - size.Z / 2 + margin
    local maxZ = pos.Z + size.Z / 2 - margin

    local points = {}

    if pattern == "Spiral" then
        local maxR = math.min(size.X, size.Z) * 0.46
        local angle = 0
        local radius = margin
        while radius < maxR do
            points[#points + 1] = Vector3.new(
                pos.X + math.cos(angle) * radius,
                pos.Y,
                pos.Z + math.sin(angle) * radius
            )
            angle += 0.65
            radius += spacing * 0.14
        end
        return points, part
    end

    local z = minZ
    local row = 0
    while z <= maxZ do
        local xStart, xEnd, step = minX, maxX, spacing
        if (pattern == "ZigZag" or pattern == "BreakBurst") and row % 2 == 1 then
            xStart, xEnd, step = maxX, minX, -spacing
        end

        local x = xStart
        while (step > 0 and x <= xEnd + 0.01) or (step < 0 and x >= xEnd - 0.01) do
            points[#points + 1] = Vector3.new(x, pos.Y, z)
            x += step
        end

        z += spacing
        row += 1
    end

    return points, part
end

return FieldZones