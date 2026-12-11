import sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "AuditScript-UGC-standalone" / "tools"))
from potassium_call import call_tool, structured
PROBE = r"""
local TAG = "[HL.Deep]"
local function log(...) print(TAG, ...) end
local RS = game:GetService("ReplicatedStorage")
local lb = require(RS.MonsterTypes.Ladybug)
if type(lb.Stats) == "table" then
  for k,v in pairs(lb.Stats) do log("LadybugStat", k, tostring(v)) end
end
local spider = RS.MonsterTypes:FindFirstChild("Spider")
if spider then
  local d = require(spider)
  if d.Stats then for k,v in pairs(d.Stats) do if tostring(k):lower():find("range") or tostring(k):lower():find("aggro") then log("SpiderStat", k, v) end end end
end
for _, mod in ipairs(RS.Quests.Quests:GetChildren()) do
  if mod:IsA("ModuleScript") then
    local def = require(mod)
    for _, task in ipairs(def.Tasks or {}) do
      if task.Zone or task.Color or task.Field then
        local bits = {mod.Name}
        for k,v in pairs(task) do bits[#bits+1] = k.."="..tostring(v) end
        log("FieldQuest", table.concat(bits, " "))
      end
    end
  end
end
"""
structured(call_tool("execute_script", {"source": PROBE, "pid": "16476"}))
time.sleep(6)
c = structured(call_tool("read_console", {"pid": "16476", "wait_ms": 8000, "limit": 400}))
for e in (c.get("entries") or []):
    t = e.get("text","")
    if "[HL.Deep]" in t: print(t)