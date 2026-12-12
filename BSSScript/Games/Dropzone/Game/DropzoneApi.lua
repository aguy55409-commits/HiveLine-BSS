local DropzoneApi = {}
DropzoneApi.__index = DropzoneApi

local function requirePath(rs, parts)
    local cur = rs
    for _, p in ipairs(parts) do
        cur = cur and cur:FindFirstChild(p)
        if not cur then
            return nil
        end
    end
    local ok, mod = pcall(require, cur)
    if ok then
        return mod
    end
    return nil
end

function DropzoneApi.new(services)
    local self = setmetatable({
        services = services,
        _lootSvc = nil,
        _itemConfig = nil,
        _itemInfo = nil,
        _itemIcon = nil,
        _lootByUid = {},
        _worldLoot = {}, -- uid -> {uid,itemId,pos,model} indexed once + streamed
        _metaCache = {}, -- itemId -> {name,icon,category}
        _lootConn = nil,
        _worldConns = {},
        _remotes = nil,
        _weaponResolved = false,
        _weaponStats = nil,
        _weaponConfig = nil,
        _ballisticsMod = nil,
        _ballisticCache = {},
        _gcWeapon = nil,
        _gcWeaponAt = 0,
        _ballisticsUtil = nil,
    }, DropzoneApi)
    self:_resolve()
    self:_hookLootSync()
    self:_hookWorldLoot()
    return self
end

function DropzoneApi:setBallisticsUtil(mod)
    self._ballisticsUtil = mod
end

function DropzoneApi:_resolve()
    local rs = self.services.ReplicatedStorage
    local baseInv = { "RELOCATED_MODULES", "Systems", "Gameplay", "InventorySystem", "SystemPackage" }
    local baseLoot = { "RELOCATED_MODULES", "Systems", "Gameplay", "LootSystem", "SystemPackage" }

    self._itemConfig = requirePath(rs, { baseInv[1], baseInv[2], baseInv[3], baseInv[4], baseInv[5], "ItemConfig" })
    self._itemInfo = requirePath(rs, { baseInv[1], baseInv[2], baseInv[3], baseInv[4], baseInv[5], "ItemInfo" })
    self._itemIcon = requirePath(rs, { baseInv[1], baseInv[2], baseInv[3], baseInv[4], baseInv[5], "ItemIcon" })
    self._lootSvc = requirePath(rs, { baseLoot[1], baseLoot[2], baseLoot[3], baseLoot[4], baseLoot[5], "LootClientService" })

    local rem = rs:FindFirstChild("RELOCATED_MODULES")
    rem = rem and rem:FindFirstChild("Utilities")
    rem = rem and rem:FindFirstChild("Net")
    rem = rem and rem:FindFirstChild("Remotes")
    self._remotes = rem
end

function DropzoneApi:remote(name)
    return self._remotes and self._remotes:FindFirstChild(name)
end

function DropzoneApi:_ingestLootEntry(entry)
    if type(entry) ~= "table" then
        return
    end
    local uid = entry.uid or entry.Uid or entry.UID
    local itemId = entry.itemId or entry.ItemId or entry.id
    local pos = entry.pos or entry.Pos or entry.position
    if type(uid) ~= "number" or type(itemId) ~= "string" then
        return
    end
    if typeof(pos) ~= "Vector3" then
        return
    end
    self._lootByUid[uid] = {
        uid = uid,
        itemId = itemId,
        pos = pos,
        weapon = entry.weapon,
        count = entry.count or entry.Count,
        dur = entry.dur or entry.Dur,
        model = entry.model,
    }
end

function DropzoneApi:_hookLootSync()
    local ev = self:remote("LootSync")
    if not ev or not ev.OnClientEvent then
        return
    end
    if self._lootConn then
        self._lootConn:Disconnect()
    end
    self._lootConn = ev.OnClientEvent:Connect(function(payload)
        -- Payloads vary: full table, list, or {op, entries}
        if type(payload) ~= "table" then
            return
        end
        if payload.uid and payload.itemId then
            self:_ingestLootEntry(payload)
            return
        end
        if payload.remove or payload.Remove then
            local uid = payload.uid or payload.Uid
            if type(uid) == "number" then
                self._lootByUid[uid] = nil
            end
            return
        end
        for _, entry in pairs(payload) do
            if type(entry) == "table" then
                if entry.remove then
                    local uid = entry.uid
                    if type(uid) == "number" then
                        self._lootByUid[uid] = nil
                    end
                else
                    self:_ingestLootEntry(entry)
                end
            end
        end
    end)
