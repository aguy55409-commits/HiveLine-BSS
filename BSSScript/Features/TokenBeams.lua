local TokenBeams = {}
TokenBeams.__index = TokenBeams

function TokenBeams.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _beam = nil,
        _a0 = nil,
        _a1 = nil,
    }, TokenBeams)
end

function TokenBeams:_cleanup()
    if self._beam then
        self._beam:Destroy()
        self._beam = nil
    end
    if self._a0 then
        self._a0:Destroy()
        self._a0 = nil
    end
    if self._a1 then
        self._a1:Destroy()
        self._a1 = nil
    end
end

function TokenBeams:setEnabled(on)
    self._enabled = on
    if not on then
        self:_cleanup()
    end
end

function TokenBeams:tick()
    if not self._enabled then
        self:_cleanup()
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local cfg = self.app.config.tokenFarm
    local token = self.app.gameApi:pickTokenNear(
        root.Position,
        math.min(cfg.scanRadius or 120, 400),
        "Priority",
        cfg.tokenCandidates or 24,
        cfg
    )

    if not token then
        self:_cleanup()
        return
    end

    if not self._a0 then
        self._a0 = Instance.new("Attachment")
        self._a0.Name = "HiveLineBeam0"
        self._a0.Parent = root
    end
    if not self._a1 then
        self._a1 = Instance.new("Attachment")
        self._a1.Name = "HiveLineBeam1"
        self._a1.Parent = token
    else
        self._a1.Parent = token
    end

    if not self._beam then
        local beam = Instance.new("Beam")
        beam.Name = "HiveLineTokenBeam"
        beam.Attachment0 = self._a0
        beam.Attachment1 = self._a1
        beam.FaceCamera = true
        beam.Width0 = 0.35
        beam.Width1 = 0.12
        beam.Transparency = NumberSequence.new(0.25)
        beam.LightEmission = 0.85
        beam.Parent = root
        self._beam = beam
    end

    local score = self.app.gameApi:tokenPriorityScore(token)
    if score >= 90 then
        self._beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 80))
    elseif score >= 70 then
        self._beam.Color = ColorSequence.new(Color3.fromRGB(255, 148, 64))
    else
        self._beam.Color = ColorSequence.new(Color3.fromRGB(160, 200, 255))
    end
end

function TokenBeams:start()
    self:stop()
    self._enabled = true
    self._conn = self.app.services.RunService.RenderStepped:Connect(function()
        self:tick()
    end)
end

function TokenBeams:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_cleanup()
end

return TokenBeams