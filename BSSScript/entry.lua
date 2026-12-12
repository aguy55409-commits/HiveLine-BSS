--[[
  HiveLine entry — always downloads the newest files from GitHub main, then runs.

  loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?nocache=" .. tostring(os.time()) .. "_" .. tostring(math.random(1, 1e9))))()

  Tip: the ?nocache= on entry.lua matters so your executor does not reuse an old copy of this file.
]]

local REPO = "aguy55409-commits/HiveLine-BSS"
local BRANCH = "main"
local SCRIPT_ROOT = "BSSScript"
local LOCAL_ROOT = "HiveLine"

local Http = game:GetService("HttpService")
local _restorePrint

local function bust(url)
    local sep = string.find(url, "?", 1, true) and "&" or "?"
    return url
        .. sep
        .. "hlcache="
        .. tostring(os.time())
        .. "_"
        .. tostring(math.random(1, 1e9))
end

local function httpGet(url)
    local target = bust(url)
    local req = (syn and syn.request)
        or (http and http.request)
        or (fluxus and fluxus.request)
        or request
    if req then
        local ok, res = pcall(function()
            return req({
                Url = target,
                Method = "GET",
                Headers = {
                    ["Cache-Control"] = "no-cache, no-store, must-revalidate",
                    Pragma = "no-cache",
                },
            })
        end)
        if ok and res and res.Body and #res.Body > 0 then
            return res.Body
        end
    end
    if game.HttpGet then
        return game:HttpGet(target)
    end
    return game:HttpGetAsync(target)
end

local function latestCommitRef()
    local ok, json = pcall(function()
        return httpGet(
            "https://api.github.com/repos/"
                .. REPO
                .. "/commits/"
                .. BRANCH
        )
    end)
    if not ok or type(json) ~= "string" or json == "" then
        return BRANCH
    end
    local data = nil
    pcall(function()
        data = Http:JSONDecode(json)
    end)
    if data and type(data.sha) == "string" and #data.sha >= 7 then
        return data.sha
    end
    return BRANCH
end

local function rawFileUrl(gitRef, relPath)
    return string.format(
        "https://raw.githubusercontent.com/%s/%s/%s/%s",
        REPO,
        gitRef,
        SCRIPT_ROOT,
        relPath
    )
end

local function ensureTree()
    if not isfolder(LOCAL_ROOT) then
        makefolder(LOCAL_ROOT)
    end
    for _, sub in ipairs({ "Core", "Config", "Game", "Features", "UI", "Shared", "Games" }) do
        local p = LOCAL_ROOT .. "/" .. sub
        if not isfolder(p) then
            makefolder(p)
        end
    end
end

local function ensureParentDirs(relPath)
    if type(relPath) ~= "string" or relPath == "" then
        return
    end
    local dir = relPath:match("^(.*)/[^/]+$")
    if not dir or dir == "" then
        return
    end
    local acc = LOCAL_ROOT
    for part in string.gmatch(dir, "[^/]+") do
        acc = acc .. "/" .. part
        if not isfolder(acc) then
            makefolder(acc)
        end
    end
end

local function writeLocal(rel, body)
    if type(body) ~= "string" or body == "" then
        return false
    end
    if makefolder and isfolder then
        ensureParentDirs(rel)
    end
    writefile(LOCAL_ROOT .. "/" .. rel, body)
    return true
end

local function deployFromManifest(gitRef)
    local manifestSrc = nil
    pcall(function()
        manifestSrc = httpGet(rawFileUrl(gitRef, "deploy_manifest.json"))
    end)
    if type(manifestSrc) ~= "string" or #manifestSrc < 4 then
        return false, "no manifest"
    end

    local manifest = nil
    local decodeOk = pcall(function()
        manifest = Http:JSONDecode(manifestSrc)
    end)
    if not decodeOk or type(manifest) ~= "table" or type(manifest.files) ~= "table" then
        return false, "bad manifest"
    end

    local version = manifest.version or "latest"
    getgenv().HIVELINE_VERSION = version
    getgenv().HIVELINE_GIT_REF = gitRef

    ensureTree()

    for _, rel in ipairs(manifest.files) do
        if type(rel) ~= "string" or rel == "" then
            return false, "bad manifest entry"
        end
        local body = httpGet(rawFileUrl(gitRef, rel))
        if not writeLocal(rel, body) then
            return false, "empty file: " .. rel
        end
    end

    writefile(LOCAL_ROOT .. "/VERSION.txt", tostring(version))
    return true, version
end

local function deployFromLoader(gitRef)
    local body = httpGet(rawFileUrl(gitRef, "loader.lua"))
    if type(body) ~= "string" or #body < 50000 then
        return false
    end
    local chunk = loadstring(body, "HiveLine-loader")
    if not chunk then
        return false
    end
    if _restorePrint then
        _restorePrint()
    end
    chunk()
    return true
end

local function runInit()
    getgenv().BSS_ROOT = LOCAL_ROOT
    local initPath = LOCAL_ROOT .. "/init.lua"
    if not readfile then
        error("[HiveLine] readfile is required after deploy")
    end
    local src = readfile(initPath)
    if not src or src == "" then
        error("[HiveLine] init.lua missing after deploy")
    end
    local chunk = loadstring(src, initPath)
    if not chunk then
        error("[HiveLine] failed to compile init.lua")
    end
    chunk()
end

local function bootstrap()
    local gitRef = latestCommitRef()
    getgenv().HIVELINE_GIT_REF = gitRef

    local ok, detail = deployFromManifest(gitRef)
    if not ok and gitRef ~= BRANCH then
        ok, detail = deployFromManifest(BRANCH)
        if ok then
            gitRef = BRANCH
            getgenv().HIVELINE_GIT_REF = gitRef
        end
    end

    if ok then
        return true, "manifest"
    end

    local loaderOk = deployFromLoader(gitRef)
    if not loaderOk and gitRef ~= BRANCH then
        loaderOk = deployFromLoader(BRANCH)
    end
    if loaderOk then
        return true, "loader"
    end

    error("[HiveLine] Could not download HiveLine (manifest + loader). Need HttpGet and writefile.")
end

local _print = print
_restorePrint = function()
    print = _print
end
print = function() end
local bootstrapOk, bootstrapMode = pcall(bootstrap)
print = _print
if not bootstrapOk then
    error(bootstrapMode)
end
if bootstrapMode == "manifest" then
    runInit()
end