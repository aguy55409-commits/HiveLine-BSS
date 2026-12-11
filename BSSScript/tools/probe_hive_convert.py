"""Deep hive / convert structure probe (read-only). Do not inject until user allows."""
from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT_JSON = HERE / "args_probe_hive_convert.json"

PROBE = r'''
local TAG = "[HL.Hive]"
local function log(...) print(TAG, ...) end
local Players = game:GetService("Players")
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer

local combs = WS:FindFirstChild("Honeycombs") or WS:FindFirstChild("Hives")
log("folder", combs and combs:GetFullName() or "nil", combs and #combs:GetChildren())

local function ownerMatches(ownerInst)
    if not ownerInst then return false end
    local val = ownerInst.Value
    if val == lp then return true end
    if typeof(val) == "Instance" and val:IsA("Player") then return val == lp end
    if val == lp.Name or val == lp.UserId then return true end
    local s = tostring(val)
    return s == lp.Name or s == tostring(lp.UserId)
end

local owned = nil
if combs then
    for _, hive in ipairs(combs:GetChildren()) do
        local owner = hive:FindFirstChild("Owner")
            or hive:FindFirstChild("HiveOwner")
            or hive:FindFirstChild("Player")
            or hive:FindFirstChild("OwnerName")
        local match = owner and ownerMatches(owner)
        log("hive", hive.Name, hive.ClassName, "owner", owner and owner.ClassName, owner and tostring(owner.Value), "match", match)
        if match then owned = hive end
    end
end

if not owned then
    log("NO owned hive")
    log("DONE")
    return
end

log("OWNED", owned:GetFullName())
for _, d in ipairs(owned:GetDescendants()) do
    if d:IsA("BasePart") then
        local p = d.Position
        local touch = d:FindFirstChildWhichIsA("TouchTransmitter") or d:FindFirstChild("TouchInterest")
        log("part", d.Name, string.format("pos=%.1f,%.1f,%.1f size=%s cancollide=%s touch=%s", p.X, p.Y, p.Z, tostring(d.Size), tostring(d.CanCollide), tostring(touch ~= nil)))
    elseif d:IsA("ClickDetector") or d:IsA("ProximityPrompt") then
        log("interact", d.ClassName, d.Name, d:GetFullName():sub(1, 140))
    elseif d:IsA("ObjectValue") or d:IsA("StringValue") or d:IsA("IntValue") or d:IsA("BoolValue") then
        if d.Name:lower():find("owner") or d.Name:lower():find("hive") or d.Name:lower():find("convert") then
            log("value", d:GetFullName():sub(1, 120), tostring(d.Value))
        end
    end
end

-- Prefer stand-like parts
for _, name in ipairs({ "Spawn", "HoneySpawn", "Platform", "Pad", "Convert", "Stand", "Floor", "Base" }) do
    local inst = owned:FindFirstChild(name, true)
    if inst and inst:IsA("BasePart") then
        log("stand_candidate", name, inst:GetFullName():sub(1, 140), tostring(inst.CFrame))
    end
end

-- Events / convert-related names under RS
pcall(function()
    local events = RS:FindFirstChild("Events")
    if not events then return end
    for _, c in ipairs(events:GetChildren()) do
        local n = c.Name:lower()
        if n:find("hive") or n:find("convert") or n:find("honey") or n:find("pollen") then
            log("event", c.Name, c.ClassName)
        end
    end
end)

-- ClientScripts names mentioning hive/convert
pcall(function()
    local cs = RS:FindFirstChild("ClientScripts")
    if not cs then return end
    for _, d in ipairs(cs:GetDescendants()) do
        if d:IsA("ModuleScript") or d:IsA("LocalScript") then
            local n = d.Name:lower()
            if n:find("hive") or n:find("convert") or n:find("honey") then
                log("clientscript", d:GetFullName():sub(1, 160))
            end
        end
    end
end)

log("DONE")
'''

def main() -> None:
    OUT_JSON.write_text(json.dumps({"source": PROBE}, indent=2), encoding="utf-8")
    print("wrote", OUT_JSON)


if __name__ == "__main__":
    main()
