--[[
  loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?v=v31"))()
]]

local HIVELINE_VERSION = "v31"

local url = string.format(
    "https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/loader.lua?build=%s",
    HIVELINE_VERSION
)

print("[HiveLine] fetching", HIVELINE_VERSION, "…")

local ok, body = pcall(function()
    return game:HttpGet(url)
end)
if not ok or type(body) ~= "string" or #body < 80000 then
    error("[HiveLine] loader download failed (" .. tostring(body and #body or 0) .. " bytes)")
end

if not string.find(body, HIVELINE_VERSION, 1, true) then
    error(
        "[HiveLine] Cached old loader — use entry.lua with ?v="
            .. HIVELINE_VERSION
            .. " on the HttpGet URL, or run full deploy."
    )
end

getgenv().HIVELINE_VERSION = HIVELINE_VERSION

loadstring(body, "HiveLine-" .. HIVELINE_VERSION)()