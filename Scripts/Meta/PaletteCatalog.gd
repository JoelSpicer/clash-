class_name PaletteCatalog
extends RefCounted
## Unlockable shader color palettes per Fighter Class, persisted to user://palettes.json.

const STORE_PATH: String = "user://palettes.json"

const PALETTES: Array[Dictionary] = [
	{
		"id": "default",
		"name": "Standard Issue",
		"cost": 0,
		"desc": "Default tournament colors.",
		"rim": [0.0, 0.0, 0.0, 0.0],
		"tint": [1.0, 1.0, 1.0, 1.0],
		"tint_mix": 0.0,
		"rim_strength": 0.0,
	},
	{
		"id": "crimson_syndicate",
		"name": "Crimson Syndicate",
		"cost": 15,
		"desc": "Blood-red rim glow with dark crimson armor tint.",
		"rim": [1.0, 0.18, 0.22, 0.95],
		"tint": [1.0, 0.62, 0.62, 1.0],
		"tint_mix": 0.34,
		"rim_strength": 0.95,
	},
	{
		"id": "cyber_neon",
		"name": "Cyber Neon",
		"cost": 20,
		"desc": "Electric cyan outline with futuristic neon-blue sheen.",
		"rim": [0.15, 0.92, 1.0, 0.95],
		"tint": [0.70, 0.95, 1.0, 1.0],
		"tint_mix": 0.32,
		"rim_strength": 1.05,
	},
	{
		"id": "gold_champion",
		"name": "Gold Champion",
		"cost": 25,
		"desc": "Radiant gold rim aura reserved for true champions.",
		"rim": [1.0, 0.84, 0.22, 0.95],
		"tint": [1.0, 0.92, 0.65, 1.0],
		"tint_mix": 0.36,
		"rim_strength": 1.1,
	},
	{
		"id": "monochrome_ink",
		"name": "Monochrome Ink",
		"cost": 15,
		"desc": "Stark silver-white rim with high-contrast ink shading.",
		"rim": [0.95, 0.95, 0.98, 0.90],
		"tint": [0.76, 0.78, 0.82, 1.0],
		"tint_mix": 0.45,
		"rim_strength": 0.85,
	},
	{
		"id": "shadow_specops",
		"name": "Shadow Spec-Ops",
		"cost": 20,
		"desc": "Deep violet rim with stealth midnight tint.",
		"rim": [0.74, 0.32, 1.0, 0.95],
		"tint": [0.68, 0.62, 0.85, 1.0],
		"tint_mix": 0.42,
		"rim_strength": 1.0,
	},
]


static func _default_store() -> Dictionary:
	return {
		"unlocked": ["default"],
		"equipped": {},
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
	var pd: Dictionary = parsed as Dictionary
	if pd.get("unlocked") is Array:
		d["unlocked"] = (pd["unlocked"] as Array).duplicate()
	if not ("default" in (d["unlocked"] as Array)):
		(d["unlocked"] as Array).append("default")
	if pd.get("equipped") is Dictionary:
		d["equipped"] = (pd["equipped"] as Dictionary).duplicate()
	return d


static func save_store(store: Dictionary, path: String = STORE_PATH) -> Error:
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_string(JSON.stringify(store, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp_path, path)


static func get_palette(palette_id: String) -> Dictionary:
	for p: Dictionary in PALETTES:
		if str(p.get("id", "")) == palette_id:
			return p
	return PALETTES[0]


static func is_unlocked(palette_id: String, path: String = STORE_PATH) -> bool:
	if palette_id == "default":
		return true
	var store: Dictionary = load_store(path)
	return palette_id in (store.get("unlocked", []) as Array)


static func unlock_palette(palette_id: String, meta: GlobalSaveData, path: String = STORE_PATH) -> bool:
	var pal: Dictionary = get_palette(palette_id)
	if str(pal.get("id", "")) != palette_id:
		return false
	var store: Dictionary = load_store(path)
	var unlocked: Array = store.get("unlocked", []) as Array
	if palette_id in unlocked:
		return true
	var cost: int = int(pal.get("cost", 0))
	if meta == null or meta.circuit_tokens < cost:
		return false
	meta.circuit_tokens -= cost
	unlocked.append(palette_id)
	store["unlocked"] = unlocked
	save_store(store, path)
	if RunManager != null and RunManager.has_method("_save_global_data"):
		RunManager._save_global_data()
	return true


static func equip_palette(class_type: CharacterData.ClassType, palette_id: String, path: String = STORE_PATH) -> bool:
	if not is_unlocked(palette_id, path):
		return false
	var store: Dictionary = load_store(path)
	var eq: Dictionary = store.get("equipped", {}) as Dictionary
	eq[str(int(class_type))] = palette_id
	store["equipped"] = eq
	save_store(store, path)
	return true


static func get_equipped_palette_id(class_type: CharacterData.ClassType, path: String = STORE_PATH) -> String:
	var store: Dictionary = load_store(path)
	var eq: Dictionary = store.get("equipped", {}) as Dictionary
	var pid: String = str(eq.get(str(int(class_type)), "default"))
	if not is_unlocked(pid, path):
		return "default"
	return pid


static func get_equipped_palette(class_type: CharacterData.ClassType, path: String = STORE_PATH) -> Dictionary:
	return get_palette(get_equipped_palette_id(class_type, path))


static func to_color(arr: Array) -> Color:
	if arr.size() < 4:
		return Color.WHITE
	return Color(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))
