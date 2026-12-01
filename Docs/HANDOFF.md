# Session Handoff Log

**Last Updated:** 2026-12-01
**Current Branch / Sync Status:** `main` @ `af7a83a` (uncommitted: `Docs/HANDOFF.md` rename/update; all gameplay/balance work committed in `d1284da`)
**Engine:** Godot **4.7.2-stable** (GDScript 2.0, strict static typing)

## Active Focus
- **Action & System Balance Pass (Tier 1 + Tier 2 Complete; Tier 3 Optional Polish Ready to Decide):**
  - Completed full 88-card action audit, Tier 1 core-rule/monster/Super/Sweep fixes, Tier 2 zero-dominance pass, AI bugfixes, Mid-Boss pacing polish, and full 6-suite headless balance verification (~4,500+ simulated matches).
  - Ready to either (a) do the tight 3-item **Tier 3 mechanical polish** (`Multi`, `Counter`, `Injured`), or (b) run a fresh **Web Export** and ship as-is.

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
- [x] **Verification & Trials:**
  - Updated affected Dojo Trials in `TrialCatalog.gd` and expanded `CombatRegressionSuite.gd`.
  - Verified **`125/125`** scripts/scenes compile cleanly (`0` errors), **`89 PASSED / 0 FAILED`** in `CombatRegressionSuite.tscn` (all 28 Dojo Trials passing), and all 5 balance runners (`Class`, `AI`, `Boss`, `Sponsor`, `Equipment`) pass with `0` errors.

## Known Issues & Blockers
- **Console / Build Errors:** **None** (`0` parse errors, `0` runtime errors, `89/89` regression tests passing).
  - *Minor headless-only Godot exit note:* Running standalone `--script` SceneTree scripts occasionally prints `WARNING: 1 ObjectDB instance was leaked at exit` — harmless headless teardown noise, not a gameplay bug.
- **Open Mechanical Rough Edges (Optional Tier 3 Targets):**
  1. **`Parry Follow up` (`Multi 1`) bug:** Because `winner_id` in `GameManager.gd` always goes to `OFFENCE` vs `DEFENCE`, `Parry Follow up` (a `DEFENCE` card) can never lock an attacker — its `Multi 1` only caps *your* next turn to Cost ≤ 1. Also `One Two` lacks `is_opener = true` despite `CombatGlossary.gd` saying `Multi` can open combos.
  2. **`Counter` / `Create Opening` low legality (`3.8%`):** Even after the AI bugfix, `Counter` cards are only legal on `3.8%` of hand-turns (`Suplex` had `0` legal turns), which drags Technical down to `32.5%` WR (`34.8%` Struggle) in 8-card culled Circuit drafts despite Technical ranking #1 (`53.8%`) in Full Library Lv.6.
  3. **`Injured` passive cleanse (`79.3%` cured):** `Basic Block` (`recover_value=1`) and `Basic Parry` (`fall_back_value=2`) passively cure `Injured` for `0 SP`, weakening all 7 `Injure` cards and contributing to high-level `Lv.6–10` culled stalls (`22%` stall rate at Lv.10).
  4. **Lower-priority polish:** `Feint` additive SP tax (`Go with the Flow`, `Read Offence`, `Read Defence`) and 3 underplayed high-cost Dodge cards (`Drop Prone` Cost 4/Dodge 4, `Evading Dance`, `Adept Dodge`).
- **Web Export Status:** Needs a **fresh Web Export** (`Web` preset) if shipping/testing in browser, since `d1284da` landed after the previous Web export.

## Next Steps (Priority Order)
1. **Commit & push `Docs/HANDOFF.md`** (and remove stale `Docs/HANDOOFF.md` / `Docs/New Text Document.txt` deletions already staged/pending in working tree) before switching PCs.
2. **Decide on Optional 3-Item Tier 3 Polish** (small footprint, highest remaining impact):
   - Fix `Multi` (`Parry Follow up` + `One Two` / `Grab`) in `Scripts/Resources/GameManager.gd` & `Scripts/Resources/CombatGlossary.gd`.
   - Convert `Counter X` from a hard legality lock to a conditional bonus when you have an active Opening (`Scripts/Battle/CombatRules.gd`, `Scripts/Resources/GameManager.gd`, and the 6 `Counter` `.tres` cards).
   - Narrow `Injured` cleanse in `Scripts/Resources/GameManager.gd` (`_apply_phase_1_self_effects`) so `Basic Block` / `Basic Parry` don't passively strip it for free.
3. **Run Verification & Fresh Web Export:**
   - Re-run `CombatRegressionSuite.tscn` (`--headless --quit-after-tests`) after any Tier 3 edits to confirm `89+/89+` passing.
   - Export fresh Web build via Godot `"Web"` preset and smoke-test in browser.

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
