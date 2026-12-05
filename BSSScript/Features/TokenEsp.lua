local TokenEsp = {}
TokenEsp.__index = TokenEsp

function TokenEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _tracked = {},
    }, TokenEsp)
end

local function colorForScore(score)
    if score >= 92 then
        return Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 255, 200)
    end
    if score >= 75 then
        return Color3.fromRGB(255, 150, 70), Color3.fromRGB(255, 220, 180)
    end
    if score >= 50 then
        return Color3.fromRGB(120, 200, 255), Color3.fromRGB(200, 235, 255)
    end
    return Color3.fromRGB(180, 180, 190), Color3.fromRGB(240, 240, 245)
end

local function makeHighlight(token, gameApi, priorityColors)
    local h = token:FindFirstChild("HiveLineHighlight")
    if h and h:IsA("Highlight") then
        if priorityColors and gameApi then
            local fill, outline = colorForScore(gameApi:tokenPriorityScore(token))
            h.FillColor = fill
            h.OutlineColor = outline
        end
        return h
    end
    h = Instance.new("Highlight")
    h.Name = "HiveLineHighlight"
    h.Adornee = token
    local fill, outline = Color3.fromRGB(255, 214, 64), Color3.fromRGB(255, 255, 255)
    if priorityColors and gameApi then
        fill, outline = colorForScore(gameApi:tokenPriorityScore(token))
    end
    h.FillColor = fill
    h.FillTransparency = 0.5
    h.OutlineColor = outline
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
        label.BackgroundTransparency = 0.12
        label.BackgroundColor3 = Color3.fromRGB(18, 14, 24)
        label.BorderSizePixel = 0
        label.Size = UDim2.new(1, -6, 1, -4)
        label.Position = UDim2.new(0, 3, 0, 2)
        label.Font = Enum.Font.GothamBold
        label.TextColor3 = Color3.fromRGB(255, 244, 220)
        label.TextScaled = true
        label.TextStrokeTransparency = 0.55
        label.Parent = bb

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = label

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 186, 72)
        stroke.Thickness = 1
        stroke.Transparency = 0.45
        stroke.Parent = label

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 4)
        pad.PaddingRight = UDim.new(0, 4)
        pad.Parent = label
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
    local root = self.app.player:root()
    if not root then
        return
    end

    local vis = self.app.config.visual
    local tf = self.app.config.tokenFarm
    local scan = math.min(tf.scanRadius or 120, vis.espScanCap or 350)
    local max = vis.espMaxTokens or 55
    local pool = gameApi:queryTokens(root.Position, scan, tf, max)

    local seen = {}
    for _, entry in ipairs(pool) do
        local token = entry.part
        seen[token] = true
        local label = gameApi:tokenDisplayName(token)
        makeHighlight(token, gameApi, vis.priorityEspColors ~= false)
        makeLabel(token, string.format("%s [%.0f]", label, entry.dist))
        self._tracked[token] = true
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
        local interval = self.app.config.visual.espInterval or 0.35
        if self._acc < interval then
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