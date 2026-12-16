import json
from pathlib import Path
from potassium_call import call

tools = Path(__file__).resolve().parent
payload = json.loads((tools / "args_deploy_hiveline.json").read_text(encoding="utf-8"))

clients = call("list_clients", {})
pid = (clients.get("result", {}).get("structuredContent", {}).get("clients") or [{}])[0].get("pid")
if not pid:
    raise SystemExit("No Potassium client connected.")
payload["pid"] = pid

ver = __import__("pathlib").Path(__file__).resolve().parents[1].joinpath("VERSION.txt").read_text(encoding="utf-8").strip()
print(f"Executing {ver} bundle on PID {pid} ...")
r = call("execute_script", payload)
cursor = int(r.get("result", {}).get("structuredContent", {}).get("console_cursor") or 0)

rc = call("read_console", {"pid": pid, "after_cursor": max(0, cursor - 10), "wait_ms": 20000, "limit": 80})
entries = rc.get("result", {}).get("structuredContent", {}).get("entries") or []
for e in entries:
    t = e.get("text", "")
    if "HiveLine" in t or "error" in t.lower() or "warn" in t.lower():
        print(e.get("level"), t[:180])