local Travel = {}
Travel.__index = Travel

function Travel.new(app)
    return setmetatable({ app = app }, Travel)
end

function Travel:teleportById(id)
    local api = self.app.gameApi
    if not api then
        return false
    end
    local spots = self.app.import("Games/Fisch/Data/Teleports.lua")
    for _, s in ipairs(spots) do
        if s.id == id or s.label == id then
            return api:teleportCFrame(CFrame.new(s.pos))
        end
    end
    return false
end

function Travel:teleportLabel(label)
    return self:teleportById(label)
end

return Travel