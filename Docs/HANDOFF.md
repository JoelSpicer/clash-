# Session Handoff Log

**Last Updated:** 2026-12-18
**Current Branch / Sync Status:** `main` (`a74c2ac` + handoff update).
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Simulation-Powered AI, Class Audio/Arena Hazards & Online Polish Complete (`ALL_ASSETS_CHECKED=180 LOAD_ERRORS=0`, `172 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Scene Smoke, Web Export `WEB_EXPORT_EXIT=0`):**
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
- **Console / Build Errors:** **None** (`ALL_ASSETS_CHECKED=180 LOAD_ERRORS=0`, `CombatRegressionSuite.tscn`: **172 PASSED / 0 FAILED** (1 minor ObjectDB leak warning at exit), `SceneSmokeSuite.tscn`: **60 PASSED / 0 FAILED**, Web Export `EXPORT_EXIT=0`).
- **Windows Desktop Export Blocked by Missing Templates:** `Godot --export-release "Windows Desktop"` exited with `1` because Godot 4.7.2-stable Windows export templates are not installed at:
  - `C:/Users/js24afn/AppData/Roaming/Godot/export_templates/4.7.2.stable/windows_debug_x86_64.exe`
  - `C:/Users/js24afn/AppData/Roaming/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe`
  Install them in Godot Editor via `Editor -> Manage Export Templates` to enable `CLASH.exe` export.

- **Audit 2026-12-14:** Converted string-based `connect()` calls to `signal.connect(callable)` in `BattleUI`, `CombatArena`, `TournamentMap`, `BattleHandController`. Open: duplicate boss modifiers (`IronWall.tres` vs `iron_wall.tres` are different variants, both loaded by directory scan), ~116 bare `print()` calls, oversized scripts.

- **Patient Bide rebalance (2026-12-14):** Bide now caps at +1 (`MAX_BIDE_STACKS = 1` in `CombatEngine.gd` and `GameManager.gd`) and is consumed only by damaging OFFENCE actions (Counter Strike / Elbow Block no longer use it). UI tags/glow, bot logic, `PatientClass.tres` text and Dojo trial text updated; regression suite now 169 tests. Telemetry (400 L1 matches): Patient 74.4% (cap 2) -> 52.9%; others 45-55%. Remaining skew: Patient vs Quick 16%, Patient vs Technical 82%.

- **Parry Total Momentum, AI Fixes & Bide Finalization (2026-12-15):**
  - **AI Bug Fixes (`BotDecisionMaker.gd`, `AIBehavior.gd`):** `_collect_opp_sim_responses()` now multiplies `damage` by effective `repeat_count` hits when ranking opponent responses (fixing the `Roll Punch` lookahead blind spot); `AIBehavior.gd` Bide cap check updated to `< 1`.
  - **Parry Total Momentum (`CombatEngine.gd` + descriptions):** Parry now steals the attacker's total Momentum gain (including all Repeat hits, Opportunity, and Double Momentum mutator) and zeroes the attacker's momentum contribution (`p1_contribution` / `p2_contribution = 0`). Updated `CombatGlossary.gd`, `TrialCatalog.gd`, `TutorialManager.gd`, `TrialManager.gd`, and `MatchTelemetry.gd`.
  - **Patient Bide (`CombatEngine.gd`, `GameManager.gd`, `BattleUI.gd`, `BattleHandController.gd`, `PatientClass.tres`, `TrialCatalog.gd`):** Kept offence-only Bide capped at +1 (`MAX_BIDE_STACKS = 1`, defensive-momentum experiment reverted).
  - **Verified (`172 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Smoke):** Lv.1 Base Classes (400 matches): Heavy **50.0%**, Patient **54.7%**, Quick **45.1%**, Technical **50.0%**; Patient vs Quick improved from **10.0%** to **46.3%** (`Roll Punch` dmg/play dropped from `1.18` to `0.23`), and all Lv.1 head-to-heads sit within **32.7%–67.3%**.

