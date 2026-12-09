extends RefCounted
class_name BountyStore

const STORE_PATH: String = "user://bounties.json"
const SCHEMA_VERSION: int = 1
const DAILY_COUNT: int = 3
const WEEKLY_COUNT: int = 2

const DAILY_POOL: Array[Dictionary] = [
	{ "id": "win_matches", "title": "Victory Lap", "desc": "Win 2 matches in any mode", "stat": "wins", "target": 2, "reward": 3 },
	{ "id": "land_parries", "title": "Blade Catcher", "desc": "Land 2 Parries", "stat": "parries", "target": 2, "reward": 3 },
	{ "id": "land_dodges", "title": "Phantom Step", "desc": "Land 3 Dodges", "stat": "dodges", "target": 3, "reward": 2 },
	{ "id": "land_guard_breaks", "title": "Shield Shatterer", "desc": "Land 2 Guard Breaks", "stat": "guard_breaks", "target": 2, "reward": 2 },
	{ "id": "deal_damage", "title": "Heavy Pressure", "desc": "Deal 15 total damage", "stat": "damage_dealt", "target": 15, "reward": 2 },
	{ "id": "play_matches", "title": "Sparring Session", "desc": "Complete 2 matches", "stat": "matches", "target": 2, "reward": 2 },
	{ "id": "use_supers", "title": "Limit Break", "desc": "Use 2 Super Arts", "stat": "supers_used", "target": 2, "reward": 3 },
]

const WEEKLY_POOL: Array[Dictionary] = [
	{ "id": "weekly_wins", "title": "Circuit Regular", "desc": "Win 6 matches", "stat": "wins", "target": 6, "reward": 5 },
	{ "id": "weekly_wall_crushes", "title": "Corner Specialist", "desc": "Inflict 4 Wall Crushes", "stat": "wall_crushes_inflicted", "target": 4, "reward": 6 },
	{ "id": "weekly_parries", "title": "Master of Timing", "desc": "Land 6 Parries", "stat": "parries", "target": 6, "reward": 6 },
	{ "id": "weekly_clashes", "title": "Endless Clash", "desc": "Resolve 30 Clashes", "stat": "clashes", "target": 30, "reward": 5 },
	{ "id": "weekly_supers", "title": "Signature Finish", "desc": "Use 5 Super Arts", "stat": "supers_used", "target": 5, "reward": 5 },
]


static func _get_utc_date_key(date_override: String = "") -> String:
	if date_override != "":
		return date_override
	var dt: Dictionary = Time.get_datetime_dict_from_system(true)
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]


static func _get_utc_week_key(date_override: String = "") -> String:
	var date_key: String = _get_utc_date_key(date_override)
	var parts: PackedStringArray = date_key.split("-")
	var yr: int = int(parts[0]) if parts.size() >= 1 else 2026
	var mo: int = int(parts[1]) if parts.size() >= 2 else 1
	var dy: int = int(parts[2]) if parts.size() >= 3 else 1
	var month_days: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if (yr % 4 == 0 and yr % 100 != 0) or (yr % 400 == 0):
		month_days[1] = 29
	var doy: int = dy
	for m: int in range(clampi(mo - 1, 0, 11)):
		doy += month_days[m]
	var week_num: int = clampi(((doy - 1) / 7) + 1, 1, 53)
	return "%04d-W%02d" % [yr, week_num]


