local HIVELINE_VERSION = (getgenv().HIVELINE_VERSION or "v89")
getgenv().HIVELINE_VERSION = tostring(HIVELINE_VERSION):gsub("%s+", "")

local ROOT = (getgenv and getgenv().BSS_ROOT) or "HiveLine"

local function import(path)
    local read = readfile or (syn and syn.readfile)
    if not read then
        error("[HiveLine] readfile required")
    end
    local full = ROOT .. "/" .. path
    local src = read(full)
    if type(src) ~= "string" or src == "" then
        error("[HiveLine] missing module: " .. full .. " (BSS_ROOT=" .. tostring(ROOT) .. ")")
    end
    local chunk = loadstring(src, full)
    if not chunk then
        error("[HiveLine] compile failed: " .. full)
    end
    return chunk()
end

-- Kill any prior session (shared across packs).
import("Shared/KillPrevious.lua")()

local Registry = import("Games/Registry.lua")
local pack = Registry.resolve(game.PlaceId, game.GameId)

if not pack then
    local known = Registry.list and Registry.list() or {}
    warn(
        "[HiveLine] no pack for PlaceId "
            .. tostring(game.PlaceId)
            .. " GameId "
            .. tostring(game.GameId)
            .. " · registered: "
            .. table.concat(known, ", ")
    )
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HiveLine " .. tostring(getgenv().HIVELINE_VERSION),
            Text = "Unsupported place " .. tostring(game.PlaceId),
            Duration = 6,
        })
    end)
    return
end

print(
    "[HiveLine] "
        .. tostring(getgenv().HIVELINE_VERSION)
        .. " · loading pack "
        .. tostring(pack.id)
        .. " ("
        .. tostring(pack.name)
        .. ") · place "
        .. tostring(game.PlaceId)
)

local boot = import(pack.entry)
if type(boot) ~= "function" then
    error("[HiveLine] pack entry must return function: " .. tostring(pack.entry))
end

boot({
    import = import,
    root = ROOT,
    pack = pack,
    version = getgenv().HIVELINE_VERSION,
})
