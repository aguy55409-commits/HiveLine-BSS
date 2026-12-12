local Ballistics = {}

local SPEED_KEYS = {
    "bulletVelocity",
    "BulletVelocity",
    "muzzleVelocity",
    "MuzzleVelocity",
    "bulletSpeed",
    "BulletSpeed",
    "velocity",
    "Velocity",
    "speed",
    "Speed",
    "muzzleSpeed",
    "MuzzleSpeed",
}

local GRAV_KEYS = {
    "bulletGravity",
    "BulletGravity",
    "gravity",
    "Gravity",
    "bulletDrop",
    "BulletDrop",
    "drop",
    "Drop",
    "gravityAccel",
    "GravityAccel",
}

local function pickNumber(tbl, keys)
    if type(tbl) ~= "table" then
        return nil
    end
    for _, k in ipairs(keys) do
        local v = tbl[k]
        if type(v) == "number" and v ~= 0 then
            return v
        end
    end
    return nil
end

function Ballistics.normalizeGravity(g, wsGravity)
    wsGravity = wsGravity or workspace.Gravity
    if type(g) ~= "number" then
        return wsGravity
    end
    local mag = math.abs(g)
    if mag <= 0 then
        return wsGravity
    end
    -- Small values are usually multipliers of workspace gravity.
    if mag < 50 then
        return mag * wsGravity
    end
    return mag
end

function Ballistics.solveAim(origin, targetPos, targetVel, speed, gravityMag, iterations)
    if typeof(origin) ~= "Vector3" or typeof(targetPos) ~= "Vector3" then
        return targetPos
    end
    targetVel = typeof(targetVel) == "Vector3" and targetVel or Vector3.zero
    speed = math.max(tonumber(speed) or 1000, 50)
    gravityMag = math.max(Ballistics.normalizeGravity(gravityMag), 0)
    iterations = iterations or 14

    local g = Vector3.new(0, -gravityMag, 0)
    local aim = targetPos
    local t = 0.15

    for _ = 1, iterations do
        local future = targetPos + targetVel * t
        local flat = Vector3.new(future.X - origin.X, 0, future.Z - origin.Z)
        local horiz = flat.Magnitude
        t = math.max(horiz / speed, 0.02)
        future = targetPos + targetVel * t
        local neededVel = (future - origin - 0.5 * g * t * t)
        local needSpeed = neededVel.Magnitude
        if needSpeed > 1e-3 then
            t = needSpeed / speed
            future = targetPos + targetVel * t
            neededVel = future - origin - 0.5 * g * t * t
            if neededVel.Magnitude > 1e-3 then
                aim = origin + neededVel
            else
                aim = future
            end
        else
            aim = future
        end
    end

    return aim
end

function Ballistics.tryGameSolver(mod, origin, targetPos, targetVel, weaponId, speed, gravityMag)
    if type(mod) ~= "table" then
        return nil
    end
    local names = {
        "getAimPosition",
        "getAimPoint",
        "aimPoint",
        "aimPosition",
        "predict",
        "solve",
        "lead",
        "computeAim",
    }
    for _, name in ipairs(names) do
        local fn = mod[name]
        if type(fn) == "function" then
            local ok, res = pcall(fn, origin, targetPos, targetVel, weaponId)
            if ok and typeof(res) == "Vector3" then
                return res
            end
            ok, res = pcall(fn, origin, targetPos, weaponId)
            if ok and typeof(res) == "Vector3" then
                return res
            end
            ok, res = pcall(fn, origin, targetPos, targetVel, speed, gravityMag)
            if ok and typeof(res) == "Vector3" then
                return res
            end
        end
    end
    return nil
end

function Ballistics.profileFromStats(statsMod, weaponId, wsGravity)
    local speed = 1200
    local gravityMag = wsGravity or workspace.Gravity

    if type(statsMod) ~= "table" or type(weaponId) ~= "string" or weaponId == "" then
        return { weaponId = weaponId, speed = speed, gravity = gravityMag }
    end

    local raw
    if type(statsMod.get) == "function" then
        pcall(function()
            raw = statsMod.get(weaponId)
        end)
    end
    if not raw and type(statsMod.stats) == "function" then
        pcall(function()
            raw = statsMod.stats(weaponId)
        end)
    end
    if not raw and type(statsMod.forWeapon) == "function" then
        pcall(function()
            raw = statsMod.forWeapon(weaponId)
        end)
    end
    if not raw and type(statsMod[weaponId]) == "table" then
        raw = statsMod[weaponId]
    end
    if type(raw) == "table" then
        local s = pickNumber(raw, SPEED_KEYS)
        if s then
            speed = s
        end
        local g = pickNumber(raw, GRAV_KEYS)
        if g then
            gravityMag = Ballistics.normalizeGravity(g, wsGravity)
        end
    end

    return {
        weaponId = weaponId,
        speed = speed,
        gravity = gravityMag,
    }
end

return Ballistics