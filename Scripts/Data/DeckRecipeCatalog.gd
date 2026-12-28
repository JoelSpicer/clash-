extends RefCounted
class_name DeckRecipeCatalog

const DECK_RECIPES: Array[Dictionary] = [
	{
		"name": "Heavy Crusher",
		"class_type": CharacterData.ClassType.HEAVY,
		"cards": ["Master Positioning", "Haymaker", "Lariat", "Master Heavy", "Drop Kick", "Basic Block", "Master Block", "Perfect Block", "Crushing Block", "Elbow Block"],
	},
	{
		"name": "Patient Counter",
		"class_type": CharacterData.ClassType.PATIENT,
		"cards": ["Preparation", "Go with the Flow", "Basic Light", "Read Defence", "Lariat", "Basic Block", "Resounding Parry", "Resounding Counter", "Master Parry", "Redirect"],
	},
	{
		"name": "Quick Rushdown",
		"class_type": CharacterData.ClassType.QUICK,
		"cards": ["Basic Positioning", "Master Light", "Roll Punch", "Flying Kick", "Vital Strike", "Weave", "Quick Dodge", "Adept Dodge", "Slip Behind", "Basic Block"],
	},
	{
		"name": "Technical Lock",
		"class_type": CharacterData.ClassType.TECHNICAL,
		"cards": ["Master Positioning", "Grab", "Throw", "Discombobulate", "Master Tech", "Hand Catch", "Tiring Parry", "Read Offence", "Breakout", "Basic Dodge"],
	},
	{
		"name": "Wall Crush Rush",
		"class_type": CharacterData.ClassType.HEAVY,
		"cards": ["Basic Positioning", "Basic Light", "Drive Forward", "Lariat", "Drop Kick", "Master Heavy", "Basic Block", "Perfect Block", "Create Space", "Overwhelming Aura"],
	},
	{
		"name": "Balanced Dojo",
		"class_type": CharacterData.ClassType.PATIENT,
		"cards": ["Preparation", "Basic Light", "Basic Heavy", "Go with the Flow", "Master Tech", "Basic Block", "Basic Dodge", "Master Parry", "Perfect Block", "Counter Strike"],
	},
	{
		"name": "Ascendant Beam",
		"class_type": CharacterData.ClassType.ASCENDANT,
		"cards": ["Basic Light", "Ki Blast", "Ki Strike", "Ki Barrage", "Piercing Beam", "Spirit Beam", "Power Up", "Basic Block", "Meditative Guard", "Energy Barrier"],
	},
	{
		"name": "Ki Counter-Flow",
		"class_type": CharacterData.ClassType.ASCENDANT,
		"cards": ["Basic Positioning", "Ki Blast", "Ki Strike", "Piercing Beam", "Power Up", "Basic Block", "Meditative Guard", "Instant Transmission", "Energy Barrier", "Basic Parry"],
	},
	{
		"name": "Shinobi Ambush",
		"class_type": CharacterData.ClassType.SHINOBI,
		"cards": ["Kunai Toss", "Silent Fang", "Phantom Slash", "Shuriken Fan", "Basic Light", "Substitution", "Smoke Bomb", "Mist Veil", "Shadow Step", "Basic Block"],
	},
	{
		"name": "Shadow Bleed",
		"class_type": CharacterData.ClassType.SHINOBI,
		"cards": ["Kunai Toss", "Silent Fang", "Twist Arm", "Phantom Slash", "Basic Technical", "Substitution", "Smoke Bomb", "Shadow Step", "Basic Dodge", "Basic Block"],
	},
	{
		"name": "Duelist Trap Control",
		"class_type": CharacterData.ClassType.DUELIST,
		"cards": ["Read the Room", "Checkmate Jab", "Calculated Strike", "Seal of Restraint", "Grand Gambit", "Final Countdown", "Face-Down Guard", "Bait & Switch", "Mirror Force", "Basic Block"],
	},
	{
		"name": "Mind Game Tempo",
		"class_type": CharacterData.ClassType.DUELIST,
		"cards": ["Read the Room", "Checkmate Jab", "Calculated Strike", "Go with the Flow", "Basic Light", "Face-Down Guard", "Bait & Switch", "Mirror Force", "Basic Parry", "Basic Block"],
	},
]


static func get_recipes() -> Array[Dictionary]:
	var anime_on: bool = true if SettingsManager == null else SettingsManager.is_anime_dlc_enabled()
	var out: Array[Dictionary] = []
	for rec: Dictionary in DECK_RECIPES:
		var ct: int = int(rec.get("class_type", 0))
		if (ct == int(CharacterData.ClassType.ASCENDANT) or ct == int(CharacterData.ClassType.SHINOBI) or ct == int(CharacterData.ClassType.DUELIST)) and not anime_on:
			continue
		out.append(rec)
	return out


static func evaluate_recipe(recipe_cards: Array, path: String = CardCollectionStore.STORE_PATH) -> Dictionary:
	var owned: Array[String] = []
	var missing: Array[String] = []
	var total_dust: int = 0
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()
	var action_by_name: Dictionary = {}
	for a: ActionData in all_actions:
		action_by_name[a.display_name] = a
	for c_var: Variant in recipe_cards:
		var cname: String = str(c_var)
		if CardCollectionStore.is_card_owned(cname, path):
			owned.append(cname)
		else:
			missing.append(cname)
			var act: ActionData = action_by_name.get(cname) as ActionData
			total_dust += CardCollectionStore.get_craft_cost(act)
	return { "owned": owned, "missing": missing, "total_dust": total_dust }
