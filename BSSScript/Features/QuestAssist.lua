local QuestAssist = {}
QuestAssist.__index = QuestAssist

function QuestAssist.new(app)
    return setmetatable({
        app = app,
        _conn = nil,
        _acc = 0,
    }, QuestAssist)
end

function QuestAssist:applyQuestField()
    local quests = self.app.quests
    local fz = self.app.fieldZones
    if not quests or not fz then
        return nil
    end
    local field = select(1, quests:bestFieldHint(fz))
    if not field then
        return nil
    end
    local zf = self.app.config.zoneFarm
    if zf then
        zf.field = field
    end
    return field
end

function QuestAssist:start()
    self:stop()
    self._acc = 0
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        local cfg = self.app.config.questAssist
        if not cfg or cfg.enabled ~= true then
            return
        end
        self._acc += dt
        if self._acc < (cfg.pollInterval or 3) then
            return
        end
        self._acc = 0
        if self.app.quests then
            self.app.quests:refresh(true)
        end
        if cfg.autoApplyField then
            self:applyQuestField()
            if Options and Options.ZoneFarmField and self.app.config.zoneFarm then
                local field = self.app.config.zoneFarm.field
                if type(field) == "string" and field ~= "" and field ~= "Auto" then
                    pcall(function()
                        Options.ZoneFarmField:SetValue(field)
                    end)
                end
            end
        end
    end)
end

function QuestAssist:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

return QuestAssist