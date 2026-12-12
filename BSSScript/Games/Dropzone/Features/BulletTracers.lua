local BulletTracers = {}
BulletTracers.__index = BulletTracers

local WS_FOLDER = "HiveLineBulletTracers"

local COLORS = {
    Cyan = Color3.fromRGB(80, 230, 255),
    Green = Color3.fromRGB(80, 220, 120),
    Yellow = Color3.fromRGB(255, 230, 90),
    Orange = Color3.fromRGB(255, 150, 60),
    Red = Color3.fromRGB(255, 80, 80),
    White = Color3.fromRGB(255, 255, 255),
}

local ORIGIN_HINTS = {
    "origin",
    "muzzle",
    "start",
    "from",
    "firepos",
    "barrel",
    "source",
}
local END_HINTS = {
    "hit",
    "impact",
    "endpos",
    "end",
    "target",
    "position",
    "point",
}
local DIR_HINTS = {
    "direction",
    "dir",
    "look",
    "velocity",
    "vel",
    "normal",
}

local function keyHint(key, hints)
    local s = string.lower(tostring(key))
    for _, h in ipairs(hints) do
        if s:find(h, 1, true) then
            return true
        end
    end
    return false
end

local function asVector3(v)
    if typeof(v) == "Vector3" then
        return v
    end
    if type(v) == "table" then
        local x = v.X or v.x
        local y = v.Y or v.y
        local z = v.Z or v.z
        if type(x) == "number" and type(y) == "number" and type(z) == "number" then
            return Vector3.new(x, y, z)
        end
    end
    return nil
end

