@tool
extends EditorScript

const ACTIONS_FOLDER: String = "res://Data/Actions/"
const OFFENCE_ICON_PATH: String = "res://Art/OffenceBasic.jpg"
const DEFENCE_ICON_PATH: String = "res://Art/DefenceBasic.jpg"


func _run() -> void:
	var off_icon: Texture2D = load(OFFENCE_ICON_PATH) as Texture2D
	var def_icon: Texture2D = load(DEFENCE_ICON_PATH) as Texture2D

	if not off_icon or not def_icon:
		printerr("Error: Could not load one or both icons. Check the paths!")
		return

	print("--- STARTING SMART BULK UPDATE ---")
	_scan_directory(ACTIONS_FOLDER, off_icon, def_icon)
	print("--- COMPLETE! ---")


func _scan_directory(path: String, off_icon: Texture2D, def_icon: Texture2D) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name: String = dir.get_next()

		while file_name != "":
			if dir.current_is_dir():
				if file_name != "." and file_name != "..":
					_scan_directory(path + file_name + "/", off_icon, def_icon)
			else:
				if file_name.ends_with(".tres"):
					_apply_icon_to_file(path + file_name, off_icon, def_icon)

			file_name = dir.get_next()


func _apply_icon_to_file(file_path: String, off_icon: Texture2D, def_icon: Texture2D) -> void:
	var resource: Resource = ResourceLoader.load(file_path)

	if resource is ActionData:
		var action: ActionData = resource as ActionData
		var target_icon: Texture2D = null

		if action.type == ActionData.Type.OFFENCE:
			target_icon = off_icon
		elif action.type == ActionData.Type.DEFENCE:
			target_icon = def_icon

		if target_icon != null and action.icon != target_icon:
			action.icon = target_icon
			ResourceSaver.save(action, file_path)
			print("Updated: " + file_path + " -> " + ("Offence" if action.type == ActionData.Type.OFFENCE else "Defence"))
