"""Emit args JSON for potassium_call.py execute_script (deploy + load HiveLine)."""

from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path

ROOT_NAME = "HiveLine"
HIVELINE_VERSION = "v59"
BSS = Path(__file__).resolve().parents[1]
REL_FILES = [
    "init.lua",
    "Core/Services.lua",
    "Core/Player.lua",
    "Core/ConfigStore.lua",
    "Core/GuiTheme.lua",
    "Config/Default.lua",
    "Game/BeeSwarm.lua",
    "Game/FieldZones.lua",
    "Features/Movement.lua",
    "Features/Collector.lua",
    "Features/RageFarm.lua",
    "Features/PositionGuard.lua",
    "Features/MobKite.lua",
    "Features/TokenHitbox.lua",
    "Features/TokenEsp.lua",
    "Features/TokenBeams.lua",
    "Features/SessionStats.lua",
    "Features/FarmBrain.lua",
    "Features/MobRadar.lua",
    "Features/MobEsp.lua",
    "Features/QoL.lua",
    "Features/AntiAfk.lua",
    "Features/HiveHud.lua",
    "Features/HoneyConvert.lua",
    "Features/PromoCodes.lua",
    "Features/ToolHooks.lua",
    "Features/ZoneFarm.lua",
    "Features/QuestAssist.lua",
    "Game/Quests.lua",
    "Game/FieldFlowers.lua",
    "Game/MonsterInfo.lua",
    "UI/ConfigSection.lua",
    "UI/Linoria.lua",
]


def lua_quote(s: str) -> str:
    return s.replace("\\", "\\\\").replace("]", "\\]")


def sync_entry_version() -> None:
    pass


def main() -> None:
    sync_entry_version()
    entries: list[tuple[str, str]] = []
    for rel in REL_FILES:
        path = BSS / rel.replace("/", "\\") if "\\" not in rel else BSS / rel
        path = BSS / rel
        entries.append((rel.replace("\\", "/"), path.read_text(encoding="utf-8")))

    lines = [
        "-- HiveLine deploy + load (generated)",
        f'getgenv().HIVELINE_VERSION = "{HIVELINE_VERSION}"',
        f'print("[HiveLine] deploying {HIVELINE_VERSION} bundle to {ROOT_NAME}/")',
        f'local ROOT = "{ROOT_NAME}"',
        "local files = {",
    ]
    for rel, content in entries:
        lines.append(f"\t[{json.dumps(rel)}] = [=[\n{content}]=],")
    lines.append("}")
    lines.extend(
        [
            "local function ensure(p)",
            "\tif not isfolder(p) then makefolder(p) end",
            "end",
            "ensure(ROOT)",
            'ensure(ROOT .. "/Core")',
            'ensure(ROOT .. "/Config")',
            'ensure(ROOT .. "/Game")',
            'ensure(ROOT .. "/Features")',
            'ensure(ROOT .. "/UI")',
            "for rel, src in pairs(files) do",
            "\twritefile(ROOT .. '/' .. rel, src)",
            "end",
            f'writefile(ROOT .. "/VERSION.txt", "{HIVELINE_VERSION}")',
            "getgenv().BSS_ROOT = ROOT",
            'local initPath = ROOT .. "/init.lua"',
            "local chunk = loadstring(readfile(initPath), initPath)",
            'if not chunk then error("[HiveLine] compile failed") end',
            "chunk()",
            f'print("[HiveLine] {HIVELINE_VERSION} deployed and loaded from", ROOT)',
        ]
    )
    source = "\n".join(lines)

    tools = Path(__file__).parent
    out = tools / "args_deploy_hiveline.json"
    out.write_text(
        json.dumps({"source": source, "pid": "32552"}, ensure_ascii=False),
        encoding="utf-8",
    )
    loader = BSS / "loader.lua"
    loader.write_text(source, encoding="utf-8")
    (BSS / "VERSION.txt").write_text(HIVELINE_VERSION + "\n", encoding="utf-8")
    manifest = {
        "version": HIVELINE_VERSION,
        "repo": "aguy55409-commits/HiveLine-BSS",
        "branch": "main",
        "files": [rel.replace("\\", "/") for rel, _ in entries],
    }
    (BSS / "deploy_manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n",
        encoding="utf-8",
    )
    print("wrote", out, "bytes", len(source))
    print("wrote", loader, "bytes", len(source))
    print("wrote", BSS / "deploy_manifest.json")


if __name__ == "__main__":
    main()