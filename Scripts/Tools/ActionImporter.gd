@tool
extends EditorScript

const CSV_PATH: String = "res://Data/ALLACTIONS.csv"
const SAVE_DIR: String = "res://Data/Actions/"


func _run() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		print("Error: Could not find " + CSV_PATH)
		return

	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		return

	var dir: DirAccess = DirAccess.open("res://")
	if dir != null and not dir.dir_exists(SAVE_DIR):
		dir.make_dir_recursive(SAVE_DIR)

	print("--- Starting Import from ALLACTIONS.csv ---")

	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() < 27:
			continue

		var action: ActionData = ActionData.new()
		action.display_name = line[0]
		action.description = line[1]
		action.block_value = int(line[2])
		action.cost = int(line[3])
		action.counter_value = int(line[4])
		action.create_opening = int(line[5])
		action.damage = int(line[6])

		var is_offence: bool = (line[16].to_lower() == "true")
		action.type = ActionData.Type.OFFENCE if is_offence else ActionData.Type.DEFENCE

		action.feint = (line[8].to_lower() == "true")
		action.dodge_value = int(line[9])
		action.fall_back_value = int(line[10])
		action.guard_break = (line[11].to_lower() == "true")
		action.heal_value = int(line[12])
		if line[13].to_lower() == "true":
			action.statuses_to_apply.append({
				"name": "Injured",
				"amount": 1,
				"self": false
			})
		action.momentum_gain = int(line[14])
		action.multi_limit = int(line[15])
		action.is_opener = (line[17].to_lower() == "true")
		action.opportunity = int(line[18])
		action.is_parry = (line[19].to_lower() == "true")
		action.recover_value = int(line[20])
		action.repeat_count = int(line[21])
		action.retaliate = (line[22].to_lower() == "true")
		action.reversal = (line[23].to_lower() == "true")
		action.is_super = (line[24].to_lower() == "true")
		action.tiring = int(line[26])

		if action.display_name == "Vital Point Assault" and action.repeat_count == 3:
			print("Applying v0.3 Fix: Vital Point Assault Repeat 3 -> 2")
			action.repeat_count = 2

		var filename: String = action.display_name.to_lower().replace(" ", "_").replace("'", "") + ".tres"
		action.id = filename.replace(".tres", "")

		var err: Error = ResourceSaver.save(action, SAVE_DIR + filename)
		if err == OK:
			print("Saved: " + filename)
		else:
			print("Failed to save: " + filename)

	print("--- Import Complete ---")
	var editor: EditorFileSystem = EditorInterface.get_resource_filesystem()
	editor.scan()
