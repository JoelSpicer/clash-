class_name ActionData
extends Resource

# Enums allow for dropdown selection in the Inspector, preventing typos.
enum Type { OFFENCE, DEFENCE }
enum DischargeTarget { NONE, DAMAGE, BLOCK, DODGE, REPEAT, MOMENTUM }
enum TrapCondition { NONE, COST_2_PLUS, COST_0, BLOCK, OFFENCE }
enum AnimPose {
	AUTO,
	STRIKE_LIGHT,
	STRIKE_HEAVY,
	STRIKE_FLURRY,
	COUNTER,
	SUPER,
	BLOCK,
	PARRY,
	DODGE,
	BUFF,
}

# --- VISUALS ---
@export_group("Visuals")
@export var id: String             # Unique ID (e.g., "basic_strike_01")


func get_id() -> StringName:
	if id != "":
		return StringName(id)
	if resource_path != "":
		return StringName(resource_path.get_file().get_basename())
	return StringName(display_name.to_lower().replace(" ", "_").replace("-", "_"))
@export var display_name: String   # The name displayed to the player
@export var icon: Texture2D        # The card art/icon
@export var anim_pose: AnimPose = AnimPose.AUTO
@export_multiline var description: String # Tooltip description of effects
@export var keywords: Array[String] = []

# --- CORE STATS ---
@export_group("Core Stats")
@export var type: Type             # OFFENCE (Red) or DEFENCE (Blue)
@export var cost: int = 0          # Stamina (SP) cost to play this card
@export var damage: int = 0        # Base damage dealt to opponent
@export var momentum_gain: int = 0 # Amount this card pushes the momentum tracker

# --- COMBAT VALUES ---
@export_group("Combat Values")
@export var block_value: int = 0   # Reduces incoming Damage
@export var dodge_value: int = 0   # Reduces incoming Damage (thematically distinct)
@export var heal_value: int = 0    # Restores HP
@export var recover_value: int = 0 # Restores SP
@export var fall_back_value: int = 0 # Pushes momentum backwards (counteracts gain)
@export var counter_value: int = 0 # Required "Opening" level on opponent to play this
@export var tiring: int = 0        # Drains opponent's SP on hit

# --- SPECIAL BOOLEANS ---
@export_group("Special Mechanics")
@export var is_basic: bool = false       # <--- NEW: Flags this as a starter/basic card
@export var is_struggle: bool = false    # <--- NEW: Flags this as the universal struggle move
@export var is_opener: bool = false      # Can be played at 0 Momentum or start of combo
@export var is_super: bool = false       # Requires specific Momentum; 1 use per match
@export var guard_break: bool = false    # Ignores opponent's Block/Dodge
@export var feint: bool = false          # Triggers Secondary Selection phase
#@export var injure: bool = false         # Applies "Injured" status (DoT)
@export var retaliate: bool = false      # Reflects damage back to attacker
@export var reversal: bool = false       # Seizes initiative if momentum moves closer
@export var is_parry: bool = false       # Steals momentum; grants Immunity if successful

# --- NEW: SCALABLE STATUS PAYLOAD ---
# Editor Usage: Add Element -> Key: "name" Value: "Poison", Key: "amount" Value: 3
@export var statuses_to_apply: Array[Dictionary] = []

# --- ADVANCED LOGIC ---
@export_group("Advanced Logic")
@export var multi_limit: int = 0         # Limits opponent's max cost next turn
@export var repeat_count: int = 1        # Number of times the effect loop runs (e.g., Flurry)
@export var create_opening: int = 0      # Sets opponent's Opening Stat (enables Counters)
@export var opportunity: int = 0         # Reduces cost/Increases momentum next turn

# --- EXPANSION / KI MECHANICS ---
@export_group("Expansion & Ki")
@export var expansion_id: String = ""    # Empty = Core Set; "anime_dlc"
@export var charge_value: int = 0        # Gains X Ki (capped at MAX_KI)
@export var discharge_target: DischargeTarget = DischargeTarget.NONE # Spends all Ki to boost target stat
@export var is_ambush: bool = false      # +1 Damage & Guard Break if Shadow Clone active
@export var is_smoke: bool = false       # Creates a Shadow Clone (max 1)
@export var trap_condition: TrapCondition = TrapCondition.NONE # Places a 1-clash Trap on opponent


func get_discharge_label() -> String:
	match discharge_target:
		DischargeTarget.DAMAGE: return "Discharge: Damage"
		DischargeTarget.BLOCK: return "Discharge: Block"
		DischargeTarget.DODGE: return "Discharge: Dodge"
		DischargeTarget.REPEAT: return "Discharge: Repeat"
		DischargeTarget.MOMENTUM: return "Discharge: Momentum"
	return ""


func get_trap_label() -> String:
	match trap_condition:
		TrapCondition.COST_2_PLUS: return "Trap: Cost 2+"
		TrapCondition.COST_0: return "Trap: Cost 0"
		TrapCondition.BLOCK: return "Trap: Block"
		TrapCondition.OFFENCE: return "Trap: Offence"
	return ""


static func get_trap_condition_label(cond: int) -> String:
	match cond:
		TrapCondition.COST_2_PLUS: return "COST 2+"
		TrapCondition.COST_0: return "COST 0"
		TrapCondition.BLOCK: return "BLOCK"
		TrapCondition.OFFENCE: return "OFFENCE"
	return ""


static func card_triggers_trap(card: ActionData, cond: int) -> bool:
	if card == null or cond == TrapCondition.NONE:
		return false
	match cond:
		TrapCondition.COST_2_PLUS: return card.cost >= 2
		TrapCondition.COST_0: return card.cost == 0
		TrapCondition.BLOCK: return card.block_value > 0
		TrapCondition.OFFENCE: return card.type == Type.OFFENCE
	return false
