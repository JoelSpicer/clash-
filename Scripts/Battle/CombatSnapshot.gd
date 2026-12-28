extends RefCounted
class_name CombatSnapshot

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")

var match_state: MatchState = MatchState.new()
var p1: Dictionary = {}
var p2: Dictionary = {}
var rules: Dictionary = {}


func clone() -> RefCounted:
	var copy: RefCounted = get_script().new()
	var ms: MatchState = MatchState.new()
	ms.from_dict(match_state.to_dict())
	ms.p1_locked_card = match_state.p1_locked_card.duplicate() as ActionData if match_state.p1_locked_card != null else null
	ms.p2_locked_card = match_state.p2_locked_card.duplicate() as ActionData if match_state.p2_locked_card != null else null
	ms.p1_action_queue = match_state.p1_action_queue.duplicate() as ActionData if match_state.p1_action_queue != null else null
	ms.p2_action_queue = match_state.p2_action_queue.duplicate() as ActionData if match_state.p2_action_queue != null else null
	copy.match_state = ms
	copy.p1 = _clone_fighter_dict(p1)
	copy.p2 = _clone_fighter_dict(p2)
	copy.rules = rules.duplicate(true)
	return copy


static func _clone_fighter_dict(src: Dictionary) -> Dictionary:
	var out: Dictionary = src.duplicate(false)
	out["statuses"] = (src.get("statuses", {}) as Dictionary).duplicate(true)
	out["modifiers"] = (src.get("modifiers", []) as Array).duplicate()
	return out


static func _pack_fighter(c: CharacterData, modifiers: Array) -> Dictionary:
	if c == null:
		return {
			"character_name": "Fighter",
			"class_type": 0,
			"max_hp": 10,
			"current_hp": 10,
			"max_sp": 5,
			"current_sp": 5,
			"statuses": {},
			"combo_action_count": 0,
			"combo_sp_recovery_rate": 0,
			"patient_buff_active": false,
			"patient_bide_stacks": 0,
			"has_bide_mechanic": false,
			"has_ascended_mechanic": false,
			"has_shadow_clone_mechanic": false,
			"has_mind_game_mechanic": false,
			"shadow_clone_active": false,
			"current_ki": 0,
			"max_ki": CharacterData.MAX_KI,
			"has_used_super": false,
			"can_pay_with_hp": false,
			"tiring_drains_hp": false,
			"modifiers": modifiers.duplicate(),
		}
	return {
		"character_name": c.character_name,
		"class_type": int(c.class_type),
		"max_hp": c.max_hp,
		"current_hp": c.current_hp,
		"max_sp": c.max_sp,
		"current_sp": c.current_sp,
		"statuses": c.statuses.duplicate(true),
		"combo_action_count": c.combo_action_count,
		"combo_sp_recovery_rate": c.combo_sp_recovery_rate,
		"patient_buff_active": c.patient_buff_active,
		"patient_bide_stacks": c.patient_bide_stacks,
		"has_bide_mechanic": c.has_bide_mechanic,
		"has_ascended_mechanic": c.has_ascended_mechanic,
		"has_shadow_clone_mechanic": c.has_shadow_clone_mechanic,
		"has_mind_game_mechanic": c.has_mind_game_mechanic,
		"shadow_clone_active": c.shadow_clone_active,
		"current_ki": c.current_ki,
		"max_ki": c.max_ki,
		"has_used_super": c.has_used_super,
		"can_pay_with_hp": c.can_pay_with_hp,
		"tiring_drains_hp": c.tiring_drains_hp,
		"modifiers": modifiers.duplicate(),
	}