- **Balance Tuning Pass & `HAND_LIMIT = 10` (2026-12-15):**
  - **Hand Limit & Smart Builder (`ClassFactory.gd`, UI text):** Raised `HAND_LIMIT` from `8` to `10` (4 Offence + 4 Defence + 2 flex) and guaranteed a `0-SP` Opener in `_select_smart_hand()`, eliminating culled-hand Struggle (**17–20% → 0.0%** across all classes/levels).
  - **Action Tuning (`Data/Actions/*.tres`, `HeavyClass.tres`, `TechnicalClass.tres`, `TrialCatalog.gd`):**
    - Heavy: `Master Heavy` (`Dmg 5, Mom 2`), `Haymaker` (`Dmg 2, Mom 2`), `Perfect Block` (`Block 4, Create Opening 1`).
    - Technical: `Discombobulate` (`Tiring 2`), `Hand Catch` (`Cost 0`).
    - Nerfs: `Elbow Block` (`Block 1`), `Wind Up` (`Block 1, Opp 2` only), `Master Tech` (`Mom 1` instead of `Opp 1`), `Crushing Block` (`Cost 3`).
  - **Verified (`172 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Smoke):** `ClassBalanceRunner --classes-only` shows `0.0%` Struggle everywhere; Lv.1 culled: Heavy **48.8%**, Patient **53.8%**, Quick **52.5%**, Technical **43.8%** (1 stall/160); Lv.10 full-library: Heavy **42.5%**, Patient **55.0%**, Quick **41.3%**, Technical **42.5%**. `Perfect Block` normalized to **38.9–55.8% WR**, `Haymaker` **52.3–58.2% WR** (28.6% at Lv.6 culled).

- **Distance-Weighted Open Drafting & Guard Break Guarantee (2026-12-15):**
  - **Open Weighted Pool (`ClassFactory.gd`, `RunManager.gd`, `RewardScreen.gd`):** Replaced hard `TREE_CONNECTIONS` frontier locks with BFS distance weighting (`4.0 / 2.5 / 1.5 / 1.0`) across all 39 tree actions (keeping each class's own Super), and added a `>= 1 Guard Break` guarantee in `_select_smart_hand()`.
  - **Verified (`172 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Smoke):** `ClassBalanceRunner --classes-only` cut culled stalls across every leveled tier (Lv.3 `19→13`, Lv.6 `26→19`, Lv.10 `34→24`) and tightened Lv.6–10 culled win rates (`38.8–48.8%` at Lv.6, `37.5–48.8%` at Lv.10). - **Action Overlap & Dead-Trait Cleanup (2026-12-15):**
  - `Haymaker`: `Momentum 2 → 3` (differentiates from `Master Light`).
  - `Retreating Defence`: removed dead `Parry` (`Fall Back 3`), replaced with `Block 1 + Heal 1 + Fall Back 2`.
  - `Create Space` (`push_kick.tres`): added `Dodge 1` (and updated `puzzle_wall_super_unlock` defender to `Breakout`).
  - `Read Offence`: replaced `Dodge 1` with `Block 2` (differentiates from `Slip Behind`).

- **UI Polish, 0-Warning Cleanup & Housekeeping (2026-12-16):**
  - **UI Fixes (`LeagueVictoryScreen.tscn/.gd`, `CarouselHub.gd`):** Made `LeagueVictoryScreen` `StatsSummary` scrollable (`240px`) and tightened layout/button sizing so Continue/Retire/Save buttons always fit on screen; separated `CarouselHub` `help_btn` (`?`) and `_mute_btn` with a `10px` gap.
  - **0 GDScript Warnings & `DebugLog`:** Fixed all unused-variable/parameter, integer-division, signal-shadowing, and `STATIC_CALLED_ON_INSTANCE` warnings across `res://Scripts`, and routed all 90 bare `print()` calls in gameplay/UI/system scripts through `DebugLog.log()`.
  - **Boss Modifiers & Housekeeping:** Removed duplicate `Data/BossModifiers/IronWall.tres`, renamed `CounterMaster.tres` (`Counter Master's Guard` / `THE COUNTER MASTER`) to avoid colliding with `grandmaster.tres`, removed temporary diagnostic files, and added `class_balance_report.json` to `.gitignore`.

