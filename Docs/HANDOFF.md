# Session Handoff Log

**Last Updated:** 2026-12-06
**Current Branch / Sync Status:** `main` @ `ea6fd22` (all work committed locally; **needs `git push`** to sync to `origin/main` before switching PCs; `export_presets.cfg` has local unstaged edits — leave untouched or review before pushing).
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Major Combat, Visual, UI & Balance Milestone Complete (`105 PASSED / 0 FAILED`, `0` Duplicates, `0` Strict-Dominance Pairs):**
  - Shipped **full-body animated fighter sprites** in `CombatArena`, **flank clash card reveals**, **CPU vs CPU Spectate** mode, complete **Feint removal & single-phase rework**, **3-category `CarouselHub`** + **5 restyled legacy menus**, a **1,200-match headless CPU vs CPU Balance Telemetry Suite**, **3 telemetry-driven balance passes**, and **12 role-aligned action renames**.
  - **Important before shipping:** The Web Export (`../Web Export/index.html`) was last built at `5f01323` and **needs a fresh rebuild** to include full-body sprites, CPU vs CPU, Feint removal, restyled menus, balance passes, and action renames.

## Completed Recently (Chronological Highlights through `ea6fd22`)
- [x] **Full Code Audit & Product Polish (`8c2b151`, `e24a490`):**
  - Hardened server-side card validation in `CombatArena`, peer guards in `NetworkManager`, modernized legacy string RPCs, atomic `.tmp` + rename JSON saves, 100% strict static typing across all scripts.
  - Freed `165.9 MB` of unused Art/Audio assets; added PauseMenu audio sliders + `1.0×/1.5×/2.0×` Combat Speed, Active Constraint Strip, archetype card icons, wired `buff.wav`/`clash_win.wav`/`game_start.ogg`, `+6` Equipment, and `+6` Boss Modifiers.
- [x] **3-Category `CarouselHub` & Nav Strip Stability (`5f01323`, `05a370c`):**
  - Reorganized hub into 3 categories (`PLAY` / `DOJO & CODEX` / `META & SETTINGS`) with locked identical stylebox margins/borders across normal/hover/pressed/focus states so the nav strip never shifts size.
- [x] **Full-Body Animated Fighter Sprites in Combat (`1619bce`, `abfb369`):**
  - Built `FighterAnimResolver`, `FighterActor`, `BattleStageController`, and 48 transparent `320×320` key-pose PNGs + 4 `SpriteFrames` `.tres` in `Data/Sprites/` (12 poses per archetype: Heavy, Patient, Quick, Technical).
  - Hid redundant HUD portraits in combat, anchored VFX to live fighter torsos, and moved clash reveal cards to the outer left/right flanks (`22px` margins) so sprite clashes stay 100% unobstructed.
- [x] **CPU vs CPU Spectator Mode (`99d3337`):**
  - Added `CPU vs CPU (Spectate)` option in Quick Match with live bottom Spectator Bar (`SPEED` cycle + mid-match `TAKE OVER P1`).
- [x] **Removed `FEINT_CHECK` Phase Completely (`3379240`):**
  - Removed the two-phase Feint flow across `GameManager`, `CombatArena`, `BattleUI`, `BotDecisionMaker`, and `MatchState`; reworked all 4 former Feint cards (`Read Defence`, `Read Offence`, `Go with the Flow`, `Wind Up`) into clean single-phase Read/Bait actions and updated Dojo Trials + tests.
- [x] **Restyled All 5 Legacy Menus (`38b3951`, `bd6ddb0`, `d0648c1`):**
  - Upgraded `MenuArcade.gd` (The Circuit), `Multi.gd` (Online Multiplayer), `compendium.gd` (Compendium), `ShopTerminal.gd` (Network Terminal), and `MenuSettings.gd` (3 side-by-side cards: `AUDIO`, `VIDEO & GAMEPLAY`, collapsible `DEVELOPER TOOLS`) purely in GDScript to match the `#111111` dark-card UI without editing `.tscn` files.
  - Fixed `Multi.gd` `0×0` anchor collapse inside `CarouselHub` and `MenuArcade.gd` card sizing/overflow.
