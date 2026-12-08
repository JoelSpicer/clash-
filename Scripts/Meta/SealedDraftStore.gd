class_name SealedDraftStore
extends RefCounted
## Persistent Sealed Draft Showdown state: 1P 5-bout mini-gauntlet & 2P alternating couch draft.

const STORE_PATH: String = "user://sealed_draft.json"
const ACTIONS_DIR: String = "res://Data/Actions/"
const EQUIPMENT_DIR: String = "res://Data/Equipment/"


static func _default_store() -> Dictionary:
	return { "active": false }


static func load_draft(path: String = STORE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _default_store()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _default_store()
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return _default_store()
	return parsed as Dictionary


static func save_draft(draft: Dictionary, path: String = STORE_PATH) -> Error:
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_string(JSON.stringify(draft, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp_path, path)


static func clear_draft(path: String = STORE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func create_draft(
	mode: String,
	p1_class: CharacterData.ClassType,
	p2_class: CharacterData.ClassType,
	arena: String = "Random",
	difficulty: int = int(GameManager.Difficulty.MEDIUM),
	path: String = STORE_PATH
) -> Dictionary:
	var all_actions: Array[ActionData] = []
	for res: Resource in ResourceCatalog.load_dir(ACTIONS_DIR):
		if res is ActionData:
			var a: ActionData = res as ActionData
			if not a.is_struggle and not a.is_super and a.display_name != "":
				all_actions.append(a)
	all_actions = CardCollectionStore.get_owned_actions(all_actions)

	var all_eq: Array[String] = []
	for res: Resource in ResourceCatalog.load_dir(EQUIPMENT_DIR):
		if res is EquipmentData and res.resource_path != "":
			all_eq.append(res.resource_path)

	var p1_rounds: Array = _generate_card_rounds(all_actions)
	var p2_rounds: Array = _generate_card_rounds(all_actions)
	var p1_eq_offer: Array = _pick_eq_trio(all_eq)
	var p2_eq_offer: Array = _pick_eq_trio(all_eq)

	var draft: Dictionary = {
		"active": true,
		"mode": mode, # "1p_gauntlet" or "2p_duel"
		"arena": arena,
		"difficulty": difficulty,
		"p1_class": int(p1_class),
		"p2_class": int(p2_class),
		"p1_cards": [],
		"p2_cards": [],
		"p1_eq": "",
		"p2_eq": "",
		"p1_rounds": p1_rounds,
		"p2_rounds": p2_rounds,
		"p1_eq_offer": p1_eq_offer,
		"p2_eq_offer": p2_eq_offer,
		"turn_side": 1,
		"phase": "cards", # "cards", "equipment", "ready"
		"bout": 1,
		"max_bouts": 5,
		"won_run": false,
		"ended": false,
	}
	save_draft(draft, path)
	return draft


static func _generate_card_rounds(pool: Array[ActionData]) -> Array:
	var rounds: Array = []
	var used_names: Dictionary = {}
	for r: int in range(8):
		var filtered: Array[ActionData] = []
		for a: ActionData in pool:
			if r == 0 and (a.type != ActionData.Type.OFFENCE or not a.is_opener):
				continue
			if r == 1 and a.type != ActionData.Type.DEFENCE:
				continue
			if not used_names.has(a.display_name):
				filtered.append(a)
		if filtered.size() < 3:
			filtered = pool.duplicate()
		filtered.shuffle()
		var trio: Array = []
		for i: int in range(mini(3, filtered.size())):
			trio.append(filtered[i].display_name)
			used_names[filtered[i].display_name] = true
		rounds.append(trio)
	return rounds


static func _pick_eq_trio(eq_paths: Array[String]) -> Array:
	var copy: Array[String] = eq_paths.duplicate()
	copy.shuffle()
	var out: Array = []
	for i: int in range(mini(3, copy.size())):
		out.append(copy[i])
	return out


static func get_current_offers(draft: Dictionary) -> Array:
	var side: int = int(draft.get("turn_side", 1))
	var phase: String = str(draft.get("phase", "cards"))
	if phase == "equipment":
		return (draft.get("p1_eq_offer" if side == 1 else "p2_eq_offer", []) as Array)
	if phase == "cards":
		var picked: Array = draft.get("p1_cards" if side == 1 else "p2_cards", []) as Array
		var rounds: Array = draft.get("p1_rounds" if side == 1 else "p2_rounds", []) as Array
		if picked.size() < rounds.size():
			return rounds[picked.size()] as Array
	return []


static func pick_offer(draft: Dictionary, offer_idx: int, path: String = STORE_PATH) -> Dictionary:
	if not bool(draft.get("active", false)) or str(draft.get("phase", "cards")) == "ready":
		return draft
	var offers: Array = get_current_offers(draft)
	if offers.is_empty():
		draft["phase"] = "ready"
		save_draft(draft, path)
		return draft
	var choice: String = str(offers[clampi(offer_idx, 0, offers.size() - 1)])
	var side: int = int(draft.get("turn_side", 1))
	var mode: String = str(draft.get("mode", "1p_gauntlet"))

	if str(draft.get("phase", "cards")) == "cards":
		var key: String = "p1_cards" if side == 1 else "p2_cards"
		var arr: Array = draft.get(key, []) as Array
		arr.append(choice)
		draft[key] = arr

		if mode == "2p_duel":
			if side == 1:
				draft["turn_side"] = 2
			else:
				draft["turn_side"] = 1
				if (draft["p2_cards"] as Array).size() >= 8:
					draft["phase"] = "equipment"
		else:
			if arr.size() >= 8:
				draft["phase"] = "equipment"
	elif str(draft.get("phase", "")) == "equipment":
		if side == 1:
			draft["p1_eq"] = choice
			if mode == "2p_duel":
				draft["turn_side"] = 2
			else:
				draft["phase"] = "ready"
		else:
			draft["p2_eq"] = choice
			draft["turn_side"] = 1
			draft["phase"] = "ready"

	save_draft(draft, path)
	return draft


static func build_drafted_fighter(draft: Dictionary, side: int) -> CharacterData:
	var ct_raw: int = int(draft.get("p1_class" if side == 1 else "p2_class", int(CharacterData.ClassType.HEAVY)))
	if ct_raw < 0 or ct_raw >= int(CharacterData.ClassType.NONE):
		ct_raw = int(CharacterData.ClassType.HEAVY)
	var ct: CharacterData.ClassType = ct_raw as CharacterData.ClassType
	var label: String = "P%d Sealed" % side
	var ch: CharacterData = ClassFactory.create_character(ct, label, true)
	if ch == null:
		return null
	ch.deck.clear()
	var card_names: Array = draft.get("p1_cards" if side == 1 else "p2_cards", []) as Array
	for cn_v: Variant in card_names:
		var act: ActionData = ClassFactory.find_action_resource(str(cn_v))
		if act != null:
			ch.deck.append(act)
	var eq_path: String = str(draft.get("p1_eq" if side == 1 else "p2_eq", ""))
	if eq_path != "" and ResourceLoader.exists(eq_path):
		var eq: EquipmentData = load(eq_path) as EquipmentData
		if eq != null:
			ch.equipment.append(eq)
			ch.max_hp += eq.bonus_max_hp
			ch.max_sp += eq.bonus_max_sp
	ch.current_hp = ch.max_hp
	ch.current_sp = ch.max_sp
	return ch


static func record_bout_result(draft: Dictionary, p1_won: bool, path: String = STORE_PATH) -> Dictionary:
	if str(draft.get("mode", "1p_gauntlet")) == "2p_duel":
		draft["ended"] = true
		draft["won_run"] = p1_won
		save_draft(draft, path)
		return draft
	if p1_won:
		var cur_b: int = int(draft.get("bout", 1))
		if cur_b >= int(draft.get("max_bouts", 5)):
			draft["ended"] = true
			draft["won_run"] = true
		else:
			draft["bout"] = cur_b + 1
	else:
		draft["ended"] = true
		draft["won_run"] = false
	save_draft(draft, path)
	return draft
