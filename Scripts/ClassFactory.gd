extends Node

const ContentRegistryScript = preload("res://Scripts/Data/ContentRegistry.gd")


# Map Enum -> Resource Path
var class_registry: Dictionary = {
	CharacterData.ClassType.HEAVY: preload("res://Data/Classes/HeavyClass.tres"),
	CharacterData.ClassType.PATIENT: preload("res://Data/Classes/PatientClass.tres"),
	CharacterData.ClassType.QUICK: preload("res://Data/Classes/QuickClass.tres"),
	CharacterData.ClassType.TECHNICAL: preload("res://Data/Classes/TechnicalClass.tres"),
	CharacterData.ClassType.ASCENDANT: preload("res://Data/Classes/AscendantClass.tres"),
	CharacterData.ClassType.SHINOBI: preload("res://Data/Classes/ShinobiClass.tres"),
	CharacterData.ClassType.DUELIST: preload("res://Data/Classes/DuelistClass.tres")
}
# --- SHARED DATA: THE SKILL TREE MAP ---
# (Moved here so both the UI and the Enemy Generator can read it)
const TREE_CONNECTIONS = {
	3:[14,15], 5:[6,12], 6:[5,12,73], 10:[11,16], 11:[10,12,15], 12:[5,6,11,73],
	14:[3,15,21,73,81], 15:[3,11,14,16], 16:[10,15,24], 21:[14,28,30], 24:[16,32,34],
	28:[21,34,35], 30:[21], 32:[24,44,45,75,80], 34:[24,28,41,74], 35:[28,41,42,36],
	36:[35], 37:[45], 41:[34,35,47,50,74], 42:[35,52,58], 43:[52], 44:[32,52,53],
	45:[32,37,48,54,75], 47:[41,50], 48:[45,55,75], 50:[41,47,56], 52:[42,43,44,59,60],
	53:[44,54,60], 54:[45,53,55,63], 55:[48,54], 56:[50,57], 57:[56,58,65],
	58:[42,57,59,71], 59:[52,58,65,76], 60:[52,53,68,76], 63:[54,68],
	65:[57,59,71,76], 68:[60,63,71], 71:[58,65,68],
	73:[6,12,14], 74:[34,41,47], 75:[32,45,48], 76:[59,60,65],
	77:[80,81], 80:[32,77,82,83,110], 81:[14,77,84,85,111,112],
	82:[80,83], 83:[80,82,85], 84:[81,85], 85:[81,83,84,86], 86:[85],
	78:[90,91], 90:[78,92,93,110,113], 91:[78,94,95],
	92:[90,93], 93:[90,92,95,111,114], 94:[91,95], 95:[91,93,94,96], 96:[95],
	79:[100,101], 100:[79,102,103,113], 101:[79,104,105],
	102:[100,103], 103:[100,102,105,112], 104:[101,105,114], 105:[101,103,104,106], 106:[105],
	110:[80,90], 111:[81,93], 112:[81,103], 113:[90,100], 114:[93,104]
}

# Also need the ID-to-Name mapping for the generator to find files
const ID_TO_NAME_MAP = {
	3:"One Two", 5:"Slip Behind", 6:"Adept Dodge", 10:"Breakout",
	11:"Read Offence", 12:"Quick Dodge", 14:"Master Light", 15:"Flying Kick",
	16:"Vital Strike", 21:"Drop Prone", 24:"Go with the Flow", 28:"Master Reversal",
	30:"Ultimate Barrage", 32:"Master Positioning", 34:"Grab", 35:"Wind Up",
	36:"Vital Point Assault", 37:"Overwhelming Aura", 41:"Master Tech", 42:"Crushing Block",
	43:"Final Strike", 44:"Redirect", 45:"Master Parry", 47:"Throw",
	48:"Resounding Parry", 50:"Twist Arm", 52:"Perfect Block", 53:"Guarded Parry",
	54:"Retreating Defence", 55:"Resounding Counter", 56:"Read Defence", 57:"Headbutt",
	58:"Lariat", 59:"Master Heavy", 60:"Master Block", 63:"Tiring Parry",
	65:"Drive Forward", 68:"Create Space", 71:"Drop Kick",
	73:"Quick", 74:"Technical", 75:"Patient", 76:"Heavy",
	77:"Ascendant",
	80:"Meditative Guard", 81:"Ki Strike", 82:"Instant Transmission",
	83:"Energy Barrier", 84:"Ki Barrage", 85:"Piercing Beam", 86:"Spirit Beam",
	78:"Shinobi",
	90:"Smoke Bomb", 91:"Shuriken Fan", 92:"Shadow Step",
	93:"Silent Fang", 94:"Phantom Slash", 95:"Mist Veil", 96:"Shadow Assault",
	79:"Duelist",
	100:"Bait & Switch", 101:"Calculated Strike", 102:"Mirror Force",
	103:"Seal of Restraint", 104:"Checkmate Jab", 105:"Grand Gambit", 106:"Final Countdown",
	110:"Chakra Mirage", 111:"Spirit Ambush", 112:"Ki Snare",
	113:"Phantom Snare", 114:"Trapped Gambit"
}

