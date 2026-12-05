import json
import re
from pathlib import Path

p = Path(__file__).parent / "args_deploy_hiveline.json"
d = json.loads(p.read_text(encoding="utf-8"))
s = d["source"]
m = re.search(r'\["Features/ToolHooks\.lua"\] = \[=\[(.*?)\]=\],', s, re.S)
print("found", bool(m))
if m:
    body = m.group(1)
    out = Path(__file__).parent / "_bundled_ToolHooks.lua"
    out.write_text(body, encoding="utf-8")
    print("bytes", len(body), "lines", body.count("\n") + 1)
    local_src = Path(__file__).resolve().parents[1] / "Features" / "ToolHooks.lua"
    local_body = local_src.read_text(encoding="utf-8")
    print("local matches bundle", local_body == body)