extends RefCounted
class_name MatchSyncService

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")


static func build_snapshot_payload(gm: Node, run_mgr: Node) -> Dictionary:
	return {
		"match_state": gm.state.to_dict(),
		"p1_hp": gm.p1_data.current_hp,
		"p1_sp": gm.p1_data.current_sp,
		"p2_hp": gm.p2_data.current_hp,
		"p2_sp": gm.p2_data.current_sp,
		"p1_statuses": gm.p1_data.statuses.duplicate(true),
		"p2_statuses": gm.p2_data.statuses.duplicate(true),
		"p1_combo": gm.p1_data.combo_action_count,
		"p2_combo": gm.p2_data.combo_action_count,
		"p1_bide": gm.p1_data.patient_buff_active,
		"p2_bide": gm.p2_data.patient_buff_active,
		"p1_bide_stacks": gm.p1_data.patient_bide_stacks,
		"p2_bide_stacks": gm.p2_data.patient_bide_stacks,
		"p1_ki": gm.p1_data.current_ki,
		"p2_ki": gm.p2_data.current_ki,
		"p1_clone": gm.p1_data.shadow_clone_active,
		"p2_clone": gm.p2_data.shadow_clone_active,
		"p1_used_super": gm.p1_data.has_used_super,
		"p2_used_super": gm.p2_data.has_used_super,
		"p1_locked_card_data": CombatRulesScript.serialize_action_snapshot(gm.state.p1_locked_card),
		"p2_locked_card_data": CombatRulesScript.serialize_action_snapshot(gm.state.p2_locked_card),
		"checksum": CombatSnapshotScript.from_game_manager(gm, run_mgr).compute_checksum(),
	}


static func apply_snapshot_payload(gm: Node, run_mgr: Node, snapshot: Dictionary) -> void:
	var local_checksum: int = CombatSnapshotScript.from_game_manager(gm, run_mgr).compute_checksum()
	var remote_checksum: int = int(snapshot.get("checksum", -1))
	if remote_checksum >= 0 and local_checksum != remote_checksum:
		DebugLog.log("⚠️ [SYNC CHECK] State diverged (local=" + str(local_checksum) + ", server=" + str(remote_checksum) + "). Enforcing server snapshot.")
	else:
		DebugLog.log("📥 [CLIENT] Received Authoritative Snapshot. Enforcing server math.")

	gm.p1_data.current_hp = int(snapshot.get("p1_hp", gm.p1_data.current_hp))
	gm.p1_data.current_sp = int(snapshot.get("p1_sp", gm.p1_data.current_sp))
	gm.p2_data.current_hp = int(snapshot.get("p2_hp", gm.p2_data.current_hp))
	gm.p2_data.current_sp = int(snapshot.get("p2_sp", gm.p2_data.current_sp))
	if snapshot.has("p1_statuses"):
		gm.p1_data.statuses = (snapshot["p1_statuses"] as Dictionary).duplicate(true)
	if snapshot.has("p2_statuses"):
		gm.p2_data.statuses = (snapshot["p2_statuses"] as Dictionary).duplicate(true)
	gm.p1_data.combo_action_count = int(snapshot.get("p1_combo", gm.p1_data.combo_action_count))
	gm.p2_data.combo_action_count = int(snapshot.get("p2_combo", gm.p2_data.combo_action_count))
	gm.p1_data.patient_buff_active = bool(snapshot.get("p1_bide", gm.p1_data.patient_buff_active))
	gm.p2_data.patient_buff_active = bool(snapshot.get("p2_bide", gm.p2_data.patient_buff_active))
	gm.p1_data.patient_bide_stacks = int(snapshot.get("p1_bide_stacks", 1 if gm.p1_data.patient_buff_active else 0))
	gm.p2_data.patient_bide_stacks = int(snapshot.get("p2_bide_stacks", 1 if gm.p2_data.patient_buff_active else 0))
	gm.p1_data.current_ki = int(snapshot.get("p1_ki", gm.p1_data.current_ki))
	gm.p2_data.current_ki = int(snapshot.get("p2_ki", gm.p2_data.current_ki))
	gm.p1_data.shadow_clone_active = bool(snapshot.get("p1_clone", gm.p1_data.shadow_clone_active))
	gm.p2_data.shadow_clone_active = bool(snapshot.get("p2_clone", gm.p2_data.shadow_clone_active))
	gm.p1_data.has_used_super = bool(snapshot.get("p1_used_super", gm.p1_data.has_used_super))
	gm.p2_data.has_used_super = bool(snapshot.get("p2_used_super", gm.p2_data.has_used_super))

	var ms_data: Dictionary = snapshot.get("match_state", {})
	gm.state.from_dict(ms_data)

	var p1_locked_dict: Dictionary = snapshot.get("p1_locked_card_data", {})
	var p2_locked_dict: Dictionary = snapshot.get("p2_locked_card_data", {})
	if not p1_locked_dict.is_empty():
		gm.state.p1_locked_card = CombatRulesScript.deserialize_action_snapshot(p1_locked_dict)
	else:
		var p1_card_name: String = str(ms_data.get("p1_locked_card_name", ""))
		gm.state.p1_locked_card = ClassFactory.find_action_resource(p1_card_name) if p1_card_name != "" else null
	if not p2_locked_dict.is_empty():
		gm.state.p2_locked_card = CombatRulesScript.deserialize_action_snapshot(p2_locked_dict)
	else:
		var p2_card_name: String = str(ms_data.get("p2_locked_card_name", ""))
		gm.state.p2_locked_card = ClassFactory.find_action_resource(p2_card_name) if p2_card_name != "" else null