end

function DropzoneApi:_meta(itemId)
    if type(itemId) ~= "string" then
        return { name = tostring(itemId), icon = nil, category = "Other" }
    end
    local cached = self._metaCache[itemId]
    if cached then
        return cached
    end
    local name
    if self._itemConfig and type(self._itemConfig.displayName) == "function" then
        pcall(function()
            name = self._itemConfig.displayName(itemId)
        end)
    end
    if (not name or name == "") and self._itemInfo and type(self._itemInfo.name) == "function" then
        pcall(function()
            name = self._itemInfo.name(itemId)
        end)
    end
    local icon
    if self._itemInfo then
        for _, fnName in ipairs({ "lootArt", "artImage", "art", "lootFill" }) do
            local fn = self._itemInfo[fnName]
            if type(fn) == "function" then
                local art
                pcall(function()
                    art = fn(itemId)
                end)
                if type(art) == "string" and art ~= "" then
                    icon = art
                    break
                end
                if type(art) == "table" then
                    local img = art.Image or art.image or art.Id or art.id
                    if type(img) == "string" and img ~= "" then
                        icon = img
                        break
                    end
                end
            end
        end
    end
    cached = {
        name = (type(name) == "string" and name ~= "" and name) or itemId,
        icon = icon,
        category = self:categoryOf(itemId),
    }
    self._metaCache[itemId] = cached
    return cached
end

function DropzoneApi:displayName(itemId)
    return self:_meta(itemId).name
end

function DropzoneApi:itemIcon(itemId)
    return self:_meta(itemId).icon
end

local WEAPON_SLOTS = {
    Primary1 = true,
    Primary2 = true,
    Pistol = true,
    Melee = true,
    Weapon = true,
}

function DropzoneApi:normalizeCategory(cat, itemId)
    if type(cat) == "string" and cat ~= "" then
        if WEAPON_SLOTS[cat] then
            return "Weapon"
        end
        return cat
    end
    if self._itemConfig and type(self._itemConfig.isWeapon) == "function" then
        local isW
        pcall(function()
            isW = self._itemConfig.isWeapon(itemId)
        end)
        if isW then
            return "Weapon"
        end
    end
    return "Other"
end

function DropzoneApi:categoryOf(itemId)
    local cat
    if self._itemConfig and type(self._itemConfig.categoryOf) == "function" then
        pcall(function()
            cat = self._itemConfig.categoryOf(itemId)
        end)
    end
    return self:normalizeCategory(cat, itemId)
end

function DropzoneApi:_trackWorldInst(inst)
    if not inst or not (inst:IsA("BasePart") or inst:IsA("Model")) then
        return
    end
    local uid = inst:GetAttribute("LootUid")
    if type(uid) ~= "number" then
        return
    end
    local itemId = inst:GetAttribute("ItemId") or inst:GetAttribute("itemId")
    if type(itemId) ~= "string" then
        if inst.Parent then
            itemId = inst.Parent:GetAttribute("ItemId") or inst.Parent.Name
        end
        if type(itemId) ~= "string" then
            itemId = tostring(inst.Name)
        end
    end
    local pos
    if inst:IsA("BasePart") then
        pos = inst.Position
    else
        local part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        pos = part and part.Position
    end
    if typeof(pos) ~= "Vector3" then
        return
    end
    self._worldLoot[uid] = {
        uid = uid,
        itemId = itemId,
        pos = pos,
        model = inst,
    }
end

function DropzoneApi:refreshWorldLootIndex()
    local ws = self.services.Workspace
    for _, inst in ipairs(ws:GetDescendants()) do
        self:_trackWorldInst(inst)
    end
    for uid, entry in pairs(self._worldLoot) do
        local model = entry.model
        if not model or not model.Parent then
            self._worldLoot[uid] = nil
        elseif model:IsA("BasePart") then
            entry.pos = model.Position
        elseif model:IsA("Model") then
            local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
            if part then
                entry.pos = part.Position
            else
                self._worldLoot[uid] = nil
            end
        end
    end
end

