import json
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
mcp = json.loads((ROOT / ".cursor" / "mcp.json").read_text(encoding="utf-8"))
srv = mcp["mcpServers"]["potassium"]
url = srv["url"]
token = srv["headers"]["Authorization"]

def call(tool: str, arguments: dict) -> dict:
    body = json.dumps(
        {
            "jsonrpc": "2.0",
            "id": 1,
            "method": "tools/call",
            "params": {"name": tool, "arguments": arguments},
        }
    ).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={
            "Authorization": token,
            "Accept": "application/json, text/event-stream",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        raw = resp.read().decode("utf-8", errors="replace")
    return json.loads(raw)


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: potassium_call.py <tool> [args-json-file]")
        return 2
    tool = sys.argv[1]
    args = {}
    if len(sys.argv) > 2:
        args = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    print(json.dumps(call(tool, args), indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())