- [x] **CPU vs CPU Telemetry Balance Passes 1–3 (`45a3bb5`, `582fe00`, `bddfd22`, `c30e95e`):**
  - Added reusable 1,200-match headless simulator: `Scenes/Tests/BalanceTelemetrySuite.tscn` + `Scripts/Tests/BalanceTelemetrySuite.gd` (Tier 1 Lv.1 Base Classes, Tier 2 Lv.1 Presets, Tier 3 Lv.6 Presets, Tier 4 Lv.6 All-4-Classes).
  - Tuned `Discombobulate` (`Cost 0 → 1`), `Weave` (`Dodge 2, FB 0`), `Preparation` (`Fall Back 2 → 3`), `Adept Light` (`Opener, Cost 2, Dmg 2`), `Read Defence` (`Cost 2, Dmg 1, GB, Open 2`), `Read Offence` (`Cost 2, Ddg 1, Open 2, Opp 1`), `Wind Up` (`Cost 2, Blk 1, Dmg 1, Mom 1, Opp 2`), `Quick Dodge` (`Cost 0, Ddg 1, Mom 1`), `Slip Behind` (`Cost 2, Ddg 2, Open 2`), `Advancing Parry` (`Cost 2, Ddg 1, Mom 1, Parry`), `Headbutt` (`Cost 1, Mom 1, Tir 2`), and `AIBalanced.gd` (`opportunity` + `recover_value` scoring).
  - Result: **0 exact duplicates**, **0 strict-dominance pairs** across all 88 actions; Lv.1 presets `42.5%–59.9%`; Lv.6 `Crash` vs `Kaiji` `53.2% vs 46.7%`; zero P1/P2 side bias (`~50/50`).
- [x] **12 Action Renames & Casing Polish (`ea6fd22`):**
  - Renamed 9 role-mismatched actions (`Unassailable Stance → Lead In`, `Untouchable Dodge → Slip & Reverse`, `Master Dodge → Opportunistic Dodge`, `Drop Punch → Cross Counter`, `Active Block → Guarded Parry`, `Uppercut → Drive Forward`, `Knee Crush → Shoulder Charge`, `Pummel → Harass`, `Push Kick → Create Space`) + title-cased 3 (`Wind Up`, `Step Up`, `Parry Follow-Up`).
  - Kept `.tres` filenames/UIDs intact and added `ACTION_NAME_TO_FILE` in `Scripts/ClassFactory.gd` so existing saves & custom fighters stay 100% compatible; synced `ID_TO_NAME_MAP`, Lv.6 presets, `TrialCatalog.gd`, `BalanceTelemetrySuite.gd`, and `CombatRegressionSuite.gd`.

## Known Issues & Blockers
- **Console / Build Errors:** **None** (`0` parse errors, `0` runtime errors on Godot `4.7.2-stable`; `CombatRegressionSuite.tscn` passes **105 PASSED / 0 FAILED** including all 28 Dojo Trials).
  - *Minor headless-only Godot exit note:* Headless `--quit` occasionally logs `WARNING: 1 ObjectDB instance was leaked at exit` — harmless autoload teardown noise, not a gameplay bug.
- **Unpushed Commits:** Local `main` is ahead of `origin/main` — run `git push` from your terminal/Git client before switching PCs.
- **Web Export Out of Date:** `../Web Export/` predates full-body sprites, CPU vs CPU, Feint removal, restyled menus, balance passes, and action renames.

## Exact Next Steps (Resume on Other PC)
1. **Sync Repo:** Pull `main` after pushing from this PC (`git pull origin main`).
2. **Rebuild Web Export:** Export a fresh Godot `4.7.2-stable` Web build to `../Web Export/index.html` and re-zip if uploading to itch.io.
3. **Playtest Recent Changes:** Spot-check the 5 restyled menus (`Circuit`, `Online`, `Compendium`, `Shop`, `Settings`), full-body combat sprites + flank clash reveals, CPU vs CPU Spectate, and the 12 renamed actions in the Editor.
4. **Pick Next Feature (from backlog):**
   - **Full-Body Sprites in Menus** (Quick Match, Circuit, Online, Game Over victory poses).
   - **Boss & Phase II Visual Variants** on `FighterActor` (shader/palette tinting + aura particles for Circuit bosses).
   - **In-Combat 3-Clash Breadcrumb Pill** at top of `CombatArena` for quick opponent habit reading.
   - **Multi-Frame Sprite Cycles & Hitstop** (`idle`, `attack_heavy`, `super`, `ko` 2–3 frame animations).
   - **Tournament Bracket / Custom Cup Mode** or **Online Private Room Codes**.

## Preserved Architectural Constraints
- **Verification Commands (Godot 4.7.2-stable):**
  - Boot check: `Godot_v4.7.2-stable_win64.exe --headless --path . --quit`
  - Regression suite (105 tests): `Godot_v4.7.2-stable_win64.exe --headless --path . Scenes/Tests/CombatRegressionSuite.tscn --quit-after-tests`
  - Balance telemetry (1,200 matches): `Godot_v4.7.2-stable_win64.exe --headless --path . Scenes/Tests/BalanceTelemetrySuite.tscn --quit-after-tests`
- Keep `MenuSettings.gd` Developer Tools accessible (collapsible side drawer, do not hide behind `OS.is_debug_build()`).
- Keep Online Multiplayer (`Multi.gd`) preset-fighters only (no custom fighters).
- Keep `ClassFactory.TREE_CONNECTIONS`, `ID_TO_NAME_MAP`, `ACTION_NAME_TO_FILE`, and `CLASS_ROOT_IDS` in sync for Circuit drafting and save compatibility.
- Maintain strict GDScript 2.0 static typing and preserve all multiplayer RPC signatures.
