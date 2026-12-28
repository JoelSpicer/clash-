extends RefCounted
class_name CardCollectionStore

const ContentRegistryScript = preload("res://Scripts/Data/ContentRegistry.gd")

const STORE_PATH: String = "user://card_collection.json"
const SCHEMA_VERSION: int = 1
const ACTIONS_DIR: String = "res://Data/Actions"

const PACK_COSTS: Dictionary = {
	"standard": 5,
	"offence": 8,
	"defence": 8,
	"ki_booster": 8,
	"ninja_booster": 8,
}
const CARDS_PER_PACK: int = 3
const DUST_REFUND_NORMAL: int = 25
const DUST_CRAFT_NORMAL: int = 100
const DUST_REFUND_SUPER: int = 100
const DUST_CRAFT_SUPER: int = 300
const DAILY_DEAL_NORMAL_DUST: int = 75
const DAILY_DEAL_SUPER_DUST: int = 225
const SUPER_DROP_CHANCE: float = 0.06
const FOIL_DROP_CHANCE: float = 0.03
const STARTING_FREE_PACKS: int = 2
const SUPER_PITY_LIMIT: int = 15

const MILESTONES: Array[Dictionary] = [
	{ "id": "owned_25", "kind": "owned_pct", "req": 25, "packs": 1, "title": "Card Collector" },
	{ "id": "owned_50", "kind": "owned_pct", "req": 50, "packs": 2, "title": "Deck Architect" },
	{ "id": "owned_75", "kind": "owned_pct", "req": 75, "packs": 2, "title": "Grand Archivist" },
	{ "id": "owned_100", "kind": "owned_pct", "req": 100, "packs": 3, "title": "Master of CLASH" },
	{ "id": "foil_5", "kind": "foil_count", "req": 5, "packs": 1, "title": "Foil Hunter" },
	{ "id": "foil_15", "kind": "foil_count", "req": 15, "packs": 2, "title": "Prismatic Champion" },
]

static var dev_unlock_all: bool = false
static var _starter_names_cache: Array[String] = []
static var _store_cache: Dictionary = {}
static var _store_cache_valid: bool = false


static func invalidate_cache() -> void:
	_store_cache_valid = false
	_store_cache.clear()
	_starter_names_cache.clear()


static func _is_dev_allowed() -> bool:
	return OS.is_debug_build() or OS.has_feature("editor")


static func set_dev_unlock_all(enabled: bool) -> void:
	dev_unlock_all = enabled and _is_dev_allowed()


static func is_dev_unlock_all_active() -> bool:
	return dev_unlock_all and _is_dev_allowed()


static func get_all_actions() -> Array[ActionData]:
	return ContentRegistryScript.get_all_actions()


static func get_starter_card_names() -> Array[String]:
	if not _starter_names_cache.is_empty():
		return _starter_names_cache
	var starters: Dictionary = {}
	for a: ActionData in get_all_actions():
		if a.is_basic:
			starters[String(a.get_id())] = true
	var has_classes: bool = ClassFactory != null and ClassFactory.class_registry != null and not ClassFactory.class_registry.is_empty()
	if has_classes:
		for key_v: Variant in ClassFactory.class_registry.keys():
			if int(key_v) == int(CharacterData.ClassType.ASCENDANT) and not ClassFactory.is_class_enabled(CharacterData.ClassType.ASCENDANT):
				continue
			if int(key_v) == int(CharacterData.ClassType.SHINOBI) and not ClassFactory.is_class_enabled(CharacterData.ClassType.SHINOBI):
				continue
			var cdef: ClassDefinition = ClassFactory.class_registry[key_v] as ClassDefinition
			if cdef != null:
				for act: ActionData in cdef.starting_deck:
					if act != null and act.display_name != "":
						starters[String(act.get_id())] = true
	var list: Array[String] = []
	for k: Variant in starters.keys():
		list.append(str(k))
	list.sort()
	if has_classes and not list.is_empty():
		_starter_names_cache = list
	return list


