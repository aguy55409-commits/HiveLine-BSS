local Chams = {}
Chams.__index = Chams

function Chams.new(app)
    return setmetatable({ app = app, _conn = nil, _highlights = {} }, Chams)
end

function Chams:_alive()
    return self.app and self.app.isAlive and self.app:isAlive()
end

function Chams:_clear()
    for plr, h in pairs(self._highlights) do
        pcall(function()
            h:Destroy()
        end)
        self._highlights[plr] = nil
    end
end

function Chams:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_clear()
end

function Chams:sync()
    local cfg = self.app.config.chams
    if cfg and cfg.enabled then
        self:start()
    else
        self:stop()
    end
end

function Chams:start()
    self:stop()
    local cfg = self.app.config.chams or {}
    local Players = self.app.services.Players
    local lp = self.app.localPlayer
    local accent = Color3.fromRGB(72, 156, 255)
    local acc = 0
    local hz = math.clamp(cfg.updateHz or 20, 8, 45)
    local TeamCheck = self.app.teamCheck
    local CharacterUtil = self.app.import("Games/BloxStrike/Core/CharacterUtil.lua")

    self._conn = self.app.services.RunService.RenderStepped:Connect(function(dt)
        if not self:_alive() then
            return
        end
        acc += dt
        if acc < 1 / hz then
            return
        end
        acc = 0
        local maxDist = cfg.maxDistance or 2500
        local teamCheck = cfg.teamCheck ~= false
        local lpChar = CharacterUtil.localCharacter(lp)
        local lpRoot = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
        local seen = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = CharacterUtil.playerCharacter(plr)
            if plr ~= lp and TeamCheck.isEnemy(self.app, plr, teamCheck) and char then
                if CharacterUtil.isEspTarget(char) then
                    seen[plr] = true
                    if lpRoot then
                        local tp = char:FindFirstChild("HumanoidRootPart")
                        if tp and (tp.Position - lpRoot.Position).Magnitude > maxDist then
                            if self._highlights[plr] then
                                self._highlights[plr].Enabled = false
                            end
                            continue
                        end
                    end
                    local h = self._highlights[plr]
                    if not h or h.Parent ~= char then
                        if h then
                            pcall(function()
                                h:Destroy()
                            end)
                        end
                        h = Instance.new("Highlight")
                        h.Name = "HiveLineChams"
                        h.FillColor = accent
                        h.OutlineColor = Color3.fromRGB(255, 255, 255)
                        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        h.Parent = char
                        self._highlights[plr] = h
                    end
                    h.Enabled = true
                    h.FillTransparency = cfg.fillTransparency or 0.5
                    h.OutlineTransparency = 0
                    h.Adornee = char
                elseif self._highlights[plr] then
                    self._highlights[plr]:Destroy()
                    self._highlights[plr] = nil
                end
            elseif self._highlights[plr] then
                self._highlights[plr]:Destroy()
                self._highlights[plr] = nil
            end
        end
        for plr, h in pairs(self._highlights) do
            if not seen[plr] then
                pcall(function()
                    h:Destroy()
                end)
                self._highlights[plr] = nil
            end
        end
    end)
end

return Chams