static func _pick_deterministic(pool: Array[Dictionary], count: int, seed_str: String, kind: String) -> Array[Dictionary]:
	var indices: Array[int] = []
	for i: int in range(pool.size()):
		indices.append(i)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(seed_str + "_" + kind)
	for i: int in range(indices.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = indices[i]
		indices[i] = indices[j]
		indices[j] = tmp

	var out: Array[Dictionary] = []
	for k: int in range(mini(count, indices.size())):
		var tmpl: Dictionary = pool[indices[k]]
		out.append({
			"id": str(tmpl["id"]),
			"kind": kind,
			"title": str(tmpl["title"]),
			"desc": str(tmpl["desc"]),
			"stat": str(tmpl["stat"]),
			"target": int(tmpl["target"]),
			"progress": 0,
			"reward": int(tmpl["reward"]),
			"claimed": false,
		})
	return out


static func load_store(path: String = STORE_PATH, date_override: String = "") -> Dictionary:
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				data = parsed as Dictionary

	var today_key: String = _get_utc_date_key(date_override)
	var week_key: String = _get_utc_week_key(date_override)
	var dirty: bool = false

	if str(data.get("daily_date", "")) != today_key or not (data.get("daily", null) is Array) or (data.get("daily", []) as Array).is_empty():
		data["daily_date"] = today_key
		data["daily"] = _pick_deterministic(DAILY_POOL, DAILY_COUNT, today_key, "daily")
		dirty = true

	if str(data.get("weekly_key", "")) != week_key or not (data.get("weekly", null) is Array) or (data.get("weekly", []) as Array).is_empty():
		data["weekly_key"] = week_key
		data["weekly"] = _pick_deterministic(WEEKLY_POOL, WEEKLY_COUNT, week_key, "weekly")
		dirty = true

	data["schema_version"] = SCHEMA_VERSION
	if dirty:
		save_store(data, path)
	return data


static func save_store(data: Dictionary, path: String = STORE_PATH) -> void:
	if path == STORE_PATH and DisplayServer.get_name() == "headless":
		return
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp_path, path)


static func record_match_progress(
	match_stats: Dictionary,
	won: bool,
	path: String = STORE_PATH,
	date_override: String = ""
) -> int:
	if path == STORE_PATH and DisplayServer.get_name() == "headless":
		return 0
	var store: Dictionary = load_store(path, date_override)
	var newly_completed: int = 0

	for bucket_key: String in ["daily", "weekly"]:
		var list: Array = store.get(bucket_key, []) as Array
		for i: int in range(list.size()):
			var b: Dictionary = list[i] as Dictionary
			if bool(b.get("claimed", false)):
				continue
			var stat: String = str(b.get("stat", ""))
			var target: int = int(b.get("target", 1))
			var prev: int = int(b.get("progress", 0))
			var delta: int = 0
			match stat:
				"wins":
					delta = 1 if won else 0
				"matches":
					delta = 1
				_:
					delta = int(match_stats.get(stat, 0))
			if delta <= 0:
				continue
			var next_val: int = mini(target, prev + delta)
			b["progress"] = next_val
			list[i] = b
			if prev < target and next_val >= target:
				newly_completed += 1
		store[bucket_key] = list

	save_store(store, path)
	return newly_completed


static func claim_bounty(
	bounty_id: String,
	path: String = STORE_PATH,
	award_tokens: bool = true,
	date_override: String = ""
) -> Dictionary:
	var store: Dictionary = load_store(path, date_override)
	for bucket_key: String in ["daily", "weekly"]:
		var list: Array = store.get(bucket_key, []) as Array
		for i: int in range(list.size()):
			var b: Dictionary = list[i] as Dictionary
			if str(b.get("id", "")) != bounty_id:
				continue
			if bool(b.get("claimed", false)):
				return { "ok": false, "reward": 0, "reason": "Already claimed" }
			var prog: int = int(b.get("progress", 0))
			var target: int = int(b.get("target", 1))
			if prog < target:
				return { "ok": false, "reward": 0, "reason": "Not completed yet" }
			var reward: int = int(b.get("reward", 0))
			b["claimed"] = true
			list[i] = b
			store[bucket_key] = list
			save_store(store, path)
			if award_tokens and reward > 0 and not (path == STORE_PATH and DisplayServer.get_name() == "headless"):
				if RunManager != null and RunManager.meta_data != null:
					RunManager.meta_data.circuit_tokens += reward
					RunManager._save_global_data()
			return { "ok": true, "reward": reward, "reason": "" }
	return { "ok": false, "reward": 0, "reason": "Bounty not found" }


static func get_claimable_count(path: String = STORE_PATH, date_override: String = "") -> int:
	var store: Dictionary = load_store(path, date_override)
	var count: int = 0
	for bucket_key: String in ["daily", "weekly"]:
		var list: Array = store.get(bucket_key, []) as Array
		for item: Variant in list:
			if item is Dictionary:
				var b: Dictionary = item as Dictionary
				if not bool(b.get("claimed", false)) and int(b.get("progress", 0)) >= int(b.get("target", 1)):
					count += 1
	return count