const ACTION_NAME_TO_FILE: Dictionary = {
	"guarded parry": "active_block",
	"drive forward": "uppercut",
	"create space": "push_kick",
}

const CLASS_ROOT_IDS: Array[int] = [73, 74, 75, 76, 77, 78, 79]


func is_class_enabled(type: CharacterData.ClassType) -> bool:
	if type == CharacterData.ClassType.ASCENDANT or type == CharacterData.ClassType.SHINOBI or type == CharacterData.ClassType.DUELIST:
		return true if SettingsManager == null else SettingsManager.is_anime_dlc_enabled()
	return class_registry.has(type)


func get_playable_classes() -> Array[CharacterData.ClassType]:
	var types: Array[CharacterData.ClassType] = [
		CharacterData.ClassType.HEAVY,
		CharacterData.ClassType.PATIENT,
		CharacterData.ClassType.QUICK,
		CharacterData.ClassType.TECHNICAL,
	]
	if is_class_enabled(CharacterData.ClassType.ASCENDANT):
		types.append(CharacterData.ClassType.ASCENDANT)
	if is_class_enabled(CharacterData.ClassType.SHINOBI):
		types.append(CharacterData.ClassType.SHINOBI)
	if is_class_enabled(CharacterData.ClassType.DUELIST):
		types.append(CharacterData.ClassType.DUELIST)
	return types

const AI_PRESETS: Array[AIBehavior] = [
	preload("res://Data/AI/AIAggressive.tres"),
	preload("res://Data/AI/AIBalanced.tres"),
	preload("res://Data/AI/AIDefensive.tres"),
	preload("res://Data/AI/AITrickster.tres"),
]

const BASIC_ACTION_TEMPLATES: Array[ActionData] = [
	preload("res://Data/Actions/basic_light.tres"),
	preload("res://Data/Actions/basic_heavy.tres"),
	preload("res://Data/Actions/basic_technical.tres"),
	preload("res://Data/Actions/basic_positioning.tres"),
	preload("res://Data/Actions/basic_block.tres"),
	preload("res://Data/Actions/basic_dodge.tres"),
	preload("res://Data/Actions/basic_parry.tres"),
	preload("res://Data/Actions/basic_reversal.tres"),
]

const HAND_LIMIT: int = 10

var bot_names: Array[String] = []

func _ready() -> void:
	_load_bot_names()

## Picks a random AI resource preset for a generated run enemy.
func pick_random_ai_profile() -> AIBehavior:
	if AI_PRESETS.is_empty():
		return null
	return AI_PRESETS.pick_random()


func create_ai_profile_by_name(style_name: String) -> AIBehavior:
	match style_name:
		"Balanced": return preload("res://Data/AI/AIBalanced.tres")
		"Aggressive": return preload("res://Data/AI/AIAggressive.tres")
		"Defensive": return preload("res://Data/AI/AIDefensive.tres")
		"Trickster": return preload("res://Data/AI/AITrickster.tres")
		"Adaptive": return preload("res://Scripts/Resources/AIAdaptive.gd").new()
	return null

func _load_bot_names() -> void:
	var file_path: String = "res://Data/enemy_names.txt"
	if FileAccess.file_exists(file_path):
		var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
		while not file.eof_reached():
			var line: String = file.get_line().strip_edges() # Remove extra spaces/newlines
			if line != "":
				bot_names.append(line)
		file.close()
	else:
		push_warning("Could not find enemy_names.txt! Using fallbacks.")
		bot_names = ["Fighter A", "Fighter B", "Challenger"]

