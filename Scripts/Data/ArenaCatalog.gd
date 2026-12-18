extends RefCounted
class_name ArenaCatalog

static func load_backgrounds() -> Dictionary:
	var result: Dictionary = {}
	var path: String = "res://Art/Background/"
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		DebugLog.log("ERROR: Could not find 'res://Art/Background/' folder.")
		return result

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var clean_name: String = file_name.replace(".import", "").replace(".remap", "")
			if clean_name.ends_with(".png") or clean_name.ends_with(".jpg"):
				var key: String = clean_name.get_basename()
				if not result.has(key):
					result[key] = load(path + clean_name)
					DebugLog.log(">> Loaded Environment Art: " + key)
		file_name = dir.get_next()
	return result


static func get_momentum_config(env_type: String) -> Dictionary:
	var total: int = 8
	match env_type:
		"Cage":
			total = 4
		"Ring", "Subway":
			total = 6
		"Dojo", "Rooftop":
			total = 8
		"Street":
			total = 10
		"Colosseum":
			total = 12
	var p1_max: int = int(total / 2.0)
	return {
		"total": total,
		"p1_max": p1_max,
		"p2_start": p1_max + 1,
	}


static func get_arena_hazard_info(env_name: String) -> Dictionary:
	match env_name:
		"Cage":
			return { "id": "ELECTRIFIED_CAGE", "name": "Electrified Fence", "desc": "+1 Wall Crush damage on both walls." }
		"Ring":
			return { "id": "HOT_SPOTLIGHTS", "name": "Blinding Spotlights", "desc": "Both fighters start with +1 Opportunity." }
		"Subway":
			return { "id": "THIRD_RAIL", "name": "Third Rail Surge", "desc": "Both fighters start with +1 SP." }
		"Dojo":
			return { "id": "SACRED_TATAMI", "name": "Sacred Tatami", "desc": "Both fighters start with +1 Barrier." }
		"Rooftop":
			return { "id": "GALE_WINDS", "name": "Gale Winds", "desc": "Both fighters start with +1 Opportunity." }
		"Street":
			return { "id": "ROUGH_ASPHALT", "name": "Rough Asphalt", "desc": "+1 Wall Crush damage on both walls." }
		"Colosseum":
			return { "id": "ROARING_CROWD", "name": "Roaring Crowd", "desc": "Both fighters start with +1 SP." }
	return {}
