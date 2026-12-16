--[[ HiveLine game dump — tree + RS/SSS/PlayerScripts scripts to executor workspace.
     Output: HiveLine/dumps/<PlaceId>_<utc>_tree.txt
             HiveLine/dumps/scripts/<PlaceId>_<utc>/...
]]

local ROOT = "HiveLine/dumps"
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")

local write = writefile or (syn and syn.writefile)
local mk = makefolder or (syn and syn.makefolder)
local isf = isfolder or (syn and syn.isfolder)

if not write or not mk then
    error("[HiveLine/dump] writefile/makefolder required")
end

local INVALID_SEG = "[<>:\"/\\|%?%*]"

local function safeSegment(name)
    name = tostring(name or "x")
    name = name:gsub(INVALID_SEG, "_")
    name = name:gsub("%c", "_")
    name = name:gsub("^%.+", "_")
    name = name:gsub("%s+", " ")
    if name == "" or name == "." or name == ".." then
        name = "_"
    end
    if #name > 96 then
        name = name:sub(1, 48) .. "__" .. tostring(#name)
    end
    return name
end

local function normalizeRel(rel)
    rel = tostring(rel):gsub("\\", "/"):gsub("/+", "/"):gsub("^/", ""):gsub("/$", "")
    local parts = {}
    for part in string.gmatch(rel, "[^/]+") do
        parts[#parts + 1] = safeSegment(part)
    end
    return table.concat(parts, "/")
end

local function ensureDir(rel)
    rel = normalizeRel(rel)
    if rel == "" then
        return rel
    end
    local acc = ""
    for part in string.gmatch(rel, "[^/]+") do
        acc = acc == "" and part or (acc .. "/" .. part)
        local exists = isf and isf(acc)
        if not exists then
            local ok, err = pcall(mk, acc)
            if not ok then
                local ok2, err2 = pcall(function()
                    write(acc .. "/.hivekeep", "")
                end)
                if not ok2 then
                    error(
                        string.format(
                            'could not create directory %q (mk=%s, write=%s)',
                            acc,
                            tostring(err),
                            tostring(err2)
                        )
                    )
                end
            end
        end
    end
    return rel
end

local function relFromInstance(sc)
    local parts = {}
    local inst = sc
    while inst and inst ~= game do
        table.insert(parts, 1, inst.Name)
        inst = inst.Parent
    end
    local rel = table.concat(parts, "/")
    return normalizeRel(rel)
end

local stamp = os.date("!%Y%m%d_%H%M%S")
local placeId = tostring(game.PlaceId)
ROOT = normalizeRel(ROOT)
local treePath = normalizeRel(string.format("%s/%s_%s_tree.txt", ROOT, placeId, stamp))
local scriptRoot = normalizeRel(string.format("%s/scripts/%s_%s", ROOT, placeId, stamp))
ensureDir("HiveLine")
ensureDir(ROOT)
ensureDir(scriptRoot)

local out = {}
local function line(t)
    out[#out + 1] = t
end

local function treeLines(inst, prefix, depth, maxDepth, maxNodes, counter)
    if depth > maxDepth or counter.n >= maxNodes then
        return
    end
    for _, ch in ipairs(inst:GetChildren()) do
        counter.n = counter.n + 1
        if counter.n > maxNodes then
            return
        end
        local extra = ""
        if ch:IsA("RemoteEvent") or ch:IsA("RemoteFunction") then
            extra = " <REMOTE>"
        elseif ch:IsA("ModuleScript") then
            extra = " <Module>"
        end
        line(prefix .. ch.Name .. " [" .. ch.ClassName .. "]" .. extra)
        treeLines(ch, prefix .. "  ", depth + 1, maxDepth, maxNodes, counter)
    end
end

local function listRemotes(root)
    local n = 0
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            n = n + 1
            line(string.format("  %s %s", d.ClassName, d:GetFullName()))
        end
    end
    line(string.format("[remotes] total=%d", n))
end

local function listModules(root, cap)
    local n = 0
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("ModuleScript") then
            n = n + 1
            if n <= cap then
                line("  " .. d:GetFullName())
            end
        end
    end
    line(string.format("[modules] total=%d (listed up to %d)", n, cap))
end

local lp = Players.LocalPlayer
line("========== HIVELINE GAME DUMP ==========")
line(os.date("!%Y-%m-%dT%H:%M:%SZ"))
line(string.format("PlaceId=%s GameId=%s GameName=%q JobId=%s", placeId, tostring(game.GameId), game.Name, tostring(game.JobId)))
line(string.format("Player=%s UserId=%s", lp.Name, tostring(lp.UserId)))
line("")

line("[ReplicatedStorage]")
treeLines(RS, "  ", 0, 6, 1200, { n = 0 })
line("")
listRemotes(RS)
line("")
listModules(RS, 400)
line("")

line("[Workspace] depth 4")
treeLines(workspace, "  ", 0, 4, 400, { n = 0 })
line("")

line("[ServerScriptService]")
local sssCount = #SSS:GetDescendants()
line(string.format("  descendants=%d (client view)", sssCount))
if sssCount > 0 then
    treeLines(SSS, "  ", 0, 4, 200, { n = 0 })
end
line("")

line("[Player attributes]")
for name, val in pairs(lp:GetAttributes()) do
    line(string.format("  %s = %s (%s)", tostring(name), tostring(val), typeof(val)))
end
line("")

local ps = lp:FindFirstChild("PlayerScripts")
if ps then
    line("[PlayerScripts]")
    treeLines(ps, "  ", 0, 5, 500, { n = 0 })
    line("")
end

local highlights = { "GameClient", "Shared", "ClientModules", "Assets", "Scene", "SharedCache", "Blink" }
line("[RS highlights]")
for _, name in ipairs(highlights) do
    local top = RS:FindFirstChild(name)
    if top then
        line("  " .. top:GetFullName())
    end
end
line("")
line("========== END TREE ==========")

write(treePath, table.concat(out, "\n"))
print("[HiveLine/dump] tree -> " .. treePath)

local function getDecompiler()
    local g = getgenv and getgenv()
    if g and type(g.decompile) == "function" then
        return g.decompile
    end
    if type(decompile) == "function" then
        return decompile
    end
    if syn and type(syn.decompile) == "function" then
        return syn.decompile
    end
    return nil
end

local dec = getDecompiler()
local SCRIPT_TYPES = { ModuleScript = true, Script = true, LocalScript = true }
local stats = { ok = 0, fail = 0 }
local manifest = {
    "========== HIVELINE SCRIPT DUMP ==========",
    os.date("!%Y-%m-%dT%H:%M:%SZ"),
    "root=" .. scriptRoot,
    "decompile=" .. tostring(dec ~= nil),
    "",
}

local roots = { RS, SSS }
if ps then
    roots[#roots + 1] = ps
end
local yieldEvery = 35

for _, root in ipairs(roots) do
    local list = {}
    for _, d in ipairs(root:GetDescendants()) do
        if SCRIPT_TYPES[d.ClassName] then
            list[#list + 1] = d
        end
    end
    table.sort(list, function(a, b)
        return a:GetFullName() < b:GetFullName()
    end)
    manifest[#manifest + 1] = string.format("[%s] scripts=%d", root.Name, #list)
    print(string.format("[HiveLine/dump] %s: %d scripts", root.Name, #list))
    for i, sc in ipairs(list) do
        local rel = relFromInstance(sc) .. ".lua"
        local path = normalizeRel(scriptRoot .. "/" .. rel)
        local dir = path:match("^(.*)/[^/]+$")
        if dir then
            ensureDir(dir)
        end
        local body, how = nil, "none"
        local src = sc.Source
        if type(src) == "string" and #src > 0 then
            body, how = src, "Source"
        elseif dec then
            local ok, res = pcall(dec, sc)
            if ok and type(res) == "string" and #res > 0 then
                body, how = res, "decompile"
            else
                how = ok and "empty" or tostring(res)
            end
        else
            how = "no_decompiler"
        end
        if body then
            write(path, string.format("-- %s [%s] via %s\n", sc:GetFullName(), sc.ClassName, how) .. body)
            stats.ok = stats.ok + 1
        else
            stats.fail = stats.fail + 1
            manifest[#manifest + 1] = string.format("FAIL %s (%s)", sc:GetFullName(), how)
        end
        if i % yieldEvery == 0 then
            print(string.format("[HiveLine/dump] progress %s %d/%d ok=%d fail=%d", root.Name, i, #list, stats.ok, stats.fail))
            task.wait()
        end
    end
end

manifest[#manifest + 1] = ""
manifest[#manifest + 1] = string.format("[summary] ok=%d fail=%d", stats.ok, stats.fail)
manifest[#manifest + 1] = "tree=" .. treePath
manifest[#manifest + 1] = "========== END SCRIPT DUMP =========="
local manifestPath = scriptRoot .. "/_manifest.txt"
write(manifestPath, table.concat(manifest, "\n"))

print(string.format("[HiveLine/dump] DONE ok=%d fail=%d", stats.ok, stats.fail))
print("[HiveLine/dump] scripts -> " .. scriptRoot)
print("[HiveLine/dump] manifest -> " .. manifestPath)
StarterGui:SetCore("SendNotification", {
    Title = "HiveLine dump",
    Text = string.format("ok=%d fail=%d (see HiveLine/dumps)", stats.ok, stats.fail),
    Duration = 8,
})