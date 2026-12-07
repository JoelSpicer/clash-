# Session Handoff Log

**Last Updated:** 2026-12-07
**Current Branch / Sync Status:** `main` (base `1eb4c9e` + uncommitted 8-feature polish & Tournament Cup milestone ready to commit & push).
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Full 20-Feature Polish, Mode, VFX, UX & Web Release Milestone Complete (`ALL_ASSETS_CHECKED=146 LOAD_ERRORS=0`, `116 PASSED / 0 FAILED`, `EXPORT_EXIT=0`):**
  - Shipped **Batch 1 (8 features):** Full-body sprites across menus & victory screens, Boss/Rival shader & particle variants, non-`time_scale` Hitstop & impact juice, In-Combat 3-Clash Breadcrumb Pill, Post-Match Key Clash Timeline, 8-Fighter Tournament Cup Mode, Custom Fighter `CLASH1:` Base64 Share Codes, and Online Private Room Codes + 20s Turn Timer + Best-of-3 Rematch.
  - Shipped **Batch 2 (12 features):** Per-arena ambient atmosphere (Dojo petals, Ring spotlights + crowd flash, Street rain + neon), Low-HP Clutch vignette & Super Art Cut-In banner, directional Hit-Sparks / Parry Hex Burst / Guard Break Shatter / Wall Crush Shockwave VFX, Fighter Class Mastery ranks + 6 new Titles (`Iron Wall`, `Parry Savant`, `Lightning Fist`, `Grand Tactician`, `Cup Champion`, `Boss Slayer`), Endless **Boss Rush** mode (`MenuBossRush.tscn` + `BossRushStore.gd`), Custom Builder **Sparring Dummy** (`TEST IN ARENA`), Live **Deck Archetype & Curve Meter** (`DeckStatsBar.gd`), clickable **Clash Rule Breakdown** in Breadcrumb & Key Clashes, **Keyboard Hotkeys** (`1–8`, `Q/E`, `R/T`, `Space/Enter`), **Head-to-Head Rivalry Ledger** in `MenuProfile`, **Exportable `TAPE1:` Fight Tape Share Codes**, and **First-Launch Onboarding + Hub Audio Mute Toggle + Web dark canvas polish**.
  - **Fresh Web Export Built:** `../Web Export/index.html` rebuilt cleanly (`EXPORT_EXIT=0`) with every feature included.

## Completed Recently (Chronological Highlights)
- [x] **12-Feature VFX, Boss Rush, Coaching, Replay & Web Release Pass (Working Tree on `main`):**
  - **Arena Atmosphere & Hit-Spark/Clash VFX (`BattleStageController.gd`):** Dojo sakura petals, Ring overhead spotlights + heavy-hit crowd flash, Street rain + neon rims; directional hit sparks, Parry golden hex burst, Guard Break shatter burst, and Wall Crush shockwave.
  - **Low-HP Clutch Vignette & Super Cut-In (`BattleEffectsController.gd`, `BattleUI.gd`):** Pulsing crimson clutch vignette + danger audio at `≤2 HP`, and 0.42s diagonal `★ SUPER ART ★` cut-in banner with speed lines.
  - **Fighter Mastery & Titles (`AchievementCatalog.gd`, `AchievementManager.gd`, `MenuProfile.gd`, `Multi.gd`):** Expanded to 24 achievements with per-class mastery ranks (`UNRANKED`→`GRANDMASTER`), 6 new titles, and equipped title badge in Online Lobby.
  - **Endless Boss Rush Mode (`BossRushStore.gd`, `MenuBossRush.tscn`, `MenuBossRush.gd`, `CarouselHub.gd`, `GameOverScreen.gd`):** Escalating 12-Boss queue with `+2 HP` recovery + 3-pick Gear/Heal pitstop rewards and persistent best streak (`user://boss_rush.json`).
  - **Builder Sparring Dummy & Deck Archetype Meter (`DeckStatsBar.gd`, `CustomFighterBuilder.gd`, `DeckEditScreen.gd`, `pausemenu.gd`):** 1-click `TEST IN ARENA` with instant draft restore + live Offence/Defence/Avg SP/Opener/GB/Parry archetype strip.
  - **Interactive Clash Rule Breakdown & Combat Hotkeys (`MatchTelemetry.gd`, `BattleUI.gd`, `GameOverScreen.gd`, `BattleHandController.gd`):** Clickable rule explanations on Breadcrumb & Key Clashes + `1–8` / `Q` / `E` / `R` / `T` / `Space` combat hotkeys.
  - **Rivalry Ledger & `TAPE1:` Replay Share Codes (`FightTapeStore.gd`, `FightTapeViewer.gd`, `MenuProfile.gd`):** Head-to-head W/L rivalry table + Base64 `TAPE1:` copy/paste replay sharing.
  - **Web Release Polish (`CarouselHub.gd`, `export_presets.cfg`):** First-launch Dojo Basics vs Jump In prompt, top-bar `AUDIO: ON/OFF` mute toggle, and dark Web canvas styling.
  - **Regression Tests:** Expanded `CombatRegressionSuite.gd` to **`116 PASSED / 0 FAILED`**.
