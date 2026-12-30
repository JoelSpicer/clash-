extends RefCounted
class_name IconRegistry

const ICONS_DIR: String = "res://Art/Icons/"
static var _cache: Dictionary = {}


static func get_icon_by_name(icon_name: String) -> Texture2D:
	if icon_name == "":
		return null
	if _cache.has(icon_name):
		return _cache[icon_name] as Texture2D
	var path: String = ICONS_DIR + "icon_" + icon_name + ".png"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_cache[icon_name] = tex
	return tex


static func get_action_icon_name(action: ActionData) -> String:
	if action == null:
		return "strike"
	if action.is_super:
		return "super"
	if action.trap_condition != ActionData.TrapCondition.NONE and action.type == ActionData.Type.DEFENCE:
		return "trap"
	if action.is_smoke:
		return "smoke"
	if action.charge_value > 0 or action.discharge_target != ActionData.DischargeTarget.NONE:
		return "ki"
	if action.type == ActionData.Type.OFFENCE:
		if action.trap_condition != ActionData.TrapCondition.NONE:
			return "trap"
		if action.guard_break:
			return "guard_break"
		if action.counter_value > 0:
			return "counter"
		if action.repeat_count > 1:
			return "flurry"
		if action.multi_limit > 0:
			return "multi"
		if action.damage >= 3:
			return "heavy"
		if action.tiring > 0 and action.damage <= 1:
			return "tiring"
		if action.damage == 0 and not action.statuses_to_apply.is_empty():
			return "Injured"
		return "strike"
	# DEFENCE
	if action.is_parry:
		return "parry"
	if action.dodge_value > 0:
		return "dodge"
	if action.reversal:
		return "reversal"
	if action.heal_value > 0:
		return "heal"
	return "block"


static func get_action_icon(action: ActionData) -> Texture2D:
	return get_icon_by_name(get_action_icon_name(action))


static func get_status_icon(status_name: String) -> Texture2D:
	var direct: Texture2D = get_icon_by_name(status_name)
	if direct != null:
		return direct
	var lower: String = status_name.to_lower()
	if "ki" in lower or "ascend" in lower:
		return get_icon_by_name("ki")
	if "clone" in lower or "smoke" in lower:
		return get_icon_by_name("smoke")
	if "trap" in lower:
		return get_icon_by_name("trap")
	if "injur" in lower:
		return get_icon_by_name("Injured")
	if "bide" in lower:
		return get_icon_by_name("Bide")
	if "opport" in lower:
		return get_icon_by_name("Opportunity")
	if "open" in lower:
		return get_icon_by_name("Opening")
	return get_icon_by_name("super")


static func get_equipment_icon(item: EquipmentData) -> Texture2D:
	if item == null:
		return get_icon_by_name("multi")
	if item.icon != null and item.icon.resource_path != "res://icon.svg":
		return item.icon
	var n: String = item.item_name.to_lower()
	if "gi" in n or "beads" in n or "scouter" in n or "ki" in n:
		return get_icon_by_name("ki")
	if "smoke" in n or "kunai" in n or "shadow" in n:
		return get_icon_by_name("smoke")
	if "charm" in n or "deck" in n or "millennium" in n or "trap" in n:
		return get_icon_by_name("trap")
	if "armour" in n or "armor" in n or "shield" in n or "vest" in n or "jacket" in n:
		return get_icon_by_name("block")
	if "knuckle" in n or "weight" in n or "brass" in n:
		return get_icon_by_name("heavy")
	if "drink" in n or "senzu" in n or "heal" in n or "med" in n or "tape" in n or "syringe" in n:
		return get_icon_by_name("heal")
	if "boot" in n or "cleat" in n or "shoe" in n:
		return get_icon_by_name("dodge")
	if item.starting_ki_bonus > 0 or item.bonus_charge_value > 0:
		return get_icon_by_name("ki")
	if item.damage_modifier > 0:
		return get_icon_by_name("strike")
	if item.block_modifier > 0 or item.starting_barrier > 0:
		return get_icon_by_name("block")
	if item.bonus_max_hp > 0 or item.heal_on_win > 0:
		return get_icon_by_name("heal")
	if item.bonus_max_sp > 0 or item.starting_sp_bonus > 0:
		return get_icon_by_name("counter")
	return get_icon_by_name("super")
