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
]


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
