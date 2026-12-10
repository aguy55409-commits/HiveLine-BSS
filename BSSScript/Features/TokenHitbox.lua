--[[ Token hitbox expander with real walk-in pickup.
     Client Size does not replicate to the server, so a visual cube alone never
     collects. This keeps a huge cube visual and, while you stand inside that
     cube radius, pulses firetouchinterest on the real token. ]]

local TokenHitbox = {}
TokenHitbox.__index = TokenHitbox

local OVERLAY_NAME = "HiveLine_HitboxVis"
local ORIG_ATTR = "HiveLineOrigSize"
local BOX_COLOR = Color3.fromRGB(60, 255, 230)

function TokenHitbox.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _added = nil,
        _orig = {},
        _overlays = {},
        _acc = 0,
        _touchAcc = 0,
    }, TokenHitbox)
end

function TokenHitbox:_cfg()
    local c = self.app.config.tokenHitbox
    if type(c) ~= "table" then
        c = {
            enabled = true,
            scale = 4,
            maxSize = 28,
            includeChildC = true,
            showBox = true,
            vacuum = true,
        }
        self.app.config.tokenHitbox = c
    end
    if c.maxSize == nil or tonumber(c.maxSize) == nil then
        c.maxSize = 28
    end
    if c.scale == nil or tonumber(c.scale) == nil then
        c.scale = 4
    end
    if c.vacuum == nil then
        c.vacuum = true
    end
    return c
end

function TokenHitbox:_cubeStuds()
    local cfg = self:_cfg()
    local scale = math.clamp(tonumber(cfg.scale) or 4, 1, 12)
    local maxSize = math.clamp(tonumber(cfg.maxSize) or 28, 10, 80)
    return math.clamp(scale * 5, 10, maxSize)
end

function TokenHitbox:_cubeSize()
    local s = self:_cubeStuds()
    return Vector3.new(s, s, s)
end

function TokenHitbox:_isToken(token)
    if not token or not token.Parent then
        return false
    end
    if token.Name ~= "C" or not token:IsA("BasePart") then
        return false
    end
    if token:FindFirstChild("Collected") then
        return false
    end
    if not token:FindFirstChild("FrontDecal") then
        return false
    end
    return true
end

function TokenHitbox:_readOrigSize(part)
    local raw = part:GetAttribute(ORIG_ATTR)
    if typeof(raw) == "Vector3" then
        return raw
    end
    if type(raw) == "string" then
        local x, y, z = string.match(raw, "([^,]+),([^,]+),([^,]+)")
        if x then
            return Vector3.new(tonumber(x) or 1, tonumber(y) or 1, tonumber(z) or 1)
        end
    end
    return nil
end

function TokenHitbox:_writeOrigSize(part, size)
    pcall(function()
        part:SetAttribute(ORIG_ATTR, size)
    end)
    if part:GetAttribute(ORIG_ATTR) == nil then
        pcall(function()
            part:SetAttribute(ORIG_ATTR, string.format("%.5f,%.5f,%.5f", size.X, size.Y, size.Z))
        end)
    end
end

function TokenHitbox:_captureOrig(part)
    if self._orig[part] then
        return self._orig[part]
    end
    local persisted = self:_readOrigSize(part)
    local size = persisted
    if not size then
        local s = part.Size
        if math.abs(s.X - s.Y) < 0.05 and math.abs(s.Y - s.Z) < 0.05 and s.X >= 10 then
            size = Vector3.new(0.57, 4, 4)
        else
            size = s
        end
        self:_writeOrigSize(part, size)
    end
    self._orig[part] = {
        Size = size,
        CanTouch = part.CanTouch,
        CanQuery = part.CanQuery,
    }
    return self._orig[part]
end

function TokenHitbox:_root()
    local player = self.app.playerApi and self.app.playerApi:getPlayer()
    if not player then
        local lp = self.app.services.Players.LocalPlayer
        player = lp
    end
    if not player then
        return nil
    end
    local char = player.Character
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
end

