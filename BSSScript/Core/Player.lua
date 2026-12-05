local PlayerUtil = {}
PlayerUtil.__index = PlayerUtil

function PlayerUtil.new(services)
    return setmetatable({
        services = services,
        localPlayer = services.Players.LocalPlayer,
        _saved = { WalkSpeed = 16, JumpPower = 50 },
    }, PlayerUtil)
end

function PlayerUtil:character()
    return self.localPlayer.Character
end

function PlayerUtil:humanoid()
    local char = self:character()
    return char and char:FindFirstChildOfClass("Humanoid")
end

function PlayerUtil:root()
    local char = self:character()
    return char and char:FindFirstChild("HumanoidRootPart")
end

function PlayerUtil:alive()
    local hum = self:humanoid()
    return hum ~= nil and hum.Health > 0
end

function PlayerUtil:isGrounded(root)
    root = root or self:root()
    local hum = self:humanoid()
    if not root or not hum then
        return false
    end

    if hum.FloorMaterial ~= Enum.Material.Air then
        return true
    end

    local state = hum:GetState()
    if
        state == Enum.HumanoidStateType.Running
        or state == Enum.HumanoidStateType.Landed
        or state == Enum.HumanoidStateType.RunningNoPhysics
    then
        return math.abs(root.AssemblyLinearVelocity.Y) < 3.5
    end

    return false
end

function PlayerUtil:waitForGrounded(root, timeout)
    root = root or self:root()
    timeout = timeout or 5
    local deadline = os.clock() + timeout
    while os.clock() < deadline do
        if self:isGrounded(root) then
            return true
        end
        task.wait(0.03)
    end
    return self:isGrounded(root)
end

function PlayerUtil:waitForCharacter()
    local char = self.localPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        return char
    end
    return self.localPlayer.CharacterAdded:Wait()
end

function PlayerUtil:rememberDefaults()
    local hum = self:humanoid()
    if hum then
        self._saved.WalkSpeed = hum.WalkSpeed
        self._saved.JumpPower = hum.JumpPower
    end
end

function PlayerUtil:restoreDefaults()
    local hum = self:humanoid()
    if hum then
        hum.WalkSpeed = self._saved.WalkSpeed
        hum.JumpPower = self._saved.JumpPower
    end
end

return PlayerUtil