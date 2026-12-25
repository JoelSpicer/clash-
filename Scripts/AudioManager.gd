extends Node

var sounds: Dictionary = {
	"ui_hover": preload("res://Audio/UI/hover.wav"),
	"ui_click": preload("res://Audio/UI/click.wav"),
	"ui_confirm": preload("res://Audio/UI/click.wav"),
	"ui_back": preload("res://Audio/UI/click.wav"),
	"game_start": preload("res://Audio/UI/game_start.ogg"),
	"error": preload("res://Audio/Combat/block.wav"),
	"hit_light": preload("res://Audio/Combat/hit_light.wav"),
	"hit_heavy": preload("res://Audio/Combat/hit_heavy.wav"),
	"block": preload("res://Audio/Combat/block.wav"),
	"buff": preload("res://Audio/Combat/buff.wav"),
	"clash": preload("res://Audio/Combat/clash.wav"),
	"clash_win": preload("res://Audio/Combat/clash_win.wav"),
	"menu_theme": preload("res://Audio/Music/SongMenus.tres"),
	"music_ring": preload("res://Audio/Music/SongRing.tres"),
	"music_cage": preload("res://Audio/Music/SongCage.tres"),
	"music_colosseum": preload("res://Audio/Music/SongColosseum.tres"),
	"music_dojo": preload("res://Audio/Music/SongDojo.tres"),
	"music_street": preload("res://Audio/Music/SongStreet.tres"),
	"music_subway": preload("res://Audio/Music/SongSubway.tres"),
	"music_rooftop": preload("res://Audio/Music/SongRooftop.tres"),
	"battle_theme": preload("res://Audio/Music/SongRing.tres"),
}

var sound_variants: Dictionary = {
	"hit_light": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Combo A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Combo B.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Combo C.wav",
	],
	"hit_heavy": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Crit A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Crit B.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Crit C.wav",
	],
	"parry": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Parry/Parry Success A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Parry/Parry Success B.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Parry/Parry Success C.wav",
	],
	"guard_break": [
		"res://Audio/SFX/Destruction Sound FX Pack/Glass/Glass Shatter Heavy A.wav",
		"res://Audio/SFX/Destruction Sound FX Pack/Glass/Glass Shatter Heavy B.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Abilities/Disruption A.wav",
	],
	"dodge": [
		"res://Audio/SFX/Motion & Impacts Sound FX Pack Vol. 2/Motion and Impacts Sound FX Pack Vol. 2/Whoosh/Whoosh Air Vibe 001.wav",
		"res://Audio/SFX/Motion & Impacts Sound FX Pack Vol. 2/Motion and Impacts Sound FX Pack Vol. 2/Whoosh/Whoosh Air Vibe 002.wav",
		"res://Audio/SFX/Motion & Impacts Sound FX Pack Vol. 2/Motion and Impacts Sound FX Pack Vol. 2/Whoosh/Whoosh Air Vibe 003.wav",
	],
	"reversal": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Abilities/Ability Expansion A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Abilities/Ability Expansion B.wav",
	],
	"retaliate": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Parry/Parry Combo A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Parry/Parry Combo B.wav",
	],
	"wall_crush": [
		"res://Audio/SFX/Destruction Sound FX Pack/Concrete/Concrete Impact Big A.wav",
		"res://Audio/SFX/Destruction Sound FX Pack/Concrete/Concrete Impact Big B.wav",
		"res://Audio/SFX/Destruction Sound FX Pack/Concrete/Concrete Impact Big C.wav",
	],
	"super_unlock": [
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Sci-Fi/Sci-Fi Power Up-001.wav",
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Sci-Fi/Sci-Fi Power Up-002.wav",
	],
	"super_unleash": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Ultimate A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Ultimate B.wav",
	],
	"tiring": [
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Slow 001.wav",
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Slow 002.wav",
	],
	"status_injure": [
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Bleed 001.wav",
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Bleed 002.wav",
	],
	"status_poison": [
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Poison 001.wav",
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Poison 002.wav",
	],
	"status_cured": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/FX/FX Dispel 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/FX/FX Dispel 002.wav",
	],
	"bide": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Abilities/Ability Compression A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Abilities/Ability Compression B.wav",
	],
	"relentless": [
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Sci-Fi/Sci-Fi Meters Refill 001.wav",
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Sci-Fi/Sci-Fi Meters Refill 002.wav",
	],
	"heal": [
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Regen 001.wav",
		"res://Audio/SFX/Player Status Sound FX Pack/Player Status Sound FX Pack/Ailments/Ailments Regen 002.wav",
	],
	"ko": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Ultimate C.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Punch/Punch Ultimate D.wav",
	],
	"crowd_cheer": [
		"res://Audio/SFX/Crowds Sound FX Pack/Non-Loops/Cheer.wav",
	],
	"error": [
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Misc Template/Generic Fail A.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Misc Template/Generic Fail B.wav",
		"res://Audio/SFX/Combos Crits and Fails Sound FX Pack/Combos Crits and Fails Sound FX Pack/Misc Template/Generic Fail C.wav",
	],
	"whoosh": [
		"res://Audio/SFX/Motion & Impacts Sound FX Pack Vol. 2/Motion and Impacts Sound FX Pack Vol. 2/Whoosh/Whoosh Air Vibe 001.wav",
		"res://Audio/SFX/Motion & Impacts Sound FX Pack Vol. 2/Motion and Impacts Sound FX Pack Vol. 2/Whoosh/Whoosh Air Vibe 002.wav",
		"res://Audio/SFX/Motion & Impacts Sound FX Pack Vol. 2/Motion and Impacts Sound FX Pack Vol. 2/Whoosh/Whoosh Air Vibe 003.wav",
	],
	"card_place": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Card Placing 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Card Placing 002.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Card Placing 003.wav",
	],
	"card_take": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Card Take 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Card Take 002.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Card Take 003.wav",
	],
	"card_shuffle": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Cards Shuffle Oneshot 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Cards Shuffle Oneshot 002.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Cards/Cards Shuffle Oneshot 003.wav",
	],
	"foil_reveal": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/FX/FX Magic Deck 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/FX/FX Magic Deck 002.wav",
	],
	"coin_gain": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Coins/Small Reward 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Coins/Small Reward 002.wav",
	],
	"coin_spend": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Coins/Bet Placed 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Coins/Bet Placed 002.wav",
	],
	"token_shift": [
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Token and Piece/Token Place Soft 001.wav",
		"res://Audio/SFX/Decks and Cards Sound FX Pack/Token and Piece/Token Place Soft 002.wav",
	],
}

