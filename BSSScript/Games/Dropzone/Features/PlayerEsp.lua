local PlayerEsp = {}
PlayerEsp.__index = PlayerEsp

local FOLDER_NAME = "HiveLineDzPlayerEsp"

local BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

local COLOR_PRESETS = {
    White = Color3.fromRGB(255, 255, 255),
    Red = Color3.fromRGB(255, 70, 70),
    Orange = Color3.fromRGB(255, 160, 60),
    Yellow = Color3.fromRGB(255, 220, 80),
    Green = Color3.fromRGB(80, 220, 120),
    Cyan = Color3.fromRGB(80, 210, 255),
    Magenta = Color3.fromRGB(255, 90, 200),
    Purple = Color3.fromRGB(170, 110, 255),
}

function PlayerEsp.new(app)
    local DrawingUtil = app.import and app.import("Games/Dropzone/Core/DrawingUtil.lua")
    return setmetatable({
        app = app,
        DrawingUtil = DrawingUtil,
        _conn = nil,
        _folder = nil,
        _labels = {},
        _chams = {},
        _chamsByKey = {},
        _draw = {},
        _myTeam = nil,
        _extraConns = {},
    }, PlayerEsp)
end

function PlayerEsp:_modelRoot(model)
    if not model then
        return nil
    end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then
        return hrp
    end
    local head = model:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        return head
    end
    if model.PrimaryPart and model.PrimaryPart:IsA("BasePart") then
        return model.PrimaryPart
    end
    return model:FindFirstChildWhichIsA("BasePart", true)
end

function PlayerEsp:_liveFolder()
    local ws = self.app.services.Workspace
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    return live or ws:FindFirstChild("Live")
end

function PlayerEsp:_modelKey(model)
    if not model then
        return nil
    end
    local uid = model:GetAttribute("UserId")
    if type(uid) == "number" then
        return "u:" .. tostring(uid)
    end
    return "n:" .. model.Name
end

function PlayerEsp:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function PlayerEsp:_du()
    if self.DrawingUtil then
        return self.DrawingUtil
    end
    if self.app.import then
        self.DrawingUtil = self.app.import("Games/Dropzone/Core/DrawingUtil.lua")
    end
    return self.DrawingUtil
end

function PlayerEsp:_ensureFolder()
    if self._folder and self._folder.Parent then
        return self._folder
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return nil
    end
    local old = pg:FindFirstChild(FOLDER_NAME)
    if old then
        old:Destroy()
    end
    local folder = Instance.new("Folder")
    folder.Name = FOLDER_NAME
    folder.Parent = pg
    self._folder = folder
    return folder
end

function PlayerEsp:_makeBillboard()
    local bb = Instance.new("BillboardGui")
    bb.Name = "PlayerTag"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(180, 40)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.MaxDistance = 4000

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Size = UDim2.fromScale(1, 1)
    root.Parent = bb

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(0, 0)
    title.Size = UDim2.new(1, 0, 0, 18)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Center
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    title.TextStrokeTransparency = 0.35
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = root

    local info = Instance.new("TextLabel")
    info.Name = "Info"
    info.BackgroundTransparency = 1
    info.Position = UDim2.fromOffset(0, 18)
    info.Size = UDim2.new(1, 0, 0, 16)
    info.Font = Enum.Font.Gotham
    info.TextSize = 11
    info.TextXAlignment = Enum.TextXAlignment.Center
    info.TextColor3 = Color3.fromRGB(210, 220, 230)
    info.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    info.TextStrokeTransparency = 0.4
    info.TextTruncate = Enum.TextTruncate.AtEnd
    info.Parent = root

    return bb
end

function PlayerEsp:_teamColor(teamId)
    if teamId == nil then
        return Color3.fromRGB(255, 255, 255)
    end
    local n = tonumber(teamId) or 0
    return Color3.fromHSV((n * 0.17) % 1, 0.65, 1)
end

function PlayerEsp:_resolveColor(cfg, teamId)
    if cfg.teamColor ~= false then
        return self:_teamColor(teamId)
    end
    return COLOR_PRESETS[cfg.colorPreset] or COLOR_PRESETS.White
