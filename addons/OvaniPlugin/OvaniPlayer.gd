@tool
@icon("res://addons/OvaniPlugin/OvaniPlayerIcon.png")
class_name OvaniPlayer
## The OvaniPlayer manages dynamic music via [OvaniSong] resources using real
## AudioStreamPlayer playback positions for reliable looping on Desktop and Web.
extends Node


## [OvaniSong]s queued for playback (kept for inspector/API compatibility).
@export var QueuedSongs : Array[OvaniSong] = []

## The volume of this player in Decibels.
@export_range(-80, 20) var Volume : float = 0.0:
	get:
		return Volume
	set(value):
		Volume = value
		_apply_all_voice_volumes()

## The current intensity of the playing OvaniSong (0.0 to 1.0).
@export_range(0, 1) var Intensity : float = 0.0:
	get:
		return Intensity
	set(value):
		Intensity = clampf(value, 0.0, 1.0)
		_apply_all_voice_volumes()

## Check this to preview how your [OvaniPlayer] and [OvaniSong]s sound in the editor.
@export var PlayInEditor : bool = false

## Godot Audio Bus that music plays through. Can be assigned dynamically.
@export var Bus : StringName = &"Master":
	get:
		return Bus
	set(value):
		Bus = value
		for v: MusicVoice in _voices:
			for p: AudioStreamPlayer in v.players:
				if is_instance_valid(p):
					p.bus = value

## Kept for API compatibility.
@export var LoopQueue : bool = false


class MusicVoice:
	var song: OvaniSong = null
	var players: Array[AudioStreamPlayer] = []
	var song_length: float = 0.0
	var reverb_tail: float = 0.0
	var fade_in_time: float = 0.0
	var fade_in_elapsed: float = 0.0
	var fading_out: bool = false
	var fade_out_time: float = 0.0
	var fade_out_elapsed: float = 0.0
	var fade_out_start_gain: float = 1.0
	var fade_gain: float = 1.0
	var triggered_next: bool = false
	var started_playing_seen: bool = false


var _current_song: OvaniSong = null
var _voices: Array[MusicVoice] = []
var _duck_db: float = 0.0

var _int_fade_active: bool = false
var _int_fade_elapsed: float = 0.0
var _int_fade_duration: float = 0.0
var _int_fade_start: float = 0.0
var _int_fade_end: float = 0.0

var _vol_fade_active: bool = false
var _vol_fade_elapsed: float = 0.0
var _vol_fade_duration: float = 0.0
var _vol_fade_start: float = 0.0
var _vol_fade_end: float = 0.0


## Current playback position (seconds) in the active song.
var CurrentSongTime : float:
	get:
		for v: MusicVoice in _voices:
			if not v.fading_out and not v.players.is_empty() and is_instance_valid(v.players[0]):
				return v.players[0].get_playback_position()
		return 0.0

## Total length (seconds) of the active song.
var CurrentSongLength : float:
	get:
		for v: MusicVoice in _voices:
			if not v.fading_out:
				return v.song_length
		return 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not QueuedSongs.is_empty() and QueuedSongs[0] != null and (not Engine.is_editor_hint() or PlayInEditor):
		PlaySongNow(QueuedSongs[0], 0.0)


func _exit_tree() -> void:
	for v: MusicVoice in _voices:
		_destroy_voice(v)
	_voices.clear()


