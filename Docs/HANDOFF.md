# Session Handoff Log

**Last Updated:** 2026-12-10
**Current Branch / Sync Status:** `main` (base `f6dd521` + uncommitted Simulation AI, Class Audio/Arena Hazards & Online Polish milestone).
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Simulation-Powered AI, Class Audio/Arena Hazards & Online Polish Complete (`ALL_ASSETS_CHECKED=180 LOAD_ERRORS=0`, `157 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Scene Smoke, Web Export `WEB_EXPORT_EXIT=0`):**
  - **1-Clash `CombatEngine` Lookahead AI (`BotDecisionMaker.gd`):** Hard, Very Hard, and Boss Phase II AI simulate legal candidate cards against up to 5 (3 in fast-sim) representative opponent responses on cloned `CombatSnapshot`s (`0.65 * avg + 0.35 * worst`) to avoid self-Wall-Crushes and value KOs/momentum swings.
  - **Class Audio Signatures & Visible Arena Hazards (`AudioManager.gd`, `GameManager.gd`, `MenuQuick.gd`, `BattleUI.gd`):** Per-class pitch scaling (`HEAVY 0.82`, `PATIENT 0.94`, `TECHNICAL 1.08`, `QUICK 1.18`) on clash/parry/guard-break SFX; `Arena Hazards` toggle in Quick Match (`quick_match_hazards_enabled`) with dynamic hazard tooltip and live Cyber-Dojo `ArenaHazardBadge` pill in `BattleUI`.
  - **Online Lobby & Sync Polish (`CombatSnapshot.gd`, `GameManager.gd`, `MenuQuick.gd`, `NetworkManager.gd`):** Added `CombatSnapshot.compute_checksum()` verification in `broadcast_state_snapshot()` / `receive_state_snapshot()`, `COPY` room code button + equipped title display in Quick Match Online panel, and disconnect notice RPC before returning remaining player to lobby.
  - **Phase 1 — 55-Card Core Set + `_Vault` (`Data/Actions/_Vault/`, `ClassFactory.gd`, `TrialCatalog.gd`, `Data/Presets/*.tres`, `CustomFighterBuilder.gd`):**
    - Archived 33 redundant stat-rung and near-duplicate `.tres` actions into `Data/Actions/_Vault/` (keeping 55 active Core Actions including `Breakout`, `Redirect`, `Twist Arm`, `Go with the Flow`, and `Drop Kick`).
    - Rebuilt `ClassFactory.ID_TO_NAME_MAP` & `TREE_CONNECTIONS` (39 active skill-tree nodes across 4 class roots), updated 8 affected presets, `Player1.tres`/`Player2.tres`, 6 `DECK_RECIPES`, and affected Dojo Trials/tests.
  - **Phase 2 — `ContentRegistry` & Stable `StringName` IDs (`Scripts/Data/ContentRegistry.gd`, `ActionData.gd`, `CardCollectionStore.gd`, `CustomFighterStore.gd`):**
    - Added `ActionData.get_id() -> StringName` and centralized `ContentRegistry` indexing all active actions, equipment, and sponsors by `StringName` ID with transparent legacy `display_name` fallback.
    - Normalized `CardCollectionStore` (`owned_cards`/`foil_cards`) to canonical IDs (hiding vaulted actions).
  - **Phase 3 — Unified `SaveService` (`Scripts/Meta/SaveService.gd`, all 11 JSON stores + `SaveBackupStore.gd`):**
    - Replaced duplicated `FileAccess`/`DirAccess`/headless boilerplate across all 11 `Scripts/Meta/` JSON stores and `SaveBackupStore` with `SaveService` (atomic `.tmp` + rename on disk, automatic in-memory dictionary backend in headless runs).
  - **Phase 4 — Pure Headless `CombatEngine` (`Scripts/Battle/CombatSnapshot.gd`, `Scripts/Battle/CombatEngine.gd`, `GameManager.gd`):**
    - Extracted clash resolution math out of `GameManager.gd` into pure, autoload-free `CombatEngine.resolve_clash(snapshot, p1_input, p2_input) -> { snapshot, events, ... }`. `GameManager.resolve_clash()` is now a thin adapter that snapshots state, executes `CombatEngine`, applies `next_snapshot`, replays events into existing signals + `FightTapeStore`, and broadcasts multiplayer snapshots.

## Completed Recently (Chronological Highlights)
- [x] **Card Packs, Owned Collection, Dust Crafting, Foils & 5T/8T Economy (`cc1b028`, `0aac01d`, `e13e301`):**
  - `CardCollectionStore.gd` (`user://card_collection.json`) with `5T` Standard / `8T` Offence & Defence packs, `STARTING_FREE_PACKS = 2`, 15-pack Super Pity, 3% Foil sheen (`foil_sheen.gdshader`), Dust crafting, Daily Deals, universal Circuit Token payouts, and Dev Unlock-All toggle.
- [x] **10-Pillar CarouselHub Consolidation (`c3840a5`):**
  - Unified 4-mode Quick Match (`MenuQuick.gd`: P1 vs CPU, CPU vs CPU, Local 2P, Online), Shop & Packs (`MenuShopHub.gd`), Challenges (`MenuChallengesHub.gd`), and Dojo (`MenuDojoHub.gd`).
- [x] **Cyber-Dojo Global Theme & MainMenu Overhaul (`0aac01d`):**
  - `UITheme.gd` (`#090D18` / `#00DCF9` / `#F22E73` / `#FAB81A`), live `MainMenu.gd` hero fighter previews, ambient particles, and Video settings.
- [x] **Release Polish & Save Backups (`bdcc4fe`):**
  - `SaveBackupStore.gd`, trimmed unused assets, Credits/Controls modal, and network handshake hardening.

## Known Issues & Blockers
- **Console / Build Errors:** **None** (`ALL_ASSETS_CHECKED=176 LOAD_ERRORS=0`, `0` warnings, `CombatRegressionSuite.tscn`: **149 PASSED / 0 FAILED**, `SceneSmokeSuite.tscn`: **60 PASSED / 0 FAILED**, Web Export `EXPORT_EXIT=0`).
- **Windows Desktop Export Blocked by Missing Templates:** `Godot --export-release "Windows Desktop"` exited with `1` because Godot 4.7.2-stable Windows export templates are not installed at:
  - `C:/Users/js24afn/AppData/Roaming/Godot/export_templates/4.7.2.stable/windows_debug_x86_64.exe`
  - `C:/Users/js24afn/AppData/Roaming/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe`
  Install them in Godot Editor via `Editor -> Manage Export Templates` to enable `CLASH.exe` export.

## Verification Commands (Godot 4.7.2-stable)
- **Regression suite (149 tests):** `Godot_v4.7.2-stable_win64_console.exe --headless --path . Scenes/Tests/CombatRegressionSuite.tscn -- --quit-after-tests`
- **Live-scene smoke suite (60 checks):** `Godot_v4.7.2-stable_win64_console.exe --headless --path . Scenes/Tests/SceneSmokeSuite.tscn -- --quit-after-tests`
- **Web Export:** `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" "../Web Export/index.html"`
- **Windows Export (once templates installed):** `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "../Windows Export/CLASH.exe"`
