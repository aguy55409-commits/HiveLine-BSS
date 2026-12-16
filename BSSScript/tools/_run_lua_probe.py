#!/usr/bin/env python3
import sys
from pathlib import Path
from potassium_call import call

name = sys.argv[1] if len(sys.argv) > 1 else "_probe_bloxstrike_top.lua"
src = (Path(__file__).parent / name).read_text(encoding="utf-8")
import time

pid = call("list_clients", {})["result"]["structuredContent"]["clients"][0]["pid"]
r = call("execute_script", {"source": src, "pid": pid})
c = int(r["result"]["structuredContent"]["console_cursor"])
time.sleep(1.5)
rc = call("read_console", {"pid": pid, "after_cursor": c, "wait_ms": 120000, "limit": 300})
for e in rc["result"]["structuredContent"]["entries"]:
    print(e.get("level"), (e.get("text") or "")[:240])