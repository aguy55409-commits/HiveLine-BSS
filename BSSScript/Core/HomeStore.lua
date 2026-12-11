local HomeStore = {}
HomeStore.__index = HomeStore

function HomeStore.new(path)
    return setmetatable({
        file = path or "HiveLine/home.json",
        _cf = nil,
    }, HomeStore)
end

function HomeStore:hasFilesystem()
    return writefile and readfile and isfile and isfolder and makefolder
end

function HomeStore:ensure()
    if not self:hasFilesystem() then
        return false
    end
    if not isfolder("HiveLine") then
        makefolder("HiveLine")
    end
    return true
end

function HomeStore:encode(cf)
    local p, lv = cf.Position, cf.LookVector
    return game:GetService("HttpService"):JSONEncode({
        x = p.X,
        y = p.Y,
        z = p.Z,
        lx = lv.X,
        ly = lv.Y,
        lz = lv.Z,
    })
end

function HomeStore:decode(raw)
    local data = game:GetService("HttpService"):JSONDecode(raw)
    if type(data) ~= "table" then
        return nil
    end
    local p = Vector3.new(tonumber(data.x) or 0, tonumber(data.y) or 0, tonumber(data.z) or 0)
    local lv = Vector3.new(tonumber(data.lx) or 0, tonumber(data.ly) or 0, tonumber(data.lz) or -1)
    if lv.Magnitude < 0.01 then
        lv = Vector3.new(0, 0, -1)
    end
    return CFrame.lookAt(p, p + lv.Unit)
end

function HomeStore:get()
    if self._cf then
        return self._cf
    end
    if not self:hasFilesystem() or not isfile(self.file) then
        return nil
    end
    local ok, cf = pcall(function()
        return self:decode(readfile(self.file))
    end)
    if ok and cf then
        self._cf = cf
        return cf
    end
    return nil
end

function HomeStore:set(cf)
    if not cf then
        return false, "no cframe"
    end
    self._cf = cf
    if not self:ensure() then
        return true
    end
    pcall(function()
        writefile(self.file, self:encode(cf))
    end)
    return true
end

function HomeStore:setFromRoot(root)
    if not root then
        return false
    end
    return self:set(root.CFrame)
end

return HomeStore