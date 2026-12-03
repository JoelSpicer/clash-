class_name FightTapeStore
extends RefCounted

const SAVE_PATH: String = "user://fight_tapes.json"
const MAX_TAPES: int = 5


static func begin_tape(
	p1_name: String,
	p1_class: String,
	p1_max_hp: int,
	p1_max_sp: int,
	p2_name: String,
	p2_class: String,
	p2_max_hp: int,
	p2_max_sp: int,
	env_name: String,
	total_mom: int
) -> Dictionary:
	return {
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"env": env_name,
		"total_mom": maxi(2, total_mom),
		"p1_name": p1_name,
		"p1_class": p1_class,
		"p1_max_hp": maxi(1, p1_max_hp),
		"p1_max_sp": maxi(1, p1_max_sp),
		"p2_name": p2_name,
		"p2_class": p2_class,
		"p2_max_hp": maxi(1, p2_max_hp),
		"p2_max_sp": maxi(1, p2_max_sp),
		"winner_id": 0,
		"turning_point_clash": 0,
		"clashes": [],
	}


static func record_clash(tape: Dictionary, entry: Dictionary) -> void:
	if tape.is_empty():
		return
	var clashes: Array = tape.get("clashes", [])
	var item: Dictionary = entry.duplicate(true)
	item["clash"] = clashes.size() + 1
	clashes.append(item)
	tape["clashes"] = clashes


static func compute_turning_point(tape: Dictionary) -> int:
	var clashes: Array = tape.get("clashes", [])
	if clashes.is_empty():
		return 0
	var best_clash: int = 1
	var best_score: int = -1
	for c_var: Variant in clashes:
		if not (c_var is Dictionary):
			continue
		var c: Dictionary = c_var as Dictionary
		var score: int = int(c.get("p1_dmg", 0)) * 3 + int(c.get("p2_dmg", 0)) * 3
		score += absi(int(c.get("post_mom", 0)) - int(c.get("pre_mom", 0)))
		var tags: Array = c.get("tags", [])
		for t: Variant in tags:
			var ts: String = str(t)
			if ts in ["PARRY", "REVERSAL", "WALL CRUSH", "SUPER", "GUARD BREAK"]:
				score += 4
			elif ts == "KO":
				score += 2
		if score >= best_score:
			best_score = score
			best_clash = int(c.get("clash", 1))
	return best_clash


static func finish_and_save_tape(tape: Dictionary, winner_id: int, path: String = SAVE_PATH) -> Dictionary:
	if tape.is_empty():
		return {}
	tape["winner_id"] = winner_id
	tape["turning_point_clash"] = compute_turning_point(tape)

	# Avoid polluting user:// during headless balance simulations unless a custom test path is passed
	if DisplayServer.get_name() == "headless" and path == SAVE_PATH:
		return tape

	var tapes: Array[Dictionary] = load_tapes(path)
	tapes.push_front(tape.duplicate(true))
	while tapes.size() > MAX_TAPES:
		tapes.pop_back()
	save_tapes(tapes, path)
	return tape


static func save_tapes(tapes: Array[Dictionary], path: String = SAVE_PATH) -> bool:
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(tapes, "  "))
	file.close()
	return DirAccess.rename_absolute(tmp_path, path) == OK


static func load_tapes(path: String = SAVE_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return out
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Array:
		for item: Variant in parsed:
			if item is Dictionary:
				out.append(item as Dictionary)
	return out


static func get_latest_tape(path: String = SAVE_PATH) -> Dictionary:
	var tapes: Array[Dictionary] = load_tapes(path)
	return tapes[0] if not tapes.is_empty() else {}
