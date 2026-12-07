class_name CircuitHistoryStore
extends RefCounted
## Persistent Past Circuit Runs Hall of Fame with 1-click Clone to Custom Fighter Roster.

const STORE_PATH: String = "user://circuit_hall_of_fame.json"
const MAX_ENTRIES: int = 25
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")


static func load_runs(path: String = STORE_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Array:
		for item: Variant in parsed:
			if item is Dictionary:
				out.append(item as Dictionary)
	return out


static func save_runs(entries: Array[Dictionary], path: String = STORE_PATH) -> Error:
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_string(JSON.stringify(entries, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp_path, path)


static func record_run(
	player: CharacterData,
	leagues_won: int,
	won: bool,
	run_name: String = "Circuit Run",
	sponsor_name: String = "",
	path: String = STORE_PATH
) -> Dictionary:
	if player == null:
		return {}
	var deck_names: Array[String] = []
	for act: ActionData in player.deck:
		if act != null:
			deck_names.append(act.display_name)
	var eq_names: Array[String] = []
	for eq: EquipmentData in player.equipment:
		if eq != null:
			eq_names.append(eq.item_name)

	var entry: Dictionary = {
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"run_name": run_name if run_name != "" else "Circuit Run",
		"character_name": player.character_name if player.character_name != "" else "Challenger",
		"class_type": int(player.class_type),
		"class_name": ClassFactory.class_enum_to_string(player.class_type),
		"leagues_won": leagues_won,
		"won": won,
		"max_hp": player.max_hp,
		"max_sp": player.max_sp,
		"sponsor": sponsor_name,
		"deck_cards": deck_names,
		"equipment": eq_names,
	}

	if DisplayServer.get_name() == "headless" and path == STORE_PATH:
		return entry

	var runs: Array[Dictionary] = load_runs(path)
	runs.push_front(entry)
	while runs.size() > MAX_ENTRIES:
		runs.pop_back()
	save_runs(runs, path)
	return entry


static func clone_run_to_custom_fighter(entry: Dictionary) -> Dictionary:
	if entry.is_empty():
		return {}
	var raw_ct: int = int(entry.get("class_type", int(CharacterData.ClassType.HEAVY)))
	if raw_ct < 0 or raw_ct >= int(CharacterData.ClassType.NONE):
		raw_ct = int(CharacterData.ClassType.HEAVY)
	var ct: CharacterData.ClassType = raw_ct as CharacterData.ClassType
	var def: ClassDefinition = ClassFactory.class_registry.get(ct) as ClassDefinition
	var base_hp: int = def.base_hp if def != null else 5
	var base_sp: int = def.base_sp if def != null else 4

	var b_hp: int = maxi(0, int(entry.get("max_hp", base_hp)) - base_hp)
	var b_sp: int = maxi(0, int(entry.get("max_sp", base_sp)) - base_sp)
	var total_bonus: int = b_hp + b_sp
	var tier: String = "champion" if total_bonus > 5 else ("veteran" if total_bonus > 3 else "rookie")
	var budget: int = CustomFighterStoreScript.get_tier_points(tier)
	if total_bonus > budget:
		b_hp = mini(b_hp, budget)
		b_sp = mini(b_sp, budget - b_hp)

	var raw_deck: Array = entry.get("deck_cards", []) as Array
	var clean_deck: Array[String] = []
	for c_v: Variant in raw_deck:
		var cn: String = str(c_v)
		if cn != "" and ClassFactory.find_action_resource(cn) != null and clean_deck.size() < ClassFactory.HAND_LIMIT:
			clean_deck.append(cn)

	var base_name: String = str(entry.get("character_name", entry.get("run_name", "Champion")))
	var clone_name: String = "%s (Clone)" % base_name
	var clone_id: String = CustomFighterStoreScript.sanitize_id(clone_name)
	var clone_data: Dictionary = {
		"id": clone_id,
		"name": clone_name,
		"class_type": int(ct),
		"point_tier": tier,
		"bonus_hp": b_hp,
		"bonus_sp": b_sp,
		"is_sandbox": true,
		"deck_cards": clean_deck,
	}
	var err: Error = CustomFighterStoreScript.save_fighter(clone_data)
	return clone_data if err == OK else {}
