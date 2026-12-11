local PathWalk = {}
PathWalk.__index = PathWalk

local STEER_KEYS = {
    Enum.KeyCode.W,
    Enum.KeyCode.A,
    Enum.KeyCode.S,
    Enum.KeyCode.D,
    Enum.KeyCode.Space,
}

function PathWalk.new(app)
    return setmetatable({
        app = app,
        _waypoints = nil,
        _wpIdx = 1,
        _pathGoalKey = "",
        _finalGoal = nil,
        _keyDown = {},
    }, PathWalk)
end

function PathWalk:usesCframe(cfg)
    local mov = self.app.config.movement or {}
    return (cfg and cfg.useCframeSteps == true) or mov.useCframeSteps == true
end

function PathWalk:horizontalDist(a, b)
    return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

function PathWalk:_vim()
    local ok, vim = pcall(function()
        return game:GetService("VirtualInputManager")
    end)
    if ok then
        return vim
    end
    return nil
end

function PathWalk:_setVirtualKey(vim, keyCode, down)
    local prev = self._keyDown[keyCode]
    if prev == down then
        return
    end
    self._keyDown[keyCode] = down
    if vim then
        pcall(vim.SendKeyEvent, vim, down, keyCode, false, game)
    end
end

function PathWalk:releaseInputs()
    local hum = self.app.player:humanoid()
    if hum then
        pcall(function()
            hum.PlatformStand = false
            hum:Move(Vector3.zero, false)
        end)
    end
    local vim = self:_vim()
    for _, kc in ipairs(STEER_KEYS) do
        self:_setVirtualKey(vim, kc, false)
    end
end

function PathWalk:clearPath()
    self._waypoints = nil
    self._wpIdx = 1
    self._pathGoalKey = ""
    self._finalGoal = nil
end

function PathWalk:_rebuildPath(rootPos, goal, cfg)
    local goalKey = string.format("%.0f,%.0f,%.0f", goal.X, goal.Y, goal.Z)
    if self._pathGoalKey == goalKey and self._waypoints and #self._waypoints > 0 then
        return
    end
    self._pathGoalKey = goalKey
    self._wpIdx = 1
    local api = self.app.gameApi
    if cfg.usePathfind ~= false and api and api.computePath then
        self._waypoints = api:computePath(rootPos, goal)
    else
        self._waypoints = { goal }
    end
    if not self._waypoints or #self._waypoints == 0 then
        self._waypoints = { goal }
    end
end

function PathWalk:_cameraBasis()
    local cam = workspace.CurrentCamera
    if not cam then
        return Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
    end
    local look = cam.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude < 0.05 then
        flatLook = Vector3.new(0, 0, -1)
    else
        flatLook = flatLook.Unit
    end
    local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)
    return flatLook, flatRight
end

function PathWalk:_simulatedStep(root, hum, target, cfg)
    local arrive = cfg.walkArriveStuds or cfg.arriveStuds or 6
    local flatTarget = Vector3.new(target.X, root.Position.Y, target.Z)
    if self:horizontalDist(root.Position, flatTarget) <= math.max(3, arrive * 0.65) then
        return true
    end

    local wish = flatTarget - root.Position
    wish = Vector3.new(wish.X, 0, wish.Z)
    if wish.Magnitude < 0.05 then
        return true
    end
    wish = wish.Unit

    hum.PlatformStand = false
    local flatLook, flatRight = self:_cameraBasis()
    local fwd = wish:Dot(flatLook)
    local right = wish:Dot(flatRight)
    local t = 0.12
    local wantW = fwd > t
    local wantS = fwd < -t
    local wantD = right > t
    local wantA = right < -t

    local camMove = Vector3.new(right, 0, -fwd)
    if camMove.Magnitude > 0.05 then
        hum:Move(camMove.Unit, true)
    else
        hum:Move(Vector3.zero, false)
    end

    local vim = self:_vim()
    self:_setVirtualKey(vim, Enum.KeyCode.W, wantW)
    self:_setVirtualKey(vim, Enum.KeyCode.S, wantS)
    self:_setVirtualKey(vim, Enum.KeyCode.D, wantD)
    self:_setVirtualKey(vim, Enum.KeyCode.A, wantA)
    self:_setVirtualKey(vim, Enum.KeyCode.Space, false)
    return false
end

function PathWalk:_cframeStep(root, hum, target, cfg)
    self:releaseInputs()
    local speed = hum.WalkSpeed or 16
    local step = math.clamp(speed * 0.12, 0.75, 10)
    local arrive = cfg.walkArriveStuds or cfg.arriveStuds or 6
    local flatTarget = Vector3.new(target.X, root.Position.Y, target.Z)
    local delta = flatTarget - root.Position
    local dist = delta.Magnitude
    if dist <= arrive then
        return true
    end
    local move = delta.Unit * math.min(step, dist)
    local newPos = root.Position + move
    local api = self.app.gameApi
    if api and api.snapPositionOnGround then
        local g = api:snapPositionOnGround(newPos)
        newPos = Vector3.new(newPos.X, g.Y + 3, newPos.Z)
    end
    root.CFrame = CFrame.new(newPos, newPos + delta.Unit)
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
    return false
end

function PathWalk:tickToward(root, hum, goal, cfg)
    cfg = cfg or {}
    if not root or not hum or hum.Health <= 0 then
        return false
    end

    if self._finalGoal and (self._finalGoal - goal).Magnitude > 2 then
        self:clearPath()
    end
    self._finalGoal = goal

    local arrive = cfg.walkArriveStuds or cfg.arriveStuds or 6
    if self:horizontalDist(root.Position, goal) <= arrive then
        self:releaseInputs()
        self:clearPath()
        return true
    end

    self:_rebuildPath(root.Position, goal, cfg)
    local wp = self._waypoints[self._wpIdx] or goal
    if self:horizontalDist(root.Position, wp) < 5 and self._wpIdx < #self._waypoints then
        self._wpIdx += 1
        wp = self._waypoints[self._wpIdx] or goal
    end

    local stepFn = self.usesCframe(cfg) and self._cframeStep or self._simulatedStep
    local wpDone = stepFn(self, root, hum, wp, cfg)
    if wpDone and self._wpIdx < #self._waypoints then
        self._wpIdx += 1
    end

    if self:horizontalDist(root.Position, goal) <= arrive then
        self:releaseInputs()
        self:clearPath()
        return true
    end
    return false
end

function PathWalk:_alive()
    local app = self.app
    if not app then
        return false
    end
    if type(app.isAlive) == "function" then
        return app:isAlive()
    end
    return app.alive ~= false and getgenv().HiveLineAlive ~= false
end

function PathWalk:walkTo(goal, cfg)
    cfg = cfg or {}
    local timeout = cfg.walkTimeout or 120
    local started = os.clock()
    self:clearPath()
    while os.clock() - started < timeout do
        if not self:_alive() then
            self:releaseInputs()
            self:clearPath()
            return false
        end
        local root = self.app.player:root()
        local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
        if not root or not hum then
            self:releaseInputs()
            return false
        end
        if self:tickToward(root, hum, goal, cfg) then
            return true
        end
        task.wait(0.08)
    end
    self:releaseInputs()
    local root = self.app.player:root()
    if not root then
        return false
    end
    return self:horizontalDist(root.Position, goal) <= (cfg.walkArriveStuds or cfg.arriveStuds or 8)
end

function PathWalk:stop()
    self:releaseInputs()
    self:clearPath()
end

return PathWalk