function DropzoneApi:_hookWorldLoot()
    local ws = self.services.Workspace
    -- One-time index (avoid per-frame GetDescendants)
    for _, inst in ipairs(ws:GetDescendants()) do
        self:_trackWorldInst(inst)
    end
    self._worldConns[#self._worldConns + 1] = ws.DescendantAdded:Connect(function(inst)
        self:_trackWorldInst(inst)
        if inst:IsA("BasePart") or inst:IsA("Model") then
            pcall(function()
                inst:GetAttributeChangedSignal("LootUid"):Connect(function()
                    self:_trackWorldInst(inst)
                end)
            end)
        end
    end)
    self._worldConns[#self._worldConns + 1] = ws.DescendantRemoving:Connect(function(inst)
        local uid = inst:GetAttribute("LootUid")
        if type(uid) == "number" then
            local cur = self._worldLoot[uid]
            if cur and cur.model == inst then
                self._worldLoot[uid] = nil
            end
        end
    end)
end

function DropzoneApi:collectLoot(origin, maxDistance)
    local out = {}
    local seen = {}
    maxDistance = maxDistance or 250
    local maxDistSq = maxDistance * maxDistance

    local function push(uid, itemId, pos, model)
        if seen[uid] or type(uid) ~= "number" then
            return
        end
        if typeof(pos) ~= "Vector3" or not origin then
            return
        end
        local d = origin - pos
        local distSq = d.X * d.X + d.Y * d.Y + d.Z * d.Z
        if distSq > maxDistSq then
            return
        end
        seen[uid] = true
        local meta = self:_meta(itemId)
        out[#out + 1] = {
            uid = uid,
            itemId = itemId,
            pos = pos,
            model = model,
            distance = math.sqrt(distSq),
            name = meta.name,
            icon = meta.icon,
            category = meta.category,
        }
    end

    for uid, entry in pairs(self._lootByUid) do
        local pos = entry.pos
        if entry.model and entry.model.Parent and entry.model:IsA("BasePart") then
            pos = entry.model.Position
        end
        push(uid, entry.itemId, pos, entry.model)
    end

    if self._lootSvc and type(self._lootSvc.getNearby) == "function" then
        local nearby
        pcall(function()
            nearby = self._lootSvc.getNearby()
        end)
        if type(nearby) == "table" then
            for _, entry in pairs(nearby) do
                if type(entry) == "table" then
                    local uid = entry.uid or entry.Uid
                    local itemId = entry.itemId or entry.ItemId
                    local pos = entry.pos or entry.Pos
                    push(uid, itemId, pos, entry.model)
                    if type(uid) == "number" then
                        self:_ingestLootEntry(entry)
                    end
                end
            end
        end
    end

    for uid, entry in pairs(self._worldLoot) do
        local pos = entry.pos
        local model = entry.model
        if model and model.Parent then
            if model:IsA("BasePart") then
                pos = model.Position
            elseif model:IsA("Model") then
                local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    pos = part.Position
                end
            end
        else
            self._worldLoot[uid] = nil
        end
        push(uid, entry.itemId, pos, model)
    end

    table.sort(out, function(a, b)
        return a.distance < b.distance
    end)
    return out
end

function DropzoneApi:liveFolder()
    return self.services.Workspace:FindFirstChild("Live")
end

function DropzoneApi:_ballistics()
    return self._ballisticsUtil
end

function DropzoneApi:_resolveWeaponModules()
    if self._weaponResolved then
        return
    end
    self._weaponResolved = true
    local rs = self.services.ReplicatedStorage
    local base = { "RELOCATED_MODULES", "Systems", "Gameplay", "WeaponSystem", "SystemPackage" }
    self._weaponStats = requirePath(rs, { base[1], base[2], base[3], base[4], base[5], "WeaponStats" })
    self._weaponConfig = requirePath(rs, { base[1], base[2], base[3], base[4], base[5], "WeaponConfig" })
    self._ballisticsMod = requirePath(rs, { base[1], base[2], base[3], base[4], base[5], "Ballistics" })
end

function DropzoneApi:getEquippedWeaponId()
    local lp = self.services.Players.LocalPlayer
    local live = self:liveFolder()
    if live and lp then
        local me = live:FindFirstChild(lp.Name)
        local eq = me and me:GetAttribute("Equipped")
        if type(eq) == "string" and eq ~= "" then
            return eq
        end
    end
    local cam = self.services.Workspace.CurrentCamera
    local vm = cam and cam:FindFirstChild("Viewmodel")
    if vm then
        for _, c in ipairs(vm:GetChildren()) do
            if c:IsA("Model") and c.Name ~= "FPHands" then
                return c.Name
            end
        end
    end
    return nil