## Creates a procedurally leveled fighter of a specific class (shared by Circuit enemy generation and balance runners).
func get_tree_distances(root_id: int) -> Dictionary:
	var dists: Dictionary = {}
	var queue: Array[int] = [root_id]
	dists[root_id] = 0
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		var cur_d: int = int(dists[cur])
		if cur in TREE_CONNECTIONS:
			for neighbor: int in TREE_CONNECTIONS[cur]:
				if not dists.has(neighbor):
					if neighbor in CLASS_ROOT_IDS and neighbor != root_id:
						continue
					dists[neighbor] = cur_d + 1
					queue.append(neighbor)
	return dists


func get_tree_draft_weight(dist: int) -> float:
	if dist == 1:
		return 4.0
	if dist == 2:
		return 2.5
	if dist == 3:
		return 1.5
	return 1.0


func pick_weighted_tree_action_id(eligible_ids: Array[int], distances: Dictionary) -> int:
	if eligible_ids.is_empty():
		return 0
	var total_w: float = 0.0
	var weights: Array[float] = []
	for cid: int in eligible_ids:
		var w: float = get_tree_draft_weight(int(distances.get(cid, 99)))
		weights.append(w)
		total_w += w
	var roll: float = randf() * total_w
	var acc: float = 0.0
	for i: int in range(eligible_ids.size()):
		acc += weights[i]
		if roll <= acc:
			return eligible_ids[i]
	return eligible_ids[eligible_ids.size() - 1]


func create_leveled_fighter(
	selected_class: CharacterData.ClassType,
	level: int,
	full_library: bool = false,
	label: String = ""
) -> CharacterData:
	var display_name: String = label
	if display_name == "":
		display_name = bot_names.pick_random() if bot_names.size() > 0 else "Challenger"

	var bot_data: CharacterData = create_character(selected_class, display_name, full_library)
	bot_data.ai_profile = pick_random_ai_profile()

	# 1. Draft extra cards from all tree actions, weighted by BFS distance from class root
	var cards_to_draft: int = maxi(0, level + 1) if level > 1 or not full_library else 0
	if level > 1 or not full_library:
		var root_id: int = 76
		match selected_class:
			CharacterData.ClassType.QUICK: root_id = 73
			CharacterData.ClassType.TECHNICAL: root_id = 74
			CharacterData.ClassType.PATIENT: root_id = 75
			CharacterData.ClassType.HEAVY: root_id = 76
			CharacterData.ClassType.ASCENDANT: root_id = 77
			CharacterData.ClassType.SHINOBI: root_id = 78
			CharacterData.ClassType.DUELIST: root_id = 79

		var distances: Dictionary = get_tree_distances(root_id)
		var own_super: ActionData = get_class_super(selected_class)
		var candidate_ids: Array[int] = []
		for key_id: Variant in ID_TO_NAME_MAP:
			var nid: int = int(key_id)
			if nid not in CLASS_ROOT_IDS:
				candidate_ids.append(nid)

		for _i: int in range(cards_to_draft):
			var eligible_ids: Array[int] = []
			for cand_id: int in candidate_ids:
				var cand_name: Variant = ID_TO_NAME_MAP.get(cand_id)
				if cand_name != null:
					var cand_card: ActionData = find_action_resource(str(cand_name))
					if cand_card != null and not _has_card(bot_data.unlocked_actions, cand_card):
						if not ContentRegistryScript.is_expansion_enabled(cand_card.expansion_id):
							continue
						var super_ok: bool = (not cand_card.is_super) or (own_super != null and cand_card.display_name == own_super.display_name)
						if super_ok and can_draft_action(cand_card, bot_data.unlocked_actions):
							eligible_ids.append(cand_id)
			if eligible_ids.is_empty():
				break

			var picked_id: int = pick_weighted_tree_action_id(eligible_ids, distances)
			var card_name: Variant = ID_TO_NAME_MAP.get(picked_id)
			if card_name != null:
				var new_card: ActionData = find_action_resource(str(card_name))
				if new_card and not _has_card(bot_data.unlocked_actions, new_card):
					bot_data.unlocked_actions.append(new_card)

			candidate_ids.erase(picked_id)

	# 2. Build active hand
	if full_library:
		bot_data.deck = bot_data.unlocked_actions.duplicate()
	else:
		bot_data.deck = _select_smart_hand(bot_data.unlocked_actions)

	# 3. Linear stat scaling (skipping zero)
	var stat_bonus: int = (level - 1) if level > 0 else level
	if stat_bonus > 0:
		var hp_gain: int = randi_range(0, stat_bonus)
		var sp_gain: int = stat_bonus - hp_gain
		bot_data.max_hp += hp_gain
		bot_data.max_sp += sp_gain
	elif stat_bonus < 0:
		var hp_loss: int = randi_range(stat_bonus, 0)
		var sp_loss: int = stat_bonus - hp_loss
		bot_data.max_hp = maxi(1, bot_data.max_hp + hp_loss)
		bot_data.max_sp = maxi(1, bot_data.max_sp + sp_loss)

	bot_data.max_hp = maxi(1, bot_data.max_hp)
	bot_data.max_sp = maxi(1, bot_data.max_sp)
	bot_data.current_hp = bot_data.max_hp
	bot_data.current_sp = bot_data.max_sp
	return bot_data


