extends Node


func get_intro_banter(p1_data: CharacterData, p2_data: CharacterData) -> Dictionary:
	var p1_type: CharacterData.ClassType = p1_data.class_type
	var p2_type: CharacterData.ClassType = p2_data.class_type

	var p1_context: String = "INTRO_VS_" + ClassFactory.class_enum_to_string(p2_type).to_upper()
	var p2_context: String = "INTRO_VS_" + ClassFactory.class_enum_to_string(p1_type).to_upper()

	var raw_p1_line: String = _get_line(p1_type, [p1_context, "INTRO_GENERIC"])
	var raw_p2_line: String = _get_line(p2_type, [p2_context, "INTRO_GENERIC"])

	var final_p1_line: String = raw_p1_line.format({
		"me": p1_data.character_name,
		"enemy": p2_data.character_name
	})
	var final_p2_line: String = raw_p2_line.format({
		"me": p2_data.character_name,
		"enemy": p1_data.character_name
	})

	return { "p1": "'" + final_p1_line + "'", "p2": "'" + final_p2_line + "'" }


func get_reaction(class_type: CharacterData.ClassType, context: String) -> String:
	return _get_line(class_type, [context])


func _get_line(class_type: CharacterData.ClassType, valid_keys: Array[String]) -> String:
	if not ClassFactory.class_registry.has(class_type):
		return "..."

	var def: ClassDefinition = ClassFactory.class_registry[class_type] as ClassDefinition
	if def == null:
		return "..."

	for key: String in valid_keys:
		if def.barks.has(key):
			var lines_array: Array = def.barks[key] as Array
			if lines_array.size() > 0:
				return str(lines_array.pick_random())

	return "..."
