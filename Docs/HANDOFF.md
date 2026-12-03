# Session Handoff Log

**Last Updated:** 2026-12-03
**Current Branch / Sync Status:** `main` (Game-Feel & VsScreen Redo + Equipment/Sponsor Overhaul + Fight Tape + Iron Gauntlet + Seeded Daily Challenge committed locally; fresh Web Export built)
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Full Content, Balance, Game-Feel & UI Expansion Complete (`99 PASSED / 0 FAILED`):**
  - Completed full 88-card audit (`0` clones, `0` strict-dominance pairs), Tier 1–3 mechanical polish, Patient Bide rework, Equipment & Sponsor sim-driven rebalance, Monochrome UI unification, 11-item Game-Feel & full `VsScreen` redo, **Fight Tape** replay viewer, **Iron Gauntlet** endless survival mode, and **Seeded Daily Challenge** 5-bout mutator ladder — all verified with `99/99` passing regression tests and a fresh Web Export.

## Completed Recently
- [x] **Core Rules & Combat Sync (`d1284da`):**
  - Removed passive Defence `+1 SP` recovery on Defence actions that deal `Damage > 0` (`GameManager.gd`, `BattleUI.gd` live hover previews, `CombatGlossary.gd`, and all 4 `AIBehavior` scripts).
  - Latched Super availability for the rest of combat once a fighter reaches the opponent's Wall (`MatchState.gd` `p1_super_unlocked`/`p2_super_unlocked` with full multiplayer `to_dict`/`from_dict` sync, `GameManager.gd` `"SUPER UNLOCKED!"` callout, `CombatRules.gd`, `CombatGlossary.gd`).
  - Removed the unused tabletop `sweep` trait across `ActionData.gd`, `CombatRules.gd`, `GameManager.gd`, `BattleTooltipController.gd`, `CombatGlossary.gd`, `ActionImporter.gd`, and all 5 former `Sweep` cards.
- [x] **24 Action Rebalances (`Data/Actions/*.tres`) — Now `0` Exact Clones & `0` Strict-Dominance Pairs (down from `24 → 12 → 0`):**
  - Top win-rate outliers tamed (max non-Super deck WR dropped `81.6% → 60.0%`): `slapping_parry`, `drop_punch`, `crushing_block`, `drop_kick`, `perfect_strike`.
  - Clone & former `Sweep` reworks: `master_parry` (differentiated from `tiring_parry`), `leg_sweep`, `retreating_defence`, `master_block`, `master_dodge`, `master_heavy`.
  - All 4 Class Supers rebalanced & verified firing (`19 → 42` plays): `final_strike`, `overwhelming_aura`, `vital_point_assault`, `ultimate_barrage`.
  - Remaining 12 strict-dominance pairs eliminated: `active_block`, `adept_parry` (`Fall Back 0`), `basic_dodge` (`C1, Dodge 2, FB 1`), `100_hand_slap` (`Mom 0`), `push` (`+Opener`), `precise_strike` (`+Opener`), `throw` (`Dmg 4`), `vital_strike` (`Dmg 3`), `unassailable_stance` (`C0, Opener`).
- [x] **AI Fixes & Circuit Pacing (`d1284da`):**
  - Fixed inverted `opening_stat` check in `AIAggressive.gd`, `AIBalanced.gd`, `AIDefensive.gd`, `AITrickster.gd` (AI `Counter` play-when-legal jumped `23.7% → 61.5%`).
  - Added `_is_noop_offence()` 0-SP `Struggle` escape in `BotDecisionMaker.gd` so bots never soft-lock on `Unassailable Stance` (cut action-sim stalls `-32%`, `Unassailable Stance` WR `23.2% → 44.7%`).
  - Tuned Circuit Mid-League Mini-Bosses in `RunManager.gd` (`fight_level + 1 → fight_level` + 1 Boss Mod) and `BossBalanceRunner.gd` (`mid_boss_lv5_vs_lv5`); average Mid-Boss player WR improved `27.5% → 36.7%`.
