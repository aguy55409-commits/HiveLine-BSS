import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "AuditScript-UGC-standalone" / "tools"))
from potassium_call import call_tool, structured  # noqa: E402

PROBE = r"""
local TAG = "[HL.GameProbe]"
local function log(...) print(TAG, ...) end
local WS = game:GetService("Workspace")
local flowers = WS:FindFirstChild("Flowers")
if not flowers then return end
local sample = flowers:GetChildren()[1]
log("flower sample class", sample.ClassName, sample.Name)
if sample:IsA("BasePart") then
  log(" flower attrs", sample:GetAttribute("ZoneGroup"), sample:GetAttribute("Zone"), sample:GetAttribute("Color"))
end
for _, ch in ipairs(sample:GetChildren()) do
  log(" child", ch.Name, ch.ClassName)
end
-- count by ZoneGroup attribute
local counts = {}
local n = 0
for _, f in ipairs(flowers:GetChildren()) do
  n += 1
  if n > 2500 then break end
  local zg = nil
  if f:IsA("BasePart") then zg = f:GetAttribute("ZoneGroup") end
  if zg then counts[zg] = (counts[zg] or 0) + 1 end
end
local lines = {}
for zg, c in pairs(counts) do lines[#lines+1] = zg .. ":" .. c end
table.sort(lines)
log("ZoneGroup counts (first 2500 flowers)", table.concat(lines, ", "):sub(1,300))

local fz = WS.FlowerZones:FindFirstChild("Sunflower Field")
local zval = fz and fz:FindFirstChild("ZoneGroup") and fz.ZoneGroup.Value
log("Sunflower ZoneGroup.Value", zval)
if zval then
  local cnt = 0
  for _, f in ipairs(flowers:GetChildren()) do
    if f:GetAttribute("ZoneGroup") == zval then cnt += 1 end
  end
  log("flowers matching sunflower zg", cnt)
end

-- quest def Honey Bee
local RS = game:GetService("ReplicatedStorage")
local qname = "Honey Bee's Honey Hunt"
local mod = RS.Quests.Quests:FindFirstChild(qname)
if mod then
  local ok, def = pcall(require, mod)
  if ok then
    for k, v in pairs(def) do
      if type(v) ~= "table" then
        log("questdef", k, tostring(v))
      end
    end
    if def.Tasks then
      for i, task in ipairs(def.Tasks) do
        if i > 5 then break end
        local parts = {}
        for tk, tv in pairs(task) do
          parts[#parts+1] = tostring(tk) .. "=" .. tostring(tv)
        end
        log(" task", i, table.concat(parts, ", "))
      end
    end
  end
end

-- monster attack - common BSS uses "AttackRadius" or sphere in model
local mon = WS.Monsters:GetChildren()[1]
if mon then
  for _, d in ipairs(mon:GetDescendants()) do
    local n = d.Name:lower()
    if n:find("attack") or n:find("aggro") or n:find("touch") or n == "hitbox" then
      log("mob part", d.Name, d.ClassName, d:IsA("BasePart") and d.Size or "")
    end
  end
end
"""

pid = sys.argv[1] if len(sys.argv) > 1 else "16476"
structured(call_tool("execute_script", {"source": PROBE, "pid": pid}))
time.sleep(5)
c = structured(call_tool("read_console", {"pid": pid, "wait_ms": 8000, "limit": 80}))
for e in c.get("entries") or []:
    t = e.get("text", "")
    if "[HL.GameProbe]" in t:
        print(t)