func create_random_enemy(level: int, _difficulty: GameManager.Difficulty) -> CharacterData:
	var types: Array[CharacterData.ClassType] = get_playable_classes()
	var selected_class: CharacterData.ClassType = types.pick_random()
	var bot_data: CharacterData = create_leveled_fighter(selected_class, level, false)
	DebugLog.log("\n=== ENEMY GENERATED (" + str(selected_class) + ") ===")
	DebugLog.log("Level: " + str(level) + " | Name: " + bot_data.character_name)
	DebugLog.log("HP: " + str(bot_data.max_hp) + " | SP: " + str(bot_data.max_sp))
	DebugLog.log("==============================\n")
	return bot_data

## Returns the signature Super card for a given fighting class.
func get_class_super(type: CharacterData.ClassType) -> ActionData:
	match type:
		CharacterData.ClassType.QUICK:
			return find_action_resource("Ultimate Barrage")
		CharacterData.ClassType.TECHNICAL:
			return find_action_resource("Vital Point Assault")
		CharacterData.ClassType.PATIENT:
			return find_action_resource("Overwhelming Aura")
		CharacterData.ClassType.HEAVY:
			return find_action_resource("Final Strike")
		CharacterData.ClassType.ASCENDANT:
			return find_action_resource("Spirit Beam")
		CharacterData.ClassType.SHINOBI:
			return find_action_resource("Shadow Assault")
		CharacterData.ClassType.DUELIST:
			return find_action_resource("Final Countdown")
	return null

## Procedurally generates a scaling boss fighter with one or more BossModifierData traits.
func create_boss_enemy(level: int, difficulty: GameManager.Difficulty, modifiers: Array[EquipmentData]) -> CharacterData:
	var boss: CharacterData = create_random_enemy(level, difficulty)
	var ai_assigned: bool = false
	var should_grant_super: bool = false

	for mod: EquipmentData in modifiers:
		if mod == null:
			continue
		var mod_copy: EquipmentData = mod.duplicate(true) as EquipmentData
		boss.equipment.append(mod_copy)
		boss.max_hp = max(1, boss.max_hp + mod_copy.bonus_max_hp)
		boss.max_sp = max(1, boss.max_sp + mod_copy.bonus_max_sp)

		if not ai_assigned:
			var pref_ai: Variant = mod_copy.get("preferred_ai_profile")
			if pref_ai is AIBehavior:
				boss.ai_profile = pref_ai
				ai_assigned = true

		if mod_copy.get("grant_super") == true:
			should_grant_super = true

	if should_grant_super:
		var super_card: ActionData = get_class_super(boss.class_type)
		if super_card != null:
			var super_copy: ActionData = super_card.duplicate() as ActionData
			if not _has_card(boss.unlocked_actions, super_copy):
				boss.unlocked_actions.append(super_copy)
			if not _has_card(boss.deck, super_copy):
				if boss.deck.size() >= HAND_LIMIT:
					var replace_idx: int = -1
					for idx in range(boss.deck.size() - 1, -1, -1):
						var existing: ActionData = boss.deck[idx]
						if existing.is_basic and not existing.is_opener:
							replace_idx = idx
							break
					if replace_idx == -1:
						replace_idx = boss.deck.size() - 1
					boss.deck[replace_idx] = super_copy
				else:
					boss.deck.append(super_copy)

	if not ai_assigned and level >= 5:
		boss.ai_profile = preload("res://Scripts/Resources/AIAdaptive.gd").new()

	boss.current_hp = boss.max_hp
	boss.current_sp = boss.max_sp
	return boss