function TokenHitbox:_ensureVisual(token, cube)
    local cfg = self:_cfg()
    local existing = self._overlays[token]
    if cfg.showBox == false then
        if existing then
            pcall(function()
                existing:Destroy()
            end)
            self._overlays[token] = nil
        end
        return
    end
    if existing and existing.Parent then
        existing.Size = cube
        existing.CFrame = CFrame.new(token.Position)
        return existing
    end

    local box = Instance.new("Part")
    box.Name = OVERLAY_NAME
    box.Anchored = true
    box.CanCollide = false
    box.CanTouch = false
    box.CanQuery = false
    box.Massless = true
    box.CastShadow = false
    box.Material = Enum.Material.ForceField
    box.Color = BOX_COLOR
    box.Transparency = 0.7
    box.Size = cube
    box.CFrame = CFrame.new(token.Position)
    box.Parent = workspace

    local sel = Instance.new("SelectionBox")
    sel.Adornee = box
    sel.Color3 = BOX_COLOR
    sel.LineThickness = 0.06
    sel.SurfaceTransparency = 0.85
    sel.Transparency = 0
    sel.Parent = box

    local hl = Instance.new("Highlight")
    hl.Adornee = box
    hl.FillColor = BOX_COLOR
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.82
    hl.OutlineTransparency = 0.15
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = box

    self._overlays[token] = box
    return box
end

function TokenHitbox:_expandToken(token)
    local cfg = self:_cfg()
    if not cfg.enabled or not self:_isToken(token) then
        return
    end

    local cube = self:_cubeSize()
    self:_captureOrig(token)
    -- Keep real token at original size for decal; pickup uses vacuum radius.
    local orig = self._orig[token].Size
    if token.Size ~= orig then
        token.Size = orig
    end
    token.CanTouch = true
    token.CanQuery = true
    self:_ensureVisual(token, cube)
end

function TokenHitbox:_pulseTouch(token, root)
    local touch = firetouchinterest
    if not touch or not token or not root then
        return
    end
    pcall(function()
        touch(token, root, 0)
        touch(token, root, 1)
    end)
end