- [x] **Tier 3 Mechanical Polish (`Multi`, `Counter`, `Injured`):**
  - **Defence `Multi` & `One Two` Opener:** Updated `GameManager.gd` (`_handle_locks`) so any active `Multi` action (including Defence `Parry Follow up`) locks the opponent into repeating their action (`winner_id` breaks ties if both sides activate `Multi`). Set `is_opener = true` on `Data/Actions/one_two.tres` and updated `CombatGlossary.gd`.
  - **Relaxed `Counter` Opening Threshold:** Updated `CombatRules.gd` (`evaluate_card_legality`), all 4 `AI*.gd` scoring scripts, `CombatGlossary.gd`, and `CombatRegressionSuite.gd` so any active Opening (`opening_stat >= 1`) unlocks all `Counter` cards while preserving the hard Opening requirement.
  - **Narrowed `Injured` Cleanse:** Removed `recover_value > 0` from curing `Injured` in `GameManager.gd` (`_apply_phase_1_self_effects`), so `Injured` is now cured by `Heal` or `Fall Back` only (stopping `Basic Block` from passively stripping it for `0 SP`, matching `TrialCatalog.gd` and `CombatGlossary.gd`).
- [x] **Feint & High-Cost Dodge Polish:**
  - Lowered Feint base costs by 1 SP (`read_defence.tres` Cost `2 → 1`, `read_offence.tres` Cost `2 → 1`, `go_with_the_flow.tres` Cost `3 → 2`; `wind_up.tres` kept at Cost 3) and synced `puzzle_feint_cure_injury` hint text in `TrialCatalog.gd`.
  - Tuned the 3 underplayed high-cost Dodge cards while preserving 0 strict-dominance pairs: `evading_dance.tres` (Cost `3 → 2`, Mom `1 → 2`, Dodge 2), `adept_dodge.tres` (Cost `3 → 2`, Dodge 3), `drop_prone.tres` (Cost `4 → 3`, Dodge 4, `+Fall Back 1`).
