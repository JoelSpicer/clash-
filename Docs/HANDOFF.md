# Session Handoff Log

**Last Updated:** 2026-12-09
**Current Branch / Sync Status:** `main` (base `e13e301` + uncommitted Battle HUD/VFX, Bounties, Deck Recipes, Collection Milestones UI & 3-Turn FTUE milestone).
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Cyber-Dojo Battle HUD/VFX, Progression, FTUE & Release-Prep Milestone Complete (`ALL_ASSETS_CHECKED=176 LOAD_ERRORS=0`, `149 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Scene Smoke, Web Export `EXPORT_EXIT=0`):**
  - **Battle HUD & Combat VFX Cyber-Dojo Pass (`UITheme.gd`, `BattleUI.gd`, `PlayerHud.gd`, `BattleEffectsController.gd`, `BattleTooltipController.gd`, `BattleInspectPanel.gd`, `CardButton.gd`, `BattleHandController.gd`, `VFXManager.gd`, `BattleStageController.gd`):**
    - Unified all Battle HUD panels (`SpectatorBar`, `ActiveConstraintStrip`, `ClashBreadcrumbPill`, `ClashRuleExplainPanel`, `OnlineTurnTimerPanel`, `PlayerHud` combo/status pills, `CardButton` neon glow & `CostPanel`, `BattleHandController` tabs/passive toggles, `BattleTooltipController` badges, `BattleInspectPanel` traits banner) onto `UITheme` (`make_panel_style`, `make_button_style`, `make_pill_style`).
    - Upgraded Momentum track with Cyber-Dojo cyan/crimson slots and glowing active slot, fixed `show_clash_outcome_banner()` to honor its `accent` parameter, deduplicated double Super Cut-In playback, added additive `CanvasItemMaterial` + Cyber-Dojo tints + full particle warmup in `VFXManager.gd`, and added Dodge dash sparks in `BattleStageController.gd`.
  - **Daily & Weekly Bounties (`BountyStore.gd`, `MenuBounties.gd`, `MenuChallengesHub.gd`, `MatchTelemetry.gd`, `SaveBackupStore.gd`):**
    - Deterministic UTC date/week seeded **3 Daily (`2T`–`3T`) + 2 Weekly (`5T`–`6T`)** bounties stored in `user://bounties.json`, automatically updated post-match via `MatchTelemetry._on_game_over()`, with a `BOUNTIES` tab + claimable badge inside `MenuChallengesHub`.
  - **Deck Recipes & Crafting (`CustomFighterBuilder.gd`):**
    - Added 6 curated 8-card `DECK_RECIPES` with `evaluate_recipe()` ownership/dust breakdown (`Owned X/8 · Y missing (Z Dust)`), `APPLY OWNED`, and `CRAFT MISSING` buttons.
  - **Collection & Foil Milestones UI (`MenuProfile.gd`, `compendium.gd`):**
    - Added Tab 6 (`Collection`, hotkey `6`) in `MenuProfile.gd` showing Set Completion %, Foil count, Dust, Free Packs, and all 6 `CardCollectionStore.MILESTONES` progress cards; added compact Set & Foil progress strip in `compendium.gd`.
  - **3-Turn Interactive First Clash FTUE (`TutorialManager.gd`, `TutorialLayer.gd`):**
    - Streamlined `SCRIPTS["begin"]` into a crisp 3-turn Dojo clash (Priority/Momentum, Block/SP Recovery, Guard Break Finisher) awarding `+1 Free Standard Pack` once upon completion (skipped if the player uses `Skip Tutorial [Esc]`).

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
