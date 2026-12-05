local SessionStats = {}
SessionStats.__index = SessionStats

function SessionStats.new()
    return setmetatable({
        collected = 0,
        missed = 0,
        sessionStart = os.clock(),
    }, SessionStats)
end

function SessionStats:recordCollect(ok)
    if ok then
        self.collected += 1
    else
        self.missed += 1
    end
end

function SessionStats:summary()
    local mins = math.max((os.clock() - self.sessionStart) / 60, 0.01)
    local rate = self.collected / mins
    return string.format(
        "tokens %d (%.1f/min) | miss %d",
        self.collected,
        rate,
        self.missed
    )
end

function SessionStats:reset()
    self.collected = 0
    self.missed = 0
    self.sessionStart = os.clock()
end

return SessionStats