class_name GauntletStore
extends RefCounted

const SAVE_PATH: String = "user://gauntlet_save.json"
const BOSS_MODIFIERS_DIR: String = "res://Data/BossModifiers/"
const ResourceCatalogScript = preload("res://Scripts/Resources/ResourceCatalog.gd")


static func load_store(path: String = SAVE_PATH) -> Dictionary:
	var default_data: Dictionary = {
		"best_streak": 0,
		"total_bouts_won": 0,
		"active_run": {},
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
		default_data["best_streak"] = int(d.get("best_streak", 0))
		default_data["total_bouts_won"] = int(d.get("total_bouts_won", 0))
		if d.get("active_run", {}) is Dictionary:
			default_data["active_run"] = (d["active_run"] as Dictionary).duplicate(true)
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


static func create_new_run(class_type: CharacterData.ClassType, difficulty: int = GameManager.Difficulty.MEDIUM) -> Dictionary:
	var starter: CharacterData = ClassFactory.create_character(class_type, "Gauntlet Challenger", false)
	var deck_names: Array[String] = []
	for card: ActionData in starter.deck:
		if card != null and deck_names.size() < ClassFactory.HAND_LIMIT:
			deck_names.append(card.display_name)
	return {
		"class_type": int(class_type),
		"difficulty": difficulty,
		"streak": 0,
		"current_hp": starter.max_hp,
		"max_hp": starter.max_hp,
		"max_sp": starter.max_sp,
		"deck_names": deck_names,
		"needs_pitstop": false,
		"pitstop_cards": [],
	}


static func build_player_from_run(run: Dictionary) -> CharacterData:
	var ct: CharacterData.ClassType = int(run.get("class_type", 0)) as CharacterData.ClassType
	var p: CharacterData = ClassFactory.create_character(ct, "Challenger", false)
	p.max_hp = maxi(1, int(run.get("max_hp", p.max_hp)))
	p.current_hp = clampi(int(run.get("current_hp", p.max_hp)), 1, p.max_hp)
	p.max_sp = maxi(1, int(run.get("max_sp", p.max_sp)))
	p.current_sp = p.max_sp

	var deck_names: Array = run.get("deck_names", [])
	if not deck_names.is_empty():
		var custom_deck: Array[ActionData] = []
		for n_var: Variant in deck_names:
			var card: ActionData = ClassFactory.find_action_resource(str(n_var))
			if card != null:
				custom_deck.append(card)
		if not custom_deck.is_empty():
			p.deck = custom_deck
			p.unlocked_actions = custom_deck.duplicate()
	return p


static func is_boss_bout(bout_num: int) -> bool:
	return bout_num > 0 and (bout_num % 3 == 0)


static func build_opponent_for_bout(bout_num: int, difficulty: int) -> CharacterData:
	var lvl: int = maxi(1, bout_num)
	if is_boss_bout(bout_num):
		var all_mods: Array[EquipmentData] = []
		for res: Resource in ResourceCatalogScript.load_dir(BOSS_MODIFIERS_DIR):
			if res is EquipmentData:
				all_mods.append(res as EquipmentData)
		var picked_mods: Array[EquipmentData] = []
		if not all_mods.is_empty():
			all_mods.shuffle()
			picked_mods.append(all_mods[0])
			if bout_num >= 9 and all_mods.size() >= 2:
				picked_mods.append(all_mods[1])
		return ClassFactory.create_boss_enemy(lvl, difficulty as GameManager.Difficulty, picked_mods)
	return ClassFactory.create_random_enemy(lvl, difficulty as GameManager.Difficulty)


static func roll_pitstop_cards(run: Dictionary) -> Array[String]:
	var deck_names: Array = run.get("deck_names", [])
	var owned: Array[ActionData] = []
	for n_var: Variant in deck_names:
		var c: ActionData = ClassFactory.find_action_resource(str(n_var))
		if c != null:
			owned.append(c)

	var candidates: Array[String] = []
	for id_key: Variant in ClassFactory.ID_TO_NAME_MAP.keys():
		var cname: String = str(ClassFactory.ID_TO_NAME_MAP[id_key])
		if cname in deck_names:
			continue
		var card: ActionData = ClassFactory.find_action_resource(cname)
		if card != null and not card.is_super and CardCollectionStore.is_card_owned(cname) and ClassFactory.can_draft_action(card, owned):
			candidates.append(cname)
	candidates.shuffle()
	var out: Array[String] = []
	for i: int in range(mini(3, candidates.size())):
		out.append(candidates[i])
	return out


static func record_bout_victory(store: Dictionary, remaining_hp: int, path: String = SAVE_PATH) -> Dictionary:
	var run: Dictionary = store.get("active_run", {})
	if run.is_empty():
		return store
	var new_streak: int = int(run.get("streak", 0)) + 1
	run["streak"] = new_streak
	run["current_hp"] = clampi(remaining_hp, 1, int(run.get("max_hp", 5)))
	run["needs_pitstop"] = true
	run["pitstop_cards"] = roll_pitstop_cards(run)
	store["active_run"] = run
	store["total_bouts_won"] = int(store.get("total_bouts_won", 0)) + 1
	if new_streak > int(store.get("best_streak", 0)):
		store["best_streak"] = new_streak
	save_store(store, path)
	return store


static func record_run_defeat(store: Dictionary, path: String = SAVE_PATH) -> Dictionary:
	var run: Dictionary = store.get("active_run", {})
	var streak: int = int(run.get("streak", 0))
	if streak > int(store.get("best_streak", 0)):
		store["best_streak"] = streak
	store["active_run"] = {}
	save_store(store, path)
	return store


static func apply_pitstop_choice(
	store: Dictionary,
	choice_type: String,
	new_card_name: String = "",
	replace_idx: int = -1,
	path: String = SAVE_PATH
) -> Dictionary:
	var run: Dictionary = store.get("active_run", {})
	if run.is_empty():
		return store
	var max_hp: int = int(run.get("max_hp", 5))
	var cur_hp: int = int(run.get("current_hp", max_hp))
	var max_sp: int = int(run.get("max_sp", 4))

	match choice_type:
		"heal":
			run["current_hp"] = mini(max_hp, cur_hp + 3)
		"stat_hp":
			run["max_hp"] = max_hp + 1
			run["current_hp"] = mini(max_hp + 1, cur_hp + 2)
		"stat_sp":
			run["max_sp"] = max_sp + 1
			run["current_hp"] = mini(max_hp, cur_hp + 1)
		"draft_card":
			if new_card_name != "":
				var deck_names: Array = run.get("deck_names", [])
				if deck_names.size() < ClassFactory.HAND_LIMIT:
					deck_names.append(new_card_name)
				elif replace_idx >= 0 and replace_idx < deck_names.size():
					deck_names[replace_idx] = new_card_name
				else:
					deck_names[deck_names.size() - 1] = new_card_name
				run["deck_names"] = deck_names

	run["needs_pitstop"] = false
	run["pitstop_cards"] = []
	store["active_run"] = run
	save_store(store, path)
	return store