# -------------------------------------------------------------------------
# NEW HELPERS (Needed for the above code)
# -------------------------------------------------------------------------

func _has_card(list: Array, card: ActionData) -> bool:
	for c in list:
		if c.display_name == card.display_name: return true
	return false

## Returns true if [param card] can be drafted/equipped given [param owned_actions].
## Counter cards require at least one owned action with Create Opening.
func can_draft_action(card: ActionData, owned_actions: Array[ActionData]) -> bool:
	if card == null:
		return false
	if card.counter_value <= 0:
		return true
	for owned: ActionData in owned_actions:
		if owned and owned.create_opening > 0:
			return true
	return false

func _pop_first_eligible(list: Array[ActionData], chosen: Array[ActionData]) -> ActionData:
	for i in range(list.size()):
		if can_draft_action(list[i], chosen):
			var picked: ActionData = list[i]
			list.remove_at(i)
			return picked
	return null

var _sprite_frames_cache: Dictionary = {}


func get_class_sprite_frames(type: CharacterData.ClassType) -> SpriteFrames:
	var key: int = int(type)
	if _sprite_frames_cache.has(key):
		return _sprite_frames_cache[key] as SpriteFrames
	var path: String = ""
	match type:
		CharacterData.ClassType.HEAVY: path = "res://Data/Sprites/HeavyFrames.tres"
		CharacterData.ClassType.PATIENT: path = "res://Data/Sprites/PatientFrames.tres"
		CharacterData.ClassType.QUICK: path = "res://Data/Sprites/QuickFrames.tres"
		CharacterData.ClassType.TECHNICAL: path = "res://Data/Sprites/TechnicalFrames.tres"
		CharacterData.ClassType.ASCENDANT: path = "res://Data/Sprites/AscendantFrames.tres"
		CharacterData.ClassType.SHINOBI: path = "res://Data/Sprites/ShinobiFrames.tres"
		CharacterData.ClassType.DUELIST: path = "res://Data/Sprites/TechnicalFrames.tres"
		_: path = "res://Data/Sprites/PatientFrames.tres"
	var frames: SpriteFrames = ResourceLoader.load(path) as SpriteFrames if ResourceLoader.exists(path) else null
	_sprite_frames_cache[key] = frames
	return frames


func build_smart_hand(pool: Array[ActionData]) -> Array[ActionData]:
	return _select_smart_hand(pool)