var _variant_cache: Dictionary = {}
var is_danger_mode: bool = false
var heartbeat_player: AudioStreamPlayer
var _vignette_tween: Tween = null

@onready var music_player: OvaniPlayer = $MusicPlayer

var pool_size: int = 12
var sfx_players: Array[AudioStreamPlayer] = []
var current_music_key: String = ""

var _ambience_player: AudioStreamPlayer = null
var _ambience_streams: Dictionary = {}
var _muffle_filter: AudioEffectLowPassFilter = null
var _muffle_tween: Tween = null
var _duck_tween: Tween = null
var _was_paused: bool = false
var _last_hover_sfx_ms: int = 0
var _web_audio_unlocked: bool = not OS.has_feature("web")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	for _i: int in range(pool_size):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)

	heartbeat_player = AudioStreamPlayer.new()
	heartbeat_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	heartbeat_player.stream = preload("res://Audio/SFX/heartbeat.wav")
	heartbeat_player.bus = "SFX"
	heartbeat_player.volume_db = 5.0
	add_child(heartbeat_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_ambience_player.bus = "SFX"
	_ambience_player.volume_db = -24.0
	add_child(_ambience_player)

	if DisplayServer.get_name() != "headless":
		_setup_pause_lowpass_filter()
		_connect_combat_audio_hooks()
		_setup_global_button_hover_sfx()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in sfx_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	if is_instance_valid(heartbeat_player):
		heartbeat_player.stop()
		heartbeat_player.stream = null
	if is_instance_valid(_ambience_player):
		_ambience_player.stop()
		_ambience_player.stream = null
	if is_instance_valid(music_player) and music_player.has_method("StopSongsNow"):
		music_player.StopSongsNow(0.0)
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()


func _input(event: InputEvent) -> void:
	if _web_audio_unlocked:
		return
	var is_gesture: bool = (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch)
	if is_gesture and event.is_pressed():
		_web_audio_unlocked = true
		if is_instance_valid(music_player) and current_music_key != "" and music_player.has_method("restart_current_song"):
			music_player.call_deferred("restart_current_song")


func _setup_global_button_hover_sfx() -> void:
	if not get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.connect(_on_tree_node_added)
	_wire_existing_buttons(get_tree().root)


func _wire_existing_buttons(root: Node) -> void:
	if root == null:
		return
	_on_tree_node_added(root)
	for child: Node in root.get_children():
		_wire_existing_buttons(child)


func _on_tree_node_added(node: Node) -> void:
	if node is SoundButton:
		return
	if node is BaseButton:
		var btn: BaseButton = node as BaseButton
		if btn.has_meta("_ui_hover_wired"):
			return
		btn.set_meta("_ui_hover_wired", true)
		var play_hover: Callable = func() -> void:
			if is_instance_valid(btn) and not btn.disabled and btn.is_visible_in_tree():
				play_sfx("ui_hover", 0.08)
		btn.mouse_entered.connect(play_hover)
		btn.focus_entered.connect(play_hover)
	elif node is TabBar:
		var tb: TabBar = node as TabBar
		if tb.has_meta("_ui_hover_wired"):
			return
		tb.set_meta("_ui_hover_wired", true)
		tb.tab_hovered.connect(func(_tab_idx: int) -> void:
			if is_instance_valid(tb) and tb.is_visible_in_tree():
				play_sfx("ui_hover", 0.08)
		)
	elif node is TabContainer:
		var tc: TabContainer = node as TabContainer
		var inner_bar: TabBar = tc.get_tab_bar()
		if inner_bar != null:
			_on_tree_node_added(inner_bar)


func _process(_delta: float) -> void:
	if _muffle_filter == null:
		return
	var now_paused: bool = get_tree().paused
	if now_paused != _was_paused:
		_was_paused = now_paused
		set_pause_muffle(now_paused)


func _setup_pause_lowpass_filter() -> void:
	var bus_idx: int = AudioServer.get_bus_index("Music")
	if bus_idx == -1:
		bus_idx = 0
	if AudioServer.get_bus_effect_count(bus_idx) > 0:
		var existing: AudioEffect = AudioServer.get_bus_effect(bus_idx, 0)
		if existing is AudioEffectLowPassFilter:
			_muffle_filter = existing as AudioEffectLowPassFilter
			_muffle_filter.cutoff_hz = 20000.0
			_muffle_filter.resonance = 0.5
			AudioServer.set_bus_effect_enabled(bus_idx, 0, false)
			return
	var lpf: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = 20000.0
	lpf.resonance = 0.5
	AudioServer.add_bus_effect(bus_idx, lpf, 0)
	AudioServer.set_bus_effect_enabled(bus_idx, 0, false)
	_muffle_filter = lpf


func set_pause_muffle(paused: bool) -> void:
	if _muffle_filter == null:
		return
	var bus_idx: int = AudioServer.get_bus_index("Music")
	if bus_idx == -1:
		bus_idx = 0
	if _muffle_tween != null and _muffle_tween.is_valid():
		_muffle_tween.kill()
	if paused and AudioServer.get_bus_effect_count(bus_idx) > 0:
		AudioServer.set_bus_effect_enabled(bus_idx, 0, true)
	var target_hz: float = 950.0 if paused else 20000.0
	_muffle_tween = create_tween()
	_muffle_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_muffle_tween.tween_property(_muffle_filter, "cutoff_hz", target_hz, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not paused:
		_muffle_tween.tween_callback(func() -> void:
			if AudioServer.get_bus_effect_count(bus_idx) > 0 and not get_tree().paused:
				AudioServer.set_bus_effect_enabled(bus_idx, 0, false)
		)


func _connect_combat_audio_hooks() -> void:
	if not GameManager.combat_callout.is_connected(_on_combat_callout_sfx):
		GameManager.combat_callout.connect(_on_combat_callout_sfx)
	if not GameManager.wall_crush_occurred.is_connected(_on_wall_crush_sfx):
		GameManager.wall_crush_occurred.connect(_on_wall_crush_sfx)
	if not GameManager.damage_dealt.is_connected(_on_damage_intensity_check):
		GameManager.damage_dealt.connect(_on_damage_intensity_check)
	if not GameManager.healing_received.is_connected(_on_healing_sfx):
		GameManager.healing_received.connect(_on_healing_sfx)
	if not GameManager.status_applied.is_connected(_on_status_applied_sfx):
		GameManager.status_applied.connect(_on_status_applied_sfx)
	if not GameManager.clash_resolved.is_connected(_on_clash_resolved_sfx):
		GameManager.clash_resolved.connect(_on_clash_resolved_sfx)
	if not GameManager.game_over.is_connected(_on_game_over_sfx):
		GameManager.game_over.connect(_on_game_over_sfx)


func _on_healing_sfx(_target_id: int, amount: int) -> void:
	if amount > 0:
		play_sfx("heal", 0.04)


func _on_status_applied_sfx(_target_id: int, status_name: String) -> void:
	match status_name:
		"Injured":
			play_sfx("status_injure", 0.04)
		"Poison":
			play_sfx("status_poison", 0.04)
		"CURED":
			play_sfx("status_cured", 0.04)


func get_class_pitch_scale(class_type: CharacterData.ClassType) -> float:
	match class_type:
		CharacterData.ClassType.HEAVY:
			return 0.82
		CharacterData.ClassType.QUICK:
			return 1.18
		CharacterData.ClassType.PATIENT:
			return 0.94
		CharacterData.ClassType.TECHNICAL:
			return 1.08
	return 1.0


func _get_fighter_pitch(player_id: int) -> float:
	var c: CharacterData = GameManager.p1_data if player_id == 1 else GameManager.p2_data
	if c == null:
		return 1.0
	return get_class_pitch_scale(c.class_type)


func _on_clash_resolved_sfx(winner_id: int, _p1: ActionData, _p2: ActionData, _res: Dictionary) -> void:
	if winner_id > 0:
		play_sfx("clash_win", 0.04, _get_fighter_pitch(winner_id))


func _on_combat_callout_sfx(target_id: int, text: String, _color: Color) -> void:
	var upper: String = text.to_upper()
	var pitch: float = _get_fighter_pitch(target_id)
	if "PARR" in upper:
		play_sfx("parry", 0.03, pitch)
	elif "GUARD BREAK" in upper:
		play_sfx("guard_break", 0.03, pitch)
	elif "DODG" in upper:
		play_sfx("dodge", 0.06, pitch)
	elif "REVERSAL" in upper:
		play_sfx("reversal", 0.04, pitch)
	elif "RETALIAT" in upper:
		play_sfx("retaliate", 0.04, pitch)
	elif "SUPER UNLOCKED" in upper:
		play_sfx("super_unlock", 0.02)
	elif "TIRING" in upper:
		play_sfx("tiring", 0.04)
	elif "BIDE" in upper:
		play_sfx("bide", 0.04)
	elif "RELENTLESS" in upper:
		play_sfx("relentless", 0.04)


func _on_wall_crush_sfx(_player_id: int, _damage_amount: int) -> void:
	play_sfx("wall_crush", 0.04)
	play_sub_thump(0.50, -4.0)
	duck_music(-5.5, 0.20, 0.35)
	set_music_intensity(0.85, 1.0)


func _on_damage_intensity_check(_target_id: int, amount: int, is_blocked: bool) -> void:
	if is_blocked or amount <= 0:
		return
	if GameManager.p1_data == null or GameManager.p2_data == null:
		return
	var p1_ratio: float = float(GameManager.p1_data.current_hp) / float(maxi(1, GameManager.p1_data.max_hp))
	var p2_ratio: float = float(GameManager.p2_data.current_hp) / float(maxi(1, GameManager.p2_data.max_hp))
	var lowest: float = minf(p1_ratio, p2_ratio)
	if lowest <= 0.35:
		set_music_intensity(0.92, 1.0)
	elif lowest <= 0.65:
		set_music_intensity(0.55, 1.5)


func _on_game_over_sfx(_winner_id: int) -> void:
	play_sfx("ko", 0.03)
	play_sfx("crowd_cheer", 0.04)
	play_sub_thump(0.46, -3.5)
	duck_music(-7.0, 0.35, 0.55)
	stop_ambience()


func play_sub_thump(pitch: float = 0.54, vol_db: float = -5.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = sounds.get("hit_heavy") as AudioStream
	if stream == null:
		return
	for p: AudioStreamPlayer in sfx_players:
		if is_instance_valid(p) and not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.volume_db = vol_db
			p.play()
			return


func play_whoosh(pitch: float = 1.25, vol_db: float = -10.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _resolve_sfx_stream("whoosh")
	if stream == null:
		stream = sounds.get("buff") as AudioStream
	if stream == null:
		return
	for p: AudioStreamPlayer in sfx_players:
		if is_instance_valid(p) and not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.volume_db = vol_db
			p.play()
			return


func duck_music(db_drop: float = -5.5, hold_sec: float = 0.20, recover_sec: float = 0.35) -> void:
	if DisplayServer.get_name() == "headless" or music_player == null:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	music_player.set_duck_db(db_drop)
	_duck_tween = create_tween()
	_duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tween.tween_interval(hold_sec)
	_duck_tween.tween_method(func(v: float) -> void:
		if is_instance_valid(music_player):
			music_player.set_duck_db(v)
	, db_drop, 0.0, recover_sec).set_ease(Tween.EASE_OUT)


func play_music(key: String, fade_duration: float = 2.0) -> void:
	if not sounds.has(key):
		DebugLog.log("Music track not found: " + key)
		return

	if key == "menu_theme":
		stop_ambience()

	if current_music_key == key:
		return
	current_music_key = key

	var song_resource: OvaniSong = sounds[key] as OvaniSong
	if music_player and song_resource:
		music_player.PlaySongNow(song_resource, fade_duration)


func set_music_intensity(target_val: float, fade_time: float = 2.0) -> void:
	if music_player:
		music_player.FadeIntensity(clampf(target_val, 0.0, 1.0), fade_time)


func stop_music(fade_duration: float = 2.0) -> void:
	if music_player:
		music_player.StopSongsNow(fade_duration)
	stop_ambience()
	current_music_key = ""


func play_location_music(env_name: String) -> void:
	var pinned: String = SettingsManager.get_pinned_battle_music() if SettingsManager != null and SettingsManager.has_method("get_pinned_battle_music") else "Auto"
	var env_key: String = env_name.to_lower()
	var target_key: String = "battle_theme"
	if pinned != "Auto" and pinned != "":
		match pinned.to_lower():
			"ring": target_key = "music_ring"
			"cage": target_key = "music_cage"
			"colosseum": target_key = "music_colosseum"
			"dojo": target_key = "music_dojo"
			"street": target_key = "music_street"
			"subway": target_key = "music_subway"
			"rooftop": target_key = "music_rooftop"
			"menus": target_key = "menu_theme"
	else:
		match env_key:
			"ring": target_key = "music_ring"
			"cage": target_key = "music_cage"
			"colosseum": target_key = "music_colosseum"
			"dojo": target_key = "music_dojo"
			"street": target_key = "music_street"
			"subway": target_key = "music_subway"
			"rooftop": target_key = "music_rooftop"
	play_music(target_key, 2.0)
	play_arena_ambience(env_key)


func play_arena_ambience(env_key: String) -> void:
	if DisplayServer.get_name() == "headless" or _ambience_player == null:
		return
	var norm_key: String = "ring"
	match env_key:
		"dojo": norm_key = "dojo"
		"street", "subway", "rooftop": norm_key = "street"
		_: norm_key = "ring"
	if not _ambience_streams.has(norm_key):
		_ambience_streams[norm_key] = _build_ambience_wav(norm_key)
	var stream: AudioStreamWAV = _ambience_streams[norm_key] as AudioStreamWAV
	if stream == null:
		return
	if _ambience_player.stream != stream:
		_ambience_player.stream = stream
	if not _ambience_player.playing:
		_ambience_player.play()


func stop_ambience() -> void:
	if _ambience_player != null and _ambience_player.playing:
		_ambience_player.stop()


func _build_ambience_wav(env_key: String) -> AudioStreamWAV:
	var sample_rate: int = 11025
	var seconds: int = 3
	var total_samples: int = sample_rate * seconds
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)

	var lp_state: float = 0.0
	var lp_alpha: float = 0.06 if env_key == "ring" else (0.035 if env_key == "dojo" else 0.09)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(env_key)

	for i: int in range(total_samples):
		var t: float = float(i) / float(sample_rate)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp_state += lp_alpha * (white - lp_state)
		var sample: float = lp_state * 0.45

		if env_key == "ring":
			# Subtle rhythmic crowd swell
			var swell: float = 0.8 + 0.2 * sin(TAU * t / float(seconds))
			sample *= swell
		elif env_key == "dojo":
			# Soft wind breath + delicate pentatonic harmonic
			var breath: float = 0.55 + 0.45 * sin(TAU * t / float(seconds))
			var chime: float = sin(TAU * 440.0 * t) * 0.03 * maxf(0.0, sin(TAU * t / float(seconds)))
			sample = sample * breath + chime
		else:
			# Street low-end urban hum
			var hum: float = sin(TAU * 60.0 * t) * 0.08
			sample = sample * 0.8 + hum

		# Smooth loop crossfade at ends
		var edge: int = mini(i, total_samples - 1 - i)
		if edge < 400:
			sample *= float(edge) / 400.0

		var s16: int = clampi(int(sample * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = data
	return wav


const AUTO_VARIANCE_KEYS: Array[String] = [
	"ui_hover", "ui_click", "ui_confirm", "hit_light", "hit_heavy", "block", "clash"
]


const DEFAULT_PITCH_BY_KEY: Dictionary = {
	"ui_confirm": 1.18,
	"ui_back": 0.84,
	"error": 0.68,
}


func _resolve_sfx_stream(key: String) -> AudioStream:
	if sound_variants.has(key):
		var list: Array = sound_variants[key] as Array
		if not list.is_empty():
			var path: String = str(list[randi_range(0, list.size() - 1)])
			if _variant_cache.has(path):
				return _variant_cache[path] as AudioStream
			if ResourceLoader.exists(path):
				var loaded: AudioStream = load(path) as AudioStream
				if loaded != null:
					_variant_cache[path] = loaded
					return loaded
	return sounds.get(key) as AudioStream


func play_sfx(key: String, pitch_variance: float = 0.0, pitch_override: float = -1.0) -> void:
	if not sounds.has(key) and not sound_variants.has(key):
		return
	if key == "ui_hover":
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _last_hover_sfx_ms < 35:
			return
		_last_hover_sfx_ms = now_ms
	var stream: AudioStream = _resolve_sfx_stream(key)
	if stream == null:
		return
	var player: AudioStreamPlayer = _get_available_player(stream)
	if player:
		if player.stream != stream:
			player.stream = stream
		if pitch_override > 0.0:
			player.pitch_scale = clampf(pitch_override, 0.5, 2.0)
		else:
			var base_p: float = float(DEFAULT_PITCH_BY_KEY.get(key, 1.0))
			var variance: float = pitch_variance
			if variance <= 0.0 and key in AUTO_VARIANCE_KEYS:
				variance = 0.05
			player.pitch_scale = clampf(base_p + (randf_range(-variance, variance) if variance > 0.0 else 0.0), 0.5, 2.0)
		player.play()


func play_combo_hit_sfx(key: String, hit_index: int) -> void:
	var base_pitch: float = minf(1.45, 1.0 + float(maxi(0, hit_index)) * 0.07)
	var jitter: float = randf_range(-0.02, 0.02)
	play_sfx(key, 0.0, base_pitch + jitter)


func _get_available_player(preferred_stream: AudioStream = null) -> AudioStreamPlayer:
	if preferred_stream != null:
		for p: AudioStreamPlayer in sfx_players:
			if not p.playing and p.stream == preferred_stream:
				return p
	for p: AudioStreamPlayer in sfx_players:
		if not p.playing:
			return p
	var p: AudioStreamPlayer = sfx_players.pop_front()
	sfx_players.append(p)
	return p


func set_danger_mode(active: bool) -> void:
	if active == is_danger_mode:
		return
	is_danger_mode = active

	if active:
		heartbeat_player.play()
		_pulse_vignette()
		if music_player:
			music_player.FadeVolume(-5.0, 1.0)
	else:
		if _vignette_tween != null and _vignette_tween.is_valid():
			_vignette_tween.kill()
		_vignette_tween = null
		if heartbeat_player and heartbeat_player.playing:
			heartbeat_player.stop()
		if music_player:
			music_player.FadeVolume(0.0, 1.0)


func reset_audio_state() -> void:
	set_danger_mode(false)
	set_music_intensity(0.0, 0.5)
	stop_ambience()

	if GlobalCinematics.has_method("set_danger_vignette"):
		GlobalCinematics.set_danger_vignette(false)

	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
		_duck_tween = null
	if music_player:
		music_player.set_duck_db(0.0)
		music_player.StopSongsNow(0.5)
	current_music_key = ""


func _pulse_vignette() -> void:
	if not is_danger_mode:
		return
	if _vignette_tween != null and _vignette_tween.is_valid():
		_vignette_tween.kill()

	_vignette_tween = create_tween()
	_vignette_tween.tween_method(func(v: float) -> void:
		GlobalCinematics.danger_vignette_boost = v
		GlobalCinematics._update_visuals()
	, 0.45, 0.55, 0.4).set_trans(Tween.TRANS_SINE)

	_vignette_tween.tween_method(func(v: float) -> void:
		GlobalCinematics.danger_vignette_boost = v
		GlobalCinematics._update_visuals()
	, 0.55, 0.45, 0.4).set_trans(Tween.TRANS_SINE)

	_vignette_tween.tween_callback(_pulse_vignette)
