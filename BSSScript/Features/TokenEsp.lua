local TokenEsp = {}
TokenEsp.__index = TokenEsp

function TokenEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _tracked = {},
    }, TokenEsp)
end

local function makeHighlight(token)
    local h = token:FindFirstChild("HiveLineHighlight")
    if h and h:IsA("Highlight") then
        return h
    end
    h = Instance.new("Highlight")
    h.Name = "HiveLineHighlight"
    h.Adornee = token
    h.FillColor = Color3.fromRGB(255, 214, 64)
    h.FillTransparency = 0.55
    h.OutlineColor = Color3.fromRGB(255, 255, 255)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = token
    return h
end

local function makeLabel(token, text)
    local bb = token:FindFirstChild("HiveLineEsp")
    if not bb then
        bb = Instance.new("BillboardGui")
        bb.Name = "HiveLineEsp"
        bb.AlwaysOnTop = true
        bb.Size = UDim2.fromOffset(140, 28)
        bb.StudsOffset = Vector3.new(0, 2.8, 0)
        bb.MaxDistance = 1200
        bb.Parent = token

        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.BackgroundTransparency = 0.35
        label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        label.BorderSizePixel = 0
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.GothamBold
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextScaled = true
        label.TextStrokeTransparency = 0.5
        label.Parent = bb
    end
    local label = bb:FindFirstChild("Label")
    if label then
        label.Text = text
    end
    return bb
end

function TokenEsp:clearToken(token)
    if not token then
        return
    end
    self._tracked[token] = nil
    local h = token:FindFirstChild("HiveLineHighlight")
    if h then
        h:Destroy()
    end
    local bb = token:FindFirstChild("HiveLineEsp")
    if bb then
        bb:Destroy()
    end
end

function TokenEsp:sync()
    local gameApi = self.app.gameApi
    local folder = gameApi:_collectiblesFolder()
    if not folder then
        return
    end

    local seen = {}
    for _, token in ipairs(folder:GetChildren()) do
        if gameApi:isUncollectedToken(token) then
            seen[token] = true
            local label = gameApi:tokenDisplayName(token)
            makeHighlight(token)
            makeLabel(token, label)
            self._tracked[token] = true
        end
    end

    for token in pairs(self._tracked) do
        if not seen[token] or not token.Parent then
            self:clearToken(token)
        end
    end
end

function TokenEsp:start()
    self:stop()
    local rs = self.app.services.RunService
    self._acc = 0
    self._conn = rs.Heartbeat:Connect(function(dt)
        if not self.app.config.visual.tokenEsp then
            return
        end
        self._acc += dt
        if self._acc < 0.2 then
            return
        end
        self._acc = 0
        self:sync()
    end)
    self:sync()
end

function TokenEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for token in pairs(self._tracked) do
        self:clearToken(token)
    end
    table.clear(self._tracked)
end

function TokenEsp:setEnabled(on)
    self.app.config.visual.tokenEsp = on
    if on then
        self:start()
    else
        self:stop()
    end
end

return TokenEsp