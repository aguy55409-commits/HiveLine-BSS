--[[
  HiveLine entry — downloads newest files from GitHub main, then runs init.

  loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?nocache=" .. tostring(os.time()) .. "_" .. tostring(math.random(1, 1e9))))()

  jsDelivr mirror (if raw GitHub is blocked):
  loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/aguy55409-commits/HiveLine-BSS@main/BSSScript/entry.lua"))()
]]

local REPO = "aguy55409-commits/HiveLine-BSS"
local BRANCH = "main"
local SCRIPT_ROOT = "BSSScript"
local LOCAL_ROOT = "HiveLine"

local Http = game:GetService("HttpService")
local USER_AGENT = "HiveLine-entry/1.0"

local function warnLine(...)
    warn("[HiveLine/entry]", ...)
end

local function bust(url)
    local sep = string.find(url, "?", 1, true) and "&" or "?"
    return url
        .. sep
        .. "hlcache="
        .. tostring(os.time())
        .. "_"
        .. tostring(math.random(1, 1e9))
end

local function httpGetOne(url)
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
                    ["User-Agent"] = USER_AGENT,
                    ["Cache-Control"] = "no-cache, no-store, must-revalidate",
                    Pragma = "no-cache",
                },
            })
        end)
        if ok and res and res.Body and #res.Body > 0 then
            if res.StatusCode and (res.StatusCode < 200 or res.StatusCode >= 300) then
                return nil
            end
            return res.Body
        end
    end
    local ok, body = pcall(function()
        if game.HttpGet then
            return game:HttpGet(target)
        end
        return game:HttpGetAsync(target)
    end)
    if ok and type(body) == "string" and #body > 0 then
        return body
    end
    return nil
end

local function httpGetAny(urls)
    for _, url in ipairs(urls) do
        local body = httpGetOne(url)
        if body and #body > 0 then
            return body, url
        end
    end
    return nil, nil
end

local function fileUrls(gitRef, relPath)
    local urls = {
        string.format(
            "https://cdn.jsdelivr.net/gh/%s@%s/%s/%s",
            REPO,
            gitRef,
            SCRIPT_ROOT,
            relPath
        ),
        string.format(
            "https://cdn.jsdelivr.net/gh/%s@%s/%s/%s",
            REPO,
            "refs/heads/" .. BRANCH,
            SCRIPT_ROOT,
            relPath
        ),
        string.format(
            "https://raw.githubusercontent.com/%s/%s/%s/%s",
            REPO,
            gitRef,
            SCRIPT_ROOT,
            relPath
        ),
        string.format(
            "https://raw.githubusercontent.com/%s/%s/%s/%s",
            REPO,
            BRANCH,
            SCRIPT_ROOT,
            relPath
        ),
    }
    return urls
end

local function latestCommitRef()
    local apiUrls = {
        "https://api.github.com/repos/" .. REPO .. "/commits/" .. BRANCH,
    }
    local json = select(1, httpGetAny(apiUrls))
    if type(json) ~= "string" or json == "" then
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
    if not writefile then
        return false
    end
    if makefolder and isfolder then
        ensureParentDirs(rel)
    end
    writefile(LOCAL_ROOT .. "/" .. rel, body)
    return true
end

local function deployFromManifest(gitRef)
    local manifestSrc = select(1, httpGetAny(fileUrls(gitRef, "deploy_manifest.json")))
    if type(manifestSrc) ~= "string" or #manifestSrc < 4 then
        return false, "no manifest (cdn + raw failed)"
    end

    local manifest = nil
    local decodeOk = pcall(function()
        manifest = Http:JSONDecode(manifestSrc)
    end)
    if not decodeOk or type(manifest) ~= "table" or type(manifest.files) ~= "table" then
        return false, "bad manifest json"
    end

    local version = manifest.version or "latest"
    getgenv().HIVELINE_VERSION = version
    getgenv().HIVELINE_GIT_REF = gitRef

    ensureTree()

    for _, rel in ipairs(manifest.files) do
        if type(rel) ~= "string" or rel == "" then
            return false, "bad manifest entry"
        end
        local body, used = httpGetAny(fileUrls(gitRef, rel))
        if not writeLocal(rel, body) then
            return false, "download failed: " .. tostring(rel) .. " (" .. tostring(used) .. ")"
        end
    end

    writefile(LOCAL_ROOT .. "/VERSION.txt", tostring(version))
    warnLine("deployed", version, "ref", gitRef, "files", #manifest.files)
    return true, version
end

local function deployFromLoader(gitRef)
    local body = select(1, httpGetAny(fileUrls(gitRef, "loader.lua")))
    if type(body) ~= "string" or #body < 50000 then
        return false, "loader download too small or missing"
    end
    local chunk = loadstring(body, "HiveLine-loader")
    if not chunk then
        return false, "loader compile failed"
    end
    chunk()
    warnLine("ran bundled loader.lua")
    return true, "loader"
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
    if not writefile or not readfile then
        error("[HiveLine/entry] executor needs writefile + readfile")
    end

    local gitRef = latestCommitRef()
    getgenv().HIVELINE_GIT_REF = gitRef
    warnLine("git ref", gitRef)

    local ok, detail = deployFromManifest(gitRef)
    if not ok and gitRef ~= BRANCH then
        warnLine("manifest @ sha failed:", detail, "— retry @ main")
        ok, detail = deployFromManifest(BRANCH)
        if ok then
            gitRef = BRANCH
            getgenv().HIVELINE_GIT_REF = gitRef
        end
    end

    if ok then
        return true, "manifest"
    end

    warnLine("manifest failed:", detail, "— trying loader.lua")
    local loaderOk, loaderDetail = deployFromLoader(gitRef)
    if not loaderOk and gitRef ~= BRANCH then
        loaderOk, loaderDetail = deployFromLoader(BRANCH)
    end
    if loaderOk then
        return true, "loader"
    end

    error(
        "[HiveLine/entry] Could not download HiveLine. "
            .. tostring(detail)
            .. " | loader: "
            .. tostring(loaderDetail)
            .. ". Try jsDelivr entry mirror or the static loader.lua loadstring."
    )
end

local bootstrapOk, bootstrapMode = pcall(bootstrap)
if not bootstrapOk then
    error(bootstrapMode)
end
if bootstrapMode == "manifest" then
    runInit()
end