-- Prefer: python BSSScript/tools/bundle_for_potassium.py
-- then potassium execute_script with tools/args_deploy_hiveline.json
-- (Potassium readfile uses executor workspace, not Windows paths.)

local root = "HiveLine"
getgenv().BSS_ROOT = root

local EXPECTED = nil -- any VERSION.txt written by latest deploy
local versionPath = root .. "/VERSION.txt"
local onDisk = readfile(versionPath)
if not onDisk or onDisk == "" then
    error(
        "[HiveLine] missing VERSION.txt — run entry.lua loadstring or potassium deploy (full loader), not bootstrap alone."
    )
end

local initPath = root .. "/init.lua"
local src = readfile(initPath)
if not src then
    error("[HiveLine] cannot read " .. initPath)
end

local chunk = loadstring(src, initPath)
if not chunk then
    error("[HiveLine] compile failed: " .. initPath)
end

chunk()
print("[HiveLine] bootstrap OK from", initPath)