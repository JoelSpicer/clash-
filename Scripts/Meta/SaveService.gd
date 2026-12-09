extends RefCounted
class_name SaveService

static var _force_memory_backend: bool = false
static var _memory_files: Dictionary = {}


static func is_memory_backend_active() -> bool:
	return _force_memory_backend or DisplayServer.get_name() == "headless"


static func use_memory_backend(enabled: bool) -> void:
	_force_memory_backend = enabled


static func clear_memory() -> void:
	_memory_files.clear()


static func exists(path: String) -> bool:
	if is_memory_backend_active():
		return _memory_files.has(path)
	return FileAccess.file_exists(path)


static func read_text(path: String) -> String:
	if is_memory_backend_active():
		return str(_memory_files.get(path, ""))
	if not FileAccess.file_exists(path):
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var text: String = f.get_as_text()
	f.close()
	return text


static func read_json(path: String, fallback: Variant = {}) -> Variant:
	var raw: String = read_text(path)
	if raw.strip_edges() == "":
		return fallback
	var parsed: Variant = JSON.parse_string(raw)
	if parsed == null:
		return fallback
	return parsed


static func write_text_atomic(path: String, content: String) -> Error:
	if is_memory_backend_active():
		_memory_files[path] = content
		return OK
	var parent_dir: String = path.get_base_dir()
	if parent_dir != "" and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(parent_dir)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent_dir))
	var tmp_path: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(content)
	f.close()
	return DirAccess.rename_absolute(tmp_path, path)


static func write_json(path: String, data: Variant, indent: String = "  ") -> Error:
	return write_text_atomic(path, JSON.stringify(data, indent))


static func remove(path: String) -> Error:
	if is_memory_backend_active():
		_memory_files.erase(path)
		return OK
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func list_files(dir_path: String, suffix: String = "") -> PackedStringArray:
	var norm_dir: String = dir_path if dir_path.ends_with("/") else dir_path + "/"
	var out: PackedStringArray = PackedStringArray()
	if is_memory_backend_active():
		for k: Variant in _memory_files.keys():
			var p: String = str(k)
			if p.begins_with(norm_dir):
				var fname: String = p.substr(norm_dir.length())
				if not fname.contains("/") and (suffix == "" or fname.ends_with(suffix)):
					out.append(fname)
		out.sort()
		return out

	var dir: DirAccess = DirAccess.open(norm_dir)
	if dir == null:
		return out
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			if suffix == "" or file_name.ends_with(suffix):
				out.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out