static func from_game_manager(gm: Node, rm: Node) -> RefCounted:
	var snap: RefCounted = load("res://Scripts/Battle/CombatSnapshot.gd").new()
	var gm_state: MatchState = gm.state as MatchState
	var ms: MatchState = MatchState.new()
	ms.from_dict(gm_state.to_dict())
	ms.p1_locked_card = gm_state.p1_locked_card.duplicate() as ActionData if gm_state.p1_locked_card != null else null
	ms.p2_locked_card = gm_state.p2_locked_card.duplicate() as ActionData if gm_state.p2_locked_card != null else null
	ms.p1_action_queue = gm_state.p1_action_queue.duplicate() as ActionData if gm_state.p1_action_queue != null else null
	ms.p2_action_queue = gm_state.p2_action_queue.duplicate() as ActionData if gm_state.p2_action_queue != null else null
	snap.match_state = ms

	snap.p1 = _pack_fighter(gm.p1_data as CharacterData, CombatRulesScript.get_all_modifiers_for(1))
	snap.p2 = _pack_fighter(gm.p2_data as CharacterData, CombatRulesScript.get_all_modifiers_for(2))

	var haz: Dictionary = gm.get_active_arena_hazard() if gm.has_method("get_active_arena_hazard") else {}
	snap.rules = {
		"total_momentum_slots": int(gm.TOTAL_MOMENTUM_SLOTS),
		"momentum_p1_max": int(gm.MOMENTUM_P1_MAX),
		"momentum_p2_start": int(gm.MOMENTUM_P2_START),
		"current_environment_name": str(gm.current_environment_name),
		"current_state": int(gm.current_state),
		"is_arcade_mode": bool(rm.is_arcade_mode) if rm != null else false,
		"is_daily_mode": bool(rm.is_daily_mode) if rm != null else false,
		"daily_mutator": str(rm.active_daily_mutator) if rm != null else "",
		"arena_hazard_id": str(haz.get("id", "")),
		"is_training_mode": bool(rm.is_training_mode) if rm != null else false,
		"training_auto_refill_hp": bool(rm.training_config.get("auto_refill_hp", true)) if (rm != null and rm.training_config is Dictionary) else true,
	}
	return snap


func apply_to_game_manager(gm: Node) -> void:
	var gm_state: MatchState = gm.state as MatchState
	gm_state.from_dict(match_state.to_dict())
	gm_state.p1_locked_card = match_state.p1_locked_card
	gm_state.p2_locked_card = match_state.p2_locked_card
	gm_state.p1_action_queue = match_state.p1_action_queue
	gm_state.p2_action_queue = match_state.p2_action_queue

	_apply_fighter(gm.p1_data as CharacterData, p1)
	_apply_fighter(gm.p2_data as CharacterData, p2)


static func _apply_fighter(c: CharacterData, src: Dictionary) -> void:
	if c == null:
		return
	c.current_hp = int(src.get("current_hp", c.current_hp))
	c.current_sp = int(src.get("current_sp", c.current_sp))
	c.statuses = (src.get("statuses", {}) as Dictionary).duplicate(true)
	c.combo_action_count = int(src.get("combo_action_count", c.combo_action_count))
	c.patient_buff_active = bool(src.get("patient_buff_active", c.patient_buff_active))
	c.patient_bide_stacks = int(src.get("patient_bide_stacks", c.patient_bide_stacks))
	c.current_ki = int(src.get("current_ki", c.current_ki))
	c.max_ki = int(src.get("max_ki", c.max_ki))
	c.shadow_clone_active = bool(src.get("shadow_clone_active", c.shadow_clone_active))
	c.has_used_super = bool(src.get("has_used_super", c.has_used_super))


func compute_checksum() -> int:
	var vals: Array[int] = [
		match_state.momentum,
		match_state.current_combo_attacker,
		match_state.priority_player,
		int(p1.get("current_hp", 0)),
		int(p1.get("current_sp", 0)),
		int(p1.get("current_ki", 0)),
		1 if bool(p1.get("shadow_clone_active", false)) else 0,
		(p1.get("statuses", {}) as Dictionary).size(),
		1 if match_state.p1_super_unlocked else 0,
		match_state.p1_cost_limit,
		match_state.p1_active_trap,
		int(p2.get("current_hp", 0)),
		int(p2.get("current_sp", 0)),
		int(p2.get("current_ki", 0)),
		1 if bool(p2.get("shadow_clone_active", false)) else 0,
		(p2.get("statuses", {}) as Dictionary).size(),
		1 if match_state.p2_super_unlocked else 0,
		match_state.p2_cost_limit,
		match_state.p2_active_trap,
	]
	var h: int = 17
	for v: int in vals:
		h = ((h * 31) + v) & 0x7FFFFFFF
	return h