local function scanVectors(tbl, depth, found)
    if type(tbl) ~= "table" or depth > 4 then
        return
    end
    for k, v in pairs(tbl) do
        if type(v) == "table" and not asVector3(v) then
            scanVectors(v, depth + 1, found)
        else
            local vec = asVector3(v)
            if vec then
                local e = { key = tostring(k), vec = vec }
                found[#found + 1] = e
                if keyHint(k, ORIGIN_HINTS) then
                    found.origin = vec
                elseif keyHint(k, END_HINTS) then
                    found.hit = vec
                elseif keyHint(k, DIR_HINTS) and not found.dir then
                    found.dir = vec
                end
            end
        end
    end
end

function BulletTracers.new(app)
    local DrawingUtil = app.import and app.import("Games/Dropzone/Core/DrawingUtil.lua")
    return setmetatable({
        app = app,
        DrawingUtil = DrawingUtil,
        _conns = {},
        _shots = {},
        _beamFolder = nil,
        _hooked = false,
    }, BulletTracers)
end

function BulletTracers:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function BulletTracers:_cfg()
    return (self.app.config and self.app.config.combat and self.app.config.combat.bulletTracers) or {}
end

function BulletTracers:_color(cfg)
    return COLORS[cfg.color or "Cyan"] or COLORS.Cyan
end

function BulletTracers:_ensureBeamFolder()
    if self._beamFolder and self._beamFolder.Parent then
        return self._beamFolder
    end
    local ws = self.app.services.Workspace
    local old = ws:FindFirstChild(WS_FOLDER)
    if old then
        old:Destroy()
    end
    local folder = Instance.new("Folder")
    folder.Name = WS_FOLDER
    folder.Parent = ws
    self._beamFolder = folder
    return folder
end

function BulletTracers:_isLocalShot(payload)
    local lp = self.app.services.Players.LocalPlayer
    if not lp then
        return false
    end
    if type(payload) ~= "table" then
        return false
    end
    local uid = lp.UserId
    local candidates = {
        payload.shooter,
        payload.Shooter,
        payload.player,
        payload.Player,
        payload.userId,
        payload.UserId,
        payload.owner,
        payload.Owner,
    }
    for _, v in ipairs(candidates) do
        if v == uid or v == lp.Name then
            return true
        end
    end
    return false
end

function BulletTracers:_parseShot(...)
    local payload = select(1, ...)
    if type(payload) ~= "table" then
        return nil
    end
    local bag = {}
    scanVectors(payload, 0, bag)

    local origin = bag.origin
    local hit = bag.hit
    local dir = bag.dir

    if not origin and bag[1] then
        origin = bag[1].vec
    end
    if not hit and bag[2] then
        hit = bag[2].vec
    end

    local api = self.app.gameApi
    local camera = self.app.services.Workspace.CurrentCamera
    if not origin and api and camera then
        origin = api:muzzleOrigin(camera)
    end
    if typeof(origin) ~= "Vector3" then
        return nil
    end

    if typeof(hit) ~= "Vector3" then
        if typeof(dir) == "Vector3" and dir.Magnitude > 1e-4 then
            hit = self:_traceEnd(origin, dir, payload)
        elseif camera then
            hit = self:_traceEnd(origin, camera.CFrame.LookVector, payload)
        else
            return nil
        end
    end

    return {
        origin = origin,
        hit = hit,
        weaponId = payload.weaponId or payload.WeaponId or payload.weapon or payload.Weapon,
    }
end

function BulletTracers:_traceEnd(origin, dir, payload)
    local api = self.app.gameApi
    local ws = self.app.services.Workspace
    local cfg = self:_cfg()
    local maxDist = tonumber(cfg.maxDistance) or 1200

    local unit = dir.Unit
    local profile = api and api:getWeaponProfile(payload and (payload.weaponId or payload.WeaponId)) or nil
    local speed = profile and profile.speed or 1200
    local gravity = profile and profile.gravity or ws.Gravity

    if cfg.ballistic ~= false and api then
        local points = self:_ballisticPoints(origin, unit * speed, gravity, maxDist)
        if points[#points] then
            return points[#points]
        end
    end

    local lp = self.app.services.Players.LocalPlayer
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = {}
    if lp and lp.Character then
        filter[#filter + 1] = lp.Character
    end
    local live = api and api:liveFolder()
    if live and lp and live:FindFirstChild(lp.Name) then
        filter[#filter + 1] = live:FindFirstChild(lp.Name)
    end
    params.FilterDescendantsInstances = filter
    params.IgnoreWater = true
    local hit = ws:Raycast(origin, unit * maxDist, params)
    if hit then
        return hit.Position
    end
    return origin + unit * maxDist
end

function BulletTracers:_ballisticPoints(origin, velocity, gravityMag, maxDist)
    local points = {}
    local g = Vector3.new(0, -math.abs(gravityMag or workspace.Gravity), 0)
    local dist = 0
    local dt = 1 / 90
    local v = velocity
    local p = origin
    points[1] = p
    for _ = 1, 80 do
        v = v + g * dt
        local nextP = p + v * dt
        local step = (nextP - p).Magnitude
        dist += step
        p = nextP
        points[#points + 1] = p
        if dist >= maxDist then
            break
        end
    end
    return points
end

function BulletTracers:_spawnBeam(points, color, width, life)
    local folder = self:_ensureBeamFolder()
    if not folder or #points < 2 then
        return
    end
    for i = 1, #points - 1 do
        local a = points[i]
        local b = points[i + 1]
        if typeof(a) == "Vector3" and typeof(b) == "Vector3" then
            local p0 = Instance.new("Part")
            p0.Anchored = true
            p0.CanCollide = false
            p0.CanQuery = false
            p0.CanTouch = false
            p0.Transparency = 1
            p0.Size = Vector3.new(0.05, 0.05, 0.05)
            p0.Position = a
            p0.Parent = folder

            local p1 = p0:Clone()
            p1.Position = b
            p1.Parent = folder

            local att0 = Instance.new("Attachment")
            att0.Parent = p0
            local att1 = Instance.new("Attachment")
            att1.Parent = p1

            local beam = Instance.new("Beam")
            beam.Attachment0 = att0
            beam.Attachment1 = att1
            beam.Color = ColorSequence.new(color)
            beam.LightEmission = 1
            beam.LightInfluence = 0
            beam.FaceCamera = true
            beam.Width0 = width
            beam.Width1 = width * 0.35
            beam.Transparency = NumberSequence.new(0.05)
            beam.Parent = p0

            game:GetService("Debris"):AddItem(p0, life)
            game:GetService("Debris"):AddItem(p1, life)
        end
    end
end

function BulletTracers:_addShot(origin, hit, weaponId, fromLocal)
    local cfg = self:_cfg()
    if cfg.enabled ~= true then
        return
    end
    if cfg.onlyLocal == true and not fromLocal then
        return
    end
    if typeof(origin) ~= "Vector3" or typeof(hit) ~= "Vector3" then
        return
    end

    local api = self.app.gameApi
    local profile = api and api:getWeaponProfile(weaponId) or { speed = 1200, gravity = workspace.Gravity }
    local points
    if cfg.ballistic ~= false then
        local delta = hit - origin
        local dist = delta.Magnitude
        if dist > 0.01 then
            local t = dist / math.max(profile.speed, 50)
            local vel = delta / t
            points = self:_ballisticPoints(origin, vel, profile.gravity, dist * 1.05)
            points[#points] = hit
        end
    end
    if not points or #points < 2 then
        points = { origin, hit }
    end

    local color = self:_color(cfg)
    local life = tonumber(cfg.duration) or 0.45
    local width = tonumber(cfg.beamWidth) or 0.07
    self:_spawnBeam(points, color, width, life)

    self._shots[#self._shots + 1] = {
        points = points,
        born = tick(),
        life = life,
        color = color,
        thickness = tonumber(cfg.drawThickness) or 1.8,
        lines = {},
    }
    local maxShots = tonumber(cfg.maxActive) or 24
    while #self._shots > maxShots do
        local old = table.remove(self._shots, 1)
        if old then
            for _, ln in ipairs(old.lines or {}) do
                pcall(function()
                    if self.DrawingUtil then
                        self.DrawingUtil.destroy(ln)
                    end
                end)
            end
        end
    end
end

function BulletTracers:_onFire(fromLocal, ...)
    if not self:_alive() then
        return
    end
    local args = { ... }
    local processed = {}
    for _, arg in ipairs(args) do
        if type(arg) == "table" then
            if arg[1] and type(arg[1]) == "table" and not arg.origin then
                for _, sub in ipairs(arg) do
                    local shot = self:_parseShot(sub)
                    if shot then
                        self:_addShot(shot.origin, shot.hit, shot.weaponId, fromLocal or self:_isLocalShot(sub))
                    end
                end
            else
                local shot = self:_parseShot(arg)
                if shot then
                    self:_addShot(shot.origin, shot.hit, shot.weaponId, fromLocal or self:_isLocalShot(arg))
                end
            end
        end
    end
end

function BulletTracers:_renderDraw()
    local cfg = self:_cfg()
    if cfg.enabled ~= true then
        return
    end
    local du = self.DrawingUtil
    if not du or not du.available() then
        return
    end
    local camera = self.app.services.Workspace.CurrentCamera
    if not camera then
        return
    end
    local now = tick()
    local keep = {}
    for _, shot in ipairs(self._shots) do
        if now - shot.born <= shot.life then
            keep[#keep + 1] = shot
            local pts = shot.points
            local need = math.max(#pts - 1, 1)
            while #shot.lines < need do
                local ln = du.line({
                    Thickness = shot.thickness,
                    Color = shot.color,
                    Transparency = 0.05,
                })
                if ln then
                    shot.lines[#shot.lines + 1] = ln
                else
                    break
                end
            end
            local fade = 1 - ((now - shot.born) / shot.life)
            for i = 1, #shot.lines do
                local ln = shot.lines[i]
                local a = pts[i]
                local b = pts[i + 1]
                if ln and a and b then
                    local p1, o1 = du.worldToScreen(camera, a)
                    local p2, o2 = du.worldToScreen(camera, b)
                    if p1 and p2 and (o1 or o2) then
                        ln.From = p1
                        ln.To = p2
                        ln.Transparency = math.clamp(1 - fade, 0, 0.9)
                        ln.Visible = true
                    else
                        ln.Visible = false
                    end
                elseif ln then
                    ln.Visible = false
                end
            end
        else
            for _, ln in ipairs(shot.lines or {}) do
                du.destroy(ln)
            end
        end
    end
    self._shots = keep
end

function BulletTracers:_hookRemote()
    local api = self.app.gameApi
    local ev = api and api:remote("WeaponFire")
    if not ev or not ev.OnClientEvent then
        return
    end
    self._conns[#self._conns + 1] = ev.OnClientEvent:Connect(function(...)
        self:_onFire(false, ...)
    end)
end

function BulletTracers:_hookLocalFire()
    if self._hooked or type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        return
    end
    local api = self.app.gameApi
    local ev = api and api:remote("WeaponFire")
    if not ev then
        return
    end
    local selfRef = self
    local reg = getgenv()._HiveLineTracerHooks
    if not reg then
        reg = {}
        getgenv()._HiveLineTracerHooks = reg
        local old
        old = hookmetamethod(game, "__namecall", function(obj, ...)
            local method = getnamecallmethod()
            if method == "FireServer" then
                for _, entry in ipairs(reg) do
                    if entry.remote == obj then
                        pcall(entry.cb, ...)
                    end
                end
            end
            return old(obj, ...)
        end)
    end
    reg[#reg + 1] = {
        remote = ev,
        cb = function(...)
            if selfRef:_alive() then
                selfRef:_onFire(true, ...)
            end
        end,
    }
    self._hooked = true
end

function BulletTracers:start()
    self:stop()
    self._shots = {}
    self:_hookRemote()
    self:_hookLocalFire()
    self._conns[#self._conns + 1] = self.app.services.RunService.RenderStepped:Connect(function()
        pcall(function()
            self:_renderDraw()
        end)
    end)
end

function BulletTracers:stop()
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}
    for _, shot in ipairs(self._shots) do
        for _, ln in ipairs(shot.lines or {}) do
            if self.DrawingUtil then
                pcall(function()
                    self.DrawingUtil.destroy(ln)
                end)
            end
        end
    end
    self._shots = {}
    if self._beamFolder then
        pcall(function()
            self._beamFolder:Destroy()
        end)
        self._beamFolder = nil
    end
end

function BulletTracers:sync()
    local cfg = self:_cfg()
    if cfg.enabled == true then
        if #self._conns == 0 then
            self:start()
        end
    else
        self:stop()
    end
end

return BulletTracers