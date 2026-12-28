extends RefCounted
class_name BattleHoverPreview

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")


static func build_hover_preview(card: ActionData, effective_cost: int, ctx: Dictionary, active_input_player: int) -> Dictionary:
	if card == null:
		return {}
	var pid: int = int(ctx.get("player_id", active_input_player))
	var actor: CharacterData = GameManager.p1_data if pid == 1 else GameManager.p2_data
	if actor == null:
		return {}

	var is_special: bool = bool(ctx.get("is_special", false))
	var rage_on: bool = bool(ctx.get("rage", false))
	var tech_idx: int = int(ctx.get("tech_idx", 0))
	var opp_val: int = int(ctx.get("opportunity", 0))
	var feint_on: bool = bool(ctx.get("feint_mode", false))

	var sim_card: ActionData = card
	if not is_special and tech_idx > 0:
		sim_card = CombatRulesScript.apply_technique(card, tech_idx)

	var hits: int = 1
	if not is_special and not feint_on:
		hits = maxi(1, GameManager.get_effective_repeat_count(actor, sim_card, opp_val, false, rage_on))

	var total_cost: int = effective_cost
	if not is_special and not feint_on and hits > 1:
		var single_cost: int = maxi(0, sim_card.cost)
		var first_cost: int = maxi(0, single_cost - opp_val)
		total_cost = first_cost + single_cost * (hits - 1)

	var sp_spend: int = 0
	var hp_spend: int = 0
	var used_rage: bool = false
	if rage_on and actor.can_pay_with_hp and total_cost > 0:
		hp_spend = total_cost
		used_rage = true
	elif actor.current_sp >= total_cost:
		sp_spend = total_cost
	elif actor.can_pay_with_hp and (actor.current_sp + actor.current_hp) > total_cost:
		sp_spend = actor.current_sp
		hp_spend = total_cost - sp_spend
		used_rage = true

	var sp_gain: int = 0
	var hp_gain: int = 0
	if not is_special or card.is_struggle:
		var rec_per_hit: int = sim_card.recover_value + (1 if (sim_card.type == ActionData.Type.DEFENCE and sim_card.damage == 0) else 0)
		sp_gain = rec_per_hit * hits
		hp_gain = sim_card.heal_value * hits

	var sp_after: int = clampi(actor.current_sp - sp_spend + sp_gain, 0, actor.max_sp)
	var hp_after: int = clampi(actor.current_hp - hp_spend + hp_gain, 0, actor.max_hp)
	var sp_delta: int = sp_after - actor.current_sp
	var hp_delta: int = hp_after - actor.current_hp

	var cur_mom: int = GameManager.state.momentum
	var mom_gain: int = (sim_card.momentum_gain * hits) + (opp_val if not is_special else 0)
	var fb_total: int = sim_card.fall_back_value * hits
	var own_wall: int = GameManager.TOTAL_MOMENTUM_SLOTS if pid == 1 else 1
	var wall_crush_risk: bool = (cur_mom > 0 and fb_total > 0 and ((pid == 1 and cur_mom >= own_wall) or (pid == 2 and cur_mom <= own_wall)))
	var proj_mom: int = cur_mom
	var mom_str: String = ""
	var preview_slot: int = 0
	var preview_warning: bool = false

	if cur_mom == 0:
		if sim_card.type == ActionData.Type.OFFENCE and sim_card.is_opener:
			proj_mom = GameManager.MOMENTUM_P1_MAX if pid == 1 else GameManager.MOMENTUM_P2_START
			mom_str = "[color=#7fd8ff]Win Clash → Slot %d[/color]" % proj_mom
			preview_slot = proj_mom
	else:
		var net_delta: int = (-mom_gain + (0 if wall_crush_risk else fb_total)) if pid == 1 else (mom_gain - (0 if wall_crush_risk else fb_total))
		proj_mom = GameManager.clamp_momentum(cur_mom + net_delta)
		if wall_crush_risk:
			mom_str = "[color=#ff4d4d][b]⚠ WALL CRUSH (-%d SP/HP)[/b][/color]" % fb_total
			preview_slot = own_wall
			preview_warning = true
		elif proj_mom != cur_mom:
			mom_str = "[color=#ffd966]Mom %d → %d[/color]" % [cur_mom, proj_mom]
			preview_slot = proj_mom

	var parts: Array[String] = []
	var sp_color: String = "#73ff8c" if sp_delta > 0 else ("#7fd8ff" if sp_delta < 0 else "#cccccc")
	var sp_sign: String = "+" if sp_delta > 0 else ""
	parts.append("[color=%s]SP %d→%d (%s%d)[/color]" % [sp_color, actor.current_sp, sp_after, sp_sign, sp_delta])

	if hp_delta != 0:
		var hp_color: String = "#73ff8c" if hp_delta > 0 else "#ff6666"
		var hp_sign: String = "+" if hp_delta > 0 else ""
		parts.append("[color=%s]HP %d→%d (%s%d)[/color]" % [hp_color, actor.current_hp, hp_after, hp_sign, hp_delta])

	var dmg_mod: int = 0
	for mod: BaseModifierData in CombatRulesScript.get_all_modifiers_for(pid):
		dmg_mod += mod.damage_modifier
	var bide_bonus: int = actor.patient_bide_stacks if actor.patient_bide_stacks > 0 else (1 if actor.patient_buff_active else 0)
	if sim_card.type != ActionData.Type.OFFENCE:
		bide_bonus = 0

	if sim_card.damage > 0:
		var per_hit_dmg: int = maxi(0, sim_card.damage + dmg_mod + bide_bonus)
		var total_dmg: int = per_hit_dmg * hits
		var dmg_tag: String = "[color=#ff9966]DMG %d[/color]" % total_dmg
		if hits > 1:
			dmg_tag += " [color=#ffd966](×%d)[/color]" % hits
		if bide_bonus > 0:
			dmg_tag += " [color=#4dffff][BIDE +%d][/color]" % bide_bonus
		elif dmg_mod > 0:
			dmg_tag += " [color=#ffd966][+%d MOD][/color]" % dmg_mod
		parts.append(dmg_tag)

	if mom_str != "":
		parts.append(mom_str)

	var badges: Array[String] = []
	var opp_char: CharacterData = GameManager.p2_data if pid == 1 else GameManager.p1_data
	var my_opening: int = GameManager.state.p1_opening_stat if pid == 1 else GameManager.state.p2_opening_stat
	if sim_card.damage > 0 and opp_char != null and opp_char.current_hp > 0:
		var est_total: int = maxi(0, sim_card.damage + dmg_mod + bide_bonus) * hits
		if est_total >= opp_char.current_hp:
			badges.append("[color=#ff4444][b]☠ LETHAL[/b][/color]")
	if sim_card.guard_break:
		badges.append("[color=#ffaa33]⚔ GUARD BREAK[/color]")
	if sim_card.counter_value > 0 and my_opening > 0:
		badges.append("[color=#66ffcc]⚡ COUNTER READY[/color]")
	if sim_card.is_parry:
		badges.append("[color=#66ccff]🛡 PARRY[/color]")
	if sim_card.type == ActionData.Type.OFFENCE and opp_char != null and opp_char.current_sp == 0:
		badges.append("[color=#ffd966]OPP 0 SP[/color]")
	if opp_val > 0 and not is_special:
		badges.append("[color=#ffe066]OPPORTUNITY -%d SP / +%d MOM[/color]" % [opp_val, opp_val])
	if actor.is_ascended() and not is_special:
		badges.append("[color=#ffd966]✦ ASCENDED -1 SP / +1 MOM[/color]")
	if sim_card.charge_value > 0 and not is_special:
		badges.append("[color=#40ecff]CHARGE +%d KI[/color]" % (sim_card.charge_value * hits))
	if sim_card.discharge_target != ActionData.DischargeTarget.NONE and actor.current_ki > 0 and not is_special:
		badges.append("[color=#ffd966]%s (+%d)[/color]" % [sim_card.get_discharge_label().to_upper(), actor.current_ki])
	if actor.shadow_clone_active and not is_special:
		badges.append("[color=#c084fc]CLONE ACTIVE (-1 TAKEN · AMBUSH READY)[/color]")
	if sim_card.is_ambush and not is_special:
		badges.append("[color=#d8b4fe]AMBUSH[/color]")
	if sim_card.is_smoke and not is_special:
		badges.append("[color=#c084fc]SMOKE (CREATE CLONE)[/color]")
	var my_trap: int = (GameManager.state.p1_active_trap if pid == 1 else GameManager.state.p2_active_trap) if GameManager.state != null else 0
	if not is_special and ActionData.card_triggers_trap(sim_card, my_trap):
		badges.append("[color=#ff5566][b]⚠ TRIGGERS TRAP (-1 HP)[/b][/color]")
	if sim_card.trap_condition != ActionData.TrapCondition.NONE and not is_special:
		badges.append("[color=#ffb84d]SETS %s[/color]" % sim_card.get_trap_label().to_upper())
	if tech_idx == 1:
		badges.append("[color=#7fd8ff]TECH: +OPENER[/color]")
	elif tech_idx == 2:
		badges.append("[color=#7fd8ff]TECH: +TIRING 1[/color]")
	elif tech_idx == 3:
		badges.append("[color=#7fd8ff]TECH: +MOM 1[/color]")
	if used_rage:
		badges.append("[color=#ff5555]RAGE ACTIVE[/color]")

	var header: String = "[b][color=#ffffff]PREVIEW:[/color][/b] " + "  ·  ".join(parts)
	if not badges.is_empty():
		header += "\n" + "  ·  ".join(badges)

	return {
		"pid": pid,
		"header": header,
		"sp_after": sp_after,
		"hp_after": hp_after,
		"sp_delta": sp_delta,
		"hp_delta": hp_delta,
		"used_rage": used_rage,
		"preview_slot": preview_slot,
		"preview_warning": preview_warning,
	}


static func check_opener_scout(player_id: int, effects_ctrl: Node) -> void:
	if GameManager.state.momentum != 0 or not GameManager.has_reveal_enemy_opener(player_id):
		return
	var enemy_id: int = 2 if player_id == 1 else 1
	var enemy_queue: ActionData = GameManager.state.p2_action_queue if enemy_id == 2 else GameManager.state.p1_action_queue
	var enemy_data: CharacterData = GameManager.p2_data if enemy_id == 2 else GameManager.p1_data
	if enemy_queue != null:
		effects_ctrl.call("show_bark", enemy_id, "Scouted: " + enemy_queue.display_name + "!")
	elif enemy_data != null:
		var likely_opener: ActionData = null
		for card: ActionData in enemy_data.deck:
			if card.type == ActionData.Type.OFFENCE and card.is_opener and card.cost <= enemy_data.current_sp:
				if likely_opener == null or card.damage > likely_opener.damage:
					likely_opener = card
		if likely_opener != null:
			effects_ctrl.call("show_bark", enemy_id, "Likely Opener: " + likely_opener.display_name)