-- Walk-in collect: server validates player position, so entering the cube
-- magnet-snaps you onto the nearest token and pulses touch (same as claim).
function TokenHitbox:_vacuumStep()
    local cfg = self:_cfg()
    if cfg.vacuum == false then
        return
    end
    local root = self:_root()
    if not root then
        return
    end

    local studs = self:_cubeStuds()
    local half = studs * 0.5 + 1
    local origin = root.Position
    local folder = self.app.services.Workspace:FindFirstChild("Collectibles")
    if not folder then
        return
    end

    local gameApi = self.app.gameApi
    local closest, closestDist, near = nil, nil, {}
    for _, token in ipairs(folder:GetChildren()) do
        if self:_isToken(token) then
            -- Prefer solid tokens; skip faded leftovers.
            if token.Transparency <= 0.05 then
                local delta = token.Position - origin
                if math.abs(delta.X) <= half and math.abs(delta.Y) <= half and math.abs(delta.Z) <= half then
                    if not gameApi or not gameApi.isUncollectedToken or gameApi:isUncollectedToken(token) then
                        local d = delta:Dot(delta)
                        near[#near + 1] = token
                        if not closestDist or d < closestDist then
                            closest, closestDist = token, d
                        end
                    end
                end
            end
        end
    end

    if not closest then
        return
    end

    -- Must be on/near the token for the server to accept the collect.
    root.CFrame = CFrame.new(closest.Position + Vector3.new(0, 0.35, 0))
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    self:_pulseTouch(closest, root)
    for i = 1, math.min(#near, 12) do
        local t = near[i]
        if t ~= closest then
            self:_pulseTouch(t, root)
        end
    end
end

function TokenHitbox:_restorePart(part, state)
    if not part or not part.Parent then
        return
    end
    local size = (state and state.Size) or self:_readOrigSize(part)
    pcall(function()
        if size then
            part.Size = size
        end
        if state then
            part.CanTouch = state.CanTouch
            part.CanQuery = state.CanQuery
        end
        part:SetAttribute(ORIG_ATTR, nil)
    end)
end

function TokenHitbox:_cleanupToken(token)
    local ov = self._overlays[token]
    if ov then
        pcall(function()
            ov:Destroy()
        end)
    end
    self._overlays[token] = nil
    local state = self._orig[token]
    if state then
        self:_restorePart(token, state)
        self._orig[token] = nil
    elseif token and token:IsA("BasePart") and self:_readOrigSize(token) then
        self:_restorePart(token, nil)
    end
end

function TokenHitbox:_restoreAll()
    local folder = self.app.services.Workspace:FindFirstChild("Collectibles")
    for token in pairs(self._overlays) do
        self:_cleanupToken(token)
    end
    for part in pairs(self._orig) do
        self:_cleanupToken(part)
    end
    if folder then
        for _, token in ipairs(folder:GetChildren()) do
            if token:IsA("BasePart") then
                local ov = token:FindFirstChild(OVERLAY_NAME)
                if ov then
                    pcall(function()
                        ov:Destroy()
                    end)
                end
                -- Workspace-parented overlays from older builds.
                if self:_readOrigSize(token) then
                    self:_restorePart(token, nil)
                end
            end
        end
    end
    -- Destroy any leftover workspace overlays.
    for _, ch in ipairs(workspace:GetChildren()) do
        if ch.Name == OVERLAY_NAME then
            pcall(function()
                ch:Destroy()
            end)
        end
    end
    table.clear(self._overlays)
    table.clear(self._orig)
end

function TokenHitbox:_scan()
    local folder = self.app.services.Workspace:FindFirstChild("Collectibles")
    if not folder then
        return
    end
    for token in pairs(self._overlays) do
        if not self:_isToken(token) then
            self:_cleanupToken(token)
        end
    end
    for _, token in ipairs(folder:GetChildren()) do
        self:_expandToken(token)
    end
end

function TokenHitbox:_syncVisuals()
    local cube = self:_cubeSize()
    for token, overlay in pairs(self._overlays) do
        if token and token.Parent and overlay and overlay.Parent then
            overlay.CFrame = CFrame.new(token.Position)
            overlay.Size = cube
        elseif overlay then
            pcall(function()
                overlay:Destroy()
            end)
            self._overlays[token] = nil
        end
    end
end

function TokenHitbox:start()
    self:stop()
    local cfg = self:_cfg()
    if not cfg.enabled then
        return
    end

    local folder = self.app.services.Workspace:FindFirstChild("Collectibles")
    if folder then
        for _, token in ipairs(folder:GetChildren()) do
            if token:IsA("BasePart") then
                local ov = token:FindFirstChild(OVERLAY_NAME)
                if ov then
                    pcall(function()
                        ov:Destroy()
                    end)
                end
                if self:_readOrigSize(token) then
                    self:_restorePart(token, nil)
                end
            end
        end
        self._added = folder.ChildAdded:Connect(function(child)
            task.defer(function()
                self:_expandToken(child)
            end)
        end)
    end

    self:_scan()
    self._acc = 0
    self._touchAcc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        if not self:_cfg().enabled then
            return
        end
        self:_syncVisuals()
        self._touchAcc += dt
        if self._touchAcc >= 0.05 then
            self._touchAcc = 0
            self:_vacuumStep()
        end
        self._acc += dt
        if self._acc < 0.25 then
            return
        end
        self._acc = 0
        self:_scan()
    end)
end

function TokenHitbox:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    if self._added then
        self._added:Disconnect()
        self._added = nil
    end
    self:_restoreAll()
end

return TokenHitbox
