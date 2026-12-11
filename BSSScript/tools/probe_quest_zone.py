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

local function dumpTable(t, prefix, depth)
  if depth > 3 or type(t) ~= "table" then return end
  for k, v in pairs(t) do
    if type(k) == "string" or type(k) == "number" then
      if type(v) == "table" then
        local inner = {}
        for ik, iv in pairs(v) do
          if #inner < 6 then inner[#inner+1] = tostring(ik) .. "=" .. tostring(iv) end
        end
        log(prefix, tostring(k), "{", table.concat(inner, ", "), "}")
        dumpTable(v, prefix .. ".", depth + 1)
      else
        log(prefix, tostring(k), tostring(v))
      end
    end
  end
end

local cache = require(RS.ClientStatCache)
local st = cache:Get()
if st.Quests and st.Quests.Active then
  for slot, q in pairs(st.Quests.Active) do
    log("=== Active quest", slot, "===")
    dumpTable(q, "Q", 0)
  end
end

-- find Starting Zone flowers
local function findByName(parent, name, depth)
  if depth > 6 or not parent then return end
  if parent.Name == name then log("Found", parent:GetFullName(), parent.ClassName) end
  for _, c in ipairs(parent:GetChildren()) do findByName(c, name, depth+1) end
end
findByName(WS, "Starting Zone", 0)

local flowers = WS:FindFirstChild("Flowers") or WS:FindFirstChild("FlowerField")
if flowers then log("Flowers root", flowers:GetFullName(), #flowers:GetChildren()) end

-- Map path
local map = WS:FindFirstChild("Map")
if map then
  for _, c in ipairs(map:GetChildren()) do
    if c.Name:lower():find("zone") or c.Name:lower():find("flower") then
      log("Map child", c.Name, c.ClassName, #c:GetChildren())
    end
  end
end

-- require one quest def module from active quest name if we can get Name field
if st.Quests and st.Quests.Active then
  for slot, q in pairs(st.Quests.Active) do
    local name = q.Name or q.QuestName or q.Title
    if name then
      log("Active name", slot, name)
      local qf = RS.Quests.Quests:FindFirstChild(name)
      if qf and qf:IsA("ModuleScript") then
        local ok, def = pcall(require, qf)
        if ok and type(def) == "table" then
          local keys = {}
          for k in pairs(def) do keys[#keys+1] = tostring(k) end
          table.sort(keys)
          log(" def keys", table.concat(keys, ", "))
        end
      end
    end
  end
end

-- TaskTypes Collect Pollen
local okT, tasks = pcall(function()
  local out = {}
  for _, mod in ipairs(RS.Quests.TaskTypes:GetChildren()) do
    if mod:IsA("ModuleScript") then
      local t = require(mod)
      out[mod.Name] = t
    end
  end
  return out
end)
if okT then
  for name in pairs(tasks) do log("loaded task type", name) end
  local cp = RS.Quests.TaskTypes:FindFirstChild("Collect Pollen")
  if cp then
    local ok2, tdef = pcall(require, cp)
    if ok2 then log("Collect Pollen type", typeof(tdef)) end
  end
end
"""

pid = sys.argv[1] if len(sys.argv) > 1 else "16476"
structured(call_tool("execute_script", {"source": PROBE, "pid": pid}))
time.sleep(5)
c = structured(call_tool("read_console", {"pid": pid, "wait_ms": 8000, "limit": 120}))
for e in c.get("entries") or []:
    t = e.get("text", "")
    if "[HL.GameProbe]" in t:
        print(t)