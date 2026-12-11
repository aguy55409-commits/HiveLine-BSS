from pathlib import Path
import sys

sys.path.insert(0, str(Path(r"C:\Users\Client\Downloads\driver test lol\AuditScript-UGC-standalone\tools")))
from potassium_call import call_tool, structured

PROBE = r"""
local RS = game:GetService("ReplicatedStorage")
local targets = {
  {"LPL", RS.ClientScripts.Listeners.LocalPartListener},
  {"LPI", game:GetService("Players").LocalPlayer.PlayerScripts:FindFirstChild("LocalPartsInit")},
}
for _, t in ipairs(targets) do
  local name, obj = t[1], t[2]
  if not obj then
    print("[HL." .. name .. "] missing")
  else
    local ok, src = pcall(decompile, obj)
    print("[HL." .. name .. "]", ok, ok and #src or 0)
    if ok then
      for i = 1, #src, 500 do
        print(string.format("[HL.%s.%d]%s", name, i, src:sub(i, i + 499)))
      end
      print("[HL." .. name .. "] DONE")
    end
  end
end
"""

r = structured(call_tool("execute_script", {"source": PROBE, "pid": "16476"}))
print("exec", r)
cur = int(r.get("console_cursor") or 0)
c = structured(call_tool("read_console", {"pid": "16476", "after_cursor": cur, "wait_ms": 20000, "limit": 400}))
out = Path(__file__).resolve().parent
for tag in ("LPL", "LPI"):
    parts = []
    for e in c.get("entries") or []:
        text = e.get("text") or ""
        if text.startswith(f"[HL.{tag}."):
            parts.append(text.split("]", 1)[1])
        elif text.startswith(f"[HL.{tag}]"):
            print(text)
    src = "".join(parts)
    (out / f"_{tag.lower()}_decompile.lua").write_text(src, encoding="utf-8")
    print(tag, "wrote", len(src))
print("next", c.get("next_cursor"))
