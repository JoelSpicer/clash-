extends RefCounted
class_name SaveBackupStore

const BACKUP_PREFIX: String = "CLASH_SAVE1:"
const SCHEMA_VERSION: int = 1

const JSON_STORE_PATHS: Array[String] = [
	"user://boss_rush.json",
	"user://bounties.json",
	"user://card_collection.json",
	"user://circuit_hall_of_fame.json",
	"user://cup_bracket.json",
	"user://daily_challenge.json",
	"user://fight_tapes.json",
	"user://gauntlet_save.json",
	"user://palettes.json",
	"user://sealed_draft.json",
]

const EXTRA_SAVE_FILES: Array[String] = [
	"user://global_save.tres",
	"user://onboarding_seen.flag",
]

const SAVE_SUBDIRS: Array[String] = [
	"user://saves/",
	"user://custom_fighters/",
]


static func wipe_all_progress() -> void:
	for p: String in JSON_STORE_PATHS:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	for p: String in EXTRA_SAVE_FILES:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	for dir_path: String in SAVE_SUBDIRS:
		_clear_directory_files(dir_path)

	if RunManager != null:
		RunManager.clear_active_run_state()
		RunManager.meta_data = GlobalSaveData.new()
		RunManager._save_global_data()
	CardCollectionStore.invalidate_cache()


static func export_backup_code() -> String:
	var meta_dict: Dictionary = {}
	if RunManager != null and RunManager.meta_data != null:
		var md: GlobalSaveData = RunManager.meta_data
		meta_dict = {
			"circuit_tokens": md.circuit_tokens,
			"unlocked_sponsors": md.unlocked_sponsors.duplicate(),
			"unlocked_classes": md.unlocked_classes.duplicate(),
			"seen_menu_tutorials": md.seen_menu_tutorials.duplicate(true),
			"completed_trials": md.completed_trials.duplicate(),
			"career_stats": md.career_stats.duplicate(true),
			"match_history": md.match_history.duplicate(true),
			"unlocked_achievements": md.unlocked_achievements.duplicate(),
			"active_title": md.active_title,
		}

	var stores: Dictionary = {}
	for p: String in JSON_STORE_PATHS:
		if FileAccess.file_exists(p):
			var txt: String = FileAccess.get_file_as_string(p)
			if txt != "":
				stores[p.get_file()] = txt

	var custom_fighters: Dictionary = {}
	var cf_dir: DirAccess = DirAccess.open("user://custom_fighters/")
	if cf_dir != null:
		cf_dir.list_dir_begin()
		var fname: String = cf_dir.get_next()
		while fname != "":
			if not cf_dir.current_is_dir() and fname.ends_with(".json"):
				var full: String = "user://custom_fighters/" + fname
				var ftxt: String = FileAccess.get_file_as_string(full)
				if ftxt != "":
					custom_fighters[fname] = ftxt
			fname = cf_dir.get_next()
		cf_dir.list_dir_end()

	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"meta": meta_dict,
		"stores": stores,
		"custom_fighters": custom_fighters,
	}
	var json_str: String = JSON.stringify(payload)
	return BACKUP_PREFIX + Marshalls.utf8_to_base64(json_str)


static func import_backup_code(raw_code: String) -> Dictionary:
	var trimmed: String = raw_code.strip_edges()
	if not trimmed.begins_with(BACKUP_PREFIX):
		return { "ok": false, "error": "Invalid code prefix (expected CLASH_SAVE1:)." }

	var b64: String = trimmed.substr(BACKUP_PREFIX.length())
	if b64.is_empty():
		return { "ok": false, "error": "Backup code is empty." }

	var json_str: String = Marshalls.base64_to_utf8(b64)
	if json_str.is_empty():
		return { "ok": false, "error": "Could not decode base64 payload." }

	var parsed: Variant = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		return { "ok": false, "error": "Malformed JSON payload." }

	var payload: Dictionary = parsed as Dictionary
	if int(payload.get("schema_version", 0)) != SCHEMA_VERSION:
		return { "ok": false, "error": "Unsupported backup schema version." }

	var stores: Variant = payload.get("stores", {})
	if stores is Dictionary:
		var stores_dict: Dictionary = stores as Dictionary
		for p: String in JSON_STORE_PATHS:
			var key: String = p.get_file()
			if stores_dict.has(key):
				_write_text_atomic(p, str(stores_dict[key]))

	var custom_fighters: Variant = payload.get("custom_fighters", {})
	if custom_fighters is Dictionary:
		DirAccess.make_dir_recursive_absolute("user://custom_fighters/")
		var cf_dict: Dictionary = custom_fighters as Dictionary
		for fname_v: Variant in cf_dict.keys():
			var fname: String = str(fname_v).get_file()
			if fname.ends_with(".json"):
				_write_text_atomic("user://custom_fighters/" + fname, str(cf_dict[fname_v]))

	var meta_v: Variant = payload.get("meta", {})
	if meta_v is Dictionary and RunManager != null:
		var meta_d: Dictionary = meta_v as Dictionary
		var md: GlobalSaveData = GlobalSaveData.new()
		md.circuit_tokens = int(meta_d.get("circuit_tokens", 0))
		md.active_title = str(meta_d.get("active_title", ""))
		_assign_string_array(md.unlocked_sponsors, meta_d.get("unlocked_sponsors", []))
		_assign_string_array(md.unlocked_classes, meta_d.get("unlocked_classes", []))
		_assign_string_array(md.completed_trials, meta_d.get("completed_trials", []))
		_assign_string_array(md.unlocked_achievements, meta_d.get("unlocked_achievements", []))
		if meta_d.get("seen_menu_tutorials", {}) is Dictionary:
			md.seen_menu_tutorials = (meta_d["seen_menu_tutorials"] as Dictionary).duplicate(true)
		if meta_d.get("career_stats", {}) is Dictionary:
			md.career_stats = (meta_d["career_stats"] as Dictionary).duplicate(true)
		if meta_d.get("match_history", []) is Array:
			for entry_v: Variant in (meta_d["match_history"] as Array):
				if entry_v is Dictionary:
					md.match_history.append((entry_v as Dictionary).duplicate(true))
		RunManager.meta_data = md
		RunManager._save_global_data()

	CardCollectionStore.invalidate_cache()
	return { "ok": true, "error": "" }


static func _assign_string_array(target: Array[String], src_v: Variant) -> void:
	target.clear()
	if src_v is Array:
		for item: Variant in (src_v as Array):
			target.append(str(item))


static func _clear_directory_files(dir_path: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			DirAccess.remove_absolute(dir_path + fname)
		fname = dir.get_next()
	dir.list_dir_end()


static func _write_text_atomic(path: String, content: String) -> void:
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(content)
	f.close()
	DirAccess.rename_absolute(tmp_path, path)
