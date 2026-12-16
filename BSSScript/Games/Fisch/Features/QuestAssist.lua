local QuestAssist = {}
QuestAssist.__index = QuestAssist

function QuestAssist.new(app)
    return setmetatable({ app = app, _conn = nil, _acc = 0 }, QuestAssist)
end

function QuestAssist:_cfg()
    return self.app.config.quests or {}
end

function QuestAssist:stop()
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
end

function QuestAssist:sync()
    if self:_cfg().autoNavigate then
        self:start()
    else
        self:stop()
    end
end

function QuestAssist:start()
    self:stop()
    local api = self.app.gameApi
    self._conn = self.app.services.RunService.Heartbeat:Connect(function(dt)
        if not self.app.isAlive or not self.app:isAlive() or not api then
            return
        end
        if not self:_cfg().autoNavigate then
            return
        end
        self._acc += dt
        if self._acc < 8 then
            return
        end
        self._acc = 0
        api:questNavigate()
    end)
end

return QuestAssist