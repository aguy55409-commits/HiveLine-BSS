local PositionGuard = {}
PositionGuard.__index = PositionGuard

function PositionGuard.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _root = nil,
        _target = nil,
        _active = false,
        _wasPlatformStand = nil,
    }, PositionGuard)
end

function PositionGuard:begin(root)
    self:endSession()
    if not root or not root.Parent then
        return
    end

    self._root = root
    self._active = true
    local hum = root.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        self._wasPlatformStand = hum.PlatformStand
        hum.PlatformStand = true
    end

    local rs = self.app.services.RunService
    self._conn = rs.RenderStepped:Connect(function()
        if not self._active or not self._root or not self._root.Parent then
            return
        end
        if not self._target then
            return
        end

        local h = self._root.Parent:FindFirstChildOfClass("Humanoid")
        self._root.CFrame = self._target
        self._root.AssemblyLinearVelocity = Vector3.zero
        self._root.AssemblyAngularVelocity = Vector3.zero
        if h then
            h.PlatformStand = true
        end
    end)
end

function PositionGuard:setTarget(cframe)
    self._target = cframe
end

function PositionGuard:holdSeconds(seconds)
    if seconds and seconds > 0 then
        task.wait(seconds)
    end
end

function PositionGuard:endSession()
    self._active = false
    self._target = nil

    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end

    local root = self._root
    if root and root.Parent then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        local hum = root.Parent:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = self._wasPlatformStand == true
            pcall(function()
                if hum.PlatformStand == false and hum:GetState() == Enum.HumanoidStateType.PlatformStanding then
                    hum:ChangeState(Enum.HumanoidStateType.Running)
                end
            end)
        end
    end

    self._root = nil
    self._wasPlatformStand = nil
end

return PositionGuard