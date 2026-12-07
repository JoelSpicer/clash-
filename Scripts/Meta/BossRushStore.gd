class_name BossRushStore
extends RefCounted
## Persistent Endless Boss Rush state: cycles all 12 Boss Modifiers with +2 HP recovery & 3-pick pitstop rewards.

const STORE_PATH: String = "user://boss_rush.json"
const BOSS_MODS_DIR: String = "res://Data/BossModifiers/"
const EQUIPMENT_DIR: String = "res://Data/Equipment/"
const ACTIONS_DIR: String = "res://Data/Actions/"
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")


static func _default_store() -> Dictionary:
	return {
		"best_streak": 0,
		"total_bosses_slain": 0,
		"active_run": {},
	}


static func load_store(path: String = STORE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _default_store()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _default_store()
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return _default_store()
	var d: Dictionary = _default_store()
	for k: Variant in (parsed as Dictionary).keys():
		d[k] = (parsed as Dictionary)[k]
	return d


static func save_store(store: Dictionary, path: String = STORE_PATH) -> Error:
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_string(JSON.stringify(store, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp_path, path)


static func list_boss_modifier_paths() -> Array[String]:
	var out: Array[String] = []
	for res: Resource in ResourceCatalog.load_dir(BOSS_MODS_DIR):
		if res is EquipmentData and res.resource_path != "":
			out.append(res.resource_path)
	out.sort()
	return out


static func start_run(
	store: Dictionary,
	fighter_slot: Dictionary,
	arena: String = "Random",
	difficulty: int = int(GameManager.Difficulty.MEDIUM),
	path: String = STORE_PATH
) -> Dictionary:
	var mod_paths: Array[String] = list_boss_modifier_paths()
	mod_paths.shuffle()
	var player: CharacterData = build_fighter_from_slot(fighter_slot)
	var start_hp: int = player.max_hp if player != null else 6

	store["active_run"] = {
		"active": true,
		"fighter_slot": fighter_slot.duplicate(true),
		"arena": arena,
		"difficulty": difficulty,
		"streak": 0,
		"current_hp": start_hp,
		"max_hp": start_hp,
		"boss_queue": mod_paths,
		"owned_equipment_paths": [],
		"bonus_card_names": [],
		"pending_pitstop": false,
		"pitstop_offers": [],
	}
	save_store(store, path)
	return store


static func build_fighter_from_slot(slot: Dictionary) -> CharacterData:
	var kind: String = str(slot.get("kind", "premade"))
	if kind == "premade":
		var ppath: String = str(slot.get("preset_path", ""))
		if ppath != "" and ResourceLoader.exists(ppath):
			var preset: PresetCharacter = load(ppath) as PresetCharacter
			if preset != null:
				return ClassFactory.create_from_preset(preset, true)
	elif kind == "custom":
		var cid: String = str(slot.get("custom_id", ""))
		var loaded: Dictionary = CustomFighterStoreScript.load_fighter_file(CustomFighterStoreScript.CUSTOM_DIR + cid + ".json")
		if not loaded.is_empty():
			var c_data: CharacterData = CustomFighterStoreScript.build_character_data(loaded)
			if c_data != null:
				return c_data
	var raw_ct: int = int(slot.get("class_type", int(CharacterData.ClassType.HEAVY)))
	if raw_ct < 0 or raw_ct >= int(CharacterData.ClassType.NONE):
		raw_ct = int(CharacterData.ClassType.HEAVY)
	return ClassFactory.create_character(raw_ct as CharacterData.ClassType, str(slot.get("name", "Challenger")), true)


static func build_player_fighter(store: Dictionary) -> CharacterData:
	var run: Dictionary = store.get("active_run", {}) as Dictionary
	var p: CharacterData = build_fighter_from_slot(run.get("fighter_slot", {}) as Dictionary)
	if p == null:
		return null
	# Apply collected Boss Rush equipment
	for eq_path: Variant in (run.get("owned_equipment_paths", []) as Array):
		var sp: String = str(eq_path)
		if sp != "" and ResourceLoader.exists(sp):
			var eq: EquipmentData = load(sp) as EquipmentData
			if eq != null:
				p.equipment.append(eq)
				p.max_hp += eq.bonus_max_hp
				p.max_sp += eq.bonus_max_sp
	# Apply bonus drafted cards (replace lowest-cost non-basic or append up to 8)
	for cname: Variant in (run.get("bonus_card_names", []) as Array):
		var act: ActionData = ClassFactory.find_action_resource(str(cname))
		if act != null:
			var already: bool = false
			for existing: ActionData in p.deck:
				if existing != null and existing.display_name == act.display_name:
					already = true
					break
			if not already:
				if p.deck.size() < ClassFactory.HAND_LIMIT:
					p.deck.append(act)
				elif not p.deck.is_empty():
					p.deck[p.deck.size() - 1] = act
	var saved_hp: int = int(run.get("current_hp", p.max_hp))
	p.current_hp = clampi(saved_hp, 1, p.max_hp)
	return p


static func build_current_boss(store: Dictionary) -> CharacterData:
	var run: Dictionary = store.get("active_run", {}) as Dictionary
	var streak: int = int(run.get("streak", 0))
	var queue: Array = run.get("boss_queue", []) as Array
	if queue.is_empty():
		queue = list_boss_modifier_paths()
	var mod_path: String = str(queue[streak % maxi(1, queue.size())]) if not queue.is_empty() else ""
	var mod: EquipmentData = load(mod_path) as EquipmentData if (mod_path != "" and ResourceLoader.exists(mod_path)) else null

	var ctype: CharacterData.ClassType = (streak % 4) as CharacterData.ClassType
	var loop_tier: int = floori(float(streak) / 12.0)
	var level: int = clampi(3 + floori(float(streak) / 3.0), 3, 6)
	var epithet: String = str(mod.boss_epithet) if (mod != null and mod.boss_epithet != "") else "ARENA BOSS"
	var boss_name: String = "BOSS #%d · %s" % [streak + 1, epithet]
	var boss: CharacterData = ClassFactory.create_leveled_fighter(ctype, level, false, boss_name)
	if boss != null:
		boss.max_hp += loop_tier
		if mod != null:
			boss.equipment.append(mod)
			boss.max_hp += mod.bonus_max_hp
			boss.max_sp += mod.bonus_max_sp
		boss.current_hp = boss.max_hp
		boss.current_sp = boss.max_sp
	return boss


static func record_boss_win(store: Dictionary, remaining_hp: int, max_hp: int, path: String = STORE_PATH) -> Dictionary:
	var run: Dictionary = store.get("active_run", {}) as Dictionary
	if run.is_empty():
		return store
	var new_streak: int = int(run.get("streak", 0)) + 1
	run["streak"] = new_streak
	run["max_hp"] = maxi(1, max_hp)
	run["current_hp"] = clampi(maxi(1, remaining_hp) + 2, 1, maxi(1, max_hp))
	run["pending_pitstop"] = true
	run["pitstop_offers"] = _generate_pitstop_offers(run)

	store["total_bosses_slain"] = int(store.get("total_bosses_slain", 0)) + 1
	if new_streak > int(store.get("best_streak", 0)):
		store["best_streak"] = new_streak

	if RunManager != null and RunManager.meta_data != null:
		var prev_best: int = int(RunManager.meta_data.career_stats.get("boss_rush_best_streak", 0))
		if new_streak > prev_best:
			RunManager.meta_data.career_stats["boss_rush_best_streak"] = new_streak
		RunManager.check_achievements()

	save_store(store, path)
	return store


static func apply_pitstop_offer(store: Dictionary, offer_idx: int, path: String = STORE_PATH) -> Dictionary:
	var run: Dictionary = store.get("active_run", {}) as Dictionary
	if run.is_empty():
		return store
	var offers: Array = run.get("pitstop_offers", []) as Array
	if offer_idx >= 0 and offer_idx < offers.size():
		var offer: Dictionary = offers[offer_idx] as Dictionary
		var kind: String = str(offer.get("kind", ""))
		if kind == "equipment":
			var owned: Array = run.get("owned_equipment_paths", []) as Array
			owned.append(str(offer.get("path", "")))
			run["owned_equipment_paths"] = owned
		elif kind == "card":
			var cards: Array = run.get("bonus_card_names", []) as Array
			cards.append(str(offer.get("card_name", "")))
			run["bonus_card_names"] = cards
		elif kind == "heal":
			run["current_hp"] = int(run.get("max_hp", 6))
	run["pending_pitstop"] = false
	run["pitstop_offers"] = []
	save_store(store, path)
	return store


static func record_boss_loss(store: Dictionary, path: String = STORE_PATH) -> Dictionary:
	store["active_run"] = {}
	save_store(store, path)
	return store


static func _generate_pitstop_offers(run: Dictionary) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var owned_eq: Array = run.get("owned_equipment_paths", []) as Array
	var eq_pool: Array[EquipmentData] = []
	for res: Resource in ResourceCatalog.load_dir(EQUIPMENT_DIR):
		if res is EquipmentData and not (res.resource_path in owned_eq):
			eq_pool.append(res as EquipmentData)
	eq_pool.shuffle()
	for i: int in range(mini(2, eq_pool.size())):
		var eq: EquipmentData = eq_pool[i]
		offers.append({
			"kind": "equipment",
			"title": eq.item_name,
			"subtitle": "GEAR",
			"desc": eq.description,
			"path": eq.resource_path,
		})
	offers.append({
		"kind": "heal",
		"title": "FULL RECOVERY",
		"subtitle": "RESTORE",
		"desc": "Restore HP back to 100% before the next Boss.",
	})
	return offers
