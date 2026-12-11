"""Master BSS client catalog dump via Potassium (read-only). Write console to docs/research later."""
from __future__ import annotations

import json
from pathlib import Path

from potassium_call import call  # type: ignore

HERE = Path(__file__).resolve().parent
OUT_JSON = HERE / "args_probe_catalog.json"

PROBE = r'''
local TAG = "[HL.Catalog]"
local function log(...)
    print(TAG, ...)
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local CS = game:GetService("CollectionService")
local lp = Players.LocalPlayer

log("place", game.PlaceId, "player", lp and lp.Name)

-- HRP sanity
local char = lp and lp.Character
local hrp = char and char:FindFirstChild("HumanoidRootPart")
if hrp then
    local p = hrp.Position
    log("HRP", string.format("%.1f,%.1f,%.1f", p.X, p.Y, p.Z), "size", tostring(hrp.Size))
else
    log("HRP missing")
end

-- RS top-level
do
    local names = {}
    for _, c in ipairs(RS:GetChildren()) do
        names[#names + 1] = c.Name .. "/" .. c.ClassName .. "/" .. #c:GetChildren()
    end
    table.sort(names)
    log("RS count", #names)
    for i = 1, math.min(#names, 80) do
        log("RS", names[i])
    end
end

-- Events surface
local events = RS:FindFirstChild("Events")
if events then
    log("Events class", events.ClassName, "children", #events:GetChildren())
    log("Events.ClientCall", type(events.ClientCall))
    log("Events.ClientListen", type(events.ClientListen))
    local kids = {}
    for _, c in ipairs(events:GetChildren()) do
        if #kids < 40 then
            kids[#kids + 1] = c.Name .. "/" .. c.ClassName
        end
    end
    log("Events sample", table.concat(kids, ", "))
end

-- Workspace roots of interest
for _, name in ipairs({
    "Honeycombs", "Hives", "FlowerZones", "Flowers", "Collectibles",
    "TreasureCollectibles", "Monsters", "NPCs", "Map", "Spawn", "Zones", "ZoneGroups",
}) do
    local inst = WS:FindFirstChild(name)
    if inst then
        log("WS", name, inst.ClassName, #inst:GetChildren())
    else
        log("WS missing", name)
    end
end

-- CollectionService tags (sample known + scan a few)
for _, tag in ipairs({ "Flower", "Collectible", "Token", "Hive", "Monster" }) do
    local ok, tagged = pcall(function()
        return CS:GetTagged(tag)
    end)
    if ok then
        log("tag", tag, #tagged)
        if tagged[1] then
            log(" tag sample", tagged[1]:GetFullName():sub(1, 120))
        end
    end
end

-- CoreStats
local core = lp and lp:FindFirstChild("CoreStats")
if core then
    for _, c in ipairs(core:GetChildren()) do
        if c:IsA("IntValue") or c:IsA("NumberValue") or c:IsA("DoubleConstrainedValue") then
            log("CoreStats", c.Name, c.Value)
        else
            log("CoreStats", c.Name, c.ClassName)
        end
    end
else
    log("CoreStats missing")
end

-- ClientStatCache keys (depth 1-2)
pcall(function()
    local cache = require(RS.ClientStatCache):Get()
    if type(cache) ~= "table" then
        log("ClientStatCache Get not table", typeof(cache))
        return
    end
    local keys = {}
    for k in pairs(cache) do
        keys[#keys + 1] = tostring(k)
    end
    table.sort(keys)
    log("CSC keys", #keys, table.concat(keys, ", "):sub(1, 400))
    for _, k in ipairs(keys) do
        local v = cache[k]
        if type(v) == "table" then
            local sub = {}
            local n = 0
            for sk in pairs(v) do
                n += 1
                if #sub < 12 then
                    sub[#sub + 1] = tostring(sk)
                end
            end
            log("CSC." .. k, "table n=" .. n, table.concat(sub, ","))
        else
            log("CSC." .. k, typeof(v), tostring(v):sub(1, 80))
        end
    end
end)

log("DONE")
'''

def main() -> None:
    OUT_JSON.write_text(json.dumps({"source": PROBE}, indent=2), encoding="utf-8")
    print("wrote", OUT_JSON)
    # Do not auto-execute — user asked not to inject until ready.
    print("run later: python potassium_call.py execute_script", OUT_JSON.name)


if __name__ == "__main__":
    main()
