extends RefCounted
class_name DebugLog


static func is_enabled() -> bool:
	return OS.is_debug_build() or OS.has_feature("editor") or OS.get_cmdline_args().has("--server") or DisplayServer.get_name() == "headless"


static func log(msg: String) -> void:
	if is_enabled():
		print(msg)
