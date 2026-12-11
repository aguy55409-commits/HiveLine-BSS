local RouteStore = {}
RouteStore.__index = RouteStore

function RouteStore.new(folder)
    return setmetatable({
        folder = folder or "HiveLine/routes",
        _known = {}, -- in-memory names (listfiles is flaky on some executors)
    }, RouteStore)
end

function RouteStore:hasFilesystem()
    return isfolder and makefolder and writefile and readfile and isfile
end

function RouteStore:ensure()
    if not self:hasFilesystem() then
        return false, "filesystem API missing"
    end
    if not isfolder("HiveLine") then
        makefolder("HiveLine")
    end
    if not isfolder(self.folder) then
        makefolder(self.folder)
    end
    return true
end

function RouteStore:sanitizeName(name)
    if type(name) ~= "string" then
        return nil
    end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("%s+", "_"):gsub("[^%w_%-]", "")
    if name == "" then
        return nil
    end
    return name
end

function RouteStore:filePath(name)
    local clean = self:sanitizeName(name)
    if not clean then
        return nil
    end
    return self.folder .. "/" .. clean .. ".json"
end

function RouteStore:normalizePoints(points)
    local out = {}
    if type(points) ~= "table" then
        return out
    end
    for _, p in ipairs(points) do
        if typeof(p) == "CFrame" then
            local pos, lv = p.Position, p.LookVector
            out[#out + 1] = { x = pos.X, y = pos.Y, z = pos.Z, lx = lv.X, ly = lv.Y, lz = lv.Z }
        elseif typeof(p) == "Vector3" then
            out[#out + 1] = { x = p.X, y = p.Y, z = p.Z, lx = 0, ly = 0, lz = -1 }
        elseif type(p) == "table" and p.x and p.y and p.z then
            out[#out + 1] = {
                x = tonumber(p.x) or 0,
                y = tonumber(p.y) or 0,
                z = tonumber(p.z) or 0,
                lx = tonumber(p.lx) or 0,
                ly = tonumber(p.ly) or 0,
                lz = tonumber(p.lz) or -1,
            }
        end
    end
    return out
end

function RouteStore:toWaypoints(encoded)
    local out = {}
    if type(encoded) ~= "table" then
        return out
    end
    for _, p in ipairs(encoded) do
        if type(p) == "table" then
            local pos = Vector3.new(tonumber(p.x) or 0, tonumber(p.y) or 0, tonumber(p.z) or 0)
            local lv = Vector3.new(tonumber(p.lx) or 0, tonumber(p.ly) or 0, tonumber(p.lz) or -1)
            if lv.Magnitude < 0.05 then
                lv = Vector3.new(0, 0, -1)
            else
                lv = lv.Unit
            end
            out[#out + 1] = {
                position = pos,
                look = lv,
                cframe = CFrame.lookAt(pos, pos + lv),
            }
        end
    end
    return out
end

function RouteStore:toVectors(encoded)
    local wps = self:toWaypoints(encoded)
    local out = {}
    for _, wp in ipairs(wps) do
        out[#out + 1] = wp.position
    end
    return out
end

function RouteStore:_encode(points, fieldName)
    local norm = self:normalizePoints(points)
    return game:GetService("HttpService"):JSONEncode({
        version = 3,
        field = fieldName or "",
        count = #norm,
        savedAt = os.time(),
        points = norm,
    })
end

function RouteStore:_decode(raw)
    return game:GetService("HttpService"):JSONDecode(raw)
end

function RouteStore:_basename(path)
    local s = tostring(path or ""):gsub("\\", "/")
    local base = s:match("([^/]+)%.json$")
    if base then
        return base
    end
    base = s:match("([^/]+)$")
    if base and base:lower():sub(-5) == ".json" then
        return base:sub(1, -6)
    end
    return nil
end

function RouteStore:_scanDisk()
    local found = {}
    if type(listfiles) ~= "function" then
        return found
    end
    local ok, listed = pcall(listfiles, self.folder)
    if not ok or type(listed) ~= "table" then
        ok, listed = pcall(listfiles, self.folder .. "/")
    end
    if not ok or type(listed) ~= "table" then
        return found
    end
    for _, path in ipairs(listed) do
        local base = self:_basename(path)
        if base and base ~= "" then
            found[base] = true
        end
    end
    return found
end

function RouteStore:list()
    local ok, err = self:ensure()
    if not ok then
        return {}, err
    end

    local set = {}
    for name in pairs(self._known) do
        local path = self:filePath(name)
        if path and isfile(path) then
            set[name] = true
        else
            self._known[name] = nil
        end
    end
    for name in pairs(self:_scanDisk()) do
        set[name] = true
        self._known[name] = true
    end

    local names = {}
    for name in pairs(set) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names, nil
end

function RouteStore:listForField(_fieldName)
    return self:list()
end

function RouteStore:readRecord(name)
    name = self:sanitizeName(name)
    if not name then
        return nil, "invalid name"
    end
    local ok, err = self:ensure()
    if not ok then
        return nil, err
    end
    local path = self:filePath(name)
    if not path or not isfile(path) then
        return nil, "missing"
    end
    local decodeOk, data = pcall(function()
        return self:_decode(readfile(path))
    end)
    if not decodeOk or type(data) ~= "table" then
        return nil, "decode failed"
    end
    return data, nil
end

function RouteStore:info(name)
    local data = self:readRecord(name)
    if not data then
        return nil
    end
    local pts = data.points
    return {
        name = self:sanitizeName(name),
        field = data.field or "",
        count = (type(pts) == "table" and #pts) or (tonumber(data.count) or 0),
        version = data.version or 1,
    }
end

function RouteStore:save(name, points, fieldName)
    name = self:sanitizeName(name)
    if not name then
        return false, "invalid route name"
    end
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local norm = self:normalizePoints(points)
    if #norm < 2 then
        return false, "need 2+ points"
    end
    local path = self:filePath(name)
    local payload = self:_encode(points, fieldName)
    local writeOk, writeErr = pcall(writefile, path, payload)
    if not writeOk then
        return false, tostring(writeErr)
    end
    if not isfile(path) then
        return false, "write did not create file"
    end
    self._known[name] = true
    return true, name
end

function RouteStore:load(name)
    local data, err = self:readRecord(name)
    if not data then
        return nil, err
    end
    return self:toVectors(data.points), nil
end

function RouteStore:loadWaypoints(name)
    local data, err = self:readRecord(name)
    if not data then
        return nil, err
    end
    return self:toWaypoints(data.points), nil
end

function RouteStore:delete(name)
    name = self:sanitizeName(name)
    if not name then
        return false, "invalid name"
    end
    local path = self:filePath(name)
    self._known[name] = nil
    if not path or not isfile(path) then
        return false, "missing"
    end
    if type(delfile) ~= "function" then
        return false, "delfile unavailable"
    end
    local ok, err = pcall(delfile, path)
    if not ok then
        return false, tostring(err)
    end
    return true
end

function RouteStore:getField(name)
    local data = self:readRecord(name)
    return data and data.field or ""
end

return RouteStore