static func load_store(path: String = STORE_PATH) -> Dictionary:
	if path == STORE_PATH and _store_cache_valid:
		return _store_cache
	var starters: Array[String] = get_starter_card_names()
	var data: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"owned_cards": starters.duplicate(),
		"foil_cards": [],
		"dust": 0,
		"free_packs": STARTING_FREE_PACKS,
		"packs_since_super": 0,
		"claimed_milestones": [],
		"daily_deal_claimed_date": "",
	}
	var parsed: Variant = preload("res://Scripts/Meta/SaveService.gd").read_json(path, null)
	if not (parsed is Dictionary):
		return data
	var d: Dictionary = parsed as Dictionary
	var owned_map: Dictionary = {}
	for s: String in starters:
		owned_map[s] = true
	if d.get("owned_cards", []) is Array:
		for item: Variant in (d["owned_cards"] as Array):
			var resolved_id: StringName = ContentRegistryScript.resolve_action_id(item)
			if resolved_id != &"":
				owned_map[String(resolved_id)] = true
	var owned_arr: Array[String] = []
	for k: Variant in owned_map.keys():
		owned_arr.append(str(k))
	owned_arr.sort()
	data["owned_cards"] = owned_arr

	var foil_arr: Array[String] = []
	if d.get("foil_cards", []) is Array:
		for item: Variant in (d["foil_cards"] as Array):
			var resolved_foil: StringName = ContentRegistryScript.resolve_action_id(item)
			if resolved_foil != &"":
				var fid: String = String(resolved_foil)
				if not (fid in foil_arr):
					foil_arr.append(fid)
	data["foil_cards"] = foil_arr
	data["dust"] = maxi(0, int(d.get("dust", 0)))
	data["free_packs"] = maxi(0, int(d.get("free_packs", 0)))
	data["packs_since_super"] = maxi(0, int(d.get("packs_since_super", 0)))
	var cm_arr: Array[String] = []
	if d.get("claimed_milestones", []) is Array:
		for m_v: Variant in (d["claimed_milestones"] as Array):
			var ms: String = str(m_v)
			if ms != "" and not (ms in cm_arr):
				cm_arr.append(ms)
	data["claimed_milestones"] = cm_arr
	data["daily_deal_claimed_date"] = str(d.get("daily_deal_claimed_date", ""))
	if path == STORE_PATH:
		_store_cache = data
		_store_cache_valid = true
	return data


static func save_store(data: Dictionary, path: String = STORE_PATH) -> void:
	var out: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"owned_cards": data.get("owned_cards", []),
		"foil_cards": data.get("foil_cards", []),
		"dust": maxi(0, int(data.get("dust", 0))),
		"free_packs": maxi(0, int(data.get("free_packs", 0))),
		"packs_since_super": maxi(0, int(data.get("packs_since_super", 0))),
		"claimed_milestones": data.get("claimed_milestones", []),
		"daily_deal_claimed_date": str(data.get("daily_deal_claimed_date", "")),
	}
	if path == STORE_PATH:
		_store_cache = out
		_store_cache_valid = true
	preload("res://Scripts/Meta/SaveService.gd").write_json(path, out, "\t")


static func grant_free_packs(count: int, path: String = STORE_PATH) -> int:
	if count <= 0:
		return 0
	if path == STORE_PATH and DisplayServer.get_name() == "headless":
		return 0
	var store: Dictionary = load_store(path)
	store["free_packs"] = int(store.get("free_packs", 0)) + count
	save_store(store, path)
	return int(store["free_packs"])


static func is_card_owned(action_name: String, path: String = STORE_PATH) -> bool:
	if is_dev_unlock_all_active():
		return true
	if action_name == "":
		return false
	var store: Dictionary = load_store(path)
	var owned: Array = store.get("owned_cards", []) as Array
	var rid: StringName = ContentRegistryScript.resolve_action_id(action_name)
	if rid != &"" and String(rid) in owned:
		return true
	return action_name in owned


static func is_card_foil(action_name: String, path: String = STORE_PATH) -> bool:
	if action_name == "":
		return false
	var store: Dictionary = load_store(path)
	var foils: Array = store.get("foil_cards", []) as Array
	var rid: StringName = ContentRegistryScript.resolve_action_id(action_name)
	if rid != &"" and String(rid) in foils:
		return true
	return action_name in foils


