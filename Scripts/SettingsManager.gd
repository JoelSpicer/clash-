extends Node

const SAVE_PATH: String = "user://settings.cfg"
var config: ConfigFile = ConfigFile.new()

# Store current values in memory
var settings_data: Dictionary = {
	"audio": {
		"Master": 1.0,
		"Music": 1.0,
		"SFX": 1.0,
		"pinned_battle_music": "Auto"
	},
	"video": {
		"fullscreen": false,
		"window_mode": "Windowed",
		"vsync": true,
		"fps_cap": 0,
		"brightness": 0.0,
		"contrast": 1.0,
		"ui_scale_mode": "auto"
	},
	"gameplay": {
		"combat_speed": 1.0,
		"anime_dlc_enabled": true
	},
	"accessibility": {
		"reduce_motion": false,
		"high_contrast_text": false,
		"colorblind_markers": false
	}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()

func load_settings() -> void:
	var err: Error = config.load(SAVE_PATH)
	
	# If file doesn't exist (first run), apply defaults and save
	if err != OK:
		apply_all_settings()
		save_settings()
		return
	
	# Load Audio
	settings_data.audio.Master = config.get_value("audio", "Master", 1.0)
	settings_data.audio.Music = config.get_value("audio", "Music", 1.0)
	settings_data.audio.SFX = config.get_value("audio", "SFX", 1.0)
	settings_data.audio.pinned_battle_music = str(config.get_value("audio", "pinned_battle_music", "Auto"))
	
	# Load Video
	var old_fs: bool = bool(config.get_value("video", "fullscreen", false))
	settings_data.video.fullscreen = old_fs
	settings_data.video.window_mode = str(config.get_value("video", "window_mode", "Fullscreen" if old_fs else "Windowed"))
	settings_data.video.vsync = bool(config.get_value("video", "vsync", true))
	settings_data.video.fps_cap = int(config.get_value("video", "fps_cap", 0))
	settings_data.video.brightness = config.get_value("video", "brightness", 0.0)
	settings_data.video.contrast = config.get_value("video", "contrast", 1.0)
	settings_data.video.ui_scale_mode = str(config.get_value("video", "ui_scale_mode", "auto"))
	settings_data.gameplay.combat_speed = clampf(float(config.get_value("gameplay", "combat_speed", 1.0)), 0.5, 2.0)
	var legacy_ki: bool = bool(config.get_value("gameplay", "ki_dlc_enabled", true))
	var legacy_ninja: bool = bool(config.get_value("gameplay", "ninja_dlc_enabled", true))
	settings_data.gameplay.anime_dlc_enabled = bool(config.get_value("gameplay", "anime_dlc_enabled", legacy_ki or legacy_ninja))
	settings_data.accessibility.reduce_motion = bool(config.get_value("accessibility", "reduce_motion", false))
	settings_data.accessibility.high_contrast_text = bool(config.get_value("accessibility", "high_contrast_text", false))
	settings_data.accessibility.colorblind_markers = bool(config.get_value("accessibility", "colorblind_markers", false))
	
	apply_all_settings()

func save_settings() -> void:
	# Write memory to file
	config.set_value("audio", "Master", settings_data.audio.Master)
	config.set_value("audio", "Music", settings_data.audio.Music)
	config.set_value("audio", "SFX", settings_data.audio.SFX)
	config.set_value("audio", "pinned_battle_music", settings_data.audio.pinned_battle_music)
	
	config.set_value("video", "fullscreen", settings_data.video.fullscreen)
	config.set_value("video", "window_mode", settings_data.video.window_mode)
	config.set_value("video", "vsync", settings_data.video.vsync)
	config.set_value("video", "fps_cap", settings_data.video.fps_cap)
	config.set_value("video", "brightness", settings_data.video.brightness)
	config.set_value("video", "contrast", settings_data.video.contrast)
	config.set_value("video", "ui_scale_mode", settings_data.video.get("ui_scale_mode", "auto"))
	config.set_value("gameplay", "combat_speed", settings_data.gameplay.combat_speed)
	config.set_value("gameplay", "anime_dlc_enabled", settings_data.gameplay.anime_dlc_enabled)
	config.set_value("accessibility", "reduce_motion", settings_data.accessibility.reduce_motion)
	config.set_value("accessibility", "high_contrast_text", settings_data.accessibility.high_contrast_text)
	config.set_value("accessibility", "colorblind_markers", settings_data.accessibility.colorblind_markers)
	
	config.save(SAVE_PATH)

func apply_all_settings() -> void:
	_apply_volume("Master", settings_data.audio.Master)
	_apply_volume("Music", settings_data.audio.Music)
	_apply_volume("SFX", settings_data.audio.SFX)
	
	# Defer visual application so GlobalCinematics autoload finishes _ready() first
	call_deferred("_apply_visuals")

func _apply_visuals() -> void:
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_args().has("--server"):
		if not OS.has_feature("web"):
			var wmode: String = str(settings_data.video.get("window_mode", "Windowed"))
			match wmode:
				"Fullscreen":
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				"Borderless":
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
				_:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var vs_on: bool = bool(settings_data.video.get("vsync", true))
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs_on else DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = clampi(int(settings_data.video.get("fps_cap", 0)), 0, 240)
	if GlobalCinematics:
		GlobalCinematics.set_brightness(float(settings_data.video.brightness))
		GlobalCinematics.set_contrast(float(settings_data.video.contrast))

# --- PUBLIC FUNCTIONS ---

func update_volume(bus_name: String, linear_value: float) -> void:
	if settings_data.audio.has(bus_name):
		settings_data.audio[bus_name] = linear_value
	_apply_volume(bus_name, linear_value)
	save_settings()

func update_visual(key: String, value: float) -> void:
	if settings_data.video.has(key):
		settings_data.video[key] = value
	if GlobalCinematics:
		if key == "brightness":
			GlobalCinematics.set_brightness(value)
		elif key == "contrast":
			GlobalCinematics.set_contrast(value)
	save_settings()

func update_fullscreen(enabled: bool) -> void:
	update_window_mode("Fullscreen" if enabled else "Windowed")


func update_window_mode(mode_name: String) -> void:
	settings_data.video.window_mode = mode_name
	settings_data.video.fullscreen = (mode_name == "Fullscreen" or mode_name == "Borderless")
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		match mode_name:
			"Fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"Borderless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			_:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	save_settings()


func update_vsync(enabled: bool) -> void:
	settings_data.video.vsync = enabled
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)
	save_settings()