## Replace the currently playing OvaniSong with a new one.
## Setting transitionTime to -1 uses the current song's ReverbTail.
func PlaySongNow(song: OvaniSong, transitionTime: float = -1.0) -> void:
	_current_song = song
	if song != null:
		QueuedSongs = [song]
	else:
		QueuedSongs = []

	var fade_dur: float = 1.5
	if transitionTime < 0.0:
		for v: MusicVoice in _voices:
			if not v.fading_out:
				fade_dur = maxf(0.0, v.reverb_tail)
				break
	else:
		fade_dur = maxf(0.0, transitionTime)

	var had_voices: bool = not _voices.is_empty()
	for v: MusicVoice in _voices.duplicate():
		if fade_dur <= 0.001:
			_destroy_voice(v)
			_voices.erase(v)
		else:
			v.fading_out = true
			v.triggered_next = true
			v.fade_out_start_gain = v.fade_gain
			v.fade_out_time = fade_dur
			v.fade_out_elapsed = 0.0

	if song != null and (not Engine.is_editor_hint() or PlayInEditor):
		var fade_in: float = fade_dur if (had_voices and fade_dur > 0.001) else 0.0
		var new_voice: MusicVoice = _spawn_voice(song, fade_in)
		if new_voice != null:
			_voices.append(new_voice)


## Stops all music, optionally fading out over transition_time seconds.
func StopSongsNow(transition_time: float = 0.0) -> void:
	PlaySongNow(null, transition_time)


## Kept for API compatibility.
func QueueSong(song: OvaniSong) -> void:
	if song != null:
		QueuedSongs.append(song)


## Transitions Intensity smoothly over transitionTime seconds.
func FadeIntensity(intensity: float, transitionTime: float) -> void:
	var target: float = clampf(intensity, 0.0, 1.0)
	if transitionTime <= 0.001:
		_int_fade_active = false
		Intensity = target
		return
	_int_fade_active = true
	_int_fade_elapsed = 0.0
	_int_fade_duration = transitionTime
	_int_fade_start = Intensity
	_int_fade_end = target


## Transitions Volume (dB) smoothly over transitionTime seconds.
func FadeVolume(volume: float, transitionTime: float) -> void:
	if transitionTime <= 0.001:
		_vol_fade_active = false
		Volume = volume
		return
	_vol_fade_active = true
	_vol_fade_elapsed = 0.0
	_vol_fade_duration = transitionTime
	_vol_fade_start = Volume
	_vol_fade_end = volume


## Applies temporary ducking offset (dB) without touching the AudioServer Music bus.
func set_duck_db(db: float) -> void:
	_duck_db = db
	_apply_all_voice_volumes()


## Re-starts the active song after Web AudioContext unlock if it is not yet advancing.
func restart_current_song() -> void:
	if _current_song == null:
		return
	for v: MusicVoice in _voices:
		if not v.fading_out and v.song == _current_song and not v.players.is_empty():
			var lead: AudioStreamPlayer = v.players[0]
			if is_instance_valid(lead) and lead.playing and lead.get_playback_position() > 0.1:
				return
	for v: MusicVoice in _voices:
		_destroy_voice(v)
	_voices.clear()
	var fresh: MusicVoice = _spawn_voice(_current_song, 0.0)
	if fresh != null:
		_voices.append(fresh)


func _spawn_voice(song: OvaniSong, fade_in_sec: float) -> MusicVoice:
	if song == null:
		return null
	var streams: Array[AudioStream] = []
	if song.SongMode == OvaniSong.OvaniMode.Intensities:
		if song.Intensity1 != null and song.Intensity2 != null and song.Intensity3 != null:
			streams = [song.Intensity1, song.Intensity2, song.Intensity3]
	elif song.SongMode == OvaniSong.OvaniMode.Loop30:
		if song.Loop30 != null:
			streams = [song.Loop30]
	else:
		if song.Loop60 != null:
			streams = [song.Loop60]

	if streams.is_empty():
		return null

	var v: MusicVoice = MusicVoice.new()
	v.song = song
	v.song_length = streams[0].get_length()
	v.reverb_tail = maxf(0.0, song.ReverbTail)
	v.fade_in_time = maxf(0.0, fade_in_sec)
	v.fade_in_elapsed = 0.0
	v.fade_gain = 0.0 if v.fade_in_time > 0.001 else 1.0

	for st: AudioStream in streams:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = Bus
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.stream = st
		add_child(p, INTERNAL_MODE_BACK)
		p.owner = null
		v.players.append(p)

	# Apply initial volume BEFORE calling play() to avoid a 1-frame full-volume pop.
	_apply_voice_volumes(v)
	for p: AudioStreamPlayer in v.players:
		p.play(0.0)

	return v


