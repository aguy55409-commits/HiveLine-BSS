"""Read-only BSS game API probe via Potassium (F9 output)."""
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "AuditScript-UGC-standalone" / "tools"))
from potassium_call import call_tool, structured  # noqa: E402

PROBE = r"""
local TAG = "[HL.GameProbe]"
local function log(...) print(TAG, ...) end
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local CS = game:GetService("CollectionService")

-- ZoneGroup string -> actual flowers
local fz = WS:FindFirstChild("FlowerZones")
local field = fz and (fz:FindFirstChild("Sunflower Field") or fz:GetChildren()[1])
if field then
  local zg = field:FindFirstChild("ZoneGroup")
  log("ZoneGroup.Value", zg and zg.Value)
  local zname = zg and zg.Value
  local zones = WS:FindFirstChild("Zones") or WS:FindFirstChild("ZoneGroups")
  if zones then
    log("WS zones folder", zones.Name, #zones:GetChildren())
    local g = zname and zones:FindFirstChild(zname)
    if g then log(" zone group found", g.Name, g.ClassName, #g:GetChildren()) end
  end
  local tagged = CS:GetTagged("Flower")
  log("CollectionService Flower tag count", #tagged)
  if #tagged > 0 then
    local p = tagged[1]
    log(" sample flower", p:GetFullName():sub(1,100))
  end
  local tagged2 = CS:GetTagged("Collectible")
  log("Collectible tag count", #tagged2)
end

-- ClientStatCache.Quests structure
local cache = require(RS.ClientStatCache)
local st = cache:Get()
if type(st.Quests) == "table" then
  local n = 0
  for k, v in pairs(st.Quests) do
    n += 1
    if n <= 12 then
      if type(v) == "table" then
        local sub = {}
        for sk, sv in pairs(v) do
          if #sub < 8 then sub[#sub+1] = tostring(sk) .. ":" .. tostring(sv) end
        end
        log("Quest slot", tostring(k), table.concat(sub, ", "))
      else
        log("Quest slot", tostring(k), tostring(v))
      end
    end
  end
  log("Quest slots total", n)
end

-- Requirements + TaskTypes
local okR, req = pcall(function() return require(RS.Quests.Requirements) end)
if okR and type(req) == "table" then
  local keys = {}
  for k in pairs(req) do keys[#keys+1] = tostring(k) end
  table.sort(keys)
  log("Requirements keys sample", table.concat(keys, ", "):sub(1,200))
end
local tt = RS.Quests:FindFirstChild("TaskTypes")
if tt then
  for i, c in ipairs(tt:GetChildren()) do
    if i <= 12 then log(" TaskType", c.Name) end
  end
end
local qf = RS.Quests:FindFirstChild("Quests")
if qf then
  for i, c in ipairs(qf:GetChildren()) do
    if i <= 8 then log(" QuestDef", c.Name, c.ClassName) end
  end
end

-- NPCs module keys
local okN, npcs = pcall(function() return require(RS.NPCs) end)
if okN and type(npcs) == "table" then
  local keys = {}
  for k in pairs(npcs) do keys[#keys+1] = tostring(k) end
  table.sort(keys)
  log("NPCs count", #keys, "sample", table.concat(keys, ", "):sub(1,120))
end

-- Monster threat - look for attack radius values
local mon = WS:FindFirstChild("Monsters")
if mon then
  for _, m in ipairs(mon:GetChildren()) do
    if m:IsA("Model") then
      for _, d in ipairs(m:GetDescendants()) do
        if (d:IsA("NumberValue") or d:IsA("IntValue")) and d.Name:lower():find("range") then
          log(m.Name, d.Name, d.Value)
        end
      end
      break
    end
  end
end

-- LocalCollect: how Run works (decompile header if possible)
local lc = require(RS.Collectors.LocalCollect)
if type(lc.Init) == "function" then log("LocalCollect has Init") end
"""

pid = sys.argv[1] if len(sys.argv) > 1 else "16476"
structured(call_tool("execute_script", {"source": PROBE, "pid": pid}))
time.sleep(4)
c = structured(call_tool("read_console", {"pid": pid, "wait_ms": 6000, "limit": 100}))
for e in c.get("entries") or []:
    t = e.get("text", "")
    if "[HL.GameProbe]" in t:
        print(t)