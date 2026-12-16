#!/usr/bin/env python3
import json
import sys
from pathlib import Path
from potassium_call import call

src = (Path(__file__).parent / "_nuclear_unload.lua").read_text(encoding="utf-8")
clients = call("list_clients", {})
pids = [c["pid"] for c in (clients.get("result", {}).get("structuredContent", {}).get("clients") or [])]
if not pids:
    print("No Potassium client connected.", file=sys.stderr)
    sys.exit(1)
pid = pids[0]
print(f"Nuclear unload on PID {pid}")
r = call("execute_script", {"source": src, "pid": pid})
sc = r.get("result", {}).get("structuredContent", r)
print(json.dumps(sc, indent=2))
cursor = int(sc.get("console_cursor") or 0)
rc = call("read_console", {"pid": pid, "after_cursor": max(0, cursor - 5), "wait_ms": 8000, "limit": 30})
for e in rc.get("result", {}).get("structuredContent", {}).get("entries", []):
    print(e.get("level"), (e.get("text") or "")[:200])