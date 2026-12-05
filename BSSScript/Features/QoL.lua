local QoL = {}
QoL.__index = QoL

function QoL.new(app)
    return setmetatable({
        app = app,
        _hb = nil,
        _jump = nil,
        _collide = {},
    }, QoL)
end

function QoL:_setNoclip(on)
    local char = self.app.player:character()
    if not char then
        return
    end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            if on then
                if not self._collide[part] then
                    self._collide[part] = true
                end
                part.CanCollide = false
            elseif self._collide[part] then
                part.CanCollide = true
                self._collide[part] = nil
            end
        end
    end
end

function QoL:start()
    self:stop()
    local services = self.app.services
    local uis = services.UserInputService

    self._hb = services.RunService.Heartbeat:Connect(function()
        local cfg = self.app.config.qol
        if not cfg then
            return
        end

        if cfg.noclip then
            self:_setNoclip(true)
        else
            self:_setNoclip(false)
        end

        if cfg.infiniteJump then
            local hum = self.app.player:humanoid()
            if hum and hum:GetState() == Enum.HumanoidStateType.Freefall then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end
    end)

    self._jump = uis.JumpRequest:Connect(function()
        local cfg = self.app.config.qol
        if not cfg or not cfg.infiniteJump then
            return
        end
        local hum = self.app.player:humanoid()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

function QoL:stop()
    if self._hb then
        self._hb:Disconnect()
        self._hb = nil
    end
    if self._jump then
        self._jump:Disconnect()
        self._jump = nil
    end
    self:_setNoclip(false)
    self._collide = {}
end

return QoL