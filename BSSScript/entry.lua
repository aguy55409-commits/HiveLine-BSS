--[[
  HiveLine auto-update entry — always pulls latest main from GitHub (no manual version bumps).

  loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?nocache=" .. tostring(os.time())))()
]]

local REPO = "aguy55409-commits/HiveLine-BSS"
local BRANCH = "main"
local RAW = "https://raw.githubusercontent.com/" .. REPO .. "/" .. BRANCH .. "/BSSScript"
local Http = game:GetService("HttpService")

local function bust(url)
    local sep = string.find(url, "?", 1, true) and "&" or "?"
    return url .. sep .. "hlcache=" .. tostring(os.time()) .. "_" .. tostring(math.random(1, 1e9))
end

local function fetch(url)
    return game:HttpGet(bust(url))
end

local gitRef = BRANCH
pcall(function()
    local json = fetch("https://api.github.com/repos/" .. REPO .. "/commits/" .. BRANCH)
    local data = Http:JSONDecode(json)
    if data and type(data.sha) == "string" and #data.sha >= 7 then
        gitRef = data.sha:sub(1, 7)
    end
end)

local versionLabel = "latest"
pcall(function()
    local ver = fetch(RAW .. "/VERSION.txt")
    ver = ver and ver:gsub("%s+", "")
    if ver and ver ~= "" then
        versionLabel = ver
    end
end)

getgenv().HIVELINE_VERSION = versionLabel
getgenv().HIVELINE_GIT_REF = gitRef

print("[HiveLine] auto-update →", versionLabel, "(@" .. gitRef .. ")")

local loaderUrl = string.format(
    "https://raw.githubusercontent.com/%s/%s/BSSScript/loader.lua",
    REPO,
    gitRef
)

local ok, body = pcall(function()
    return fetch(loaderUrl)
end)
if not ok or type(body) ~= "string" or #body < 80000 then
    loaderUrl = RAW .. "/loader.lua"
    ok, body = pcall(function()
        return fetch(loaderUrl)
    end)
end
if not ok or type(body) ~= "string" or #body < 80000 then
    error(
        "[HiveLine] Could not download loader ("
            .. tostring(body and #body or 0)
            .. " bytes). Need HttpGet + HttpService."
    )
end

local chunk = loadstring(body, "HiveLine-loader-" .. versionLabel)
if not chunk then
    error("[HiveLine] failed to compile loader")
end
chunk()