end

function DropzoneApi:_gcWeaponProfile()
    if type(getgc) ~= "function" then
        return nil
    end
    local now = tick()
    if self._gcWeapon and now - (self._gcWeaponAt or 0) < 1.5 then
        return self._gcWeapon
    end
    local best
    pcall(function()
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                local wid = rawget(obj, "weaponId") or rawget(obj, "itemId") or rawget(obj, "WeaponId")
                local spd = rawget(obj, "muzzleVelocity")
                    or rawget(obj, "bulletVelocity")
                    or rawget(obj, "bulletSpeed")
                    or rawget(obj, "velocity")
                local grav = rawget(obj, "bulletGravity") or rawget(obj, "gravity") or rawget(obj, "bulletDrop")
                if type(spd) == "number" and (type(wid) == "string" or grav) then
                    best = { weaponId = wid, speed = spd, gravity = grav }
                    break
                end
            end
        end
    end)
    self._gcWeapon = best
    self._gcWeaponAt = now
    return best
end

function DropzoneApi:getWeaponProfile(weaponId)
    weaponId = weaponId or self:getEquippedWeaponId()
    if weaponId and self._ballisticCache[weaponId] then
        return self._ballisticCache[weaponId]
    end
    self:_resolveWeaponModules()
    local util = self:_ballistics()
    local wsGrav = self.services.Workspace.Gravity
    local profile

    if util and util.profileFromStats then
        profile = util.profileFromStats(self._weaponStats, weaponId, wsGrav)
    else
        profile = { weaponId = weaponId, speed = 1200, gravity = wsGrav }
    end

    if self._weaponConfig and weaponId and type(self._weaponConfig[weaponId]) == "table" then
        local raw = self._weaponConfig[weaponId]
        if util then
            local extra = util.profileFromStats({ get = function()
                return raw
            end }, weaponId, wsGrav)
            if extra.speed then
                profile.speed = extra.speed
            end
            if extra.gravity then
                profile.gravity = extra.gravity
            end
        end
    end

    local gc = self:_gcWeaponProfile()
    if gc then
        if (not weaponId or gc.weaponId == nil or gc.weaponId == weaponId) and type(gc.speed) == "number" then
            profile.speed = gc.speed
        end
        if type(gc.gravity) == "number" and util then
            profile.gravity = util.normalizeGravity(gc.gravity, wsGrav)
        end
        if not weaponId and type(gc.weaponId) == "string" then
            profile.weaponId = gc.weaponId
        end
    end

    local key = profile.weaponId or weaponId or "_default"
    self._ballisticCache[key] = profile
    return profile
end

function DropzoneApi:muzzleOrigin(camera)
    if not camera then
        return nil
    end
    local vm = camera:FindFirstChild("Viewmodel")
    if vm then
        for _, d in ipairs(vm:GetDescendants()) do
            if d.Name == "Muzzle" and d:IsA("Attachment") then
                return d.WorldPosition
            end
        end
    end
    return camera.CFrame.Position
end

function DropzoneApi:predictAimPoint(origin, targetPos, targetVel, weaponId)
    if typeof(origin) ~= "Vector3" or typeof(targetPos) ~= "Vector3" then
        return targetPos
    end
    targetVel = typeof(targetVel) == "Vector3" and targetVel or Vector3.zero
    local profile = self:getWeaponProfile(weaponId)
    local util = self:_ballistics()
    if not util then
        return targetPos
    end

    self:_resolveWeaponModules()
    local fromGame = util.tryGameSolver(
        self._ballisticsMod,
        origin,
        targetPos,
        targetVel,
        profile.weaponId or weaponId,
        profile.speed,
        profile.gravity
    )
    if typeof(fromGame) == "Vector3" then
        return fromGame
    end

    return util.solveAim(origin, targetPos, targetVel, profile.speed, profile.gravity, 16)
end

function DropzoneApi:disconnect()
    if self._lootConn then
        self._lootConn:Disconnect()
        self._lootConn = nil
    end
    for _, c in ipairs(self._worldConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._worldConns = {}
end

return DropzoneApi
