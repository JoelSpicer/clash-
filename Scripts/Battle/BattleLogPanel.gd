extends Node
class_name BattleLogPanel

var _combat_log: Control
var _log_tween: Tween = null
var _prev_p1_stats: Dictionary = { "hp": 0, "sp": 0 }
var _prev_p2_stats: Dictionary = { "hp": 0, "sp": 0 }


func setup(combat_log: Control) -> void:
	_combat_log = combat_log


func add_log(text: String) -> void:
	if _combat_log:
		_combat_log.call("add_log", text)


func add_clash_log(winner_id: int, p1_card: ActionData, p2_card: ActionData) -> void:
	if _combat_log:
		_combat_log.call("add_clash_log", winner_id, p1_card, p2_card)


func toggle_drawer(toggled_on: bool) -> void:
	if not toggled_on and _combat_log and _combat_log.has_method("hide_tooltip"):
		_combat_log.call("hide_tooltip")
	if _log_tween != null and _log_tween.is_valid():
		_log_tween.kill()
	var target_x: float = 12.0 if toggled_on else -400.0
	_log_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_log_tween.tween_property(_combat_log, "position:x", target_x, 0.4)


func log_stat_changes() -> void:
	if not _combat_log or not GameManager.p1_data or not GameManager.p2_data:
		return
	var p1_cur: Dictionary = { "hp": GameManager.p1_data.current_hp, "sp": GameManager.p1_data.current_sp }
	var p2_cur: Dictionary = { "hp": GameManager.p2_data.current_hp, "sp": GameManager.p2_data.current_sp }
	var p1_diff: Dictionary = { "hp": p1_cur["hp"] - _prev_p1_stats["hp"], "sp": p1_cur["sp"] - _prev_p1_stats["sp"] }
	var p2_diff: Dictionary = { "hp": p2_cur["hp"] - _prev_p2_stats["hp"], "sp": p2_cur["sp"] - _prev_p2_stats["sp"] }
	_combat_log.call("add_round_summary", p1_diff, p2_diff, GameManager.state.momentum)
	snapshot_stats()


func snapshot_stats() -> void:
	if GameManager.p1_data:
		_prev_p1_stats = { "hp": GameManager.p1_data.current_hp, "sp": GameManager.p1_data.current_sp }
	if GameManager.p2_data:
		_prev_p2_stats = { "hp": GameManager.p2_data.current_hp, "sp": GameManager.p2_data.current_sp }
