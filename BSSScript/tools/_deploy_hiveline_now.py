#!/usr/bin/env python3
import json
import sys
from pathlib import Path
from potassium_call import call

tools = Path(__file__).resolve().parent
args_path = tools / "args_deploy_hiveline.json"

clients = call("list_clients", {})
pids = [c["pid"] for c in (clients.get("result", {}).get("structuredContent", {}).get("clients") or [])]
if not pids:
    print("No Potassium client connected.", file=sys.stderr)
    sys.exit(1)

pid = pids[0]
payload = json.loads(args_path.read_text(encoding="utf-8"))
payload["pid"] = pid
print(f"Deploying to PID {pid} ...")
r = call("execute_script", payload)
sc = r.get("result", {}).get("structuredContent", {})
print(sc.get("message"), sc.get("targets"))
cursor = int(sc.get("console_cursor") or 0)
rc = call("read_console", {"pid": pid, "after_cursor": max(0, cursor - 5), "wait_ms": 12000, "limit": 40})
for e in rc.get("result", {}).get("structuredContent", {}).get("entries", []):
    t = e.get("text", "")
    if "HiveLine" in t or "unload" in t.lower() or "Dropzone" in t:
        print(e.get("level"), t[:160])