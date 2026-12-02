# Session Handoff Log

**Last Updated:** 2026-12-02
**Current Branch / Sync Status:** `main` (Tier 3 + Feint/Dodge polish + `Docs/HANDOFF.md` committed locally; 2 commits ahead of `origin/main`)
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Action & System Balance Pass Complete (Tier 1 + Tier 2 + Tier 3 + Feint/Dodge Polish Done):**
  - Completed full 88-card action audit, Tier 1 core-rule/monster/Super/Sweep fixes, Tier 2 zero-dominance pass, Tier 3 core mechanical polish (`Multi`, `Counter`, `Injured`), Feint/Dodge cost & identity polish, AI bugfixes, Mid-Boss pacing polish, and regression verification (`92 PASSED / 0 FAILED`).
  - Ready to push `main`, run a fresh **Web Export** (`Web` preset), and smoke-test in browser.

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
- [x] **Verification & Trials:**
  - Updated affected Dojo Trials in `TrialCatalog.gd` and expanded `CombatRegressionSuite.gd`.
  - Verified **`0` parse/runtime errors** (`--headless --quit`) and **`92 PASSED / 0 FAILED`** in `CombatRegressionSuite.tscn` (all 28 Dojo Trials passing) on Godot `4.7.2-stable`.

## Known Issues & Blockers
- **Console / Build Errors:** **None** (`0` parse errors, `0` runtime errors, `92/92` regression tests passing).
  - *Minor headless-only Godot exit note:* Running standalone `--script` SceneTree scripts occasionally prints `WARNING: 1 ObjectDB instance was leaked at exit` — harmless headless teardown noise, not a gameplay bug.
- **Web Export Status:** Needs a **fresh Web Export** (`Web` preset) if shipping/testing in browser, since `d1284da`, `75b920a`, and the Feint/Dodge polish landed after the previous Web export.

## Next Steps (Priority Order)
1. **Push `main`** to `origin/main` when ready to sync across PCs.
2. **Run Fresh Web Export & Smoke Test:**
   - Export fresh Web build via Godot `"Web"` preset and smoke-test in browser.
3. **Optional Post-Polish Balance Sim:**
   - Re-run headless balance runners to measure Tier 3 + Feint/Dodge impact on Technical WR, Counter/Feint/Dodge play rates, and Lv.10 stall rate.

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