end

function PlayerEsp:_drawAlpha(cfg)
    local t = tonumber(cfg.drawTransparency) or 0
    return math.clamp(t / 100, 0, 0.95)
end

function PlayerEsp:_refreshSec()
    local cfg = self.app.config.playerEsp or {}
    local sec = tonumber(cfg.refreshSec)
    if sec then
        return math.clamp(sec, 1, 30)
    end
    return 3
end

function PlayerEsp:_chamsOnlyMode(cfg)
    if not cfg or cfg.chams ~= true then
        return false
    end
    local tagsOn = cfg.showTags ~= false
        and (
            cfg.showName ~= false
            or cfg.showDistance ~= false
            or cfg.showHealth ~= false
            or cfg.showWeapon ~= false
            or cfg.showTeam ~= false
        )
    return not tagsOn and not cfg.skeleton and not cfg.box and not cfg.tracers and not cfg.healthBar
end

function PlayerEsp:_collectModels(localPlayer)
    local out = {}
    local seenInst = {}
    local seenKey = {}
    local live = self:_liveFolder()
    local Players = self.app.services.Players

    local function add(m)
        if not m or not m:IsA("Model") then
            return
        end
        if seenInst[m] then
            return
        end
        if localPlayer and (m.Name == localPlayer.Name or m:GetAttribute("UserId") == localPlayer.UserId) then
            return
        end
        local key = self:_modelKey(m)
        if key and seenKey[key] then
            return
        end
        seenInst[m] = true
        if key then
            seenKey[key] = m
        end
        out[#out + 1] = m
    end

    local byUserId = {}
    if live then
        for _, c in ipairs(live:GetChildren()) do
            if c:IsA("Model") then
                add(c)
                local uid = c:GetAttribute("UserId")
                if type(uid) == "number" then
                    byUserId[uid] = c
                end
            end
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= localPlayer then
            local fromLive = byUserId[plr.UserId]
            if not fromLive and live then
                fromLive = live:FindFirstChild(plr.Name)
            end
            if fromLive and fromLive:IsA("Model") then
                add(fromLive)
            end
            if plr.Character then
                add(plr.Character)
            end
        end
    end

    return out
end

function PlayerEsp:_chamEligible(model, cfg, localPlayer, myTeam)
    if not model or not model:IsA("Model") then
        return nil, true
    end
    if localPlayer and (model.Name == localPlayer.Name or model:GetAttribute("UserId") == localPlayer.UserId) then
        return nil, true
    end
    local hrp = self:_modelRoot(model)
    if not hrp then
        return nil, true
    end
    local isBot = model:GetAttribute("IsBot") == true
    if isBot and cfg.showBots == false then
        return nil, true
    end
    local teamId = model:GetAttribute("TeamId")
    if cfg.hideTeammates == true and myTeam ~= nil and teamId ~= nil and teamId == myTeam then
        return nil, true
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        return nil, true
    end
    return hrp, false
end

function PlayerEsp:_sortModelsByDistance(models, origin)
    if typeof(origin) ~= "Vector3" then
        return models
    end
    table.sort(models, function(a, b)
        local pa = self:_modelRoot(a)
        local pb = self:_modelRoot(b)
        if not pa then
            return false
        end
        if not pb then
            return true
        end
        return (pa.Position - origin).Magnitude < (pb.Position - origin).Magnitude
    end)
    return models
end

function PlayerEsp:_myTeamId()
    local lp = self.app.services.Players.LocalPlayer
    local live = self.app.gameApi and self.app.gameApi:liveFolder()
    if not lp or not live then
        return nil
    end
    local me = live:FindFirstChild(lp.Name)
    if me then
        return me:GetAttribute("TeamId")
    end
    return nil
end

function PlayerEsp:_ensureDrawPack(model, color, cfg)
    local du = self:_du()
    local pack = self._draw[model]
    if not pack then
        pack = { skeleton = {}, box = {}, tracer = nil, hpBg = nil, hpFill = nil }
        self._draw[model] = pack
    end
    if not du or not du.available() then
        return pack
    end
    local alpha = self:_drawAlpha(cfg)
    if cfg.skeleton then
        while #pack.skeleton < #BONES do
            local line = du.line({ Thickness = cfg.skeletonThickness or 1.5, Color = color, Transparency = alpha })
            if not line then
                break
            end
            pack.skeleton[#pack.skeleton + 1] = line
        end
    end
    local boxNeed = (cfg.boxStyle == "Corners") and 8 or 4
    if cfg.box then
        while #pack.box < boxNeed do
            local line = du.line({ Thickness = cfg.boxThickness or 1.5, Color = color, Transparency = alpha })
            if not line then
                break
            end
            pack.box[#pack.box + 1] = line
        end
    end
    if cfg.tracers and not pack.tracer then
        pack.tracer = du.line({ Thickness = cfg.tracerThickness or 1.2, Color = color, Transparency = alpha })
    end
    if cfg.healthBar then
        if not pack.hpBg then
            pack.hpBg = du.square({ Filled = true, Color = Color3.fromRGB(20, 20, 24), Transparency = 0.25 })
        end
        if not pack.hpFill then
            pack.hpFill = du.square({ Filled = true, Color = Color3.fromRGB(80, 220, 120), Transparency = 0.05 })
        end
    end
    return pack
end

function PlayerEsp:_hideDraw(pack)
    if not pack then
        return
    end
    for _, line in ipairs(pack.skeleton) do
        line.Visible = false
    end
    for _, line in ipairs(pack.box) do
        line.Visible = false
    end
    if pack.tracer then
        pack.tracer.Visible = false
    end
    if pack.hpBg then
        pack.hpBg.Visible = false
    end
    if pack.hpFill then
        pack.hpFill.Visible = false
    end
end

function PlayerEsp:_destroyDraw(model)
    local pack = self._draw[model]
    if not pack then
        return
    end
    local du = self:_du()
    local function kill(obj)
        if du then
            du.destroy(obj)
        end
    end
    for _, line in ipairs(pack.skeleton) do
        kill(line)
    end
    for _, line in ipairs(pack.box) do
        kill(line)
    end
    kill(pack.tracer)
    kill(pack.hpBg)
    kill(pack.hpFill)
    self._draw[model] = nil
end

function PlayerEsp:_updateSkeleton(model, pack, camera, color, thickness, alpha)
    local du = self:_du()
    if not du then
        return
    end
    local si = 0
    for _, pair in ipairs(BONES) do
        local a = model:FindFirstChild(pair[1])
        local b = model:FindFirstChild(pair[2])
        if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
            si += 1
            local line = pack.skeleton[si]
            if line then
                local p1, o1 = du.worldToScreen(camera, a.Position)
                local p2, o2 = du.worldToScreen(camera, b.Position)
                if p1 and p2 and (o1 or o2) then
                    line.From = p1
                    line.To = p2
                    line.Color = color
                    line.Thickness = thickness or 1.5
                    line.Transparency = alpha or 0
                    line.Visible = true
                else
                    line.Visible = false
                end
            end
        end
    end
    for i = si + 1, #pack.skeleton do
        pack.skeleton[i].Visible = false
    end
end

function PlayerEsp:_boxCornersWorld(model, camera)
    local hrp = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild("Head")
    local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
    if not hrp then
        return nil
    end
    local top = (head and head.Position) or (hrp.Position + Vector3.new(0, 2.2, 0))
    local bottom = hrp.Position - Vector3.new(0, 2.5, 0)
    if torso then
        bottom = Vector3.new(hrp.Position.X, math.min(hrp.Position.Y, torso.Position.Y) - 2.2, hrp.Position.Z)
    end
    local mid = (top + bottom) * 0.5
    local height = math.max((top - bottom).Magnitude, 3)
    local width = height * 0.45
    local right = camera.CFrame.RightVector * (width * 0.5)
    return {
        mid + Vector3.new(0, height * 0.5, 0) - right,
        mid + Vector3.new(0, height * 0.5, 0) + right,
        mid - Vector3.new(0, height * 0.5, 0) + right,
        mid - Vector3.new(0, height * 0.5, 0) - right,
    }, height, width
end

function PlayerEsp:_updateBox(model, pack, camera, color, thickness, alpha, style)
    local du = self:_du()
    if not du then
        return
    end
    local corners = self:_boxCornersWorld(model, camera)
    if not corners then
        for _, line in ipairs(pack.box) do
            line.Visible = false
        end
        return
    end
    local pts = {}
    local any = false
    for i = 1, 4 do
        local p, on = du.worldToScreen(camera, corners[i])
        pts[i] = p
        if p and on then
            any = true
        end
    end
    if not any then
        for _, line in ipairs(pack.box) do
            line.Visible = false
        end
        return
    end

    local function setLine(line, a, b)
        if line and a and b then
            line.From = a
            line.To = b
            line.Color = color
            line.Thickness = thickness or 1.5
            line.Transparency = alpha or 0
            line.Visible = true
        elseif line then
            line.Visible = false
        end
    end

    if style == "Corners" then
        -- 8 short corner segments
        local function lerp(a, b, t)
            return a and b and (a + (b - a) * t) or nil
        end
        local segs = {
            { pts[1], lerp(pts[1], pts[2], 0.28) },
            { pts[1], lerp(pts[1], pts[4], 0.28) },
            { pts[2], lerp(pts[2], pts[1], 0.28) },
            { pts[2], lerp(pts[2], pts[3], 0.28) },
            { pts[3], lerp(pts[3], pts[2], 0.28) },
            { pts[3], lerp(pts[3], pts[4], 0.28) },
            { pts[4], lerp(pts[4], pts[3], 0.28) },
            { pts[4], lerp(pts[4], pts[1], 0.28) },
        }
        for i = 1, 8 do
            setLine(pack.box[i], segs[i][1], segs[i][2])
        end
        for i = 9, #pack.box do
            pack.box[i].Visible = false
        end
    else
        local edges = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 } }
        for i, e in ipairs(edges) do
            setLine(pack.box[i], pts[e[1]], pts[e[2]])
        end
        for i = 5, #pack.box do
            pack.box[i].Visible = false
        end
    end
    return pts
end

function PlayerEsp:_updateTracer(pack, camera, cfg, color, alpha, targetPos)
    if not pack.tracer then
        return
    end
    local du = self:_du()
    if not du then
        return
    end
    local screen, on = du.worldToScreen(camera, targetPos)
    if not screen or not on then
        pack.tracer.Visible = false
        return
    end
    local vs = camera.ViewportSize
    local from
    local mode = cfg.tracerFrom or "Bottom"
    if mode == "Center" then
        from = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
    elseif mode == "Top" then
        from = Vector2.new(vs.X * 0.5, 8)
    else
        from = Vector2.new(vs.X * 0.5, vs.Y - 4)
    end
    pack.tracer.From = from
    pack.tracer.To = screen
    pack.tracer.Color = color
    pack.tracer.Thickness = cfg.tracerThickness or 1.2
    pack.tracer.Transparency = alpha or 0
    pack.tracer.Visible = true
end

function PlayerEsp:_updateHealthBar(pack, pts, hum)
    if not pack.hpBg or not pack.hpFill or not pts or not pts[1] or not pts[2] or not pts[3] or not pts[4] then
        if pack.hpBg then
            pack.hpBg.Visible = false
        end
        if pack.hpFill then
            pack.hpFill.Visible = false
        end
        return
    end
    local left = math.min(pts[1].X, pts[4].X)
    local top = math.min(pts[1].Y, pts[2].Y)
    local bottom = math.max(pts[3].Y, pts[4].Y)
    local h = math.max(bottom - top, 8)
    local barW = 3
    local x = left - 6
    pack.hpBg.Position = Vector2.new(x, top)
    pack.hpBg.Size = Vector2.new(barW, h)
    pack.hpBg.Visible = true

    local ratio = 1
    if hum and hum.MaxHealth > 0 then
        ratio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
    end
    local fillH = h * ratio
    pack.hpFill.Position = Vector2.new(x, top + (h - fillH))
    pack.hpFill.Size = Vector2.new(barW, fillH)
    pack.hpFill.Color = Color3.fromRGB(255 * (1 - ratio), 80 + 140 * ratio, 70)
    pack.hpFill.Visible = true
end

function PlayerEsp:_updateChams(model, color, cfg)
    if not cfg.chams then
        return
    end
    local key = self:_modelKey(model) or tostring(model)
    local rec = self._chamsByKey[key]
    if rec and rec.model ~= model then
        pcall(function()
            if rec.highlight then
                rec.highlight:Destroy()
            end
        end)
        rec = nil
        self._chamsByKey[key] = nil
    end

    local h = rec and rec.highlight
    if not h or not h.Parent or h.Parent ~= model then
        local existing = model:FindFirstChild("HiveLineChams")
        if existing and existing:IsA("Highlight") then
            h = existing
        else
            h = Instance.new("Highlight")
            h.Name = "HiveLineChams"
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Parent = model
        end
        self._chamsByKey[key] = { highlight = h, model = model }
        self._chams[model] = h
    end

    local t = (tonumber(cfg.chamsTransparency) or 55) / 100
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = math.clamp(t, 0.1, 0.95)
    h.OutlineTransparency = math.clamp(t * 0.4, 0, 0.8)
    h.Enabled = true
end

function PlayerEsp:_applyChamsRoster(cfg, localPlayer, origin, myTeam)
    local usedKeys = {}
    local maxDistSq = (cfg.maxDistance or 600) ^ 2
    local models = self:_sortModelsByDistance(self:_collectModels(localPlayer), origin)
    for _, model in ipairs(models) do
        local hrp, skip = self:_chamEligible(model, cfg, localPlayer, myTeam)
        if not skip and hrp then
            local d = hrp.Position - origin
            if d.X * d.X + d.Y * d.Y + d.Z * d.Z <= maxDistSq then
                local key = self:_modelKey(model) or tostring(model)
                usedKeys[key] = true
                local teamId = model:GetAttribute("TeamId")
                self:_updateChams(model, self:_resolveColor(cfg, teamId), cfg)
            end
        end
    end
    return usedKeys
end

function PlayerEsp:_cleanupChams(usedKeys)
    for key, rec in pairs(self._chamsByKey) do
        if not usedKeys[key] then
            pcall(function()
                if rec.highlight then
                    rec.highlight:Destroy()
                end
            end)
            if rec.model then
                self._chams[rec.model] = nil
            end
            self._chamsByKey[key] = nil
        end
    end
    for model, h in pairs(self._chams) do
        if not model or not model.Parent then
            pcall(function()
                h:Destroy()
            end)
            self._chams[model] = nil
        end
    end
end

function PlayerEsp:_clear()
    for _, bb in pairs(self._labels) do
        pcall(function()
            bb:Destroy()
        end)
    end
    self._labels = {}
    for _, h in pairs(self._chams) do
        pcall(function()
            h:Destroy()
        end)
    end
    self._chams = {}
    self._chamsByKey = {}
    for model in pairs(self._draw) do
        self:_destroyDraw(model)
    end
end

function PlayerEsp:_tick()
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.playerEsp
    if not cfg or not cfg.enabled then
        self:_clear()
        return
    end
    local folder = self:_ensureFolder()
    local localPlayer = self.app.services.Players.LocalPlayer
    local myRoot = self.app.player:root()
    local camera = self.app.services.Workspace.CurrentCamera
    if not folder or not camera then
        return
    end
    local origin = myRoot and myRoot.Position or camera.CFrame.Position

    local myTeam = self:_myTeamId()
    local maxDist = cfg.maxDistance or 600
    local maxDistSq = maxDist * maxDist
    local maxLabels = cfg.maxLabels or 60
    local alpha = self:_drawAlpha(cfg)
    local tagAlpha = math.clamp((tonumber(cfg.tagTransparency) or 20) / 100, 0, 0.95)
    local textSize = tonumber(cfg.textSize) or 12
    local chamsOnly = self:_chamsOnlyMode(cfg)
    local usedKeys = self:_applyChamsRoster(cfg, localPlayer, origin, myTeam)

    if chamsOnly then
        self:_cleanupChams(usedKeys)
        return
    end

    local used = {}
    local count = 0
    local labelCap = maxLabels

    local models = self:_sortModelsByDistance(self:_collectModels(localPlayer), origin)
    for _, model in ipairs(models) do
        if count >= labelCap then
            break
        end
        if model:IsA("Model") then
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hrp, skip = self:_chamEligible(model, cfg, localPlayer, myTeam)
            local head = model:FindFirstChild("Head")
            local isBot = model:GetAttribute("IsBot") == true
            local teamId = model:GetAttribute("TeamId")
            if not skip then
                local delta = hrp.Position - origin
                local distSq = delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z
                if distSq <= maxDistSq then
                    local dist = math.sqrt(distSq)
                    count += 1
                    used[model] = true
                    local color = self:_resolveColor(cfg, teamId)

                    local wantTags = cfg.showTags ~= false
                        and (
                            cfg.showName ~= false
                            or cfg.showDistance ~= false
                            or cfg.showHealth ~= false
                            or cfg.showWeapon ~= false
                            or cfg.showTeam ~= false
                        )
                    if wantTags then
                        local bb = self._labels[model]
                        if not bb or not bb.Parent then
                            bb = self:_makeBillboard()
                            bb.Parent = folder
                            self._labels[model] = bb
                        end
                        bb.Adornee = head or hrp
                        bb.Enabled = true
                        local rootFrame = bb:FindFirstChild("Root")
                        if rootFrame then
                            rootFrame.BackgroundTransparency = 1
                        end
                        local titleLbl = rootFrame and rootFrame:FindFirstChild("Title")
                        local infoLbl = rootFrame and rootFrame:FindFirstChild("Info")
                        local strokeFade = math.clamp(0.3 + tagAlpha * 0.5, 0.3, 0.85)
                        if titleLbl then
                            titleLbl.TextStrokeTransparency = strokeFade
                        end
                        if infoLbl then
                            infoLbl.TextStrokeTransparency = math.clamp(strokeFade + 0.05, 0.3, 0.9)
                        end
                        if titleLbl then
                            titleLbl.TextColor3 = color
                            titleLbl.TextSize = textSize
                            local title = ""
                            if cfg.showName ~= false then
                                title = model.Name
                                if isBot then
                                    title = title .. " [BOT]"
                                end
                            end
                            titleLbl.Text = title
                        end
                        local bits = {}
                        if cfg.showDistance ~= false then
                            bits[#bits + 1] = string.format("%dm", math.floor(dist + 0.5))
                        end
                        if cfg.showHealth ~= false then
                            bits[#bits + 1] = string.format("%dhp", math.floor(hum.Health + 0.5))
                        end
                        if cfg.showWeapon ~= false then
                            local eq = model:GetAttribute("Equipped")
                            if eq then
                                bits[#bits + 1] = tostring(eq)
                            end
                        end
                        if cfg.showTeam ~= false and teamId ~= nil then
                            bits[#bits + 1] = "T" .. tostring(teamId)
                        end
                        if infoLbl then
                            infoLbl.TextSize = math.max(textSize - 1, 9)
                            infoLbl.Text = table.concat(bits, " · ")
                        end
                    else
                        local bb = self._labels[model]
                        if bb then
                            bb.Enabled = false
                        end
                    end

                    local pack = self:_ensureDrawPack(model, color, cfg)
                    if cfg.skeleton then
                        self:_updateSkeleton(model, pack, camera, color, cfg.skeletonThickness, alpha)
                    else
                        for _, line in ipairs(pack.skeleton) do
                            line.Visible = false
                        end
                    end

                    local boxPts = nil
                    if cfg.box then
                        boxPts = self:_updateBox(
                            model,
                            pack,
                            camera,
                            color,
                            cfg.boxThickness,
                            alpha,
                            cfg.boxStyle or "Full"
                        )
                    else
                        for _, line in ipairs(pack.box) do
                            line.Visible = false
                        end
                    end

                    if cfg.tracers then
                        self:_updateTracer(pack, camera, cfg, color, alpha, (head and head.Position) or hrp.Position)
                    elseif pack.tracer then
                        pack.tracer.Visible = false
                    end

                    if cfg.healthBar then
                        if not boxPts then
                            -- compute pts even if box off
                            local corners = self:_boxCornersWorld(model, camera)
                            if corners then
                                local du = self:_du()
                                boxPts = {}
                                for i = 1, 4 do
                                    local p = du and select(1, du.worldToScreen(camera, corners[i]))
                                    boxPts[i] = p
                                end
                            end
                        end
                        self:_updateHealthBar(pack, boxPts, hum)
                    else
                        if pack.hpBg then
                            pack.hpBg.Visible = false
                        end
                        if pack.hpFill then
                            pack.hpFill.Visible = false
                        end
                    end

                    if not cfg.chams then
                        local key = self:_modelKey(model)
                        if key and self._chamsByKey[key] then
                            pcall(function()
                                self._chamsByKey[key].highlight:Destroy()
                            end)
                            self._chamsByKey[key] = nil
                            self._chams[model] = nil
                        end
                    end
                end
            end
        end
    end

    self:_cleanupChams(usedKeys)

    for model, bb in pairs(self._labels) do
        if not used[model] then
            pcall(function()
                bb:Destroy()
            end)
            self._labels[model] = nil
            self:_destroyDraw(model)
            local ch = self._chams[model]
            if ch then
                pcall(function()
                    ch:Destroy()
                end)
                self._chams[model] = nil
            end
        end
    end
    for model, ch in pairs(self._chams) do
        if not used[model] then
            pcall(function()
                ch:Destroy()
            end)
            self._chams[model] = nil
        end
    end
end

function PlayerEsp:_hookRoster(runTick)
    local Players = self.app.services.Players
    self._extraConns[#self._extraConns + 1] = Players.PlayerAdded:Connect(function(plr)
        self._extraConns[#self._extraConns + 1] = plr.CharacterAdded:Connect(function()
            task.defer(runTick)
        end)
        task.defer(runTick)
    end)
    for _, plr in ipairs(Players:GetPlayers()) do
        self._extraConns[#self._extraConns + 1] = plr.CharacterAdded:Connect(function()
            task.defer(runTick)
        end)
    end
    local live = self:_liveFolder()
    if live then
        self._extraConns[#self._extraConns + 1] = live.ChildAdded:Connect(function()
            task.defer(runTick)
        end)
        self._extraConns[#self._extraConns + 1] = live.ChildRemoved:Connect(function()
            task.defer(runTick)
        end)
    end
end

function PlayerEsp:start()
    self:stop()
    local cfg = self.app.config.playerEsp or {}
    local rs = self.app.services.RunService

    local function runTick()
        local ok, err = pcall(function()
            self:_tick()
        end)
        if not ok then
            local msg = tostring(err)
            if msg:find("memory", 1, true) then
                if self._conn then
                    self._conn:Disconnect()
                    self._conn = nil
                end
                warn("[HiveLine/Dropzone] PlayerEsp paused (low memory)")
                return
            end
            local t = os.clock()
            if not self._warnAt or t - self._warnAt > 3 then
                self._warnAt = t
                warn("[HiveLine/Dropzone] PlayerEsp", err)
            end
        end
    end

    self:_hookRoster(runTick)

    if self:_chamsOnlyMode(cfg) then
        self._conn = rs.Heartbeat:Connect(function()
            if not self:_alive() then
                return
            end
            runTick()
        end)
        task.defer(runTick)
    else
        self._conn = rs.RenderStepped:Connect(function()
            if not self:_alive() then
                return
            end
            runTick()
        end)
        task.defer(runTick)
    end
end

function PlayerEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    for _, c in ipairs(self._extraConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._extraConns = {}
    self:_clear()
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
end

return PlayerEsp