func _select_smart_hand(pool: Array[ActionData]) -> Array[ActionData]:
	# If we have 8 or fewer, just take them all
	if pool.size() <= HAND_LIMIT:
		return pool.duplicate()

	var chosen: Array[ActionData] = []
	var off_special: Array[ActionData] = []
	var off_basic: Array[ActionData] = []
	var def_special: Array[ActionData] = []
	var def_basic: Array[ActionData] = []

	for card: ActionData in pool:
		if card.type == ActionData.Type.OFFENCE:
			if card.is_basic:
				off_basic.append(card)
			else:
				off_special.append(card)
		else:
			if card.is_basic:
				def_basic.append(card)
			else:
				def_special.append(card)

	# Shuffle each bucket so bots with overlapping pools get distinct, varied hands
	off_special.shuffle()
	off_basic.shuffle()
	def_special.shuffle()
	def_basic.shuffle()

	var off_ordered: Array[ActionData] = []
	off_ordered.append_array(off_special)
	off_ordered.append_array(off_basic)

	var def_ordered: Array[ActionData] = []
	def_ordered.append_array(def_special)
	def_ordered.append_array(def_basic)

	# 1. Guarantee at least 1 0-SP Opener (falling back to cost <= 2 Opener) so the deck never bricks at 0 SP in Neutral
	var has_opener: bool = false
	for i in range(off_ordered.size()):
		if off_ordered[i].is_opener and off_ordered[i].cost == 0 and can_draft_action(off_ordered[i], chosen):
			chosen.append(off_ordered[i])
			off_ordered.remove_at(i)
			has_opener = true
			break
	if not has_opener:
		for i in range(off_ordered.size()):
			if off_ordered[i].is_opener and off_ordered[i].cost <= 2 and can_draft_action(off_ordered[i], chosen):
				chosen.append(off_ordered[i])
				off_ordered.remove_at(i)
				break

	# 1b. Guarantee at least 1 low-cost (0-1 SP) Offence card so bots always have an affordable attack/follow-up
	var has_cheap_off: bool = false
	for c: ActionData in chosen:
		if c.type == ActionData.Type.OFFENCE and c.cost <= 1:
			has_cheap_off = true
			break
	if not has_cheap_off:
		for i in range(off_ordered.size()):
			if off_ordered[i].cost <= 1 and can_draft_action(off_ordered[i], chosen):
				chosen.append(off_ordered[i])
				off_ordered.remove_at(i)
				break

	# 1c. Guarantee at least 2 damaging Offence cards so high-level culled hands always have lethal pressure
	var dmg_off_count: int = 0
	for c: ActionData in chosen:
		if c.type == ActionData.Type.OFFENCE and c.damage > 0:
			dmg_off_count += 1
	while dmg_off_count < 2 and chosen.size() < HAND_LIMIT:
		var picked_idx: int = -1
		for i in range(off_ordered.size()):
			if off_ordered[i].damage > 0 and off_ordered[i].cost <= 2 and can_draft_action(off_ordered[i], chosen):
				picked_idx = i
				break
		if picked_idx == -1:
			for i in range(off_ordered.size()):
				if off_ordered[i].damage > 0 and can_draft_action(off_ordered[i], chosen):
					picked_idx = i
					break
		if picked_idx == -1:
			break
		chosen.append(off_ordered[picked_idx])
		off_ordered.remove_at(picked_idx)
		dmg_off_count += 1

	# 1d. Guarantee at least 1 Guard Break Offence card so culled decks can crack Block turtles
	var has_gb: bool = false
	for c: ActionData in chosen:
		if c.type == ActionData.Type.OFFENCE and c.guard_break:
			has_gb = true
			break
	if not has_gb and chosen.size() < HAND_LIMIT:
		for i in range(off_ordered.size()):
			if off_ordered[i].guard_break and can_draft_action(off_ordered[i], chosen):
				chosen.append(off_ordered[i])
				off_ordered.remove_at(i)
				break

	# 2. Guarantee at least 1 0-SP SP-recovering Defence card so bots aren't forced into Struggle at 0 SP
	var picked_def_idx: int = -1
	for i in range(def_ordered.size()):
		if def_ordered[i].cost == 0 and (def_ordered[i].recover_value > 0 or def_ordered[i].damage == 0) and can_draft_action(def_ordered[i], chosen):
			picked_def_idx = i
			break
	if picked_def_idx == -1:
		for i in range(def_ordered.size()):
			if def_ordered[i].cost <= 1 and can_draft_action(def_ordered[i], chosen):
				picked_def_idx = i
				break
	if picked_def_idx != -1:
		chosen.append(def_ordered[picked_def_idx])
		def_ordered.remove_at(picked_def_idx)

	# 3. Guarantee a balanced structural core (at least 3 Offence and 3 Defence total)
	#    Counter X cards are only added if a Create Opening >= X card is already in the hand!
	var off_count: int = 0
	var def_count: int = 0
	for c: ActionData in chosen:
		if c.type == ActionData.Type.OFFENCE:
			off_count += 1
		else:
			def_count += 1

	while off_count < 4 and chosen.size() < HAND_LIMIT:
		var next_off: ActionData = _pop_first_eligible(off_ordered, chosen)
		if next_off == null:
			break
		chosen.append(next_off)
		off_count += 1

	while def_count < 4 and chosen.size() < HAND_LIMIT:
		var next_def: ActionData = _pop_first_eligible(def_ordered, chosen)
		if next_def == null:
			break
		chosen.append(next_def)
		def_count += 1

	# 4. Fill remaining 2 flex slots randomly (preferring drafted specials, then basics)
	#    while still enforcing the Counter X -> Create Opening >= X hand requirement
	var flex_special: Array[ActionData] = []
	var flex_basic: Array[ActionData] = []
	for c: ActionData in off_ordered:
		if c.is_basic: flex_basic.append(c)
		else: flex_special.append(c)
	for c: ActionData in def_ordered:
		if c.is_basic: flex_basic.append(c)
		else: flex_special.append(c)

	flex_special.shuffle()
	flex_basic.shuffle()

	while chosen.size() < HAND_LIMIT:
		var next_flex: ActionData = _pop_first_eligible(flex_special, chosen)
		if next_flex == null:
			next_flex = _pop_first_eligible(flex_basic, chosen)
		if next_flex == null:
			break
		chosen.append(next_flex)

	return chosen

