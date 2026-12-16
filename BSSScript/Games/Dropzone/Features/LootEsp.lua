local LootEsp = {}
LootEsp.__index = LootEsp

local FOLDER_NAME = "HiveLineDzLootEsp"

function LootEsp.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
        _folder = nil,
        _labels = {},
    }, LootEsp)
end

function LootEsp:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function LootEsp:_ensureFolder()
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

function LootEsp:_makeBillboard()
    local bb = Instance.new("BillboardGui")
    bb.Name = "LootTag"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(140, 36)
    bb.StudsOffset = Vector3.new(0, 2.2, 0)
    bb.MaxDistance = 2000

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Size = UDim2.fromScale(1, 1)
    root.Parent = bb

    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Position = UDim2.fromOffset(0, 4)
    icon.Size = UDim2.fromOffset(28, 28)
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Parent = root

    local name = Instance.new("TextLabel")
    name.Name = "Title"
    name.BackgroundTransparency = 1
    name.Position = UDim2.fromOffset(32, 2)
    name.Size = UDim2.new(1, -32, 0, 18)
    name.Font = Enum.Font.GothamBold
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextColor3 = Color3.fromRGB(255, 255, 255)
    name.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    name.TextStrokeTransparency = 0.35
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.Text = ""
    name.Parent = root

    local dist = Instance.new("TextLabel")
    dist.Name = "Dist"
    dist.BackgroundTransparency = 1
    dist.Position = UDim2.fromOffset(32, 18)
    dist.Size = UDim2.new(1, -32, 0, 14)
    dist.Font = Enum.Font.Gotham
    dist.TextSize = 11
    dist.TextXAlignment = Enum.TextXAlignment.Left
    dist.TextColor3 = Color3.fromRGB(200, 210, 220)
    dist.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    dist.TextStrokeTransparency = 0.4
    dist.Text = ""
    dist.Parent = root

    return bb
end

function LootEsp:_clear()
    for _, bb in pairs(self._labels) do
        pcall(function()
            bb:Destroy()
        end)
    end
    self._labels = {}
end

function LootEsp:_anchorPart(entry)
    if entry.model then
        if entry.model:IsA("BasePart") then
            return entry.model
        end
        if entry.model:IsA("Model") then
            return entry.model.PrimaryPart or entry.model:FindFirstChildWhichIsA("BasePart", true)
        end
    end
    return nil
end

function LootEsp:_refreshSec()
    local cfg = self.app.config.lootEsp or {}
    local sec = tonumber(cfg.refreshSec)
    if sec then
        return math.clamp(sec, 1, 30)
    end
    -- legacy saves used refreshHz; treat small values as seconds (old code treated them as Hz)
    local hz = tonumber(cfg.refreshHz)
    if hz and hz >= 1 and hz <= 30 then
        return hz
    end
    return 3
end

function LootEsp:_tick()
    if not self:_alive() then
        return
    end
    local cfg = self.app.config.lootEsp
    if not cfg or not cfg.enabled then
        self:_clear()
        return
    end
    local api = self.app.gameApi
    if api and api.refreshWorldLootIndex then
        pcall(function()
            api:refreshWorldLootIndex()
        end)
    end
    local folder = self:_ensureFolder()
    if not folder then
        return
    end
    local root = self.app.player:root()
    if not root then
        return
    end
    if not api then
        return
    end

    local loot = api:collectLoot(root.Position, cfg.maxDistance or 250)
    local maxLabels = cfg.maxLabels or 80
    local cats = cfg.categories
    local used = {}
    local shown = 0

    for i = 1, #loot do
        if shown >= maxLabels then
            break
        end
        local entry = loot[i]
        local cat = entry.category or "Other"
        if not (cats and cats[cat] == false) then
            shown += 1
            local key = entry.uid
            used[key] = true
            local bb = self._labels[key]
            if not bb or not bb.Parent then
                bb = self:_makeBillboard()
                bb.Parent = folder
                self._labels[key] = bb
            end
            local part = self:_anchorPart(entry)
            if part then
                bb.Adornee = part
            else
                if not bb:FindFirstChild("Anchor") then
                    local anchor = Instance.new("Part")
                    anchor.Name = "Anchor"
                    anchor.Anchored = true
                    anchor.CanCollide = false
                    anchor.CanQuery = false
                    anchor.CanTouch = false
                    anchor.Transparency = 1
                    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
                    anchor.Parent = folder
                    bb.Adornee = anchor
                end
                local anchor = bb.Adornee
                if anchor and anchor:IsA("BasePart") then
                    anchor.CFrame = CFrame.new(entry.pos)
                end
            end
            bb.Enabled = true
            local rootFrame = bb:FindFirstChild("Root")
            if not rootFrame then
                return
            end
            local nameLbl = rootFrame:FindFirstChild("Title")
            local distLbl = rootFrame:FindFirstChild("Dist")
            local icon = rootFrame:FindFirstChild("Icon")
            if nameLbl then
                if cfg.showName ~= false then
                    nameLbl.Text = entry.name or entry.itemId
                    nameLbl.Visible = true
                else
                    nameLbl.Visible = false
                end
            end
            if distLbl then
                if cfg.showDistance ~= false then
                    distLbl.Text = string.format("%dm · %s", math.floor(entry.distance + 0.5), tostring(entry.category or entry.itemId))
                    distLbl.Visible = true
                else
                    distLbl.Visible = false
                end
            end
            if icon then
                if cfg.showIcon ~= false and entry.icon then
                    icon.Image = entry.icon
                    icon.Visible = true
                    if nameLbl then
                        nameLbl.Position = UDim2.fromOffset(36, 2)
                    end
                    if distLbl then
                        distLbl.Position = UDim2.fromOffset(36, 18)
                    end
            else
                icon.Visible = false
                if nameLbl then
                    nameLbl.Position = UDim2.fromOffset(0, 2)
                end
                if distLbl then
                    distLbl.Position = UDim2.fromOffset(0, 18)
                end
            end
            end
        end
    end

    for key, bb in pairs(self._labels) do
        if not used[key] then
            pcall(function()
                local a = bb.Adornee
                if a and a.Parent == folder then
                    a:Destroy()
                end
                bb:Destroy()
            end)
            self._labels[key] = nil
        end
    end
end

function LootEsp:start()
    self:stop()
    self._acc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        if not self:_alive() then
            return
        end
        local interval = self:_refreshSec()
        self._acc += dt
        if self._acc < interval then
            return
        end
        self._acc = 0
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
                warn("[HiveLine/Dropzone] LootEsp paused (low memory)")
                return
            end
            local t = os.clock()
            if not self._warnAt or t - self._warnAt > 3 then
                self._warnAt = t
                warn("[HiveLine/Dropzone] LootEsp", err)
            end
        end
    end)
end

function LootEsp:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_clear()
    if self._folder then
        pcall(function()
            self._folder:Destroy()
        end)
        self._folder = nil
    end
end

return LootEsp
