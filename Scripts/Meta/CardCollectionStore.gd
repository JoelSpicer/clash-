extends RefCounted
class_name CardCollectionStore

const STORE_PATH: String = "user://card_collection.json"
const SCHEMA_VERSION: int = 1
const ACTIONS_DIR: String = "res://Data/Actions"

const PACK_COSTS: Dictionary = {
	"standard": 2,
	"offence": 3,
	"defence": 3,
}
const CARDS_PER_PACK: int = 3
const DUST_REFUND_NORMAL: int = 25
const DUST_CRAFT_NORMAL: int = 100
const DUST_REFUND_SUPER: int = 100
const DUST_CRAFT_SUPER: int = 300
const SUPER_DROP_CHANCE: float = 0.06
const FOIL_DROP_CHANCE: float = 0.03
const STARTING_FREE_PACKS: int = 2

static var dev_unlock_all: bool = false


static func _is_dev_allowed() -> bool:
	return OS.is_debug_build() or OS.has_feature("editor")


static func set_dev_unlock_all(enabled: bool) -> void:
	dev_unlock_all = enabled and _is_dev_allowed()


static func is_dev_unlock_all_active() -> bool:
	return dev_unlock_all and _is_dev_allowed()


static func get_all_actions() -> Array[ActionData]:
	var out: Array[ActionData] = []
	for res: Resource in ResourceCatalog.load_dir(ACTIONS_DIR):
		if res is ActionData:
			var a: ActionData = res as ActionData
			if not a.is_struggle and a.display_name != "":
				out.append(a)
	out.sort_custom(func(a: ActionData, b: ActionData) -> bool:
		return a.display_name < b.display_name
	)
	return out


static func get_starter_card_names() -> Array[String]:
	var starters: Dictionary = {}
	for a: ActionData in get_all_actions():
		if a.is_basic:
			starters[a.display_name] = true
	if ClassFactory != null and ClassFactory.class_registry != null:
		for key_v: Variant in ClassFactory.class_registry.keys():
			var cdef: ClassDefinition = ClassFactory.class_registry[key_v] as ClassDefinition
			if cdef != null:
				for act: ActionData in cdef.starting_deck:
					if act != null and act.display_name != "":
						starters[act.display_name] = true
	var list: Array[String] = []
	for k: Variant in starters.keys():
		list.append(str(k))
	list.sort()
	return list


static func load_store(path: String = STORE_PATH) -> Dictionary:
	var starters: Array[String] = get_starter_card_names()
	var data: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"owned_cards": starters.duplicate(),
		"foil_cards": [],
		"dust": 0,
		"free_packs": STARTING_FREE_PACKS,
	}
	if not FileAccess.file_exists(path):
		return data
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return data
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return data
	var d: Dictionary = parsed as Dictionary
	var owned_map: Dictionary = {}
	for s: String in starters:
		owned_map[s] = true
	if d.get("owned_cards", []) is Array:
		for item: Variant in (d["owned_cards"] as Array):
			var cname: String = str(item)
			if cname != "":
				owned_map[cname] = true
	var owned_arr: Array[String] = []
	for k: Variant in owned_map.keys():
		owned_arr.append(str(k))
	owned_arr.sort()
	data["owned_cards"] = owned_arr

	var foil_arr: Array[String] = []
	if d.get("foil_cards", []) is Array:
		for item: Variant in (d["foil_cards"] as Array):
			var fname: String = str(item)
			if fname != "" and not (fname in foil_arr):
				foil_arr.append(fname)
	data["foil_cards"] = foil_arr
	data["dust"] = maxi(0, int(d.get("dust", 0)))
	data["free_packs"] = maxi(0, int(d.get("free_packs", 0)))
	return data


static func save_store(data: Dictionary, path: String = STORE_PATH) -> void:
	var out: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"owned_cards": data.get("owned_cards", []),
		"foil_cards": data.get("foil_cards", []),
		"dust": maxi(0, int(data.get("dust", 0))),
		"free_packs": maxi(0, int(data.get("free_packs", 0))),
	}
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp_path, path)


static func is_card_owned(action_name: String, path: String = STORE_PATH) -> bool:
	if is_dev_unlock_all_active():
		return true
	if action_name == "":
		return false
	var store: Dictionary = load_store(path)
	var owned: Array = store.get("owned_cards", []) as Array
	return action_name in owned


static func is_card_foil(action_name: String, path: String = STORE_PATH) -> bool:
	if action_name == "":
		return false
	var store: Dictionary = load_store(path)
	var foils: Array = store.get("foil_cards", []) as Array
	return action_name in foils


static func get_owned_actions(all_actions: Array[ActionData], path: String = STORE_PATH) -> Array[ActionData]:
	if is_dev_unlock_all_active():
		return all_actions.duplicate()
	var store: Dictionary = load_store(path)
	var owned: Array = store.get("owned_cards", []) as Array
	var out: Array[ActionData] = []
	for a: ActionData in all_actions:
		if a != null and a.display_name in owned:
			out.append(a)
	if out.is_empty():
		for a: ActionData in all_actions:
			if a != null and a.is_basic:
				out.append(a)
	return out