- [x] **8-Card Balance Polish & Patient Bide Rework:**
  - **Bot Hand Culling & Counter Draft (`ClassFactory.gd`):** Updated `can_draft_action()` to `max_opening > 0` and upgraded `_select_smart_hand()` to guarantee a 0-SP SP-recovering Defence card and ≥ 2 damaging Offence cards (cutting high-level stalls and fixing Patient's Lv.6–10 collapse).
  - **Class & Boss Tuning:** Heavy base HP `5 → 6` (`HeavyClass.tres`), Technical's `Discombobulate` Cost `1 → 0` (`discombobulate.tres`, `TechnicalClass.tres` — cut Technical Struggle `28.7% → 7.7%` at Lv.10 while preserving `0` clones / `0` strict-dominance pairs), and Juggernaut Boss Mod `starting_barrier` `3 → 2` (`juggernaut.tres` — Mid-Boss `25% → 32.5%`, Finals L1 `30% → 37.5%`).
  - **Patient `Bide` Rework:** Reworked Bide so taking `0` combat damage while defending stacks `+1 Damage` (up to `+3` stacks), consumed on the next damaging action (`CharacterData.gd`, `GameManager.gd` with multiplayer snapshot sync `p1_bide_stacks`/`p2_bide_stacks`, `BattleUI.gd`, `PlayerHud.gd`, `AIDefensive.gd`, `PatientClass.tres`, `TrialManager.gd`, `TrialCatalog.gd`, `CombatRegressionSuite.gd`). Patient Lv.6/Lv.10 WR jumped to `35.0%` / `38.3%` while Lv.1 balanced cleanly (`41.7%–56.7%` across all 4 classes).
- [x] **Monochrome UI Unification (`DarkTheme.tres` across the board):**
  - Replaced hardcoded navy/slate/gold/green/red panel backgrounds, borders, and button overrides with `DarkTheme.tres` monochrome (`#111111` charcoal, `#444444`–`#ffffff` grey/white borders, 4px corners, standard `DarkTheme` buttons) across all 8 newer UI surfaces: `MenuDojoTrials.gd`, `MenuProfile.gd`, `CustomFighterBuilder.gd`, `TrialOverlay.gd`, `AchievementManager.gd`, `BattleEffectsController.gd`, `CarouselHub.gd`, and `BattleInspectPanel.gd`.
- [x] **Web Export & Case-Sensitivity Fix (`9b218e7`):**
  - Fixed `res://Art/Portraits/patient.png` → `Patient.png` casing in `PatientClass.tres` and `TrialManager.gd` for case-sensitive Web/Linux exports.
  - Exported fresh Godot `4.7.2-stable` Web release build to `../Web Export/index.html` (`0` warnings/errors).
- [x] **Game-Feel Polish & Full `VsScreen` Redo (`00c2e60`):**
  - Portrait lunge/knockback/flash/Dodge/Parry choreography, white Ghost HP flash trail, live HUD combo counter badge (`2 HIT!`), Wall Danger momentum pulse, clash anticipation wind-up + scaled impact hitstop, organic SFX pitch variation & multi-hit combo pitch climb, staggered card entry, centered lock-reason pill callout + reject shake, monochrome `RewardScreen` deal-in/hover lift, `GameOverScreen` monochrome entrance, tactile `SoundButton` press spring, `CustomFighterBuilder` responsive fit, and fixed-anchor zero-jitter monochrome `VsScreen` with click/Space skip.
- [x] **Equipment & Sponsor Sim-Driven Balance Overhaul (`4517b07`):**
  - Tuned 8 Equipment items (`SpikedJacket`, `WeightedKnuckles`, `SpikedWraps`, `BoxingTape`, `EnergyDrink`, `BodyArmour`, `ScouterImplant`, `Adrenaline`) and 4 Sponsors (`ApexGenetics`, `HorizonTech`, `NeonMediaGroup`, `VanguardLogistics`).
  - Verified with `EquipmentBalanceRunner` (Lv.1 tightened `50–75% → 45.0–66.3%`; Lv.6 `BoxingTape 38.8% → 52.5%`, `EnergyDrink 37.5% → 45.0%`) and `SponsorBalanceRunner` (Lv.1 tightened `45–82.5% → 40.0–70.0%`, `HorizonTech` smoothed to `55.0%` at Lv.1 & Lv.6).
- [x] **Fight Tape Replay Recorder & Viewer (`4517b07`):**
  - Added `Scripts/Meta/FightTapeStore.gd` (rolling 5-match JSON history `user://fight_tapes.json`, automatic Turning Point clash detection) and `Scripts/UI/FightTapeViewer.gd` (monochrome clash-by-clash scrubber with HP/SP/momentum timeline). Wired into `GameManager.gd`, `GameOverScreen.gd` (`FIGHT TAPE` button), and `MenuProfile.gd` (`Fight Tapes` 4th tab).
- [x] **Iron Gauntlet Endless Survival Mode:**
  - Added `Scripts/Meta/GauntletStore.gd`, `Scripts/MenuGauntlet.gd`, `Scenes/MenuGauntlet.tscn` (escalating Lv.1+ 8-card survival, Boss Mod every 3rd bout, double Boss Mod from Bout 9+, between-bout Pitstop for Heal / +Max HP / +Max SP / Card Draft-Swap, persistent Best Streak in `user://gauntlet_save.json`). Wired into `RunManager.gd`, `GameOverScreen.gd`, `CarouselHub.gd`, and `MenuProfile.gd`.
- [x] **Seeded Daily Challenge Ladder:**
  - Added `Scripts/Meta/DailyChallengeStore.gd`, `Scripts/MenuDailyChallenge.gd`, `Scenes/MenuDailyChallenge.tscn` (deterministic `YYYY-MM-DD` FNV-1a seeded 5-bout ladder + 5 isolated global mutators: `GLASS_CANNON`, `WALL_CRUSH_FRENZY`, `STAMINA_SURGE`, `DOUBLE_MOMENTUM`, `IRON_DEFENCE`; `+25T` first-clear reward & Daily Streak in `user://daily_challenge.json`). Wired into `RunManager.gd`, `GameManager.gd`, `GameOverScreen.gd`, `CarouselHub.gd`, and `MenuProfile.gd`.
- [x] **Full Presentation Overhaul (In-Battle Cinematics, Map, Hub, Transitions, Cards & Compendium):**
  - **In-Battle Cinematics (`BattleEffectsController.gd`, `BattleUI.gd`):** Match-start `"CLASH!"` monochrome banner sweep, dramatic **Super Art Cut-In** strip (portrait + Super name + hitstop/shake) before Super clashes, and bold `"K.O.!"` / `"SUPER FINISH!"` freeze-frame slash banner.
  - **Tournament Map (`TournamentMap.gd`, `MapNode.gd`):** Added monochrome top Run Status Bar (HP/SP/League/Node/Sponsor/Equipment/Tokens), two-tone progress connector lines (bright white completed vs dark-grey upcoming), and centered pulsing monochrome active/boss/rival nodes.
  - **Transitions & Carousel Hub (`SceneLoader.gd`, `CarouselHub.gd`):** Replaced plain fade with a crisp monochrome horizontal shutter wipe (with 4px white leading edge) and added a clickable 10-mode bottom strip with live Gauntlet/Daily status dots and animated title pop.
  - **Cards & Compendium (`CardDisplay.gd`, `compendium.gd`):** Upgraded card borders with distinct monochrome Offence/Defence/Super framing + compact `[OPENER]`/`[PARRY]`/`[GUARD BREAK]`/`[SUPER]` trait pills, added live search & type filters (`ALL`/`OFFENCE`/`DEFENCE`/`SUPER`/`BASIC`) to the Compendium Card Library, and documented Iron Gauntlet, Daily Challenge, and Fight Tape in Modes.
- [x] **Verification & Trials:**
  - Verified **`0` parse/runtime errors**, **`0` clones / `0` strict-dominance pairs** across all 88 cards, and **`99 PASSED / 0 FAILED`** in `CombatRegressionSuite.tscn` (all 28 Dojo Trials + Fight Tape + Iron Gauntlet + Daily Challenge + live mutator isolation passing) on Godot `4.7.2-stable`.

## Known Issues & Blockers
- **Console / Build Errors:** **None** (`0` parse errors, `0` runtime errors, `99/99` regression tests passing).
  - *Minor headless-only Godot exit note:* Running standalone `--script` SceneTree scripts occasionally prints `WARNING: 1 ObjectDB instance was leaked at exit` — harmless headless teardown noise, not a gameplay bug.
- **Web Export Status:** Fresh Web build exported to `../Web Export/` after all new modes & polish. *(Re-zip `../Web Export/` before uploading to itch.io if shipping a zip.)*

## Next Steps (Priority Order)
1. **Push `main`** (`git push`) from terminal/Git UI to sync latest commits to `origin/main`.
2. **Playtest the New Modes & Polish:** Try **Fight Tape** (on Game Over & Profile Tab 4), **Iron Gauntlet**, **Daily Challenge**, and the redone **VS Screen** in the Editor or fresh Web Export!
3. **Re-zip `../Web Export/`** before uploading to itch.io.

## Recent Architectural Decisions
- **Pure 1v1 Digital Design & Non-Dominance Rule:** Tabletop holdovers (`Sweep`, Cost-10 `Final Strike`) are cut/reworked freely. `Basic / Adept / Master` are descriptors, not strict power tiers — **no action should be a direct strict replacement for another** (currently `0` clones and `0` strict-dominance pairs across all 88 cards).
- **Defence SP Economy:** Passive Defence `+1 SP` applies **only** to non-damaging Defence cards (`damage == 0`), keeping Defence Damage cards (`Slapping Parry`, `Drop Punch`, `Elbow Block`, etc.) from breaking the Offence/Defence contract.
- **Super Unlock Contract:** Supers unlock permanently for the remainder of the match once a fighter reaches the opponent's Wall (`p1_super_unlocked` / `p2_super_unlocked` on `MatchState`), still Offence-only and 1 use per match.
- **Preserved Constraints:**
  - Do **not** hide debug buttons in `MenuSettings.gd`.
  - Do **not** modify `Data/Presets/` or allow custom fighters in Online Multiplayer (`Multi.gd`).
  - Do **not** use `speed` for balance tweaks or alter info items/sponsors.
  - Keep `ClassFactory.TREE_CONNECTIONS`, `ID_TO_NAME_MAP`, and `CLASS_ROOT_IDS` intact for Circuit action reward drafting.
  - Maintain strict GDScript 2.0 static typing across all runtime scripts and preserve all multiplayer RPC signatures.
