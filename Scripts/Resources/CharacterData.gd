class_name CharacterData
extends Resource

#region vars

#To add a completely new class identity, you still need to do two small code updates:
#
#Add MAGE to the ClassType Enum.
#
#Add the if class == MAGE: logic in GameManager for their specific mechanic.

enum ClassType { HEAVY, PATIENT, QUICK, TECHNICAL, NONE, ASCENDANT, SHINOBI, DUELIST }
const MAX_KI: int = 3

# --- STATIC DATA ---
@export var ai_profile: AIBehavior
@export_group("Identity")
@export var character_name: String
@export var portrait: Texture2D
@export var sprite_frames: SpriteFrames
@export var class_type: ClassType

@export_group("Stats")
@export var max_hp: int = 5     
@export var max_sp: int = 4      
@export var speed: int = 1       

@export_group("Progression")
@export var deck: Array[ActionData]  # The Active 8 Cards
@export var unlocked_actions: Array[ActionData] = [] # The Full Library
@export var equipment: Array[EquipmentData] = [] # <--- NEW: The items you carry

@export_group("Passive")
@export_multiline var passive_desc: String 

# --- RUNTIME STATE ---
@export_group("Runtime State")
@export var current_hp: int
@export var current_sp: int
@export var has_used_super: bool = false 
@export var combo_action_count: int = 0
@export var patient_buff_active: bool = false
@export var patient_bide_stacks: int = 0
@export var can_pay_with_hp: bool = false
@export var tiring_drains_hp: bool = false
@export var combo_sp_recovery_rate: int = 0
@export var has_bide_mechanic: bool = false
@export var has_keep_up_toggle: bool = false
@export var has_technique_dropdown: bool = false
@export var has_ascended_mechanic: bool = false
@export var has_shadow_clone_mechanic: bool = false
@export var has_mind_game_mechanic: bool = false
@export var shadow_clone_active: bool = false
@export var current_ki: int = 0
@export var max_ki: int = MAX_KI
@export var statuses: Dictionary = {}



#endregion

# --- LOGIC ---

func reset_stats(maintain_hp: bool = false) -> void:
	if not maintain_hp:
		current_hp = max_hp

	current_sp = max_sp
	has_used_super = false
	combo_action_count = 0
	patient_buff_active = false
	patient_bide_stacks = 0
	current_ki = 0
	shadow_clone_active = false
	statuses.clear()


func is_ascended() -> bool:
	return has_ascended_mechanic and max_ki > 0 and current_ki >= max_ki


func unlock_action(new_action: ActionData) -> void:
	if new_action in deck:
		return

	deck.append(new_action)
	_apply_level_up_stats(new_action.type)


func _apply_level_up_stats(card_type: ActionData.Type) -> void:
	match class_type:
		ClassType.HEAVY:
			if card_type == ActionData.Type.OFFENCE: max_sp += 1
			elif card_type == ActionData.Type.DEFENCE: max_hp += 2

		ClassType.PATIENT:
			if card_type == ActionData.Type.OFFENCE: max_hp += 1
			elif card_type == ActionData.Type.DEFENCE:
				max_hp += 1
				max_sp += 1

		ClassType.QUICK:
			if card_type == ActionData.Type.OFFENCE: max_hp += 1
			elif card_type == ActionData.Type.DEFENCE: max_sp += 2

		ClassType.TECHNICAL:
			if card_type == ActionData.Type.OFFENCE:
				max_hp += 1
				max_sp += 1
			elif card_type == ActionData.Type.DEFENCE: max_sp += 1

		ClassType.ASCENDANT:
			if card_type == ActionData.Type.OFFENCE:
				max_sp += 1
			elif card_type == ActionData.Type.DEFENCE:
				max_hp += 1
				max_sp += 1

		ClassType.SHINOBI:
			if card_type == ActionData.Type.OFFENCE:
				max_hp += 1
			elif card_type == ActionData.Type.DEFENCE:
				max_sp += 2

		ClassType.DUELIST:
			if card_type == ActionData.Type.OFFENCE:
				max_sp += 1
			elif card_type == ActionData.Type.DEFENCE:
				max_hp += 1
				max_sp += 1

	current_hp = max_hp
	current_sp = max_sp
	DebugLog.log("Level Up! New Stats - HP: " + str(max_hp) + " | SP: " + str(max_sp))


func has_card_in_deck(card_name: String) -> bool:
	for c: ActionData in deck:
		if c.display_name == card_name:
			return true
	return false


func remove_card_from_deck(card_name: String) -> void:
	for i: int in range(deck.size()):
		if deck[i].display_name == card_name:
			deck.remove_at(i)
			return