static func get_owned_actions(all_actions: Array[ActionData], path: String = STORE_PATH) -> Array[ActionData]:
	if is_dev_unlock_all_active():
		return all_actions.duplicate()
	var store: Dictionary = load_store(path)
	var owned: Array = store.get("owned_cards", []) as Array
	var out: Array[ActionData] = []
	for a: ActionData in all_actions:
		if a != null and (String(a.get_id()) in owned or a.display_name in owned):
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
	if pack_type == "ki_booster" and SettingsManager != null and not SettingsManager.is_ki_dlc_enabled():
		return { "ok": false, "error": "Ki Expansion DLC is disabled in Settings." }
	if pack_type == "ninja_booster" and SettingsManager != null and not SettingsManager.is_ninja_dlc_enabled():
		return { "ok": false, "error": "Shinobi Expansion DLC is disabled in Settings." }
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
		if pack_type == "ki_booster" and a.expansion_id != "ki_dlc":
			continue
		if pack_type == "ninja_booster" and a.expansion_id != "ninja_dlc":
			continue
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
	var pity: int = int(store.get("packs_since_super", 0)) + 1
	var rolled_super_in_pack: bool = false
	var total_dust_gained: int = 0
	var total_bonus_tokens: int = 0
	var pulled: Array[Dictionary] = []

	for slot: int in range(CARDS_PER_PACK):
		var pity_trigger: bool = (slot == CARDS_PER_PACK - 1) and (pity >= SUPER_PITY_LIMIT) and (not rolled_super_in_pack) and (not super_pool.is_empty())
		var use_super: bool = pity_trigger or ((not super_pool.is_empty()) and (randf() < SUPER_DROP_CHANCE or normal_pool.is_empty()))
		var pool: Array[ActionData] = super_pool if use_super else normal_pool
		var picked: ActionData = pool[randi() % pool.size()]
		if picked.is_super:
			rolled_super_in_pack = true
		var cname: String = picked.display_name
		var cid: String = String(picked.get_id())
		var was_owned: bool = (cid in owned_arr) or (cname in owned_arr)
		var was_foil: bool = (cid in foil_arr) or (cname in foil_arr)
		var rolled_foil: bool = randf() < FOIL_DROP_CHANCE
		var is_new: bool = not was_owned
		var is_new_foil: bool = rolled_foil and not was_foil
		var dust_gained: int = 0
		var bonus_tokens: int = 0

		if is_new:
			owned_arr.append(cid)
		else:
			dust_gained = DUST_REFUND_SUPER if picked.is_super else DUST_REFUND_NORMAL
			dust += dust_gained
			total_dust_gained += dust_gained

		if rolled_foil:
			if is_new_foil:
				foil_arr.append(cid)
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
	store["packs_since_super"] = 0 if rolled_super_in_pack else pity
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
		"packs_since_super": int(store["packs_since_super"]),
	}


static func craft_card(action_name: String, path: String = STORE_PATH) -> Dictionary:
	var target: ActionData = ContentRegistryScript.get_action(action_name)
	if target == null:
		return { "ok": false, "error": "Card not found: " + action_name }
	var cid: String = String(target.get_id())
	var store: Dictionary = load_store(path)
	var owned_arr: Array = (store.get("owned_cards", []) as Array).duplicate()
	if (cid in owned_arr) or (target.display_name in owned_arr):
		return { "ok": false, "error": "Card already owned." }
	var cost: int = get_craft_cost(target)
	var dust: int = int(store.get("dust", 0))
	if dust < cost:
		return { "ok": false, "error": "Need %d Dust (have %d)." % [cost, dust] }
	dust -= cost
	owned_arr.append(cid)
	owned_arr.sort()
	store["dust"] = dust
	store["owned_cards"] = owned_arr
	save_store(store, path)
	return { "ok": true, "error": "", "dust": dust }