func _destroy_voice(v: MusicVoice) -> void:
	for p: AudioStreamPlayer in v.players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			p.queue_free()
	v.players.clear()


func _apply_all_voice_volumes() -> void:
	for v: MusicVoice in _voices:
		_apply_voice_volumes(v)


func _apply_voice_volumes(v: MusicVoice) -> void:
	var count: int = v.players.size()
	var base_lin: float = db_to_linear(Volume + _duck_db) * v.fade_gain
	for i: int in range(count):
		var p: AudioStreamPlayer = v.players[i]
		if not is_instance_valid(p):
			continue
		var stem_weight: float = 1.0
		if count == 3:
			stem_weight = clampf((0.5 - absf(float(i) / 2.0 - Intensity)) / 0.5, 0.0, 1.0)
		var total_lin: float = base_lin * stem_weight
		p.volume_db = -80.0 if total_lin <= 0.0001 else clampf(linear_to_db(total_lin), -80.0, 20.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not PlayInEditor:
		return

	var dt: float = minf(delta, 0.1)

	if _int_fade_active:
		_int_fade_elapsed += dt
		var t_int: float = clampf(_int_fade_elapsed / maxf(0.001, _int_fade_duration), 0.0, 1.0)
		Intensity = lerpf(_int_fade_start, _int_fade_end, t_int)
		if t_int >= 1.0:
			_int_fade_active = false

	if _vol_fade_active:
		_vol_fade_elapsed += dt
		var t_vol: float = clampf(_vol_fade_elapsed / maxf(0.001, _vol_fade_duration), 0.0, 1.0)
		Volume = lerpf(_vol_fade_start, _vol_fade_end, t_vol)
		if t_vol >= 1.0:
			_vol_fade_active = false

	for v: MusicVoice in _voices.duplicate():
		if v.players.is_empty():
			_voices.erase(v)
			continue

		if v.fading_out:
			v.fade_out_elapsed += dt
			var t_out: float = clampf(v.fade_out_elapsed / maxf(0.001, v.fade_out_time), 0.0, 1.0)
			v.fade_gain = lerpf(v.fade_out_start_gain, 0.0, t_out)
			_apply_voice_volumes(v)
			if t_out >= 1.0:
				_destroy_voice(v)
				_voices.erase(v)
			continue

		if v.fade_in_time > 0.001 and v.fade_gain < 1.0:
			v.fade_in_elapsed += dt
			var t_in: float = clampf(v.fade_in_elapsed / v.fade_in_time, 0.0, 1.0)
			v.fade_gain = t_in
			if t_in >= 1.0:
				v.fade_in_time = 0.0

		_apply_voice_volumes(v)

		var lead: AudioStreamPlayer = v.players[0]
		if not is_instance_valid(lead):
			_destroy_voice(v)
			_voices.erase(v)
			continue

		var is_playing: bool = lead.playing
		var pos: float = lead.get_playback_position() if is_playing else v.song_length
		if is_playing and pos > 0.05:
			v.started_playing_seen = true

		if not v.triggered_next and _current_song != null and v.song == _current_song:
			var loop_point: float = maxf(0.5, v.song_length - v.reverb_tail)
			if (is_playing and pos >= loop_point) or (not is_playing and v.started_playing_seen):
				v.triggered_next = true
				var next_v: MusicVoice = _spawn_voice(_current_song, 0.0)
				if next_v != null:
					_voices.append(next_v)

		if v.triggered_next:
			if not is_playing or pos >= v.song_length - 0.01:
				_destroy_voice(v)
				_voices.erase(v)