- [x] **8-Feature Visual, Tournament Cup & Online Upgrade Pass (Working Tree on `main`):**
  - **Full-Body Sprites in Menus & Victory Screens:** Added `Scripts/UI/FighterSpritePreview.gd` (live `AnimatedSprite2D` + idle/buff/ko poses + optional Boss aura + portrait fallback) and wired it into `MenuQuick`, `MenuArcade`, `Multi`, `VsScreen`, `GameOverScreen`, and `LeagueVictoryScreen`.
  - **Boss & Rival Visual Variants:** Added `Data/Shaders/fighter_aura.gdshader` (WebGL-safe rim glow + tint + animated pulse) and `FighterActor.resolve_variant_accent()` + `CPUParticles2D` aura wisps + Phase II surge for all 12 Boss modifiers and Rival matches.
  - **Hitstop & Impact Freeze Polish:** Added `FighterActor.apply_hitstop()` / `BattleStageController.trigger_hitstop()` (non-`time_scale`) on heavy hits (`≥3` dmg), Guard Breaks, Parries, and Wall Crushes, plus anticipation, squash/stretch, and KO bounce juice.
  - **In-Combat 3-Clash Breadcrumb Pill:** Added compact `ClashBreadcrumbPill` below MomentumTracker in `BattleUI.gd` showing the last 3 clashes.
  - **Post-Match "Key Clash" Timeline:** Extended `MatchTelemetry.gd` with per-clash swing tracking & `format_timeline_bbcode()`; added 1-line `★ Key Clash` highlight + `KEY CLASHES` modal beside `VIEW LOG` and `FIGHT TAPE` in `GameOverScreen.gd`.
  - **8-Fighter Tournament Cup Mode:** Created `Scripts/Meta/CupBracketStore.gd`, `Scenes/MenuCup.tscn`, and `Scripts/MenuCup.gd` (Premade/Custom 8-seed setup, Human/CPU toggles, Play / Spectate / Fast-Sim / Fast-Sim-to-Human, Champion pedestal); wired into `CarouselHub` (`PLAY` category), `RunManager`, `CombatArena`, and `GameOverScreen`.
  - **Custom Fighter Share Codes:** Added `CLASH1:` Base64 encode/decode with legal card-pool validation & Point-Buy clamping in `CustomFighterStore.gd`, plus Copy/Import modal in `CustomFighterBuilder.gd`.
  - **Online Private Room Codes, 20s Turn Timer & Best-of-3 Rematch:** Extended `NetworkManager.gd` (preserving all existing RPC signatures), `Multi.gd`, `CombatArena.gd`, `BattleUI.gd`, and `GameOverScreen.gd`.
  - **Regression Tests:** Expanded `CombatRegressionSuite.gd` from `105` → `110` tests (`110 PASSED / 0 FAILED`).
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
- **Console / Build Errors:** **None** (`ALL_ASSETS_CHECKED=146 LOAD_ERRORS=0`, `0` parse/runtime errors on Godot `4.7.2-stable`; `CombatRegressionSuite.tscn` passes **116 PASSED / 0 FAILED** including all 28 Dojo Trials; Web Export `EXPORT_EXIT=0`).
  - *Minor headless-only Godot exit note:* Headless `--quit` occasionally logs `WARNING: 1 ObjectDB instance was leaked at exit` — harmless autoload teardown noise, not a gameplay bug.
- **Uncommitted Work:** The full 20-feature milestone is ready to commit and push to `origin/main`.

## Exact Next Steps (Resume on Other PC)
1. **Commit & Sync Repo:** Commit the 8-feature milestone on `main` and `git push` (then `git pull origin main` on the other PC).
2. **Interactive Playtest:** Spot-check in Godot Editor / Web Export:
   - Full-body sprites in Quick Match, Circuit, Online, VS Screen, Game Over, and League Victory.
   - Tournament Cup (`PLAY` → `TOURNAMENT CUP`): 8-seed setup, Play/Spectate/Fast-Sim, Champion pedestal.
   - Custom Fighter Builder: Copy & Import `CLASH1:` share code.
   - Boss/Rival shader rim aura + Hitstop freeze on Heavy/Parry/Guard Break/Wall Crush + 3-Clash Breadcrumb + `KEY CLASHES` modal.
   - Online Lobby: 4-char Room Code, 20s Turn Timer, Best-of-3 rematch flow.
3. **Optional Next Backlog Items:**
   - **#7 Daily Circuit Challenge** (1-attempt daily seeded ladder with curated mutators) — skipped by choice in this pass.
   - **#8 League 2+ Arena Hazards** (optional stage modifiers on higher Circuit leagues) — skipped by choice in this pass.
   - **Re-zip Web Export** (`../Web Export/`) for itch.io upload after playtesting.

## Preserved Architectural Constraints
- **Verification Commands (Godot 4.7.2-stable):**
  - Boot check: `Godot_v4.7.2-stable_win64.exe --headless --path . --quit`
  - Regression suite (116 tests): `Godot_v4.7.2-stable_win64.exe --headless --path . Scenes/Tests/CombatRegressionSuite.tscn -- --quit-after-tests`
  - Balance telemetry (1,200 matches): `Godot_v4.7.2-stable_win64.exe --headless --path . Scenes/Tests/BalanceTelemetrySuite.tscn -- --quit-after-tests`
- Keep `MenuSettings.gd` Developer Tools accessible (collapsible side drawer, do not hide behind `OS.is_debug_build()`).
- Keep Online Multiplayer (`Multi.gd`) preset-fighters only (no custom fighters).
- Keep `ClassFactory.TREE_CONNECTIONS`, `ID_TO_NAME_MAP`, `ACTION_NAME_TO_FILE`, and `CLASS_ROOT_IDS` in sync for Circuit drafting and save compatibility.
- Maintain strict GDScript 2.0 static typing and preserve all multiplayer RPC signatures.
