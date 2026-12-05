local FieldAutofarm = {}
FieldAutofarm.__index = FieldAutofarm

function FieldAutofarm.new(app)
    return setmetatable({
        app = app,
        _startedField = nil,
        _ownsZone = false,
    }, FieldAutofarm)
end

function FieldAutofarm:apply(cfg)
    cfg = cfg or self.app.config.fieldAutofarm
    if not cfg or not cfg.enabled then
        self._startedField = nil
        return
    end

    local root = self.app.player:root()
    if not root then
        return
    end

    local fieldName = cfg.field
    if not fieldName or fieldName == "Auto" then
        fieldName = self.app.fieldZones:nearestField(root.Position)
    end
    if not fieldName then
        return
    end

    local zf = self.app.config.zoneFarm
    zf.field = fieldName
    zf.enabled = true
    self._ownsZone = true
    if cfg.pattern and cfg.pattern ~= "" then
        zf.pattern = cfg.pattern
    end
    if cfg.enableHarvest ~= false then
        self.app.config.harvest.enabled = true
    end
    if cfg.pulseTokens == true then
        zf.pulseTokensOnStep = true
    end

    if cfg.teleportOnStart ~= false and self._startedField ~= fieldName then
        self.app.gameApi:teleportToField(fieldName, root)
        self._startedField = fieldName
        task.defer(function()
            if self.app.zoneFarm then
                self.app.zoneFarm:rebuildNow()
            end
        end)
    end

    if self.app.zoneFarm and not self.app.zoneFarm._conn then
        self.app.zoneFarm:start()
    elseif self.app.zoneFarm then
        self.app.zoneFarm:rebuildNow()
    end

    if self.app.config.tokenFarm and self.app.config.tokenFarm.enabled and self.app.rageFarm then
        self.app.config.tokenFarm.enabled = false
        self.app.rageFarm:stop()
    end
end

function FieldAutofarm:stop()
    self._startedField = nil
    if not self._ownsZone then
        return
    end
    self._ownsZone = false
    self.app.config.zoneFarm.enabled = false
    if self.app.zoneFarm then
        self.app.zoneFarm:stop()
    end
end

return FieldAutofarm