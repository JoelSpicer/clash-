extends RefCounted
class_name ContentRegistry

const ACTIONS_DIR: String = "res://Data/Actions"
const EQUIPMENT_DIR: String = "res://Data/Equipment"
const SPONSORS_DIR: String = "res://Data/Sponsors"
const PRESETS_DIR: String = "res://Data/Presets"

const LEGACY_DISPLAY_TO_ID: Dictionary = {
	"guarded parry": &"active_block",
	"drive forward": &"uppercut",
	"create space": &"push_kick",
}

static var _initialized: bool = false
static var _actions_by_id: Dictionary = {}
static var _all_actions: Array[ActionData] = []
static var _name_to_id: Dictionary = {}
static var _equipment_by_id: Dictionary = {}
static var _sponsors_by_id: Dictionary = {}


static func invalidate_cache() -> void:
	_initialized = false
	_actions_by_id.clear()
	_all_actions.clear()
	_name_to_id.clear()
	_equipment_by_id.clear()
	_sponsors_by_id.clear()


static func is_expansion_enabled(exp_id: String) -> bool:
	if exp_id == "":
		return true
	if SettingsManager == null:
		return true
	if exp_id == "ki_dlc":
		return SettingsManager.is_ki_dlc_enabled()
	if exp_id == "ninja_dlc":
		return SettingsManager.is_ninja_dlc_enabled()
	return true


static func ensure_loaded() -> void:
	if _initialized:
		return
	_initialized = true
	_actions_by_id.clear()
	_all_actions.clear()
	_name_to_id.clear()
	_equipment_by_id.clear()
	_sponsors_by_id.clear()

	for res: Resource in ResourceCatalog.load_dir(ACTIONS_DIR):
		if res is ActionData:
			var a: ActionData = res as ActionData
			if a.is_struggle or a.display_name == "":
				continue
			if not is_expansion_enabled(a.expansion_id):
				continue
			var aid: StringName = a.get_id()
			_actions_by_id[aid] = a
			_all_actions.append(a)
			_name_to_id[String(aid).to_lower()] = aid
			_name_to_id[a.display_name.to_lower()] = aid

	_all_actions.sort_custom(func(a: ActionData, b: ActionData) -> bool:
		return a.display_name < b.display_name
	)

	for eq_res: Resource in ResourceCatalog.load_dir(EQUIPMENT_DIR):
		if eq_res is EquipmentData:
			var eq: EquipmentData = eq_res as EquipmentData
			if not is_expansion_enabled(eq.expansion_id):
				continue
			var eid: StringName = StringName(eq.resource_path.get_file().get_basename())
			_equipment_by_id[eid] = eq

	for sp_res: Resource in ResourceCatalog.load_dir(SPONSORS_DIR):
		if sp_res is SponsorData:
			var sp: SponsorData = sp_res as SponsorData
			if not is_expansion_enabled(sp.expansion_id):
				continue
			var sid: StringName = StringName(sp.resource_path.get_file().get_basename())
			_sponsors_by_id[sid] = sp


static func get_all_actions() -> Array[ActionData]:
	ensure_loaded()
	return _all_actions


static func get_actions_for_expansion(exp_id: String) -> Array[ActionData]:
	ensure_loaded()
	var out: Array[ActionData] = []
	for a: ActionData in _all_actions:
		if a.expansion_id == exp_id:
			out.append(a)
	return out


static func resolve_action_id(id_or_name: Variant) -> StringName:
	ensure_loaded()
	if id_or_name == null:
		return &""
	var raw: String = str(id_or_name).strip_edges()
	if raw == "":
		return &""
	var as_sn: StringName = StringName(raw)
	if _actions_by_id.has(as_sn):
		return as_sn
	var lower: String = raw.to_lower()
	if _name_to_id.has(lower):
		return _name_to_id[lower] as StringName
	if LEGACY_DISPLAY_TO_ID.has(lower):
		var mapped: StringName = LEGACY_DISPLAY_TO_ID[lower] as StringName
		if _actions_by_id.has(mapped):
			return mapped
	var underscored: StringName = StringName(lower.replace(" ", "_").replace("-", "_"))
	if _actions_by_id.has(underscored):
		return underscored
	return &""


static func has_action(id_or_name: Variant) -> bool:
	return resolve_action_id(id_or_name) != &""


static func get_action(id_or_name: Variant) -> ActionData:
	ensure_loaded()
	var aid: StringName = resolve_action_id(id_or_name)
	if aid == &"":
		return null
	return _actions_by_id.get(aid) as ActionData


static func get_display_name(id_or_name: Variant) -> String:
	var a: ActionData = get_action(id_or_name)
	return a.display_name if a != null else str(id_or_name)


static func is_modifier_enabled(mod: BaseModifierData) -> bool:
	if mod == null:
		return false
	return is_expansion_enabled(mod.expansion_id)


static func is_preset_enabled(preset: PresetCharacter) -> bool:
	if preset == null:
		return false
	if not is_expansion_enabled(preset.expansion_id):
		return false
	if preset.class_type == CharacterData.ClassType.ASCENDANT and not is_expansion_enabled("ki_dlc"):
		return false
	if preset.class_type == CharacterData.ClassType.SHINOBI and not is_expansion_enabled("ninja_dlc"):
		return false
	return true


static func get_enabled_presets(dir_path: String = PRESETS_DIR) -> Array[PresetCharacter]:
	var out: Array[PresetCharacter] = []
	for res: Resource in ResourceCatalog.load_dir(dir_path):
		if res is PresetCharacter:
			var p: PresetCharacter = res as PresetCharacter
			if is_preset_enabled(p):
				out.append(p)
	return out


static func get_enabled_preset_paths(dir_path: String = PRESETS_DIR) -> Array[String]:
	var out: Array[String] = []
	for path: String in ResourceCatalog.list_paths(dir_path):
		var res: Resource = load(path)
		if res is PresetCharacter and is_preset_enabled(res as PresetCharacter):
			out.append(path)
	return out
