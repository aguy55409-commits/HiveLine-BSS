import sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "AuditScript-UGC-standalone" / "tools"))
from potassium_call import call_tool, structured
PROBE = r"print('[HL.Flower]', workspace:FindFirstChild('Flowers') and #workspace.Flowers:GetChildren() or 'nil')"
structured(call_tool("execute_script", {"source": PROBE, "pid": "16476"}))
time.sleep(2)
c = structured(call_tool("read_console", {"pid": "16476", "wait_ms": 4000, "limit": 5}))
for e in (c.get("entries") or []):
    print(e.get("text",""))