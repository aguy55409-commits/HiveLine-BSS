#!/usr/bin/env python3
"""Run full game dump in connected Roblox client (BloxStrike / any place)."""

from __future__ import annotations

import json
import re
import sys
import time
from pathlib import Path

from potassium_call import call

LUA = (Path(__file__).parent / "_dump_game.lua").read_text(encoding="utf-8")
REPO_DUMPS = Path(__file__).resolve().parents[1] / "dumps"

def list_pids() -> list[str]:
    clients = call("list_clients", {})
    return [
        str(c["pid"])
        for c in (clients.get("result", {}).get("structuredContent", {}).get("clients") or [])
    ]


def pull_text_file(pid: str, rel_path: str, max_chars: int = 120_000) -> str | None:
    src = f"""
local read = readfile or (syn and syn.readfile)
if not read then
    print("[HiveLine/dump-pull] no readfile")
    return
end
local p = {json.dumps(rel_path)}
local ok, body = pcall(read, p)
if not ok or type(body) ~= "string" then
    print("[HiveLine/dump-pull] fail " .. p .. " " .. tostring(body))
    return
end
local chunk = 3500
for i = 1, math.min(#body, {max_chars}), chunk do
    print("[HiveLine/dump-pull-chunk]")
    print(body:sub(i, i + chunk - 1))
end
print("[HiveLine/dump-pull] bytes=" .. tostring(#body) .. " path=" .. p)
"""
    r = call("execute_script", {"source": src, "pid": pid})
    cursor = int(r.get("result", {}).get("structuredContent", {}).get("console_cursor") or 0)
    rc = call("read_console", {"pid": pid, "after_cursor": max(0, cursor - 5), "wait_ms": 15000, "limit": 500})
    entries = rc.get("result", {}).get("structuredContent", {}).get("entries") or []
    chunks: list[str] = []
    capture = False
    expect_path = rel_path
    for e in entries:
        t = e.get("text") or ""
        if t == "[HiveLine/dump-pull-chunk]":
            capture = True
            continue
        if t.startswith("[HiveLine/dump-pull] bytes="):
            capture = False
            if expect_path not in t:
                chunks = []
            continue
        if t.startswith("[HiveLine/dump-pull] fail"):
            capture = False
            chunks = []
            continue
        if capture:
            chunks.append(t)
    if not chunks:
        return None
    return "".join(chunks)


PACK_SLUG = {
    "114234929420007": "BloxStrike",
    "16732694052": "Fisch",
}


def main() -> int:
    import argparse

    ap = argparse.ArgumentParser(description="Decompile current place to HiveLine/dumps (Potassium client).")
    ap.add_argument("--pack", help="Repo folder slug (e.g. Fisch, BloxStrike)")
    ap.add_argument("--expect-place", type=int, help="Warn if game.PlaceId does not match")
    args = ap.parse_args()

    pids = list_pids()
    if not pids:
        print("No Potassium client.", file=sys.stderr)
        return 1
    pid = pids[0]
    print(f"Starting game dump on PID {pid} (may take several minutes)...")
    r = call("execute_script", {"source": LUA, "pid": pid})
    cursor = int(r.get("result", {}).get("structuredContent", {}).get("console_cursor") or 0)

    script_root = None
    tree_path = None
    deadline = time.time() + 900
    while time.time() < deadline:
        rc = call(
            "read_console",
            {"pid": pid, "after_cursor": max(0, cursor - 3), "wait_ms": 8000, "limit": 80},
        )
        entries = rc.get("result", {}).get("structuredContent", {}).get("entries") or []
        for e in entries:
            t = e.get("text") or ""
            if "[HiveLine/dump]" in t:
                print(e.get("level"), t[:200])
            m = re.search(r"scripts -> (HiveLine/dumps/scripts/\S+)", t)
            if m:
                script_root = m.group(1)
            m2 = re.search(r"tree -> (HiveLine/dumps/\S+_tree\.txt)", t)
            if m2:
                tree_path = m2.group(1)
            if "DONE ok=" in t:
                deadline = min(deadline, time.time() + 2)
        if script_root and "DONE ok=" in "\n".join((e.get("text") or "") for e in entries[-20:]):
            break
        time.sleep(2)

    if not script_root:
        print("Dump did not report completion — check F9 console.", file=sys.stderr)
        return 2

    REPO_DUMPS.mkdir(parents=True, exist_ok=True)
    place = re.search(r"/(\d+)_", script_root)
    place_id = place.group(1) if place else "unknown"
    if args.expect_place and str(args.expect_place) != place_id:
        print(
            f"Warning: expected PlaceId {args.expect_place} but dump reports {place_id}",
            file=sys.stderr,
        )
    slug = args.pack or PACK_SLUG.get(place_id) or f"Place_{place_id}"
    dest_dir = REPO_DUMPS / f"{slug}_{place_id}"
    dest_dir.mkdir(parents=True, exist_ok=True)

    if tree_path:
        print(f"Pulling tree {tree_path} ...")
        tree_body = pull_text_file(pid, tree_path)
        if tree_body:
            out_tree = dest_dir / Path(tree_path).name
            out_tree.write_text(tree_body, encoding="utf-8")
            print(f"Wrote {out_tree}")

    manifest_rel = f"{script_root}/_manifest.txt"
    print(f"Pulling manifest {manifest_rel} ...")
    manifest_body = pull_text_file(pid, manifest_rel, max_chars=80_000)
    if manifest_body:
        (dest_dir / "_manifest.txt").write_text(manifest_body, encoding="utf-8")
        print(f"Wrote {dest_dir / '_manifest.txt'}")

    meta = {
        "script_root_workspace": script_root,
        "tree_workspace": tree_path,
        "note": "Full decompiled tree is in executor workspace under script_root. Copy folder manually if needed.",
    }
    (dest_dir / "_meta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"\nDump workspace path: {script_root}")
    print(f"Repo snapshot: {dest_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())