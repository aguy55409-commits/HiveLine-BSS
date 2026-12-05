-- Prefer: python BSSScript/tools/bundle_for_potassium.py
-- then potassium execute_script with tools/args_deploy_hiveline.json
-- (Potassium readfile uses executor workspace, not Windows paths.)

local root = "HiveLine"
getgenv().BSS_ROOT = root

local EXPECTED = "v29"
local versionPath = root .. "/VERSION.txt"
local onDisk = readfile(versionPath)
if onDisk ~= EXPECTED then
    error(
        "[HiveLine] stale workspace (VERSION.txt="
            .. tostring(onDisk)
            .. "). Run: python BSSScript/tools/bundle_for_potassium.py then execute loader, OR use entry.lua loadstring — not bootstrap alone."
    )
end

local initPath = root .. "/init.lua"
local src = readfile(initPath)
if not src then
    error("[HiveLine] cannot read " .. initPath)
end
if not string.find(src, EXPECTED, 1, true) then
    error("[HiveLine] init.lua is old — redeploy full loader bundle first.")
end

local chunk = loadstring(src, initPath)
if not chunk then
    error("[HiveLine] compile failed: " .. initPath)
end

chunk()
print("[HiveLine] bootstrap OK from", initPath)