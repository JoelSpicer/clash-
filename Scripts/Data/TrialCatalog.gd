class_name TrialCatalog
extends RefCounted
## Static catalog of all 28 Dojo Trials across 3 Tiers:
## Tier 1: Core Interaction Drills (9 Drills)
## Tier 2: Class Passives & Hybrid Actions (6 Trials)
## Tier 3: Tactical Puzzles (13 Puzzles)


static func build_all_trials() -> Array[TrialData]:
	var trials: Array[TrialData] = []

	# ==========================================================================
	# TIER 1: CORE INTERACTION DRILLS (9 Drills — Telegraphed Intent, 5T each)
	# ==========================================================================

	trials.append(_make_trial({
		"id": "drill_block_vs_light",
		"title": "Hold the Line",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 1,
		"difficulty": 1,
		"focus_trait": "BLOCK + SP RECOVERY",
		"objective_short": "Take 0 damage and finish with at least 3 SP (1 Clash)",
		"briefing_text": "Sensei is throwing a quick Basic Light (1 Damage). You're low on stamina — pick the defence that negates the poke AND refills your stamina bar.",
		"hint_text": "Every Defence action passively restores +1 SP, and Basic Block adds Recover 1 on top (+2 SP total) while stopping 1 Damage.",
		"lesson_summary": "Block reduces incoming damage and Basic Block restores +2 SP total (Defence +1 + Recover 1). Use Block against low-damage attacks or whenever you need to rebuild stamina safely!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 3, "p1_max_sp": 5, "p1_start_sp": 1,
		"p1_cards": ["Basic Block", "Basic Dodge", "Basic Parry", "Basic Reversal"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Light"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Light"],
		"show_enemy_intent": true,
		"turn_limit": 1, "max_p1_damage_taken": 0, "min_p1_sp_end": 3,
	}))

	trials.append(_make_trial({
		"id": "drill_dodge_vs_guard_break",
		"title": "Sidestep the Breaker",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 2,
		"difficulty": 1,
		"focus_trait": "DODGE vs GUARD BREAK",
		"objective_short": "Survive the clash without taking any damage (1 Clash)",
		"briefing_text": "You're down to 1 HP and Sensei is coming in with Basic Technical (Cost 2, Guard Break, Tiring 1). Guard Break smashes straight through Block — find the defence that avoids it completely!",
		"hint_text": "Dodge completely nullifies any attack whose SP Cost is less than or equal to your Dodge value. Basic Dodge (Dodge 2) beats a Cost 2 Guard Break!",
		"lesson_summary": "Guard Break ignores all Block values, making turtles vulnerable. Dodge completely nullifies an attack (damage, momentum, AND status/Tiring) whenever your Dodge value ≥ the attacker's SP Cost!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 1, "p1_max_sp": 5, "p1_start_sp": 3,
		"p1_cards": ["Basic Block", "Basic Dodge", "Basic Parry", "Basic Reversal"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Technical"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Technical"],
		"show_enemy_intent": true,
		"turn_limit": 1, "max_p1_damage_taken": 0,
	}))

	trials.append(_make_trial({
		"id": "drill_parry_vs_heavy",
		"title": "Turn Their Weight",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 3,
		"difficulty": 1,
		"focus_trait": "PARRY vs HIGH MOMENTUM",
		"objective_short": "Land a successful Parry and take 0 damage (1 Clash)",
		"briefing_text": "Sensei winds up a devastating Basic Heavy (Cost 3, Damage 3, Momentum 3). You only have 2 HP and 1 SP — Block can't absorb 3 damage, and Dodge is too expensive. Use Sensei's own Momentum against them!",
		"hint_text": "Parry steals the opponent's total Momentum gained (including Repeat hits and Opportunity). Because Heavy's Momentum (3) is greater than Basic Parry's Fall Back (2), the net push goes in your favor — negating all 3 damage!",
		"lesson_summary": "Parry steals the attacker's total Momentum gained (including Repeat hits and Opportunity) and succeeds whenever the tracker moves in your direction (stolen total Momentum > your Fall Back). It nullifies ALL incoming damage AND forces the attacker to use an Opener next clash — ideal against high-momentum Heavy or multi-hit Repeat attacks!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 2, "p1_max_sp": 5, "p1_start_sp": 1,
		"p1_cards": ["Basic Block", "Basic Dodge", "Basic Parry", "Basic Reversal"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Heavy"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Heavy"],
		"show_enemy_intent": true,
		"turn_limit": 1, "max_p1_damage_taken": 0, "require_p1_parry": true,
	}))

	trials.append(_make_trial({
		"id": "drill_reversal_vs_fallback",
		"title": "Seize the Opening",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 4,
		"difficulty": 1,
		"focus_trait": "REVERSAL vs FALL BACK",
		"objective_short": "Steal the Offence from Sensei (1 Clash)",
		"briefing_text": "Sensei is on the attack, but pauses to recover stamina with Basic Positioning (Recover 1, Fall Back 1). Punish their retreat and steal the Offence!",
		"hint_text": "Reversal triggers whenever the clash moves Momentum toward your side. Sensei's Fall Back 1 pulls Momentum toward you — play Basic Reversal!",
		"lesson_summary": "Reversal flips you onto the Offence immediately whenever Momentum moves in your direction. Watch for opponents using Fall Back moves (like Basic Positioning) to catch their breath — Reversal turns their breather into your combo!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 2,
		"p1_cards": ["Basic Block", "Basic Dodge", "Basic Parry", "Basic Reversal"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 2,
		"p2_cards": ["Basic Positioning"],
		"start_momentum": 6, "start_combo_attacker": 2,
		"bot_moves": ["Basic Positioning"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_p1_attacker": true,
	}))

	trials.append(_make_trial({
		"id": "drill_combo_and_momentum_swap",
		"title": "Combo's End & Momentum Flip",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 5,
		"difficulty": 1,
		"focus_trait": "COMBOS & MOMENTUM SWAP",
		"objective_short": "End Sensei's combo on your side of Momentum, then KO them on Clash 2 (2 Clashes)",
		"briefing_text": "An attacker keeps their combo going as long as they still have SP (> 0). The instant they hit 0 SP, their combo ends and the Momentum Tracker decides who takes Offence! Sensei has 3 SP left and is about to spend ALL of it on Basic Heavy — pull Momentum into your half so Offence & Defence swap!",
		"hint_text": "Clash 1: Basic Block leaves Momentum on Sensei's half (8), so Sensei keeps Offence even at 0 SP. Play Basic Parry instead to steal Momentum into your half (4)! When Sensei hits 0 SP, roles swap — finish Clash 2 with Basic Light (Opener)!",
		"lesson_summary": "Combos continue as long as the attacker has SP > 0 — even if Momentum crosses over. The moment the attacker hits 0 SP, their combo ends and Momentum is checked: whoever owns the active side swaps onto Offence (starting a fresh combo with an Opener) while the other swaps to Defence!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 2,
		"p1_cards": ["Basic Parry", "Basic Block", "Basic Light", "Basic Heavy"],
		"p2_max_hp": 6, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 3,
		"p2_cards": ["Basic Heavy", "Basic Reversal"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Heavy", "Basic Reversal"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "drill_initial_clash_priority",
		"title": "Beat Them to the Punch",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 6,
		"difficulty": 1,
		"focus_trait": "INITIAL CLASH COST PRIORITY",
		"objective_short": "Win the Initial Clash and claim Offence (1 Clash)",
		"briefing_text": "The match starts in Neutral (Momentum 0), and Sensei holds the Priority Token! Sensei opens with Haymaker (Opener, Cost 3). Even without the Priority Token, you can interrupt them and take first Offence.",
		"hint_text": "On the Initial Clash, Offence beats Defence, and between two Offence Openers the LOWER SP Cost wins! Basic Light (Cost 1) interrupts Haymaker (Cost 3).",
		"lesson_summary": "In an Initial Clash, Offence beats Defence; if both pick Offence, the lower SP Cost interrupts the higher Cost and claims Momentum Advantage (Priority Token only breaks exact cost ties). Use cheap Openers like Basic Light to steal first strike against heavy openers!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 5, "p1_start_sp": 4,
		"p1_cards": ["Basic Light", "Haymaker", "Basic Block", "Basic Parry"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Haymaker"],
		"start_momentum": 0, "start_combo_attacker": 0, "start_priority_player": 2,
		"bot_moves": ["Haymaker"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_p1_attacker": true,
	}))

	trials.append(_make_trial({
		"id": "drill_guard_break_vs_block",
		"title": "Crack the Fortress",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 7,
		"difficulty": 1,
		"focus_trait": "GUARD BREAK vs BLOCK",
		"objective_short": "KO Sensei in 1 Clash",
		"briefing_text": "Sensei is at 1 HP and hunkering down behind Master Block (Block 3). Even your hardest Heavy attack (3 Damage) will bounce right off — break through their guard!",
		"hint_text": "Basic Technical has the Guard Break trait, which ignores all Block value completely for a clean 1-damage KO!",
		"lesson_summary": "Guard Break completely bypasses Block regardless of how high the Block value is. Whenever an opponent turtles up with heavy Blocks to survive or farm SP, punish them with Guard Break!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 5, "p1_start_sp": 4,
		"p1_cards": ["Basic Light", "Basic Heavy", "Basic Technical", "Basic Positioning"],
		"p2_max_hp": 10, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Master Block"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"bot_moves": ["Master Block"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "drill_wall_crush_danger",
		"title": "Back Against the Wall",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 8,
		"difficulty": 2,
		"focus_trait": "WALL CRUSH DANGER",
		"objective_short": "Survive the clash with 0 damage taken (1 Clash)",
		"briefing_text": "You're pinned at your own Wall (Momentum 8) with 1 HP and 0 SP! Sensei throws Basic Light (1 Damage, Momentum 1). Watch out for what Fall Back does at the Wall!",
		"hint_text": "Using Fall Back at your own Wall triggers Wall Crush (drains SP, then deals HP damage) — Basic Parry (Fall Back 2) will kill you! Play Basic Block (Cost 0, Block 1, no Fall Back) instead.",
		"lesson_summary": "Using any Fall Back action when you are already pinned at your Wall triggers Wall Crush — draining SP and spilling directly into HP damage! Avoid Parry or Fall Back moves at the wall unless you have spare SP, and rely on pure Block or Dodge instead.",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 1, "p1_max_sp": 5, "p1_start_sp": 0,
		"p1_cards": ["Basic Parry", "Basic Block", "Basic Reversal"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Light"],
		"start_momentum": 8, "start_combo_attacker": 2,
		"bot_moves": ["Basic Light"],
		"show_enemy_intent": true,
		"turn_limit": 1, "max_p1_damage_taken": 0,
	}))

	trials.append(_make_trial({
		"id": "drill_opening_and_counter",
		"title": "Create Opening → Counter",
		"category": TrialData.Category.INTERACTION_DRILL,
		"order": 9,
		"difficulty": 2,
		"focus_trait": "OPENING + COUNTER",
		"objective_short": "KO Sensei within 2 Clashes",
		"briefing_text": "Counter actions are locked until you create an Opening on the opponent! Parry Sensei's Heavy with a move that creates an Opening, then unleash your Counter on Clash 2.",
		"hint_text": "Clash 1: Play Resounding Parry (Parry + Create Opening 2). Clash 2: Resounding Counter (Counter 2, Damage 2) unlocks and KOs Sensei from Defence!",
		"lesson_summary": "Counter X cards are powerful payoffs that stay locked until you inflict Opening ≥ X on your opponent (usually via Create Opening cards like Resounding Parry). Build your Circuit hand with matching Create Opening + Counter pairs!",
		"token_reward": 5,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 3,
		"p1_cards": ["Resounding Parry", "Resounding Counter", "Basic Block", "Basic Light"],
		"p2_max_hp": 10, "p2_start_hp": 2, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Heavy", "Basic Light"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Heavy", "Basic Light"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	# ==========================================================================
	# TIER 2: CLASS PASSIVES & HYBRID ACTIONS (6 Trials — 10T each)
	# ==========================================================================

	trials.append(_make_trial({
		"id": "passive_heavy_rage",
		"title": "Heavy: Blood for Stamina",
		"category": TrialData.Category.PASSIVES_AND_HYBRIDS,
		"order": 10,
		"difficulty": 2,
		"focus_trait": "PASSIVE: RAGE",
		"objective_short": "KO Sensei in 1 Clash (Sensei's move is hidden — inspect their deck!)",
		"briefing_text": "You're playing Heavy at 0 SP, facing Sensei at 3 HP. Sensei's move isn't telegraphed — inspect Sensei's hand to see their only defence, then use Heavy's Rage passive to land the sole lethal attack!",
		"hint_text": "Sensei only has Basic Block (Block 1). Toggle RAGE (Pay HP) above your hand and play Drop Kick (Cost 3 paid in HP, Damage 4 − Block 1 = 3 lethal; Basic Heavy only deals 3 − 1 = 2)!",
		"lesson_summary": "Heavy's Rage passive lets you pay HP instead of SP whenever your stamina runs dry (as long as you survive the cost) — though watch out, because Tiring effects also drain Heavy's HP when out of SP! Use Rage to close out a lethal combo when your opponent thinks you're tapped out!",
		"token_reward": 10,
		"p1_name": "Heavy Trainee", "p1_class": CharacterData.ClassType.HEAVY,
		"p1_max_hp": 6, "p1_start_hp": 4, "p1_max_sp": 4, "p1_start_sp": 0,
		"p1_cards": ["Drop Kick", "Basic Heavy", "Basic Technical", "Basic Light"],
		"p2_max_hp": 6, "p2_start_hp": 3, "p2_max_sp": 4, "p2_start_sp": 0,
		"p2_cards": ["Basic Block"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"bot_moves": ["Basic Block"],
		"show_enemy_intent": false,
		"turn_limit": 1, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "passive_patient_bide",
		"title": "Patient: Bide Your Time",
		"category": TrialData.Category.PASSIVES_AND_HYBRIDS,
		"order": 11,
		"difficulty": 2,
		"focus_trait": "PASSIVE: BIDE",
		"objective_short": "KO Sensei within 2 Clashes (Inspect Sensei to read their stamina!)",
		"briefing_text": "You're playing Patient. Sensei is attacking with only 1 SP left (and 2 HP). Survive Clash 1 while arming Patient's Bide passive, then punish Sensei with an Opener when their combo ends on Clash 2!",
		"hint_text": "Clash 1: Play Guarded Parry (Cost 1, Block 1, Parry, Fall Back 2) to take 0 damage from Basic Light AND arm Bide (+1 Damage next damaging action). Sensei hits 0 SP so their combo ends! Clash 2: Play Haymaker (Opener, 2 + 1 Bide − 1 Block = 2 lethal)!",
		"lesson_summary": "Patient's Bide passive grants +1 Damage (max +1) whenever you take no damage while defending, and unleashes it on your next damaging Offence action (defensive counters like Counter Strike don't use it). Clean Blocks, Dodges, and Parries turn defensive turns into sudden lethal swings!",
		"token_reward": 10,
		"p1_name": "Patient Trainee", "p1_class": CharacterData.ClassType.PATIENT,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 4, "p1_start_sp": 3,
		"p1_cards": ["Guarded Parry", "Basic Block", "Haymaker", "Basic Light"],
		"p2_max_hp": 6, "p2_start_hp": 2, "p2_max_sp": 4, "p2_start_sp": 1,
		"p2_cards": ["Basic Light", "Basic Block"],
		"start_momentum": 3, "start_combo_attacker": 2,
		"bot_moves": ["Basic Light", "Basic Block"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "passive_quick_relentless",
		"title": "Quick: Relentless Flow",
		"category": TrialData.Category.PASSIVES_AND_HYBRIDS,
		"order": 12,
		"difficulty": 2,
		"focus_trait": "PASSIVE: RELENTLESS",
		"objective_short": "KO Sensei (4 HP) within 2 Clashes (Inspect Sensei's hand!)",
		"briefing_text": "You're playing Quick at 3 SP against a 4 HP Sensei who has 0 SP. Basic Heavy drains all 3 SP and ends your combo short of a KO — use Quick's Relentless passive to keep your combo alive!",
		"hint_text": "Every 3rd offensive hit restores +1 SP! Clash 1: Play Roll Punch (Cost 1, Repeat 3) — all 3 hits land for 3 damage AND Relentless refunds +1 SP so your combo continues! Clash 2: Finish with Basic Light (1 SP, 1 Damage)!",
		"lesson_summary": "Quick's Relentless passive restores +1 SP on every 3rd hit of a combo — and multi-hit Repeat moves like Roll Punch count EVERY hit toward it! Spend Repeat cards to keep your stamina above 0 and extend lethal combos.",
		"token_reward": 10,
		"p1_name": "Quick Trainee", "p1_class": CharacterData.ClassType.QUICK,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 3,
		"p1_cards": ["Roll Punch", "Basic Heavy", "Basic Light", "Basic Technical"],
		"p2_max_hp": 6, "p2_start_hp": 4, "p2_max_sp": 4, "p2_start_sp": 0,
		"p2_cards": ["Basic Reversal", "Basic Dodge"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"bot_moves": ["Basic Reversal", "Basic Reversal"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "passive_technical_technique",
		"title": "Technical: Custom Technique",
		"category": TrialData.Category.PASSIVES_AND_HYBRIDS,
		"order": 13,
		"difficulty": 2,
		"focus_trait": "PASSIVE: TECHNIQUE",
		"objective_short": "KO Sensei on the Initial Clash (1 Clash)",
		"briefing_text": "You're in Neutral (Momentum 0) against a 1 HP Sensei playing Master Block (Block 3). You need Guard Break, but Basic Technical isn't an Opener! Use Technical's Technique dropdown to modify it.",
		"hint_text": "Select '+Opener (+1 SP)' in the Technical dropdown above your hand! That turns Basic Technical (Cost 2 → 3 SP) into a legal Opener with Guard Break for an instant KO.",
		"lesson_summary": "Technical's Custom Technique lets you spend +1 SP to graft Opener, +1 Tiring, or +1 Momentum onto any action. Adding Opener to non-Opener bombs (like Basic Technical or Heavy) lets you break rules in Neutral or after being Parried!",
		"token_reward": 10,
		"p1_name": "Technical Trainee", "p1_class": CharacterData.ClassType.TECHNICAL,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 4,
		"p1_cards": ["Basic Technical", "Basic Light", "Haymaker", "Basic Block"],
		"p2_max_hp": 6, "p2_start_hp": 1, "p2_max_sp": 4, "p2_start_sp": 4,
		"p2_cards": ["Master Block"],
		"start_momentum": 0, "start_combo_attacker": 0, "start_priority_player": 1,
		"bot_moves": ["Master Block"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "hybrid_crushing_block",
		"title": "Hybrid: Crushing Defence",
		"category": TrialData.Category.PASSIVES_AND_HYBRIDS,
		"order": 14,
		"difficulty": 2,
		"focus_trait": "HYBRID: BLOCK + RETALIATE",
		"objective_short": "Take 0 damage AND KO Sensei from Defence (1 Clash)",
		"briefing_text": "You're on Defence at 1 HP while Sensei has 2 HP and attacks with Master Light (2 Damage). Pure Block keeps you alive without scoring the KO — look for a hybrid defence that blocks the blow AND reflects it back!",
		"hint_text": "Crushing Block (Cost 3, Block 2, Retaliate) blocks all 2 of Sensei's damage AND reflects the 2 raw incoming damage right back for the KO!",
		"lesson_summary": "Advanced hybrid actions combine traits so a single card does two jobs at once. Crushing Block (Block 2 + Retaliate) absorbs heavy blows safely while punishing the attacker with their own raw damage!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 1, "p1_max_sp": 5, "p1_start_sp": 3,
		"p1_cards": ["Crushing Block", "Basic Block", "Basic Dodge", "Basic Parry"],
		"p2_max_hp": 6, "p2_start_hp": 2, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Master Light"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Master Light"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_enemy_ko": true, "max_p1_damage_taken": 0,
	}))

	trials.append(_make_trial({
		"id": "hybrid_breakout",
		"title": "Hybrid: Fighting Reversal",
		"category": TrialData.Category.PASSIVES_AND_HYBRIDS,
		"order": 15,
		"difficulty": 2,
		"focus_trait": "HYBRID: BLOCK + REVERSAL + MOM",
		"objective_short": "Survive AND steal Offence in 1 Clash",
		"briefing_text": "Sensei launches a reckless Drop Kick (4 Damage, Fall Back 2) while you're at 4 HP. Basic Reversal gets you knocked out, and Basic Block survives without reversing — pick the hybrid move that does BOTH!",
		"hint_text": "Breakout combines Block 1 + Reversal + Momentum 1. You block 1 damage (surviving at 1 HP) while Momentum 1 + Sensei's Fall Back 2 triggers Reversal and hands you the Offence!",
		"lesson_summary": "Pure Basic Reversal leaves you wide open to damage. Hybrid reversals like Breakout (Block 1 + Reversal + Momentum 1) or Hand Catch absorb incoming hits while still flipping momentum in your favor!",
		"token_reward": 10,
		"p1_max_hp": 6, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 3,
		"p1_cards": ["Breakout", "Basic Block", "Basic Reversal", "Basic Parry"],
		"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Drop Kick"],
		"start_momentum": 6, "start_combo_attacker": 2,
		"bot_moves": ["Drop Kick"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_p1_attacker": true,
	}))

	# ==========================================================================
	# TIER 3: TACTICAL PUZZLES (13 Multi-Step Puzzles — 10T each)
	# ==========================================================================

	trials.append(_make_trial({
		"id": "puzzle_feint_combine",
		"title": "Elbow Counter",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 16,
		"difficulty": 3,
		"focus_trait": "DEFENSIVE COUNTER-STRIKE",
		"objective_short": "Survive at 1 HP AND KO Sensei in 1 Clash",
		"briefing_text": "Both fighters are at 1 HP, and Sensei attacks with Basic Light (Cost 1, Damage 1). Pure defence keeps you alive without finishing the fight — pick the defensive hybrid that blocks the hit AND KOs Sensei!",
		"hint_text": "Play Elbow Block (Defence, Cost 2, Block 1, Damage 1). Its Block 1 absorbs Basic Light completely while its 1 Damage KOs Sensei!",
		"lesson_summary": "Offensive-defensive hybrids like Elbow Block let you absorb light pressure while dealing chip damage — turning defence into a lethal finish!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 1, "p1_max_sp": 5, "p1_start_sp": 4,
		"p1_cards": ["Elbow Block", "Quick Dodge", "Basic Block", "Basic Parry"],
		"p2_max_hp": 5, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Basic Light"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Light"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_enemy_ko": true, "max_p1_damage_taken": 0,
	}))

	trials.append(_make_trial({
		"id": "puzzle_opportunity_tempo",
		"title": "Seize the Tempo",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 17,
		"difficulty": 3,
		"focus_trait": "OPPORTUNITY DISCOUNT",
		"objective_short": "KO Sensei (3 HP) within 2 Clashes (Inspect Sensei's SP!)",
		"briefing_text": "You're on Defence at 2 SP, while Sensei is at 0 SP and 3 HP. Without a cost discount, you won't have enough stamina to land your big 3-SP finisher on Clash 2 — generate Opportunity first!",
		"hint_text": "Sensei has 0 SP and must play Basic Positioning (Fall Back 1). Clash 1: Play Create Space (Cost 1, Dodge 1, Mom 1, Opportunity 1 — net 2 SP after Def +1) to take Momentum AND gain Opportunity 1. Clash 2: Drop Kick is discounted from 3 SP → 2 SP and deals 4 − 1 Block = 3 lethal!",
		"lesson_summary": "Opportunity reduces the SP cost of your next action (and boosts its Momentum!). Setting up Opportunity on Defence with moves like Create Space lets you unleash expensive finishers a full turn earlier than your opponent expects!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 2,
		"p1_cards": ["Create Space", "Basic Reversal", "Basic Block", "Drop Kick", "Basic Light"],
		"p2_max_hp": 6, "p2_start_hp": 3, "p2_max_sp": 5, "p2_start_sp": 0,
		"p2_cards": ["Basic Positioning", "Basic Block"],
		"start_momentum": 5, "start_combo_attacker": 0,
		"bot_moves": ["Basic Positioning", "Basic Block"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_grandmaster_exam",
		"title": "Grandmaster's Exam",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 18,
		"difficulty": 3,
		"focus_trait": "PARRY → COUNTER → TECHNIQUE GB",
		"objective_short": "Defeat Sensei (3 HP) within 3 Clashes without dying!",
		"briefing_text": "The final fundamentals test! You're playing Technical. Sensei opens with Basic Heavy (3 Dmg), follows up with Basic Light while unbalanced, and will turtle behind Master Block once their stamina runs dry. Chain 3 interactions + Custom Technique for the KO!",
		"hint_text": "Clash 1: Resounding Parry (negates Heavy, creates Opening 2, Mom 5 → 4). Clash 2: Resounding Counter (2 Dmg, Sensei hits 0 SP so combo ends & Mom is on your side!). Clash 3: Select '+Opener (+1 SP)' in Technical's dropdown and play Basic Technical (Guard Break) to shatter Master Block!",
		"lesson_summary": "True CLASH mastery is chaining defence into offence: Parry neutralizes heavy momentum and creates Openings, Counters deal damage from Defence while exhausting the attacker, and Technical's +Opener Guard Break seals the KO even against Master Block!",
		"token_reward": 10,
		"p1_name": "Dojo Candidate", "p1_class": CharacterData.ClassType.TECHNICAL,
		"p1_max_hp": 5, "p1_start_hp": 3, "p1_max_sp": 5, "p1_start_sp": 4,
		"p1_cards": ["Resounding Parry", "Resounding Counter", "Basic Technical", "Haymaker", "Basic Block"],
		"p2_max_hp": 6, "p2_start_hp": 3, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Basic Heavy", "Basic Light", "Master Block"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Heavy", "Basic Light", "Master Block"],
		"show_enemy_intent": true,
		"turn_limit": 3, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_drain_the_tank",
		"title": "Drain the Tank",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 19,
		"difficulty": 3,
		"focus_trait": "TIRING vs HEAVY",
		"objective_short": "KO Heavy Sensei (2 HP) within 2 Clashes with only 2 SP! (Inspect Sensei!)",
		"briefing_text": "Sensei is a Heavy fighter at 2 HP and 2 SP hiding behind Master Block (Block 3). You only have 2 SP total — Basic Light gets blocked cleanly. Exploit Heavy's weakness to Tiring!",
		"hint_text": "When a Heavy fighter is hit by Tiring with insufficient SP, the overflow drains their HP directly (ignoring Block)! Play Headbutt (Cost 1, Tiring 2) on Clash 1 and Clash 2 to drain Sensei's SP and overflow into a 2-HP KO!",
		"lesson_summary": "Heavy's Rage cuts both ways: Tiring effects spill straight into HP damage when a Heavy fighter runs out of SP, completely bypassing Block! Against low-stamina Heavy opponents, cheap Tiring moves like Headbutt melt through any guard.",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 5, "p1_start_sp": 2,
		"p1_cards": ["Headbutt", "Basic Technical", "Basic Heavy", "Basic Light"],
		"p2_name": "Heavy Sensei", "p2_class": CharacterData.ClassType.HEAVY,
		"p2_max_hp": 6, "p2_start_hp": 2, "p2_max_sp": 4, "p2_start_sp": 2,
		"p2_cards": ["Master Block"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"bot_moves": ["Master Block", "Master Block"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_grapplers_trap",
		"title": "Grappler's Trap",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 20,
		"difficulty": 3,
		"focus_trait": "MULTI LOCK + OPENING → THROW",
		"objective_short": "KO Sensei (4 HP) within 2 Clashes!",
		"briefing_text": "In Neutral (Momentum 0), Sensei is fishing for a Basic Reversal on Clash 1 — and holds Master Block (Block 3) ready for Clash 2. Lock Sensei out of Master Block AND open them up for a massive Counter finisher!",
		"hint_text": "Clash 1: Play Grab (Cost 1, Opener, Multi 2, Create Opening 2) — it wins Neutral, locks Sensei into repeating Basic Reversal on Clash 2 (blocking Master Block!), and creates Opening 2! Clash 2: Throw (Cost 2 ≤ Multi 2, Counter 2, Damage 4) KOs Sensei cleanly!",
		"lesson_summary": "When you use a Multi X action, your opponent must repeat their same action on the next clash, while your next action is capped to Cost ≤ X. Locking an opponent into an unguarded move with Grab (Multi 2 + Create Opening 2) guarantees a clean Throw (Cost 2, Counter 2, 4 Damage)!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 5, "p1_start_sp": 4,
		"p1_cards": ["Grab", "Throw", "Haymaker", "Basic Light"],
		"p2_max_hp": 6, "p2_start_hp": 4, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Basic Reversal", "Master Block"],
		"start_momentum": 0, "start_combo_attacker": 0, "start_priority_player": 1,
		"bot_moves": ["Basic Reversal", "Master Block"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_retaliate_recoil",
		"title": "Taste of Their Own Medicine",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 21,
		"difficulty": 3,
		"focus_trait": "RETALIATE REFLECTION",
		"objective_short": "KO Sensei (3 HP) from Defence in 1 Clash!",
		"briefing_text": "Sensei (3 HP) charges in with Lariat (Cost 2, Momentum 2, Damage 3) while you're stuck on Defence at 4 HP. Because Lariat only has Momentum 2, Parry won't nullify it — turn Sensei's own 3 Damage back on them!",
		"hint_text": "Play Redirect (Cost 1, Retaliate, Parry, Fall Back 2). Because Mom 2 equals Fall Back 2, Parry doesn't make you immune — you survive at 1 HP and Retaliate reflects all 3 of Lariat's damage right back into Sensei for the KO!",
		"lesson_summary": "Retaliate reflects the attacker's raw incoming Damage right back at them (reduced only by the attacker's own Block/Dodge). When a hard-hitting attack can't be Parried or you can afford to soak the hit, Retaliate turns their biggest attack into a lethal boomerang!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 2,
		"p1_cards": ["Redirect", "Elbow Block", "Basic Parry", "Basic Block"],
		"p2_max_hp": 6, "p2_start_hp": 3, "p2_max_sp": 5, "p2_start_sp": 4,
		"p2_cards": ["Lariat"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Lariat"],
		"show_enemy_intent": true,
		"turn_limit": 1, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_wall_super_unlock",
		"title": "Push to the Brink",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 22,
		"difficulty": 3,
		"focus_trait": "WALL PUSH → SUPER UNLOCK",
		"objective_short": "Pin Sensei to the Wall on Clash 1 and unleash your Super to KO (6 HP) on Clash 2!",
			"briefing_text": "Super moves stay locked until you pin your opponent all the way to their Wall (Momentum 1)! You're at Momentum 3 while Sensei uses Breakout (Momentum 1) to resist — pick the move with enough push to reach the Wall!",
			"hint_text": "Basic Heavy (Mom 3) would work if you had 3 SP, wait — Breakout (Mom 1) reduces it, and Drive Forward (Cost 1, Mom 3 − 1 = 2 → reaches Mom 1 Wall!) saves SP for Clash 2: Vital Point Assault (Super, Guard Break, Dmg 2, Repeat 3) unlocks and shreds Perfect Block for 6 damage!",
			"lesson_summary": "Super actions are game-ending finishers that unlock the moment you pin your opponent at their Wall (Momentum 1 for P1). High-momentum pushes like Drive Forward (Momentum 3) reach the Wall even through opposing momentum so you can drop a Super on the next clash!",
			"token_reward": 10,
			"p1_max_hp": 6, "p1_start_hp": 6, "p1_max_sp": 9, "p1_start_sp": 9,
			"p1_cards": ["Drive Forward", "Vital Point Assault", "Basic Heavy", "Basic Technical"],
			"p2_max_hp": 6, "p2_start_hp": 6, "p2_max_sp": 5, "p2_start_sp": 4,
			"p2_cards": ["Breakout", "Perfect Block"],
			"start_momentum": 3, "start_combo_attacker": 1,
			"bot_moves": ["Breakout", "Perfect Block"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_feint_cure_injury",
		"title": "Fight Through the Pain",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 23,
		"difficulty": 3,
		"focus_trait": "INJURY CURE + OPPORTUNITY",
		"objective_short": "Survive Injury at 1 HP AND KO Sensei (2 HP) within 2 Clashes!",
		"briefing_text": "You start INJURED at 1 HP with only 1 SP — if you don't cure Injury with Fall Back on Clash 1, you'll bleed out! Yet Sensei (2 HP) is behind Master Block (Block 3), and Master Tech costs 3 SP. Cure Injury AND discount your finisher!",
		"hint_text": "Clash 1: Play Go with the Flow (Cost 1, Recover 1, Fall Back 1 → cures Injury!, Opportunity 2 → discounts your next card by 2 SP!). Clash 2: Master Tech now costs only 1 SP (Guard Break, Damage 2) and KOs Sensei through Master Block!",
		"lesson_summary": "Injured deals 1 HP at the end of every clash until cured by Heal or Fall Back. Tempo-reset moves like Go with the Flow cure Injury while banking Opportunity 2 to unleash expensive finishers even at 1 SP!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 1, "p1_max_sp": 5, "p1_start_sp": 1,
		"p1_cards": ["Go with the Flow", "Basic Technical", "Master Tech", "Basic Positioning"],
		"p2_max_hp": 6, "p2_start_hp": 2, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Master Block"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"start_p1_statuses": {"Injured": 1},
		"bot_moves": ["Master Block", "Master Block"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_bleeding_out",
		"title": "Bleeding Out",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 24,
		"difficulty": 3,
		"focus_trait": "INJURED DoT TIMING",
		"objective_short": "KO Sensei (2 HP) behind Master Block within 2 Clashes using only 2 SP! (Inspect Sensei!)",
		"briefing_text": "Sensei has 2 HP and hides behind Master Block (Block 3) with no Heal or Fall Back moves. You only have 2 SP total — enough for ONE Basic Technical (1 Dmg), not two. Use Injury bleed to score the second point of damage!",
		"hint_text": "Injury ticks at the end of every clash AFTER the clash it was applied! Clash 1: Play Twist Arm (Cost 0, Injure) — it applies Injured even through Master Block while saving all 2 SP! Clash 2: Play Basic Technical (Cost 2, Guard Break, 1 Dmg) → Sensei drops to 1 HP, then Injured ticks for the 2nd HP KO!",
		"lesson_summary": "Injured can be applied even through Block (though not Dodge/Parry) and deals 1 unavoidable HP damage at the end of every subsequent clash until cured by Heal or Fall Back. Against pure-Block defenders, inflicting Injured early guarantees free chip damage!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 2,
		"p1_cards": ["Twist Arm", "Basic Technical", "Basic Heavy", "Basic Light"],
		"p2_max_hp": 6, "p2_start_hp": 2, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Master Block"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"bot_moves": ["Master Block", "Master Block"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_stamina_choke",
		"title": "Stamina Choke",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 25,
		"difficulty": 3,
		"focus_trait": "DEFENSIVE TIRING ENDS COMBO",
		"objective_short": "Cut Sensei's combo short on Clash 1 and KO them (1 HP) on Clash 2!",
		"briefing_text": "Sensei has 5 SP and is attacking with Basic Heavy (Cost 3). Normally they'd still have 2 SP left to keep attacking on Clash 2 — use a defensive Tiring move to drain their remaining 2 SP to 0 and force an immediate Offence swap!",
		"hint_text": "Clash 1: Basic Parry leaves Sensei at 2 SP (combo continues!). Play Tiring Parry (Cost 1, Parry, Fall Back 2, Tiring 2) instead — it negates Heavy, steals Mom 5 → 4, AND drains Sensei's last 2 SP to 0 so their combo ends! Clash 2: Finish with Basic Light (Opener)!",
		"lesson_summary": "Tiring on Defence (like Tiring Parry or Draining Defence) isn't just about annoying the opponent — draining an attacker's leftover SP to 0 forces their combo to end early, handing Offence straight to you if Momentum is on your side!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 2, "p1_max_sp": 5, "p1_start_sp": 2,
		"p1_cards": ["Tiring Parry", "Basic Parry", "Basic Block", "Basic Light"],
		"p2_max_hp": 6, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Heavy", "Basic Light", "Basic Reversal"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Heavy", "Basic Reversal"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_slip_and_strike",
		"title": "Slip Behind & Counter",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 26,
		"difficulty": 3,
		"focus_trait": "DODGE + OPENING → COUNTER",
		"objective_short": "Survive Clash 1 and KO Sensei (2 HP) from Defence on Clash 2!",
		"briefing_text": "You're at 4 HP on Defence while Sensei (2 HP) comes at you with Basic Technical (Cost 2, Guard Break) followed by Basic Heavy (3 Damage). You can't take the Guard Break's Tiring hit, AND you need an Opening to unlock your lethal Counter!",
		"hint_text": "Clash 1: Play Slip Behind (Cost 2, Dodge 2, Create Opening 2) — it completely dodges Basic Technical AND creates Opening 2! Clash 2: Resounding Counter (Cost 1, Counter 2, Damage 2) unlocks and KOs Sensei!",
		"lesson_summary": "Dodge doesn't have to be passive! Slip Behind (Dodge 2 + Create Opening 2) turns a clean evade against Guard Break into an Opening that unlocks Counter payoffs like Resounding Counter!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 4, "p1_max_sp": 5, "p1_start_sp": 3,
		"p1_cards": ["Slip Behind", "Resounding Counter", "Basic Dodge", "Basic Block"],
		"p2_max_hp": 6, "p2_start_hp": 2, "p2_max_sp": 5, "p2_start_sp": 5,
		"p2_cards": ["Basic Technical", "Basic Heavy"],
		"start_momentum": 5, "start_combo_attacker": 2,
		"bot_moves": ["Basic Technical", "Basic Heavy"],
		"show_enemy_intent": true,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_master_tech_chain",
		"title": "Master Tech Chain",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 27,
		"difficulty": 3,
		"focus_trait": "GUARD BREAK + TIRING CHAIN",
		"objective_short": "KO Sensei (5 HP) within 2 Clashes! (Inspect Sensei!)",
		"briefing_text": "Sensei has 5 HP and will play Master Block (Block 3) on Clash 1, then drop to Basic Block on Clash 2. Basic Heavy bounces off Master Block — find the Guard Break + finisher combo for the 2-clash KO!",
		"hint_text": "Clash 1: Play Master Tech (Cost 3, Guard Break, Damage 2, Tiring 1, Momentum 1) — deals 2 damage through Master Block! Clash 2: Drop Kick (Cost 3) deals 4 − 1 Block = 3 lethal damage!",
		"lesson_summary": "Master Tech (Guard Break + 2 Dmg + Tiring 1 + Momentum 1) punches straight through heavy Blocks and sets up a 3-cost finisher like Drop Kick for a clean 5-damage 2-clash burst!",
		"token_reward": 10,
		"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 6, "p1_start_sp": 6,
		"p1_cards": ["Master Tech", "Basic Heavy", "Drop Kick", "Basic Technical"],
		"p2_max_hp": 6, "p2_start_hp": 5, "p2_max_sp": 4, "p2_start_sp": 2,
		"p2_cards": ["Master Block", "Basic Block"],
		"start_momentum": 3, "start_combo_attacker": 1,
		"bot_moves": ["Master Block", "Basic Block"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	trials.append(_make_trial({
		"id": "puzzle_ten_hit_barrage",
		"title": "The Endless Barrage",
		"category": TrialData.Category.TACTICAL_PUZZLE,
		"order": 28,
		"difficulty": 3,
		"focus_trait": "QUICK + WALL + REPEAT SUPER",
		"objective_short": "KO the 9 HP Sensei within 2 Clashes using Quick's Relentless + Super! (Inspect Sensei!)",
		"briefing_text": "Sensei is a towering 9 HP boss at 0 SP (only able to play Basic Reversal), sitting at Momentum 4. You're Quick with 8 SP: you need to push Sensei all the way to the Wall (Momentum 1) on Clash 1 AND keep enough SP for your Repeat-6 Super on Clash 2!",
		"hint_text": "Basic Heavy spends 3 SP for 3 dmg (leaving only 5 SP = 5 hits = 8 total dmg, 1 short!). Instead, Clash 1: Play Roll Punch (Cost 1, Dmg 1, Mom 1, Repeat 3) — spends 3 SP for 3 dmg, pushes Mom 4 → 1 (Wall!), AND Quick's Relentless refunds +1 SP (6 SP left!). Clash 2: Unleash Ultimate Barrage (Super, Guard Break, Repeat 6) for 6 hits = 9 lethal damage!",
		"lesson_summary": "Combining Quick's Relentless SP refund (+1 SP every 3rd combo hit) with Repeat moves like Roll Punch lets you reach the Wall with extra stamina in the tank — turning Ultimate Barrage (Guard Break, Repeat 6) into a devastating multi-hit finisher!",
		"token_reward": 10,
		"p1_name": "Quick Master", "p1_class": CharacterData.ClassType.QUICK,
		"p1_max_hp": 6, "p1_start_hp": 6, "p1_max_sp": 8, "p1_start_sp": 8,
		"p1_cards": ["Roll Punch", "Ultimate Barrage", "Basic Heavy", "Basic Light"],
		"p2_max_hp": 9, "p2_start_hp": 9, "p2_max_sp": 4, "p2_start_sp": 0,
		"p2_cards": ["Basic Reversal", "Basic Dodge"],
		"start_momentum": 4, "start_combo_attacker": 1,
		"bot_moves": ["Basic Reversal", "Basic Reversal"],
		"show_enemy_intent": false,
		"turn_limit": 2, "require_enemy_ko": true,
	}))

	# ==========================================================================
	# ANIME EXPANSION DLC TRIALS (8 Trials — Gated on SettingsManager.is_anime_dlc_enabled())
	# ==========================================================================
	if SettingsManager == null or SettingsManager.is_anime_dlc_enabled():
		trials.append(_make_trial({
			"id": "passive_ascendant_form",
			"title": "Ascended Ignition",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 29,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "CHARGE + ASCENDED + DISCHARGE",
			"objective_short": "Reach Ascended Form (3 Ki) and KO Sensei in 2 Clashes",
			"briefing_text": "You start at 2 Ki with 2 SP on the Offence against Sensei's Basic Block. Ignite Ascended Form on Clash 1 so your finisher costs 0 SP and lands lethal damage on Clash 2!",
			"hint_text": "Clash 1: Play Ki Strike (Cost 2, Charge 1) to reach 3 Ki (Ascended) and chip Sensei down to 3 HP. Clash 2: Your Ascended Form discounts Ki Blast from 1 SP to 0 SP, letting you Discharge all 3 Ki for 4 damage (3 through Block)!",
			"lesson_summary": "Ascended Form (3 Ki) reduces every action's SP cost by 1 (min 0) and grants +1 Momentum — and stays active for the clash that Discharges your Ki!",
			"token_reward": 8,
			"p1_name": "Ascendant Trainee", "p1_class": CharacterData.ClassType.ASCENDANT,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 3, "p1_start_sp": 2,
			"start_p1_ki": 2,
			"p1_cards": ["Ki Strike", "Ki Blast", "Basic Light"],
			"p2_max_hp": 4, "p2_start_hp": 4, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Block"],
			"start_momentum": 3, "start_combo_attacker": 1,
			"bot_moves": ["Basic Block", "Basic Block"],
			"show_enemy_intent": true,
			"turn_limit": 2, "require_enemy_ko": true,
		}))

		trials.append(_make_trial({
			"id": "puzzle_ki_instant_transmission",
			"title": "Blink Step",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 30,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "DISCHARGE: DODGE",
			"objective_short": "Survive Sensei's Cost 3 Basic Heavy with 0 damage taken (1 Clash)",
			"briefing_text": "You're at 1 HP with 2 Ki banked. Basic Dodge only stops Cost 2 or lower, and Basic Block can't stop 3 damage. Discharge your Ki to vanish!",
			"hint_text": "Play Instant Transmission (Cost 1, Dodge 1, Discharge: Dodge). Spending 2 Ki boosts it to Dodge 3 — completely evading Sensei's Cost 3 Basic Heavy!",
			"lesson_summary": "Targeted Discharge scales defensive stats too: Instant Transmission turns 2 Ki into Dodge 3, negating heavy Cost 3 attacks outright.",
			"token_reward": 8,
			"p1_name": "Ascendant", "p1_class": CharacterData.ClassType.ASCENDANT,
			"p1_max_hp": 5, "p1_start_hp": 1, "p1_max_sp": 3, "p1_start_sp": 2,
			"start_p1_ki": 2,
			"p1_cards": ["Instant Transmission", "Basic Block", "Basic Dodge"],
			"p2_max_hp": 10, "p2_start_hp": 10, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Heavy"],
			"start_momentum": 5, "start_combo_attacker": 2,
			"bot_moves": ["Basic Heavy"],
			"show_enemy_intent": true,
			"turn_limit": 1, "max_p1_damage_taken": 0,
		}))

		trials.append(_make_trial({
			"id": "puzzle_ki_barrage_flurry",
			"title": "Volley Overload",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 31,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "DISCHARGE: REPEAT",
			"objective_short": "KO the 4 HP Sensei in 1 Clash using Ascended Ki Barrage",
			"briefing_text": "You're Ascended (3 Ki) with only 1 SP left against Sensei's Basic Dodge. Unleash a free multi-hit volley!",
			"hint_text": "Play Ki Barrage (Cost 1 → 0 SP from Ascended, Discharge: Repeat). Spending 3 Ki adds 3 FREE Repeat hits (4 hits total) whose combined cost beats Basic Dodge — dealing 4 lethal damage!",
			"lesson_summary": "Discharge: Repeat adds extra hits without charging extra SP, making Ki Barrage devastating even when your stamina bar is almost empty.",
			"token_reward": 8,
			"p1_name": "Ascendant", "p1_class": CharacterData.ClassType.ASCENDANT,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 3, "p1_start_sp": 1,
			"start_p1_ki": 3,
			"p1_cards": ["Ki Barrage", "Basic Light", "Basic Heavy"],
			"p2_max_hp": 4, "p2_start_hp": 4, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Dodge"],
			"start_momentum": 3, "start_combo_attacker": 1,
			"bot_moves": ["Basic Dodge"],
			"show_enemy_intent": true,
			"turn_limit": 1, "require_enemy_ko": true,
		}))

		trials.append(_make_trial({
			"id": "puzzle_ki_spirit_beam_ko",
			"title": "Maximum Discharge",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 32,
			"difficulty": 3,
			"expansion_id": "anime_dlc",
			"focus_trait": "SUPER + DISCHARGE: DAMAGE",
			"objective_short": "Shatter Perfect Block and KO the 5 HP Sensei in 1 Clash",
			"briefing_text": "Sensei is pinned at the Wall (Momentum 1) hiding behind Perfect Block (Block 4). You're Ascended at 3 Ki with your Super unlocked — fire everything!",
			"hint_text": "Play Spirit Beam (Super, Cost 1 → 0 SP Ascended, Guard Break, Dmg 2 + 3 Ki = 5 Dmg) to pierce straight through Block 4 for an instant KO!",
			"lesson_summary": "Spirit Beam is the ultimate Ki payoff: a fully charged 3-Ki Ascended Spirit Beam fires for 0 SP, breaks Guard, and deals 5 lethal damage!",
			"token_reward": 10,
			"p1_name": "Ascendant Master", "p1_class": CharacterData.ClassType.ASCENDANT,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 3, "p1_start_sp": 1,
			"start_p1_ki": 3,
			"p1_cards": ["Spirit Beam", "Basic Light", "Basic Heavy"],
			"p2_max_hp": 5, "p2_start_hp": 5, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Perfect Block"],
			"start_momentum": 1, "start_combo_attacker": 1,
			"bot_moves": ["Perfect Block"],
			"show_enemy_intent": true,
			"turn_limit": 1, "require_enemy_ko": true,
		}))

		trials.append(_make_trial({
			"id": "passive_shinobi_clone",
			"title": "Shadow Duplicate",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 33,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "SHADOW CLONE + DODGE",
			"objective_short": "Create a Shadow Clone with Dodge and KO Sensei on Clash 2",
			"briefing_text": "Sensei steps back with Basic Positioning (Cost 0, Fall Back 1). Dodge cleanly to spawn a Shadow Clone as Momentum shifts to your side, then trigger Ambush to break through Basic Block!",
			"hint_text": "Clash 1: Play Shadow Step (Dodge 2 vs Cost 0) to spawn a Shadow Clone. Clash 2: Play Kunai Toss (Dmg 1, Ambush) — your Clone triggers Ambush (Guard Break) for 1 lethal damage through Block!",
			"lesson_summary": "Shinobi's passive creates a Shadow Clone whenever you cleanly Dodge an attack. Clones absorb 1 incoming damage and keep your Ambush attacks breaking Guard until they take a hit!",
			"token_reward": 8,
			"p1_name": "Shinobi Trainee", "p1_class": CharacterData.ClassType.SHINOBI,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 4,
			"p1_cards": ["Shadow Step", "Basic Block", "Kunai Toss"],
			"p2_max_hp": 1, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Positioning", "Basic Block"],
			"start_momentum": 5, "start_combo_attacker": 2,
			"bot_moves": ["Basic Positioning", "Basic Block"],
			"show_enemy_intent": true,
			"turn_limit": 2, "require_enemy_ko": true,
		}))

		trials.append(_make_trial({
			"id": "puzzle_shinobi_ambush",
			"title": "Strike From Smoke",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 34,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "SMOKE + AMBUSH",
			"objective_short": "Use Smoke to create a Clone and KO the 1 HP Sensei through Perfect Block",
			"briefing_text": "Sensei resets with Basic Positioning on Clash 1 and defends with Perfect Block (Block 4) on Clash 2. Set up a Shadow Clone from Smoke so Kunai Toss triggers Ambush (Guard Break)!",
			"hint_text": "Clash 1: Play Substitution (Dodge 1, Smoke) to create a Shadow Clone. Clash 2: Play Kunai Toss (Dmg 1, Ambush) — Ambush (Guard Break) deals 1 unblockable lethal damage while keeping your Clone up!",
			"lesson_summary": "Combining Smoke with Ambush turns even a 0-SP Kunai Toss into a Guard Break finisher without consuming your decoy Clone!",
			"token_reward": 8,
			"p1_name": "Shinobi", "p1_class": CharacterData.ClassType.SHINOBI,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 4,
			"p1_cards": ["Substitution", "Basic Block", "Kunai Toss", "Basic Light"],
			"p2_max_hp": 1, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Positioning", "Perfect Block"],
			"start_momentum": 5, "start_combo_attacker": 2,
			"bot_moves": ["Basic Positioning", "Perfect Block"],
			"show_enemy_intent": true,
			"turn_limit": 2, "require_enemy_ko": true,
		}))

		trials.append(_make_trial({
			"id": "passive_duelist_mind_game",
			"title": "Read the Room",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 35,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "TRAP + MIND GAME",
			"objective_short": "Profit from a dodged Trap to afford Grand Gambit and KO Sensei (3 Clashes)",
			"briefing_text": "You start with 2 SP. Clash 1: Sensei plays Basic Block. Clash 2: Sensei plays Basic Dodge. Clash 3: Sensei plays Basic Block. Set Trap: Block so when Sensei dodges around it, Mind Game refunds +1 SP to pay for your Cost 2 Guard Break finisher!",
			"hint_text": "Clash 1: Read the Room (Cost 0, sets Trap: Block). Clash 2: Basic Light (Cost 1 → 1 SP; Sensei dodges Trap → Mind Game +1 SP = 2 SP!). Clash 3: Grand Gambit (Cost 2, Guard Break, 2 Dmg) KOs Sensei!",
			"lesson_summary": "Duelist's Mind Game passive grants +1 SP whenever an opponent avoids your Trap, turning every face-down Trap into a win-win!",
			"token_reward": 8,
			"p1_name": "Duelist Trainee", "p1_class": CharacterData.ClassType.DUELIST,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 2,
			"p1_cards": ["Read the Room", "Basic Light", "Grand Gambit"],
			"p2_max_hp": 2, "p2_start_hp": 2, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Block", "Basic Dodge"],
			"start_momentum": 3, "start_combo_attacker": 1,
			"bot_moves": ["Basic Block", "Basic Dodge", "Basic Block"],
			"show_enemy_intent": true,
			"turn_limit": 3, "require_enemy_ko": true,
		}))

		trials.append(_make_trial({
			"id": "puzzle_duelist_trap_ko",
			"title": "Activated My Trap",
			"category": TrialData.Category.EXPANSION_MECHANICS,
			"order": 36,
			"difficulty": 2,
			"expansion_id": "anime_dlc",
			"focus_trait": "TRAP: BLOCK PAYOFF",
			"objective_short": "Spring a Trap on Sensei's Perfect Block for the KO in 2 Clashes",
			"briefing_text": "Sensei takes 1 Dmg from your opener on Clash 1, then hides behind Perfect Block (Block 4) on Clash 2. You can't break through Block 4 directly with Basic Light — spring a Trap instead!",
			"hint_text": "Clash 1: Play Read the Room (Cost 0, Dmg 1, Trap: Block) to set Trap: Block. Clash 2: When Sensei plays Perfect Block, the Trap springs for 1 unblockable damage!",
			"lesson_summary": "Traps deal 1 unblockable damage the instant your opponent plays a matching card on the next clash — beating even Perfect Block!",
			"token_reward": 8,
			"p1_name": "Duelist", "p1_class": CharacterData.ClassType.DUELIST,
			"p1_max_hp": 5, "p1_start_hp": 5, "p1_max_sp": 4, "p1_start_sp": 2,
			"p1_cards": ["Read the Room", "Basic Light", "Basic Heavy"],
			"p2_max_hp": 1, "p2_start_hp": 1, "p2_max_sp": 5, "p2_start_sp": 5,
			"p2_cards": ["Basic Block", "Perfect Block"],
			"start_momentum": 3, "start_combo_attacker": 1,
			"bot_moves": ["Basic Block", "Perfect Block"],
			"show_enemy_intent": true,
			"turn_limit": 2, "require_enemy_ko": true,
		}))

	return trials


static func _make_trial(cfg: Dictionary) -> TrialData:
	var t: TrialData = TrialData.new()
	t.id = str(cfg.get("id", ""))
	t.title = str(cfg.get("title", ""))
	t.category = cfg.get("category", TrialData.Category.INTERACTION_DRILL) as TrialData.Category
	t.order = int(cfg.get("order", 0))
	t.difficulty = int(cfg.get("difficulty", 1))
	t.focus_trait = str(cfg.get("focus_trait", ""))
	t.objective_short = str(cfg.get("objective_short", ""))
	t.briefing_text = str(cfg.get("briefing_text", ""))
	t.hint_text = str(cfg.get("hint_text", ""))
	t.lesson_summary = str(cfg.get("lesson_summary", ""))
	t.token_reward = int(cfg.get("token_reward", 5))
	t.environment = str(cfg.get("environment", "Dojo"))
	t.expansion_id = str(cfg.get("expansion_id", ""))
	t.start_p1_ki = int(cfg.get("start_p1_ki", 0))

	t.p1_name = str(cfg.get("p1_name", "Challenger"))
	t.p1_class = cfg.get("p1_class", CharacterData.ClassType.NONE) as CharacterData.ClassType
	t.p1_max_hp = int(cfg.get("p1_max_hp", 10))
	t.p1_start_hp = int(cfg.get("p1_start_hp", t.p1_max_hp))
	t.p1_max_sp = int(cfg.get("p1_max_sp", 5))
	t.p1_start_sp = int(cfg.get("p1_start_sp", t.p1_max_sp))
	for cn: String in cfg.get("p1_cards", []):
		t.p1_card_names.append(cn)

	t.p2_name = str(cfg.get("p2_name", "Sensei"))
	t.p2_class = cfg.get("p2_class", CharacterData.ClassType.NONE) as CharacterData.ClassType
	t.p2_max_hp = int(cfg.get("p2_max_hp", 10))
	t.p2_start_hp = int(cfg.get("p2_start_hp", t.p2_max_hp))
	t.p2_max_sp = int(cfg.get("p2_max_sp", 5))
	t.p2_start_sp = int(cfg.get("p2_start_sp", t.p2_max_sp))
	for cn: String in cfg.get("p2_cards", []):
		t.p2_card_names.append(cn)

	t.start_momentum = int(cfg.get("start_momentum", 0))
	t.start_combo_attacker = int(cfg.get("start_combo_attacker", 0))
	t.start_priority_player = int(cfg.get("start_priority_player", 1))
	t.start_p1_opening = int(cfg.get("start_p1_opening", 0))
	t.start_p2_opening = int(cfg.get("start_p2_opening", 0))
	t.start_p1_opportunity = int(cfg.get("start_p1_opportunity", 0))
	t.start_p2_opportunity = int(cfg.get("start_p2_opportunity", 0))
	t.start_p1_must_opener = bool(cfg.get("start_p1_must_opener", false))
	t.start_p2_must_opener = bool(cfg.get("start_p2_must_opener", false))
	t.start_p1_statuses = cfg.get("start_p1_statuses", {})
	t.start_p2_statuses = cfg.get("start_p2_statuses", {})

	for bm: String in cfg.get("bot_moves", []):
		t.bot_moves.append(bm)
	t.show_enemy_intent = bool(cfg.get("show_enemy_intent", true))

	t.turn_limit = int(cfg.get("turn_limit", 1))
	t.require_enemy_ko = bool(cfg.get("require_enemy_ko", false))
	t.max_p1_damage_taken = int(cfg.get("max_p1_damage_taken", -1))
	t.require_p1_attacker = bool(cfg.get("require_p1_attacker", false))
	t.require_p1_parry = bool(cfg.get("require_p1_parry", false))
	t.min_p1_sp_end = int(cfg.get("min_p1_sp_end", -1))
	t.min_damage_to_p2 = int(cfg.get("min_damage_to_p2", 0))
	return t