- **Preset Rework, Cost-0 Opener Alternatives & Architecture Refactoring (2026-12-17–18):**
  - **Presets & Openers (`Data/Presets/*.tres`, `PresetCharacter.gd`, `ClassFactory.gd`, `master_positioning.tres`, `preparation.tres`):** Replaced the old 14 presets (removing Kaiji, Crash, and Basic Bob) with 8 10-card presets (4 Lv.1 basics: `Rocco Stone`, `Sora Lin`, `Jett Morales`, `Mina Park`; 4 Lv.6 curated `deck_override` builds: `Bastion Vance`, `Vesper Kaine`, `Volt Reyes`, `Cipher Sato`). Added `is_opener = true` to `Master Positioning` (`Recover 1, Heal 1, Fall Back 2`) and `Preparation` (`Recover 1, Opportunity 1, Fall Back 3`).
  - **Core Architecture Decomposition:**
    - `GameManager.gd`: Removed ~644 lines of dead legacy clash helpers and extracted `ArenaCatalog.gd` + `MatchSyncService.gd`.
    - `BattleUI.gd`: Extracted `BattleHoverPreview.gd`, `BattleMomentumTrack.gd`, and `BattleLogPanel.gd`.
    - `CustomFighterBuilder.gd`: Extracted `DeckRecipeCatalog.gd` (6 modernized 10-card recipes with Cost-0 Openers), `CustomFighterCardPool.gd`, and `CustomFighterShareModal.gd`.
    - `CombatEngine.gd` & `BattleEffectsController.gd`: Extracted `CombatEngineStatus.gd`, `CombatEnginePresentation.gd`, `BattleClashAnimator.gd`, and `BattleBannerOverlays.gd`.
    - `CombatRegressionSuite.gd` & Exit Leaks: Split into `CombatTestHarness.gd`, `TestsCombatCore.gd`, `TestsMetaAndEconomy.gd`, `TestsDojoTrials.gd`, and `TestsAIAndReplay.gd`; added `AudioManager._exit_tree()` cleanup eliminating `SceneSmokeSuite` ObjectDB/resource exit leaks.
  - **Balance Telemetry Pass (`BalanceTelemetrySuite`):** Lv.1 Presets: `Rocco 45.0%`, `Sora 56.4%`, `Jett 48.1%`, `Mina 50.6%` (0 Struggle). Tuned `Cipher_Sato_Lv6.tres` (`Grab` → `Master Light`, `Tiring Parry` → `Vital Strike`, `Breakout` → `Basic Light`, `Basic Dodge` → `Perfect Block`), raising `Cipher_Lv6` from `17.6%` to `30.4%` (`Bastion 45.8%`, `Vesper 64.4%`, `Volt 62.0%`, stalemates `36 → 15`, 0 Struggle).
  - **Verified:** **0 GDScript warnings**, `173 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Smoke (0 ObjectDB/resource leaks).

- **Lunch Mega-Project: Juice Pass Part 2, Technical AI Overhaul, Replay/Post-Match Breakdowns, Script Decomposition & Web Export (2026-12-18):**
  - **Phase 1 — Clash Impact & Juice Pass Part 2 (`AudioManager.gd`, `BattleBannerOverlays.gd`, `BattleStageController.gd`, `BattleClashAnimator.gd`):** Added KO slow-mo beat (`Engine.time_scale = 0.28` for `0.24s` real-time + cleanup), Wall Crush edge cracks, Guard Break splitting shield, Dodge whiff slash, foot dust puffs, flank card impact punch (`1.06 -> 0.88`) & losing-card dim, and pre-impact `play_whoosh()` SFX.
  - **Phase 2 — Technical Class & High-Level AI Synergy Overhaul (`BotDecisionMaker.gd`, `AIBehavior.gd`):** Removed Cost-0 block inflation (`Hand Catch` dropped from `1,500+` plays @ `5.6% WR` to `508` @ `8.3% WR` in Tier 3 and `951` @ `16.5% WR` in Tier 4), removed the `damage == 0` penalty for `create_opening` setups (`Grab`), and scaled opening/lookahead weights when a matching `counter_value` payoff exists in deck (`Tech_Lv6` at `30.9% WR`; `Grab`/`Throw` conversion remains a future tuning lever).
  - **Phase 3 — Fight Tape & Post-Match Breakdowns (`FightTapeViewer.gd`, `GameOverScreen.gd`):** Added a clickable **"KEY MOMENTS"** horizontal jump bar (`KO`, `★ KEY TURN`, `SUPER`, `WALL CRUSH`, `GUARD BREAK`, `PARRY`) in `FightTapeViewer` and a **"WHAT DECIDED THIS FIGHT"** Compubox callout in `GameOverScreen`.
  - **Phase 4 — Second-Wave Script Decomposition:** Extracted `BattleStageAtmosphere.gd` (from `BattleStageController.gd`), `BattleOnlineHud.gd` (from `BattleUI.gd`), and `MainMenuClashChoreographer.gd` (from `MainMenu.gd`).
  - **Phase 5 — Web Export & Asset Audit:** Headless Web release export (`../Web Export/index.html`) exited `0`; PowerShell asset integrity scan across `Data/` and `Scenes/` verified `440` `res://` `ext_resource` paths with `0` broken references.
  - **UX Polish & Redundancy Cleanup (`35911c9`, `a74c2ac`):**
    - Gated low-HP vignette/danger pulse to P1 or human P2 (`BattleEffectsController.gd`, `BattleUI.gd`) and removed the redundant `▶ FIGHT REEL` button on `GameOverScreen.gd`.
    - Deleted `Scenes/Mockups/`, `Data/Actions/_Vault/`, `Scripts/Tools/`, `Art/balance_report.*.translation`; retired `HitStopManager` & `VFXManager` autoloads (heal sparkles migrated to `BattleStageAtmosphere.gd`); removed broken `default_bus_layout` UID in `project.godot`; tightened `export_presets.cfg` exclude filters; fixed `GameOverScreen.gd:160` (`not GameManager.p2_is_custom`).
    - Verified: **0 GDScript warnings**, `173 PASSED / 0 FAILED` Regression, `60 PASSED / 0 FAILED` Smoke (0 ObjectDB leaks), and Web Export exit `0`.

## Verification Commands (Godot 4.7.2-stable)
- **Regression suite (173 tests):** `Godot_v4.7.2-stable_win64_console.exe --headless --path . Scenes/Tests/CombatRegressionSuite.tscn -- --quit-after-tests`
- **Live-scene smoke suite (60 checks):** `Godot_v4.7.2-stable_win64_console.exe --headless --path . Scenes/Tests/SceneSmokeSuite.tscn -- --quit-after-tests`
- **Web Export:** `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" "../Web Export/index.html"`
- **Windows Export (once templates installed):** `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "../Windows Export/CLASH.exe"`
