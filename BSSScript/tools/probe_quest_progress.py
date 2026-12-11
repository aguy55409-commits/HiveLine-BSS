import sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "AuditScript-UGC-standalone" / "tools"))
from potassium_call import call_tool, structured
PROBE = r"""
local TAG = "[HL.Prog]"
local function log(...) print(TAG, ...) end
local RS = game:GetService("ReplicatedStorage")
local cache = require(RS.ClientStatCache):Get()
log("Pollen", cache.Pollen, "Honey", cache.Honey)
if type(cache.Totals)=="table" then
  for k,v in pairs(cache.Totals) do
    if tostring(k):lower():find("pollen") or tostring(k):lower():find("honey") then
      log("Totals", k, v)
    end
  end
end
local cp = require(RS.Quests.TaskTypes["Collect Pollen"])
for k,v in pairs(cp) do log("CP", k, type(v)) end
if type(cp.Get)=="function" then log("CP.Get exists") end
if type(cp.GetProgress)=="function" then log("CP.GetProgress exists") end
"""
pid = (structured(call_tool("list_clients", {})).get("clients") or [{}])[0].get("pid") or "16476"
print("pid", pid)
structured(call_tool("execute_script", {"source": PROBE, "pid": str(pid)}))
time.sleep(3)
c = structured(call_tool("read_console", {"pid": str(pid), "wait_ms": 5000, "limit": 40}))
for e in (c.get("entries") or []):
    t = e.get("text","")
    if "[HL.Prog]" in t: print(t)