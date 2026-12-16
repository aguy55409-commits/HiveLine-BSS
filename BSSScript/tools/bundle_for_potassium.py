"""Emit args JSON for potassium_call.py execute_script (deploy + load HiveLine)."""

from __future__ import annotations

import json
from pathlib import Path

ROOT_NAME = "HiveLine"
HIVELINE_VERSION = "v139"
BSS = Path(__file__).resolve().parents[1]
REL_FILES = [
    "init.lua",
    "Shared/KillPrevious.lua",
    "Games/Registry.lua",
    "Games/BSS/init.lua",
    "Games/BloxStrike/init.lua",
    "Games/BloxStrike/Config/Default.lua",
    "Games/BloxStrike/Core/TeamCheck.lua",
    "Games/BloxStrike/Core/CharacterUtil.lua",
    "Games/BloxStrike/Core/AimSolve.lua",
    "Games/BloxStrike/Core/Visibility.lua",
    "Games/BloxStrike/Core/TargetSelect.lua",
    "Games/BloxStrike/Core/AimUtil.lua",
    "Games/BloxStrike/Core/RageCamera.lua",
    "Games/BloxStrike/Core/CombatInput.lua",
    "Games/BloxStrike/Core/InputAssist.lua",
    "Games/BloxStrike/Game/BloxStrikeApi.lua",
    "Games/BloxStrike/Features/CombatHooks.lua",
    "Games/BloxStrike/Features/Chams.lua",
    "Games/BloxStrike/Features/Ragebot.lua",
    "Games/BloxStrike/Features/AntiAim.lua",
    "Games/BloxStrike/UI/App.lua",
    "Games/Fisch/init.lua",
    "Games/Fisch/Config/Default.lua",
    "Games/Fisch/Game/FischApi.lua",
    "Games/Fisch/Data/Teleports.lua",
    "Games/Fisch/Features/AutoFish.lua",
    "Games/Fisch/Features/AutoSell.lua",
    "Games/Fisch/Features/Travel.lua",
    "Games/Fisch/Features/QuestAssist.lua",
    "Games/Fisch/UI/App.lua",
    "Games/Dropzone/init.lua",
    "Games/Dropzone/Config/Default.lua",
    "Games/Dropzone/Core/DrawingUtil.lua",
    "Games/Dropzone/Core/FovRing.lua",
    "Games/Dropzone/Game/DropzoneApi.lua",
    "Games/Dropzone/Game/Ballistics.lua",
    "Games/Dropzone/Features/LootEsp.lua",
    "Games/Dropzone/Features/PlayerEsp.lua",
    "Games/Dropzone/Features/CombatFeed.lua",
    "Games/Dropzone/Features/CombatAssist.lua",
    "Games/Dropzone/Features/ViewmodelChanger.lua",
    "Games/Dropzone/Features/Lunge.lua",
    "Games/Dropzone/UI/App.lua",
    "Core/Services.lua",
    "Core/Player.lua",
    "Core/ConfigStore.lua",
    "Core/RouteStore.lua",
    "Core/HomeStore.lua",
    "Config/Default.lua",
    "Game/BeeSwarm.lua",
    "Game/FieldZones.lua",
    "Game/FieldFlowers.lua",
    "Features/Movement.lua",
    "Features/ToolHooks.lua",
    "Features/PathWalk.lua",
    "Features/TokenFarm.lua",
    "Features/ZoneFarm.lua",
    "Features/HoneyConvert.lua",
    "Features/AntiAfk.lua",
    "Features/RouteRecorder.lua",
    "Features/RouteVisual.lua",
    "UI/ConfigSection.lua",
    "UI/KontraVapeV3.lua",
    "UI/App.lua",
]


def main() -> None:
    entries: list[tuple[str, str]] = []
    for rel in REL_FILES:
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
            "for path, src in pairs(files) do",
            "\tlocal parts = {}",
            '\tfor seg in string.gmatch(path, "[^/]+") do',
            "\t\tparts[#parts + 1] = seg",
            "\tend",
            "\tfor i = 1, #parts - 1 do",
            '\t\tensure(ROOT .. "/" .. table.concat(parts, "/", 1, i))',
            "\tend",
            '\tlocal full = ROOT .. "/" .. path',
            "\twritefile(full, src)",
            "\tprint(\"[HiveLine] wrote\", full)",
            "end",
            'writefile(ROOT .. "/VERSION.txt", "' + HIVELINE_VERSION + '")',
            "getgenv().BSS_ROOT = ROOT",
            'local chunk = loadstring(files["init.lua"], ROOT .. "/init.lua")',
            "if chunk then",
            "    local ok, err = pcall(chunk)",
            "    if not ok then",
            '        warn("[HiveLine] init failed:", err)',
            "    end",
            "end",
        ]
    )
    source = "\n".join(lines)
    tools = Path(__file__).parent
    out = tools / "args_deploy_hiveline.json"
    out.write_text(
        json.dumps({"source": source, "pid": "19980"}, ensure_ascii=False),
        encoding="utf-8",
    )
    (BSS / "loader.lua").write_text(source, encoding="utf-8")
    (BSS / "VERSION.txt").write_text(HIVELINE_VERSION + "\n", encoding="utf-8")
    manifest = {
        "version": HIVELINE_VERSION,
        "files": [rel for rel, _ in entries],
        "places": {
            "1537690962": "BSS",
            "97410220632721": "Dropzone",
        },
    }
    (BSS / "deploy_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print("wrote", out, "bytes", len(source))


if __name__ == "__main__":
    main()
