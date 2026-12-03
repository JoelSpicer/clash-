class_name FighterAnimResolver
extends RefCounted

const REQUIRED_ANIMS: Array[StringName] = [
	&"idle",
	&"strike_light",
	&"strike_heavy",
	&"strike_flurry",
	&"counter",
	&"super",
	&"block",
	&"parry",
	&"dodge",
	&"buff",
	&"hurt",
	&"ko",
]


static func resolve_action_anim(card: ActionData) -> StringName:
	if card == null:
		return &"idle"

	if card.anim_pose != ActionData.AnimPose.AUTO:
		return _enum_to_name(card.anim_pose)

	if card.is_super:
		return &"super"

	if card.type == ActionData.Type.OFFENCE:
		if card.counter_value > 0:
			return &"counter"
		if card.repeat_count > 1 or card.multi_limit > 0:
			return &"strike_flurry"
		if card.guard_break or card.damage >= 3:
			return &"strike_heavy"
		if card.damage == 0 and (card.feint or card.recover_value > 0 or card.heal_value > 0):
			return &"buff"
		return &"strike_light"
	else:
		if card.is_parry:
			return &"parry"
		if card.dodge_value > 0 or card.fall_back_value > 0:
			return &"dodge"
		if card.reversal:
			return &"counter"
		if card.heal_value > 0 and card.block_value == 0:
			return &"buff"
		return &"block"


static func _enum_to_name(pose: ActionData.AnimPose) -> StringName:
	match pose:
		ActionData.AnimPose.STRIKE_LIGHT: return &"strike_light"
		ActionData.AnimPose.STRIKE_HEAVY: return &"strike_heavy"
		ActionData.AnimPose.STRIKE_FLURRY: return &"strike_flurry"
		ActionData.AnimPose.COUNTER: return &"counter"
		ActionData.AnimPose.SUPER: return &"super"
		ActionData.AnimPose.BLOCK: return &"block"
		ActionData.AnimPose.PARRY: return &"parry"
		ActionData.AnimPose.DODGE: return &"dodge"
		ActionData.AnimPose.BUFF: return &"buff"
		_: return &"idle"
