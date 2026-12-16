local TeamCheck = {}

local COMBAT_TEAMS = {
    Terrorists = true,
    ["Counter-Terrorists"] = true,
}

local NON_COMBAT = {
    Spectator = true,
    spec = true,
    None = true,
    Neutral = true,
    Lobby = true,
}

function TeamCheck.getTeam(player)
    if not player then
        return nil
    end
    local t = player:GetAttribute("Team")
    if t ~= nil then
        return tostring(t)
    end
    return player.Team and player.Team.Name or nil
end

function TeamCheck.hasCombatTeam(player)
    local t = TeamCheck.getTeam(player)
    if not t or t == "" then
        return false
    end
    if COMBAT_TEAMS[t] then
        return true
    end
    return not NON_COMBAT[t] and not NON_COMBAT[string.lower(t)]
end

function TeamCheck.isEnemy(app, other, teamCheckOn)
    if not other or other == app.localPlayer then
        return false
    end
    if teamCheckOn == false then
        return true
    end
    local lp = app.localPlayer
    local mine = TeamCheck.getTeam(lp)
    local theirs = TeamCheck.getTeam(other)
    if not TeamCheck.hasCombatTeam(lp) or not TeamCheck.hasCombatTeam(other) then
        return false
    end
    local gamemode = workspace:GetAttribute("Gamemode")
    if gamemode == "Deathmatch" then
        return true
    end
    if mine and theirs then
        return mine ~= theirs
    end
    if lp.Team and other.Team then
        return lp.Team ~= other.Team
    end
    return false
end

return TeamCheck