static func get_daily_deal(path: String = STORE_PATH) -> Dictionary:
	var store: Dictionary = load_store(path)
	var today: String = Time.get_date_string_from_system()
	var claimed: bool = str(store.get("daily_deal_claimed_date", "")) == today
	var owned_arr: Array = store.get("owned_cards", []) as Array
	var all_actions: Array[ActionData] = get_all_actions()
	var pool: Array[ActionData] = []
	for a: ActionData in all_actions:
		var aid: String = String(a.get_id())
		if not ((aid in owned_arr) or (a.display_name in owned_arr)):
			pool.append(a)
	if pool.is_empty():
		pool = all_actions
	if pool.is_empty():
		return { "name": "", "cost": DAILY_DEAL_NORMAL_DUST, "claimed": true, "already_owned": true }
	var seed_val: int = 0
	for i: int in range(today.length()):
		seed_val = (seed_val * 31 + today.unicode_at(i)) & 0x7FFFFFFF
	var chosen: ActionData = pool[seed_val % pool.size()]
	var chosen_id: String = String(chosen.get_id())
	var deal_cost: int = DAILY_DEAL_SUPER_DUST if chosen.is_super else DAILY_DEAL_NORMAL_DUST
	return {
		"name": chosen.display_name,
		"id": chosen_id,
		"is_super": chosen.is_super,
		"cost": deal_cost,
		"claimed": claimed,
		"already_owned": (chosen_id in owned_arr) or (chosen.display_name in owned_arr),
	}


static func buy_daily_deal(path: String = STORE_PATH) -> Dictionary:
	var deal: Dictionary = get_daily_deal(path)
	if bool(deal.get("claimed", false)):
		return { "ok": false, "error": "Daily Deal already claimed today." }
	var cname: String = str(deal.get("name", ""))
	var cid: String = str(deal.get("id", ""))
	if cname == "":
		return { "ok": false, "error": "No Daily Deal available." }
	var store: Dictionary = load_store(path)
	var cost: int = int(deal.get("cost", DAILY_DEAL_NORMAL_DUST))
	var dust: int = int(store.get("dust", 0))
	if dust < cost:
		return { "ok": false, "error": "Need %d Dust (have %d)." % [cost, dust] }
	var owned_arr: Array = (store.get("owned_cards", []) as Array).duplicate()
	var store_key: String = cid if cid != "" else cname
	if not (store_key in owned_arr):
		owned_arr.append(store_key)
		owned_arr.sort()
	store["dust"] = dust - cost
	store["owned_cards"] = owned_arr
	store["daily_deal_claimed_date"] = Time.get_date_string_from_system()
	save_store(store, path)
	return { "ok": true, "error": "", "name": cname, "dust": int(store["dust"]) }


static func evaluate_milestones(path: String = STORE_PATH) -> Array[Dictionary]:
	var store: Dictionary = load_store(path)
	var claimed: Array = (store.get("claimed_milestones", []) as Array).duplicate()
	var owned_count: int = (store.get("owned_cards", []) as Array).size()
	var foil_count: int = (store.get("foil_cards", []) as Array).size()
	var total_cards: int = maxi(1, get_all_actions().size())
	var owned_pct: int = int(floor(float(owned_count) * 100.0 / float(total_cards)))
	var newly_claimed: Array[Dictionary] = []

	for m: Dictionary in MILESTONES:
		var mid: String = str(m["id"])
		if mid in claimed:
			continue
		var kind: String = str(m["kind"])
		var req: int = int(m["req"])
		var met: bool = (owned_pct >= req) if kind == "owned_pct" else (foil_count >= req)
		if met:
			claimed.append(mid)
			var bonus_packs: int = int(m.get("packs", 0))
			store["free_packs"] = int(store.get("free_packs", 0)) + bonus_packs
			var title_str: String = str(m.get("title", ""))
			if title_str != "" and RunManager != null and RunManager.meta_data != null:
				if not (title_str in RunManager.meta_data.unlocked_achievements):
					RunManager.meta_data.unlocked_achievements.append(title_str)
					RunManager._save_global_data()
			newly_claimed.append(m.duplicate())

	if not newly_claimed.is_empty():
		store["claimed_milestones"] = claimed
		save_store(store, path)
	return newly_claimed
