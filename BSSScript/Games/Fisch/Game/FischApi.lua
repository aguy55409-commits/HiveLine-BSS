local FischApi = {}
FischApi.__index = FischApi

function FischApi.new(services)
    return setmetatable({
        services = services,
        _rs = services.ReplicatedStorage,
        _fish = nil,
        _net = nil,
        _rodCtrl = nil,
        _reelCtrl = nil,
        _reelScanAt = 0,
        _reelCache = nil,
    }, FischApi)
end

function FischApi:fishing()
    if self._fish then
        return self._fish or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.shared.modules.fishing)
    end)
    self._fish = ok and mod or false
    return self._fish ~= false and self._fish or nil
end

function FischApi:net()
    if self._net then
        return self._net or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.packages.Net)
    end)
    self._net = ok and mod or false
    return self._net ~= false and self._net or nil
end

function FischApi:rodController()
    if self._rodCtrl then
        return self._rodCtrl or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.client.legacyControllers.FishingRodController)
    end)
    self._rodCtrl = ok and mod or false
    return self._rodCtrl ~= false and self._rodCtrl or nil
end

function FischApi:reelController()
    if self._reelCtrl then
        return self._reelCtrl or nil
    end
    local ok, mod = pcall(function()
        return require(self._rs.client.legacyControllers.ReelController)
    end)
    self._reelCtrl = ok and mod or false
    return self._reelCtrl ~= false and self._reelCtrl or nil
end

function FischApi:remoteEvent(path)
    local inst = self._rs
    for seg in string.gmatch(path, "[^/]+") do
        inst = inst and inst:FindFirstChild(seg)
    end
    if inst and inst:IsA("RemoteEvent") then
        return inst
    end
    return nil
end

function FischApi:remoteFunction(path)
    local inst = self._rs
    for seg in string.gmatch(path, "[^/]+") do
        inst = inst and inst:FindFirstChild(seg)
    end
    if inst and inst:IsA("RemoteFunction") then
        return inst
    end
    return nil
end

function FischApi:netInvoke(rfPath, ...)
    local Net = self:net()
    local rf = self:remoteFunction("packages/Net/" .. rfPath)
    if Net and Net.Invoke and rf then
        return pcall(Net.Invoke, rf, ...)
    end
    if rf then
        return pcall(function()
            return rf:InvokeServer(...)
        end)
    end
    return false, "no_rf"
end

function FischApi:netFire(rePath, ...)
    local Net = self:net()
    local re = self:remoteEvent("packages/Net/" .. rePath)
    if Net and Net.Fire and re then
        return pcall(Net.Fire, re, ...)
    end
    if re then
        return pcall(re.FireServer, re, ...)
    end
    return false, "no_re"
end

function FischApi:activeRodClient()
    local rc = self:rodController()
    if not rc or not rc.GetRod then
        return nil
    end
    local ok, rod = pcall(function()
        return rc:GetRod()
    end)
    if ok and type(rod) == "table" then
        return rod
    end
    return nil
end

function FischApi:findReelInstances()
    local now = os.clock()
    if self._reelCache and now - self._reelScanAt < 0.35 then
        return self._reelCache
    end
    self._reelScanAt = now
    local list = {}
    if type(getgc) == "function" then
        pcall(function()
            for _, t in ipairs(getgc(true)) do
                if type(t) == "table" and type(rawget(t, "EndMinigame")) == "function" then
                    list[#list + 1] = t
                end
            end
        end)
    end
    self._reelCache = list
    return list
end

function FischApi:hasActiveReel()
    return #self:findReelInstances() > 0
end

function FischApi:tryCast()
    local rod = self:activeRodClient()
    if rod and type(rod.Cast) == "function" then
        local ok = pcall(function()
            rod:Cast()
        end)
        if ok then
            return true
        end
    end
    local rc = self:rodController()
    if rc and rc.Start then
        pcall(function()
            rc:Start()
        end)
    end
    rod = self:activeRodClient()
    if rod and type(rod.Cast) == "function" then
        return pcall(function()
            rod:Cast()
        end)
    end
    local Fish = self:fishing()
    if Fish and Fish.CastBobber then
        return pcall(Fish.CastBobber)
    end
    return false
end

function FischApi:tryShake()
    local rod = self:activeRodClient()
    if rod and type(rod.Bite) == "function" then
        return pcall(function()
            rod:Bite()
        end)
    end
    local Fish = self:fishing()
    if Fish and Fish.Bite then
        return pcall(Fish.Bite)
    end
    return false
end

function FischApi:tryCompleteReel()
    local ok = false
    for _, reel in ipairs(self:findReelInstances()) do
        if type(reel.AddProgress) == "function" then
            pcall(function()
                reel:AddProgress(1)
            end)
            ok = true
        end
        if type(reel.EndMinigame) == "function" then
            pcall(function()
                reel:EndMinigame(true)
            end)
            ok = true
        end
    end
    return ok or self:netFire("RE/Reel/Finish")
end

function FischApi:sellAll()
    local ev = self._rs:FindFirstChild("events") and self._rs.events:FindFirstChild("SellAll")
    if ev and ev:IsA("RemoteEvent") then
        return pcall(ev.FireServer, ev)
    end
    ev = self._rs:FindFirstChild("events") and self._rs.events:FindFirstChild("selleverything")
    if ev and ev:IsA("RemoteEvent") then
        return pcall(ev.FireServer, ev)
    end
    local Fish = self:fishing()
    if Fish and Fish.SellFish then
        return pcall(Fish.SellFish)
    end
    return false
end

function FischApi:teleportCFrame(cf)
    if typeof(cf) ~= "CFrame" then
        return false
    end
    local lp = self.services.Players.LocalPlayer
    local char = lp and lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        pcall(function()
            hrp.CFrame = cf
        end)
    end
    self:netInvoke("RF/RequestTeleportCFrame", cf)
    self:netFire("RE/FastTravel/Teleport")
    return true
end

function FischApi:questNavigate()
    return self:netFire("RE/Quests/RequestNavigate")
end

function FischApi:rodFavorite()
    return self:netInvoke("RF/Rod/Favorite")
end

return FischApi