static func get_craft_cost(action: ActionData) -> int:
	if action != null and action.is_super:
		return DUST_CRAFT_SUPER
	return DUST_CRAFT_NORMAL


static func open_pack(pack_type: String, use_free_if_available: bool = true, path: String = STORE_PATH) -> Dictionary:
	if not PACK_COSTS.has(pack_type):
		return { "ok": false, "error": "Unknown pack type: " + pack_type }
	var store: Dictionary = load_store(path)
	var free_packs: int = int(store.get("free_packs", 0))
	var cost: int = int(PACK_COSTS[pack_type])
	var used_free: bool = false

	if pack_type == "standard" and use_free_if_available and free_packs > 0:
		used_free = true
		store["free_packs"] = free_packs - 1
	else:
		var tokens: int = RunManager.meta_data.circuit_tokens if (RunManager != null and RunManager.meta_data != null) else 0
		if tokens < cost:
			return { "ok": false, "error": "Need %d Circuit Tokens." % cost }
		if RunManager != null and RunManager.meta_data != null:
			RunManager.meta_data.circuit_tokens -= cost
			RunManager._save_global_data()

	var all_actions: Array[ActionData] = get_all_actions()
	var normal_pool: Array[ActionData] = []
	var super_pool: Array[ActionData] = []
	for a: ActionData in all_actions:
		if pack_type == "offence" and a.type != ActionData.Type.OFFENCE:
			continue
		if pack_type == "defence" and a.type != ActionData.Type.DEFENCE:
			continue
		if a.is_super:
			super_pool.append(a)
		else:
			normal_pool.append(a)

	if normal_pool.is_empty() and super_pool.is_empty():
		return { "ok": false, "error": "No cards available for pack." }

	var owned_arr: Array = (store.get("owned_cards", []) as Array).duplicate()
	var foil_arr: Array = (store.get("foil_cards", []) as Array).duplicate()
	var dust: int = int(store.get("dust", 0))
	var total_dust_gained: int = 0
	var total_bonus_tokens: int = 0
	var pulled: Array[Dictionary] = []

	for _slot: int in range(CARDS_PER_PACK):
		var use_super: bool = (not super_pool.is_empty()) and (randf() < SUPER_DROP_CHANCE or normal_pool.is_empty())
		var pool: Array[ActionData] = super_pool if use_super else normal_pool
		var picked: ActionData = pool[randi() % pool.size()]
		var cname: String = picked.display_name
		var was_owned: bool = cname in owned_arr
		var was_foil: bool = cname in foil_arr
		var rolled_foil: bool = randf() < FOIL_DROP_CHANCE
		var is_new: bool = not was_owned
		var is_new_foil: bool = rolled_foil and not was_foil
		var dust_gained: int = 0
		var bonus_tokens: int = 0

		if is_new:
			owned_arr.append(cname)
		else:
			dust_gained = DUST_REFUND_SUPER if picked.is_super else DUST_REFUND_NORMAL
			dust += dust_gained
			total_dust_gained += dust_gained

		if rolled_foil:
			if is_new_foil:
				foil_arr.append(cname)
			else:
				bonus_tokens = 1
				total_bonus_tokens += 1
				if RunManager != null and RunManager.meta_data != null:
					RunManager.meta_data.circuit_tokens += 1
					RunManager._save_global_data()

		pulled.append({
			"name": cname,
			"is_super": picked.is_super,
			"is_offence": picked.type == ActionData.Type.OFFENCE,
			"is_new": is_new,
			"is_foil": rolled_foil,
			"is_new_foil": is_new_foil,
			"dust_gained": dust_gained,
			"bonus_tokens": bonus_tokens,
		})

	owned_arr.sort()
	store["owned_cards"] = owned_arr
	store["foil_cards"] = foil_arr
	store["dust"] = dust
	save_store(store, path)

	return {
		"ok": true,
		"error": "",
		"cards": pulled,
		"total_dust_gained": total_dust_gained,
		"total_bonus_tokens": total_bonus_tokens,
		"used_free_pack": used_free,
		"dust": dust,
		"free_packs": int(store["free_packs"]),
	}


static func craft_card(action_name: String, path: String = STORE_PATH) -> Dictionary:
	var target: ActionData = ClassFactory.find_action_resource(action_name)
	if target == null:
		return { "ok": false, "error": "Card not found: " + action_name }
	var store: Dictionary = load_store(path)
	var owned_arr: Array = (store.get("owned_cards", []) as Array).duplicate()
	if action_name in owned_arr:
		return { "ok": false, "error": "Card already owned." }
	var cost: int = get_craft_cost(target)
	var dust: int = int(store.get("dust", 0))
	if dust < cost:
		return { "ok": false, "error": "Need %d Dust (have %d)." % [cost, dust] }
	dust -= cost
	owned_arr.append(action_name)
	owned_arr.sort()
	store["dust"] = dust
	store["owned_cards"] = owned_arr
	save_store(store, path)
	return { "ok": true, "error": "", "dust": dust }
