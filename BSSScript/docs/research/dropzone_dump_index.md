# DROPZONE dump — Remotes / SSS / RS

Live client dump · place `116409709288055` · GameId `10769850944` · PID `16160`

| File | Contents | Lines |
|------|----------|-------|
| [dropzone_remotes.txt](dropzone_remotes.txt) | All RemoteEvent / RemoteFunction / UnreliableRemoteEvent full paths | 121 (120 remotes + count) |
| [dropzone_sss_tree.txt](dropzone_sss_tree.txt) | `ServerScriptService` tree (client-visible Modules) | 420 |
| [dropzone_rs_tree.txt](dropzone_rs_tree.txt) | `ReplicatedStorage` tree (depth ≤5) | 4001 |

## Notes

- Remotes live under `ReplicatedStorage.RELOCATED_MODULES.Utilities.Net.Remotes.*` (plus 2 module-loader remotes).
- SSS is **not empty** on this client — exposes `ServerScriptService.Modules.Systems...` ModuleScripts (economy/cosmetics/etc.). Treat as whatever the game chose to replicate; do not assume full server authority scripts.
- RS top-level: `Packages`, `Shared`, `UITemplates`, `RELOCATED_MODULES`, `Assets`, `MatchInfo`, `DeathmatchInfo`, …
