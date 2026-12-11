from pathlib import Path
import sys

sys.path.insert(0, str(Path(r"C:\Users\Client\Downloads\driver test lol\AuditScript-UGC-standalone\tools")))
from potassium_call import call_tool, structured

PROBE = r"""
local lp = game.Players.LocalPlayer
local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
print("[HL.TR] root", root ~= nil, "fti", type(firetouchinterest))
if not root then return end
local folder = workspace:FindFirstChild("Collectibles")
local best, bestDist
if folder then
  for _, t in ipairs(folder:GetChildren()) do
    if t.Name == "C" and t:IsA("BasePart") and t.Transparency <= 0.05 and t:FindFirstChild("FrontDecal") and not t:FindFirstChild("Collected") then
      local d = (t.Position - root.Position).Magnitude
      if not bestDist or d < bestDist then
        best, bestDist = t, d
      end
    end
  end
end
print("[HL.TR] nearest", bestDist, best and best.Position)
if not best or not firetouchinterest then return end
-- Pulse from current distance without moving
for i = 1, 8 do
  pcall(firetouchinterest, best, root, 0)
  pcall(firetouchinterest, best, root, 1)
  task.wait(0.03)
end
task.wait(0.2)
print("[HL.TR] afterPulse parent", best.Parent ~= nil, "T", best.Transparency, "Collected", best:FindFirstChild("Collected") ~= nil)
"""

r = structured(call_tool("execute_script", {"source": PROBE, "pid": "16476"}))
print("exec", r)
c = structured(
    call_tool(
        "read_console",
        {"pid": "16476", "after_cursor": int(r.get("console_cursor") or 0), "wait_ms": 8000, "limit": 30},
    )
)
for e in c.get("entries") or []:
    t = e.get("text") or ""
    if "HL.TR" in t:
        print(t)