func update_fps_cap(cap: int) -> void:
	settings_data.video.fps_cap = clampi(cap, 0, 240)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		Engine.max_fps = int(settings_data.video.fps_cap)
	save_settings()

func get_saved_volume(bus_name: String) -> float:
	return float(settings_data.audio.get(bus_name, 1.0))

func get_music_volume_db() -> float:
	var lin: float = get_saved_volume("Music")
	if lin < 0.05:
		return -80.0
	return linear_to_db(maxf(lin, 0.0001))

func get_saved_visual(key: String, default_val: float) -> float:
	return float(settings_data.video.get(key, default_val))


func update_combat_speed(mult: float) -> void:
	settings_data.gameplay.combat_speed = clampf(mult, 0.5, 2.0)
	save_settings()


signal anime_dlc_toggled(enabled: bool)
signal ki_dlc_toggled(enabled: bool)
signal ninja_dlc_toggled(enabled: bool)
signal ui_scale_changed(mode: String)


func get_ui_scale_mode() -> String:
	return str(settings_data.video.get("ui_scale_mode", "auto"))


func update_ui_scale_mode(mode: String) -> void:
	var norm: String = mode if mode in ["auto", "pc", "mobile"] else "auto"
	settings_data.video.ui_scale_mode = norm
	save_settings()
	ui_scale_changed.emit(norm)


func get_next_ui_scale_mode(cur: String) -> String:
	if cur == "auto":
		return "pc"
	if cur == "pc":
		return "mobile"
	return "auto"


func is_compact_ui() -> bool:
	var m: String = get_ui_scale_mode()
	if m == "pc":
		return true
	if m == "mobile":
		return false
	return not OS.has_feature("mobile")


func is_anime_dlc_enabled() -> bool:
	return bool(settings_data.gameplay.get("anime_dlc_enabled", true))


func update_anime_dlc_enabled(enabled: bool) -> void:
	settings_data.gameplay.anime_dlc_enabled = enabled
	save_settings()
	ContentRegistry.invalidate_cache()
	CardCollectionStore.invalidate_cache()
	anime_dlc_toggled.emit(enabled)
	ki_dlc_toggled.emit(enabled)
	ninja_dlc_toggled.emit(enabled)


func is_ki_dlc_enabled() -> bool:
	return is_anime_dlc_enabled()


func update_ki_dlc_enabled(enabled: bool) -> void:
	update_anime_dlc_enabled(enabled)


func is_ninja_dlc_enabled() -> bool:
	return is_anime_dlc_enabled()


func update_ninja_dlc_enabled(enabled: bool) -> void:
	update_anime_dlc_enabled(enabled)


func get_combat_speed() -> float:
	return clampf(float(settings_data.gameplay.get("combat_speed", 1.0)), 0.5, 2.0)


func get_next_combat_speed(current: float) -> float:
	if current < 0.75:
		return 1.0
	if current < 1.25:
		return 1.5
	if current < 1.75:
		return 2.0
	return 0.5


func update_accessibility(key: String, enabled: bool) -> void:
	if settings_data.accessibility.has(key):
		settings_data.accessibility[key] = enabled
	save_settings()


func is_reduce_motion() -> bool:
	return bool(settings_data.accessibility.get("reduce_motion", false))


func is_high_contrast() -> bool:
	return bool(settings_data.accessibility.get("high_contrast_text", false))


func is_colorblind_markers() -> bool:
	return bool(settings_data.accessibility.get("colorblind_markers", false))


func update_pinned_battle_music(track: String) -> void:
	settings_data.audio.pinned_battle_music = track
	save_settings()


func get_pinned_battle_music() -> String:
	return str(settings_data.audio.get("pinned_battle_music", "Auto"))

# --- INTERNAL HELPERS ---

func _apply_volume(bus_name: String, linear_val: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx != -1:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear_val, 0.0001)))
		AudioServer.set_bus_mute(bus_idx, linear_val < 0.05)
