local CombatFeed = {}
CombatFeed.__index = CombatFeed

local GUI_NAME = "HiveLineDzCombatFeed"

function CombatFeed.new(app)
    return setmetatable({
        app = app,
        _lines = {},
        _conns = {},
        _gui = nil,
        _list = nil,
    }, CombatFeed)
end

function CombatFeed:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function CombatFeed:_ensureGui()
    if self._gui and self._gui.Parent then
        return
    end
    local pg = self.app.services.Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then
        return
    end
    local old = pg:FindFirstChild(GUI_NAME)
    if old then
        old:Destroy()
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = GUI_NAME
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = pg

    local list = Instance.new("Frame")
    list.Name = "List"
    list.BackgroundTransparency = 1
    list.Position = UDim2.new(1, -280, 0, 80)
    list.Size = UDim2.fromOffset(260, 220)
    list.Parent = gui
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.Padding = UDim.new(0, 4)
    layout.Parent = list

    self._gui = gui
    self._list = list
end

function CombatFeed:_push(text, color)
    local cfg = self.app.config.combat
    if not cfg then
        return
    end
    self:_ensureGui()
    if not self._list then
        return
    end
    local maxFeed = cfg.maxFeed or 8
    local row = Instance.new("TextLabel")
    row.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, 0, 0, 22)
    row.Font = Enum.Font.Gotham
    row.TextSize = 12
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.TextColor3 = color or Color3.fromRGB(240, 240, 240)
    row.Text = "  " .. tostring(text)
    row.Parent = self._list
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)
    table.insert(self._lines, 1, row)
    while #self._lines > maxFeed do
        local old = table.remove(self._lines)
        if old then
            old:Destroy()
        end
    end
end

function CombatFeed:_stringify(payload)
    if type(payload) == "string" then
        return payload
    end
    if type(payload) ~= "table" then
        return tostring(payload)
    end
    local parts = {}
    for k, v in pairs(payload) do
        if typeof(v) ~= "Instance" and type(v) ~= "table" then
            parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
            if #parts >= 6 then
                break
            end
        elseif typeof(v) == "Instance" then
            parts[#parts + 1] = tostring(k) .. "=" .. v.Name
            if #parts >= 6 then
                break
            end
        end
    end
    return table.concat(parts, " ")
end

function CombatFeed:start()
    self:stop()
    local api = self.app.gameApi
    if not api then
        return
    end

    local function hook(name, enabledKey, color)
        local ev = api:remote(name)
        if not ev or not ev.OnClientEvent then
            return
        end
        local conn = ev.OnClientEvent:Connect(function(...)
            if not self:_alive() then
                return
            end
            local cfg = self.app.config.combat
            if not cfg or cfg[enabledKey] == false then
                return
            end
            local args = { ... }
            local text
            if #args == 1 then
                text = self:_stringify(args[1])
            else
                local bits = {}
                for i, a in ipairs(args) do
                    bits[i] = self:_stringify(a)
                end
                text = table.concat(bits, " | ")
            end
            self:_push(name .. ": " .. text:sub(1, 120), color)
        end)
        self._conns[#self._conns + 1] = conn
    end

    hook("KillFeed", "killFeed", Color3.fromRGB(255, 170, 80))
    hook("DamageTaken", "damageLog", Color3.fromRGB(255, 90, 90))
    hook("HitConfirm", "damageLog", Color3.fromRGB(120, 220, 120))
end

function CombatFeed:stop()
    for _, c in ipairs(self._conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    self._conns = {}
    self._lines = {}
    if self._gui then
        pcall(function()
            self._gui:Destroy()
        end)
        self._gui = nil
        self._list = nil
    end
end

return CombatFeed