# Helper for string names
func class_enum_to_string(type: int) -> String:
	# --- NEW: MANUAL OVERRIDE FOR THE TUTORIAL CLASS ---
	if type == CharacterData.ClassType.NONE:
		return "Trainee"
	# ---------------------------------------------------

	var keys: PackedStringArray = CharacterData.ClassType.keys()
	
	# Safety check to make sure the integer is within the Enum's bounds
	if type >= 0 and type < keys.size():
		# .keys() returns an array of strings like ["HEAVY", "PATIENT", "QUICK", "TECHNICAL"]
		# .capitalize() turns "HEAVY" into "Heavy"
		return keys[type].capitalize()
		
	return "Enemy"
	
# Generates a fully playable CharacterData resource based on the chosen class
func create_character(type: CharacterData.ClassType, player_name: String, bypass_deck_limit: bool = false) -> CharacterData:
	if not class_registry.has(type): return null
	
	var def: ClassDefinition = class_registry[type]
	var char_data: CharacterData = CharacterData.new()
	
	char_data.character_name = player_name
	char_data.class_type = type
	
	# 1. Base Stats from Resource
	char_data.max_hp = def.base_hp
	char_data.max_sp = def.base_sp
	char_data.speed = def.base_speed
	char_data.passive_desc = def.passive_description
	char_data.portrait = def.portrait
	char_data.sprite_frames = def.sprite_frames if def.sprite_frames != null else get_class_sprite_frames(type)
	
	# --- COPY PASSIVES ---
	char_data.can_pay_with_hp = def.can_pay_with_hp
	char_data.tiring_drains_hp = def.tiring_drains_hp
	char_data.combo_sp_recovery_rate = def.combo_sp_recovery_rate
	char_data.has_bide_mechanic = def.has_bide_mechanic
	char_data.has_keep_up_toggle = def.has_keep_up_toggle
	char_data.has_technique_dropdown = def.has_technique_dropdown
	char_data.has_ascended_mechanic = def.has_ascended_mechanic
	char_data.has_shadow_clone_mechanic = def.has_shadow_clone_mechanic
	char_data.has_mind_game_mechanic = def.has_mind_game_mechanic
	
	# 2. Library (Duplicate the array so we don't modify the Resource)
	char_data.unlocked_actions = get_starting_deck(type)
	
	# --- 3. SELECT HAND (WITH MULTIPLAYER OVERRIDE) ---
	if bypass_deck_limit:
		# Give them absolutely everything in their library
		char_data.deck = char_data.unlocked_actions.duplicate()
	else:
		# Standard 8-card cull for Bots/Arcade enemies
		char_data.deck = _select_smart_hand(char_data.unlocked_actions)
	
	# Assign a random modular AI profile by default (can be overridden by bosses/presets)
	if char_data.ai_profile == null:
		char_data.ai_profile = pick_random_ai_profile()
	
	char_data.reset_stats()
	return char_data

# In ClassFactory.gd

func get_starting_deck(type: CharacterData.ClassType) -> Array[ActionData]:
	var deck: Array[ActionData] = []
	
	# 1. AUTO-ADD BASICS (Code handles this)
	deck.append_array(get_basic_actions()) 
	
	# 2. ADD CLASS SPECIFICS (Resource handles this)
	if class_registry.has(type):
		var def: ClassDefinition = class_registry[type] as ClassDefinition
		for card: ActionData in def.starting_deck:
			# Duplicate to ensure unique runtime instances
			if card: deck.append(card.duplicate() as ActionData)
			
	return deck

