--[[
  HiveLine loadstring entry (small file — use this instead of loader.lua so HttpGet cache cannot stick on an old bundle).

  loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua"))()
]]

local HIVELINE_VERSION = "v30"
local LOADER_BRANCH = "main"

local url = string.format(
    "https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/%s/BSSScript/loader.lua?v=%s",
    LOADER_BRANCH,
    HIVELINE_VERSION
)

print("[HiveLine] downloading bundle", HIVELINE_VERSION, "from GitHub…")

local ok, body = pcall(function()
    return game:HttpGet(url)
end)
if not ok or type(body) ~= "string" or #body < 80000 then
    error(
        "[HiveLine] loader download failed or too small ("
            .. tostring(body and #body or 0)
            .. " bytes). Check executor HttpGet / internet."
    )
end

if not string.find(body, HIVELINE_VERSION, 1, true) and not string.find(body, "HIVELINE_VERSION", 1, true) then
    warn("[HiveLine] Bundle may be outdated — expected markers for", HIVELINE_VERSION)
end

local chunk = loadstring(body, "HiveLine-loader")
if not chunk then
    error("[HiveLine] failed to compile downloaded loader")
end
chunk()