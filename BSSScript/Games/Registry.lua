-- PlaceId / GameId → game pack. Match instances can use a different PlaceId than the hub.
local PACKS = {
    BSS = {
        id = "BSS",
        name = "Bee Swarm Simulator",
        entry = "Games/BSS/init.lua",
    },
    Dropzone = {
        id = "Dropzone",
        name = "DROPZONE",
        entry = "Games/Dropzone/init.lua",
    },
    BloxStrike = {
        id = "BloxStrike",
        name = "BloxStrike",
        entry = "Games/BloxStrike/init.lua",
    },
    Fisch = {
        id = "Fisch",
        name = "Fisch",
        entry = "Games/Fisch/init.lua",
    },
}

-- Direct PlaceId map (hub + known match places)
local BY_PLACE = {
    [1537690962] = PACKS.BSS,
    [97410220632721] = PACKS.Dropzone, -- DROPZONE hub / experience page
    [116409709288055] = PACKS.Dropzone, -- live match place (probed)
    [114234929420007] = PACKS.BloxStrike,
    [16732694052] = PACKS.Fisch,
}

-- Universe / GameId fallback (DROPZONE matches share this)
local BY_GAME = {
    [10769850944] = PACKS.Dropzone,
    [7633926880] = PACKS.BloxStrike,
    [5750914919] = PACKS.Fisch,
}

local Registry = {}

setmetatable(Registry, {
    __index = function(_, key)
        if type(key) == "number" then
            return BY_PLACE[key]
        end
        return rawget(Registry, key)
    end,
})

function Registry.resolve(placeId, gameId)
    placeId = tonumber(placeId) or placeId
    gameId = tonumber(gameId) or gameId
    return BY_PLACE[placeId] or BY_GAME[gameId]
end

function Registry.list()
    local out = {}
    for id, pack in pairs(BY_PLACE) do
        out[#out + 1] = string.format("%s=%s", tostring(id), pack.id)
    end
    table.sort(out)
    return out
end

-- Also expose packs for iteration if needed
Registry.PACKS = PACKS
Registry.BY_PLACE = BY_PLACE
Registry.BY_GAME = BY_GAME

return Registry