func create_from_preset(preset: PresetCharacter, bypass_deck_limit: bool = false) -> CharacterData:
	# 1. Start with the Base Class, passing our limit override!
	var char_data: CharacterData = create_character(preset.class_type, preset.character_name, bypass_deck_limit)
	
	# 2. Apply curated deck_override if specified, otherwise apply extra_skills
	if not preset.deck_override.is_empty():
		char_data.deck.clear()
		for skill_name: String in preset.deck_override:
			if char_data.deck.size() >= HAND_LIMIT:
				break
			var card: ActionData = find_action_resource(skill_name)
			if card:
				if not _has_card(char_data.deck, card):
					char_data.deck.append(card.duplicate())
				if not _has_card(char_data.unlocked_actions, card):
					char_data.unlocked_actions.append(card)
			else:
				printerr("Warning: Preset '" + preset.character_name + "' could not find deck_override skill: " + skill_name)
	else:
		for skill_name: String in preset.extra_skills:
			var card: ActionData = find_action_resource(skill_name)
			if card:
				if not _has_card(char_data.unlocked_actions, card):
					char_data.unlocked_actions.append(card)
				if bypass_deck_limit and not _has_card(char_data.deck, card):
					char_data.deck.append(card)
			else:
				printerr("Warning: Preset '" + preset.character_name + "' could not find skill: " + skill_name)
		if not bypass_deck_limit and not preset.extra_skills.is_empty():
			char_data.deck = _select_smart_hand(char_data.unlocked_actions)

	# 3. Always full-heal preset fighters (never affected by RunManager.is_arcade_mode)
	var result: Dictionary = calculate_stats_for_deck(char_data.class_type, char_data.unlocked_actions, char_data.equipment)
	char_data.max_hp = int(result["hp"])
	char_data.max_sp = int(result["sp"])
	char_data.current_hp = char_data.max_hp
	char_data.current_sp = char_data.max_sp
	
	return char_data

func _recalculate_stats(char_data: CharacterData) -> void:
	var old_max_hp: int = char_data.max_hp
	var result: Dictionary = calculate_stats_for_deck(char_data.class_type, char_data.unlocked_actions, char_data.equipment)
	char_data.max_hp = int(result["hp"])
	char_data.max_sp = int(result["sp"])
	
	if RunManager.is_arcade_mode and RunManager.maintain_hp_enabled:
		var hp_growth: int = char_data.max_hp - old_max_hp
		char_data.current_hp += hp_growth
		char_data.current_sp = char_data.max_sp
	else:
		char_data.current_hp = char_data.max_hp
		char_data.current_sp = char_data.max_sp


func find_action_resource(action_name: String) -> ActionData:
	var reg: ActionData = ContentRegistryScript.get_action(action_name)
	if reg != null:
		return reg
	var lower_name: String = action_name.strip_edges().to_lower()
	var file_stem: String = str(ACTION_NAME_TO_FILE.get(lower_name, lower_name.replace(" ", "_").replace("-", "_")))
	var common_path: String = "res://Data/Actions/" + file_stem + ".tres"
	if ResourceLoader.exists(common_path):
		return load(common_path) as ActionData
	return null


func calculate_stats_for_deck(type: CharacterData.ClassType, _deck: Array[ActionData], equipment: Array[EquipmentData] = []) -> Dictionary:
	if not class_registry.has(type): return {"hp": 5, "sp": 4}
	
	var def: ClassDefinition = class_registry[type]
	var final_hp: int = def.base_hp
	var final_sp: int = def.base_sp
	
	for item: EquipmentData in equipment:
		final_hp += item.bonus_max_hp
		final_sp += item.bonus_max_sp
			
	return {"hp": maxi(1, final_hp), "sp": maxi(1, final_sp)}


## Case-insensitive reverse lookup for skill-tree reward IDs (fixes "Step up" / "Wind up" casing).
func get_id_by_name(card_name: String) -> int:
	var target: String = card_name.strip_edges().to_lower()
	for id: int in ID_TO_NAME_MAP:
		if str(ID_TO_NAME_MAP[id]).to_lower() == target:
			return id
	return 0


func get_basic_actions() -> Array[ActionData]:
	var basics: Array[ActionData] = []
	for tmpl: ActionData in BASIC_ACTION_TEMPLATES:
		basics.append(tmpl.duplicate() as ActionData)
	return basics
