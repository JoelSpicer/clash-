class_name DailyChallengeStore
extends RefCounted

const SAVE_PATH: String = "user://daily_challenge.json"
const LADDER_LENGTH: int = 5
const FIRST_CLEAR_TOKENS: int = 25
const BOSS_MODIFIERS_DIR: String = "res://Data/BossModifiers/"
const ResourceCatalogScript = preload("res://Scripts/Resources/ResourceCatalog.gd")

const MUTATORS: Array[Dictionary] = [
	{
		"id": "GLASS_CANNON",
		"name": "GLASS CANNON",
		"desc": "All damaging actions deal +1 Damage, and both fighters start with -1 Max HP.",
	},
	{
		"id": "WALL_CRUSH_FRENZY",
		"name": "WALL CRUSH FRENZY",
		"desc": "Wall Crushes deal +2 bonus damage, and all bouts take place in the 6-slot Ring.",
	},
	{
		"id": "STAMINA_SURGE",
		"name": "STAMINA SURGE",
		"desc": "Both fighters gain +2 Max SP and start every bout with Opportunity 1.",
	},
	{
		"id": "DOUBLE_MOMENTUM",
		"name": "MOMENTUM SURGE",
		"desc": "All active Momentum gains are increased by +1.",
	},
	{
		"id": "IRON_DEFENCE",
		"name": "IRON GUARD",
		"desc": "All Block actions gain +1 Block, and both fighters start with +2 Barrier.",
	},
]


static func get_today_date_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system(false)
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]


static func get_seed_for_date(date_key: String) -> int:
	var h: int = 216613626
	for i: int in range(date_key.length()):
		h = ((h * 16777619) ^ date_key.unicode_at(i)) & 0x7FFFFFFF
	return maxi(1, h)


static func get_daily_config(date_key: String = "") -> Dictionary:
	var key: String = date_key if date_key != "" else get_today_date_key()
	var seed_val: int = get_seed_for_date(key)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	var mut: Dictionary = MUTATORS[rng.randi() % MUTATORS.size()]
	var envs: Array[String] = ["Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
	var arena: String = "Cage" if str(mut["id"]) == "WALL_CRUSH_FRENZY" else envs[rng.randi() % envs.size()]

	var classes: Array[CharacterData.ClassType] = [
		CharacterData.ClassType.HEAVY,
		CharacterData.ClassType.PATIENT,
		CharacterData.ClassType.QUICK,
		CharacterData.ClassType.TECHNICAL,
	]
	var bouts: Array[Dictionary] = []
	for i: int in range(LADDER_LENGTH):
		var ctype: CharacterData.ClassType = classes[rng.randi() % classes.size()]
		bouts.append({
			"bout": i + 1,
			"level": i + 1,
			"class_type": int(ctype),
			"class_name": ClassFactory.class_enum_to_string(ctype),
			"is_boss": (i == LADDER_LENGTH - 1),
			"seed": seed_val + (i + 1) * 131,
		})

	return {
		"date": key,
		"seed": seed_val,
		"mutator": mut,
		"arena": arena,
		"bouts": bouts,
	}


static func build_opponent_for_bout(config: Dictionary, bout_idx: int) -> CharacterData:
	var bouts: Array = config.get("bouts", [])
	var clamped: int = clampi(bout_idx, 0, maxi(0, bouts.size() - 1))
	var b: Dictionary = bouts[clamped] as Dictionary
	var ct: CharacterData.ClassType = int(b.get("class_type", 0)) as CharacterData.ClassType
	var lvl: int = int(b.get("level", clamped + 1))
	var is_boss: bool = bool(b.get("is_boss", false))
	var b_seed: int = int(b.get("seed", 12345))

	seed(b_seed)
	var enemy: CharacterData = ClassFactory.create_leveled_fighter(ct, lvl, false, "Daily Challenger #%d" % (clamped + 1))
	if is_boss:
		var mods: Array[EquipmentData] = []
		for res: Resource in ResourceCatalogScript.load_dir(BOSS_MODIFIERS_DIR):
			if res is EquipmentData:
				mods.append(res as EquipmentData)
		if not mods.is_empty():
			var mod_copy: EquipmentData = mods[b_seed % mods.size()].duplicate(true) as EquipmentData
			enemy.equipment.append(mod_copy)
			enemy.character_name = "Daily Boss"
	return enemy


static func load_store(path: String = SAVE_PATH) -> Dictionary:
	var default_data: Dictionary = {
		"completed_dates": [],
		"daily_streak": 0,
		"best_daily_streak": 0,
		"active_attempt": {},
	}
	if not FileAccess.file_exists(path):
		return default_data
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return default_data
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		if d.get("completed_dates", []) is Array:
			default_data["completed_dates"] = (d["completed_dates"] as Array).duplicate()
		default_data["daily_streak"] = int(d.get("daily_streak", 0))
		default_data["best_daily_streak"] = int(d.get("best_daily_streak", 0))
		if d.get("active_attempt", {}) is Dictionary:
			default_data["active_attempt"] = (d["active_attempt"] as Dictionary).duplicate(true)
	return default_data


static func save_store(data: Dictionary, path: String = SAVE_PATH) -> bool:
	if DisplayServer.get_name() == "headless" and path == SAVE_PATH:
		return true
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp_path, path) == OK


static func start_attempt(store: Dictionary, date_key: String, class_type: CharacterData.ClassType, path: String = SAVE_PATH) -> Dictionary:
	store["active_attempt"] = {
		"date": date_key,
		"class_type": int(class_type),
		"bout_index": 0,
	}
	save_store(store, path)
	return store


static func record_bout_win(store: Dictionary, path: String = SAVE_PATH) -> Dictionary:
	var att: Dictionary = store.get("active_attempt", {})
	if att.is_empty():
		return { "store": store, "cleared_daily": false, "first_clear_today": false }
	var next_idx: int = int(att.get("bout_index", 0)) + 1
	var date_key: String = str(att.get("date", get_today_date_key()))
	if next_idx >= LADDER_LENGTH:
		var completed: Array = store.get("completed_dates", [])
		var first_clear: bool = not (date_key in completed)
		if first_clear:
			completed.append(date_key)
			store["completed_dates"] = completed
			store["daily_streak"] = int(store.get("daily_streak", 0)) + 1
			store["best_daily_streak"] = maxi(int(store.get("best_daily_streak", 0)), int(store["daily_streak"]))
		store["active_attempt"] = {}
		save_store(store, path)
		return { "store": store, "cleared_daily": true, "first_clear_today": first_clear }
	att["bout_index"] = next_idx
	store["active_attempt"] = att
	save_store(store, path)
	return { "store": store, "cleared_daily": false, "first_clear_today": false }


static func record_attempt_loss(store: Dictionary, path: String = SAVE_PATH) -> Dictionary:
	store["active_attempt"] = {}
	save_store(store, path)
	return store
