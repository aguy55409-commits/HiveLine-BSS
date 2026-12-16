#!/usr/bin/env python3
import json
import sys
from pathlib import Path

from potassium_call import call

UNLOAD_LUA = (Path(__file__).parent / "_nuclear_unload.lua").read_text(encoding="utf-8")

clients = call("list_clients", {})
pids = [c["pid"] for c in (clients.get("result", {}).get("structuredContent", {}).get("clients") or [])]
if not pids:
    print("No Potassium client connected.", file=sys.stderr)
    sys.exit(1)

pid = pids[0]
print(f"Unloading on PID {pid}")
r = call("execute_script", {"source": UNLOAD_LUA, "pid": pid})
print(json.dumps(r.get("result", {}).get("structuredContent", r), indent=2))
rc = call("read_console", {"pid": pid, "wait_ms": 4000, "limit": 20})
for e in rc.get("result", {}).get("structuredContent", {}).get("entries", [])[-10:]:
    print(e.get("level"), e.get("text", "")[:160])