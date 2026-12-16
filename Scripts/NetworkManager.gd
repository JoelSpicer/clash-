extends Node

#region Configuration & Memory
# --- NETWORK CONFIGURATION ---
const PROTOCOL_VERSION: String = "1.0.0"
signal server_notice_received(message: String, is_error: bool)

var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
const PORT: int = 8080

const CLOUD_SERVER_URL: String = "wss://clashmulti.crushingboredom.uk"
const LOCAL_SERVER_URL: String = "ws://localhost:8080"
var use_local_server: bool = false

# --- SERVER MEMORY BANKS ---
# Tracks connected player IDs and the file path to their chosen character
var server_players: Dictionary = {}
# Private/public room queues on the server: room_code ("" = public) -> { peer_id: preset_path }
var server_rooms: Dictionary = {}
var _room_options: Dictionary = {}
var _rematch_ready_peers: Array[int] = []

# Online match rules & Best-of-3 set state
var pending_room_code: String = ""
var pending_online_lobby: bool = false
var last_server_notice: String = ""
var turn_timer_enabled: bool = true
var turn_timer_seconds: float = 20.0
var bo3_enabled: bool = true
var bo3_scores: Dictionary = { 1: 0, 2: 0 }

# Tracks the IDs of players who have finished loading the Arena scene
var players_ready_for_match: Array[int] = []

# Tracks the IDs of players who have finished watching the Clash Animation
var anim_ready_players: Array[int] = []

### --- MATCH STATE GUARDS ---
var _is_match_active: bool = false
var _server_arena_ready: bool = false
var _loading_timeout: SceneTreeTimer = null
var _animation_timeout: SceneTreeTimer = null

#endregion

#region Initialization
var heartbeat_timer: Timer

func _ready() -> void:
	if OS.get_cmdline_args().has("--local"):
		use_local_server = true

	var is_headless: bool = DisplayServer.get_name() == "headless"
	var has_server_arg: bool = OS.get_cmdline_args().has("--server")
	
	if is_headless or has_server_arg:
		DebugLog.log("🤖 SERVER DETECTED (Headless: " + str(is_headless) + ")")
		await get_tree().create_timer(1.0).timeout
		start_server()

	# --- NEW: THE NETWORK HEARTBEAT ---
	heartbeat_timer = Timer.new()
	heartbeat_timer.wait_time = 3.0 # Pulse every 3 seconds
	heartbeat_timer.autostart = true
	heartbeat_timer.timeout.connect(_send_heartbeat)
	add_child(heartbeat_timer)
#endregion

#region Dedicated Server Logic
# ==========================================
# --- SERVER ONLY LOGIC ---
# ==========================================

## Opens port 8080 and begins listening for incoming client connections.
func start_server() -> void:
	DebugLog.log("🚀 Starting dedicated WebSocket server on port " + str(PORT))
	var error: int = peer.create_server(PORT)
	
	if error == OK:
		multiplayer.multiplayer_peer = peer
		# Listen for people connecting and disconnecting
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	else:
		printerr("❌ Failed to start server! Error code: ", error)

## Triggered automatically when a player connects to the server.
func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server():
		return
		
	DebugLog.log("SERVER: Peer connected. ID: " + str(id))
	
	if _is_match_active:
		printerr("🚨 [SERVER ALERT] Match in progress. Booting spectator: ", id)
		client_server_notice.rpc_id(id, "Server busy — a match is already in progress. Please try again shortly.", true)
		# Tell the specific late-joiner to leave without affecting P1 and P2
		return_to_lobby.rpc_id(id)
		# Delay disconnect slightly so the notice RPC flushes to the client
		get_tree().create_timer(0.15).timeout.connect(func() -> void:
			if multiplayer.multiplayer_peer != null and multiplayer.get_peers().has(id):
				multiplayer.multiplayer_peer.disconnect_peer(id)
		)

## Triggered automatically when a player closes their browser or loses internet.
func _on_peer_disconnected(id: int) -> void:
	printerr("🚨 [SERVER ALERT] Peer ", id, " suddenly disconnected!")
	
	var was_participant: bool = server_players.has(id)
	# 1. Erase the disconnected player from all server memory lists
	server_players.erase(id)
	players_ready_for_match.erase(id)
	anim_ready_players.erase(id)
	_rematch_ready_peers.erase(id)
	for rc: Variant in server_rooms.keys():
		var room_dict: Dictionary = server_rooms[rc] as Dictionary
		room_dict.erase(id)
	
	# 2. Only abort an active match if an actual match participant disconnected (not a booted 3rd peer)
	if multiplayer.is_server() and was_participant and server_players.size() > 0:
		DebugLog.log("Server: Match broken by disconnect. Sending remaining player to lobby.")
		for pid: Variant in server_players.keys():
			client_server_notice.rpc_id(int(pid), "Opponent disconnected — returned to lobby.", true)
		rpc("return_to_lobby")
		_wipe_server_memory()
#endregion

#region Client Logic
# ==========================================
# --- CLIENT ONLY LOGIC ---
# ==========================================

## Returns the active WebSocket endpoint based on local vs. cloud toggle.
func get_server_url() -> String:
	return LOCAL_SERVER_URL if use_local_server else CLOUD_SERVER_URL

## Called by the Client when they click the "Join/Find Match" button.
func join_server() -> Error:
	# SAFETY: Check if we are already trying to connect so we don't spam the server.
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		DebugLog.log("⚠️ Connection already in progress. Ignoring duplicate request.")
		return ERR_ALREADY_IN_USE

	var target_url: String = get_server_url()
	DebugLog.log("Connecting to server at: " + str(target_url))
	var error: Error = peer.create_client(target_url)
	
	if error == OK:
		multiplayer.multiplayer_peer = peer
		# SAFETY: Only connect the kick signal if it isn't already connected
		if not multiplayer.server_disconnected.is_connected(_on_kicked_by_server):
			multiplayer.server_disconnected.connect(_on_kicked_by_server)
	else:
		printerr("❌ Could not create client. Error code: ", error)
	return error

## Allows the lobby UI to abort a pending or failed connection cleanly.
func cancel_connection() -> void:
	_disconnect_local_peer()

## Triggered if the server crashes or explicitly kicks the client.
func _on_kicked_by_server() -> void:
	printerr("🚨 [CLIENT ALERT] The server closed our connection!")
	_disconnect_local_peer()
	pending_online_lobby = true
	if RunManager != null:
		RunManager.return_to_carousel_slide = 1
	
	# Only redirect if we are NOT already on CarouselHub.tscn or Multi.tscn
	var cur_scene: Node = get_tree().current_scene
	if cur_scene == null or (cur_scene.scene_file_path != "res://Scenes/CarouselHub.tscn" and cur_scene.scene_file_path != "res://Scenes/Multi.tscn"):
		get_tree().change_scene_to_file("res://Scenes/CarouselHub.tscn")
#endregion

#region Matchmaking Handshake
# ==========================================
# --- IMMORTAL NETWORK HANDSHAKE ---
# ==========================================

## 1. CLIENTS call this to tell the server what character they picked.
## ONLY THE SERVER executes the code inside.
@rpc("authority", "call_remote", "reliable")
func client_server_notice(message: String, is_error: bool) -> void:
	last_server_notice = message
	server_notice_received.emit(message, is_error)


@rpc("any_peer", "call_remote", "reliable")
func server_verify_protocol(client_version: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if client_version != PROTOCOL_VERSION:
		client_server_notice.rpc_id(
			sender_id,
			"Version mismatch (client %s vs server %s). Please refresh or update." % [client_version, PROTOCOL_VERSION],
			true
		)
		get_tree().create_timer(0.15).timeout.connect(func() -> void:
			if multiplayer.multiplayer_peer != null and multiplayer.get_peers().has(sender_id):
				multiplayer.multiplayer_peer.disconnect_peer(sender_id)
		)


@rpc("any_peer", "call_remote", "reliable")
func register_player_character(preset_path: String) -> void:
	if not multiplayer.is_server(): 
		return

	var sender_id: int = multiplayer.get_remote_sender_id()
	
	# Block registration if a match is already running
	if _is_match_active:
		return

	# Security/stability validation: only allow real Preset resources inside res://Data/Presets/
	if not preset_path.begins_with("res://Data/Presets/") or ".." in preset_path or not (preset_path.ends_with(".tres") or preset_path.ends_with(".res")) or not ResourceLoader.exists(preset_path):
		printerr("🚨 [SERVER] Rejected invalid preset path from peer ", sender_id, ": ", preset_path)
		return
		
	server_players[sender_id] = preset_path
	DebugLog.log("Server: Registered player " + str(sender_id) + " with character: " + str(preset_path))

	if server_players.size() == 2:
		DebugLog.log("Server: Lobby is full! Triggering Match Start...")
		_is_match_active = true
		_server_arena_ready = false
		
		var p_ids: Array = server_players.keys()
		var p1_id: int = p_ids[0]
		var p2_id: int = p_ids[1]
		var p1_path: String = server_players[p1_id]
		var p2_path: String = server_players[p2_id]

		# 1. Start the Match
		start_match.rpc(p1_path, p2_path, p1_id, p2_id)
		
		# 2. Start a 15-second safety timer for scene loading
		_loading_timeout = get_tree().create_timer(15.0)
		_loading_timeout.timeout.connect(_on_handshake_timeout)


func sanitize_room_code(raw: String) -> String:
	var cleaned: String = ""
	var up: String = raw.strip_edges().to_upper()
	for i: int in range(up.length()):
		var ch: String = up.substr(i, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			cleaned += ch
			if cleaned.length() >= 4:
				break
	return cleaned


func generate_room_code() -> String:
	const ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var out: String = ""
	for _i: int in range(4):
		out += ALPHABET.substr(randi() % ALPHABET.length(), 1)
	return out


@rpc("any_peer", "call_remote", "reliable")
func register_player_in_room(preset_path: String, room_code: String, want_timer: bool, want_bo3: bool) -> void:
	if not multiplayer.is_server() or _is_match_active:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not preset_path.begins_with("res://Data/Presets/") or ".." in preset_path or not (preset_path.ends_with(".tres") or preset_path.ends_with(".res")) or not ResourceLoader.exists(preset_path):
		printerr("🚨 [SERVER] Rejected invalid preset path from peer ", sender_id, ": ", preset_path)
		return

	var code: String = sanitize_room_code(room_code)
	if not server_rooms.has(code):
		server_rooms[code] = {}
		_room_options[code] = { "timer": want_timer, "bo3": want_bo3 }
	var room_dict: Dictionary = server_rooms[code] as Dictionary
	room_dict[sender_id] = preset_path
	DebugLog.log("Server: Registered peer " + str(sender_id) + " in room '" + str((code if code != "" else "PUBLIC")) + "' (" + str(room_dict.size()) + "/2)")

	if room_dict.size() >= 2:
		_is_match_active = true
		_server_arena_ready = false
		_rematch_ready_peers.clear()
		var p_ids: Array = room_dict.keys()
		var p1_id: int = int(p_ids[0])
		var p2_id: int = int(p_ids[1])
		var p1_path: String = str(room_dict[p1_id])
		var p2_path: String = str(room_dict[p2_id])
		server_players = { p1_id: p1_path, p2_id: p2_path }
		server_rooms.erase(code)

		var opts: Dictionary = _room_options.get(code, { "timer": want_timer, "bo3": want_bo3 }) as Dictionary
		_room_options.erase(code)
		bo3_scores = { 1: 0, 2: 0 }
		sync_match_options.rpc(bool(opts.get("timer", true)), bool(opts.get("bo3", true)), 0, 0)
		start_match.rpc(p1_path, p2_path, p1_id, p2_id)

		_loading_timeout = get_tree().create_timer(15.0)
		_loading_timeout.timeout.connect(_on_handshake_timeout)


@rpc("authority", "call_local", "reliable")
func sync_match_options(p_timer: bool, p_bo3: bool, p1_wins: int, p2_wins: int) -> void:
	turn_timer_enabled = p_timer
	bo3_enabled = p_bo3
	bo3_scores = { 1: p1_wins, 2: p2_wins }


@rpc("any_peer", "call_remote", "reliable")
func request_online_rematch(last_winner_id: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not server_players.has(sender_id):
		return
	if _rematch_ready_peers.is_empty() and bo3_enabled and (last_winner_id == 1 or last_winner_id == 2):
		bo3_scores[last_winner_id] = int(bo3_scores.get(last_winner_id, 0)) + 1
		if int(bo3_scores[1]) >= 2 or int(bo3_scores[2]) >= 2:
			bo3_scores = { 1: 0, 2: 0 }
	if not _rematch_ready_peers.has(sender_id):
		_rematch_ready_peers.append(sender_id)
	if _rematch_ready_peers.size() >= 2 and server_players.size() == 2:
		_rematch_ready_peers.clear()
		players_ready_for_match.clear()
		anim_ready_players.clear()
		_server_arena_ready = false
		var p_ids: Array = server_players.keys()
		var p1_id: int = int(p_ids[0])
		var p2_id: int = int(p_ids[1])
		sync_match_options.rpc(turn_timer_enabled, bo3_enabled, int(bo3_scores.get(1, 0)), int(bo3_scores.get(2, 0)))
		start_match.rpc(str(server_players[p1_id]), str(server_players[p2_id]), p1_id, p2_id)
		_loading_timeout = get_tree().create_timer(15.0)
		_loading_timeout.timeout.connect(_on_handshake_timeout)

## 2. THE SERVER calls this. ALL CLIENTS execute it simultaneously.
@rpc("authority", "call_local", "reliable")
func start_match(p1_path: String, p2_path: String, p1_id: int, p2_id: int) -> void:
	DebugLog.log("Client: Match starting! Loading characters safely...")
	
	# Clear any leftover single-player mode state so Circuit/Trial/Tutorial globals never leak into PvP
	RunManager.is_arcade_mode = false
	RunManager.player_run_data = null
	RunManager.active_sponsor = null
	RunManager.active_gym_buff = ""
	RunManager.next_fight_statuses.clear()
	RunManager.is_boss_match = false
	RunManager.is_rival_match = false
	TrialManager.clear_active_trial()
	TutorialManager.is_tutorial_active = false
	TutorialManager.active_tutorial_id = ""
	TutorialManager.current_step = 0
	TutorialManager.active_script = []

	# Save network identities so the GameManager knows who is who
	GameManager.p1_network_id = p1_id
	GameManager.p2_network_id = p2_id
	
	# Load the characters from the paths the Server gave us
	var p1_preset: PresetCharacter = load(p1_path) as PresetCharacter
	var p2_preset: PresetCharacter = load(p2_path) as PresetCharacter
	if p1_preset == null or p2_preset == null:
		printerr("❌ Failed to load preset resources for multiplayer match!")
		if multiplayer.is_server():
			rpc("return_to_lobby")
			_wipe_server_memory()
		return
	
	# --- THE OVERRIDE: Pass 'true' to completely bypass the 8-card cull limit ---
	GameManager.next_match_p1_data = ClassFactory.create_from_preset(p1_preset, true)
	GameManager.next_match_p2_data = ClassFactory.create_from_preset(p2_preset, true)
	
	# Change the scene to the Arena
	get_tree().change_scene_to_file("res://Scenes/CombatArena.tscn")
#endregion

#region Scene & Animation Syncing
# ==========================================
# --- SCENE & ANIMATION SYNC ---
# ==========================================

## 1. CLIENTS call this when their Arena has fully rendered and is ready.
@rpc("any_peer", "call_remote", "reliable")
func client_finished_loading() -> void:
	if not multiplayer.is_server(): 
		return
		
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not server_players.has(sender_id):
		printerr("🚨 [SERVER] Ignored client_finished_loading from non-participant peer ", sender_id)
		return

	if not players_ready_for_match.has(sender_id):
		players_ready_for_match.append(sender_id)
		
	DebugLog.log("Server: Player " + str(sender_id) + " is in the arena and ready!")
	_try_begin_combat_phase()

## Called locally by the dedicated server's CombatArena once reset_combat() completes.
func notify_server_arena_ready() -> void:
	if not multiplayer.is_server():
		return
	_server_arena_ready = true
	DebugLog.log("Server: Referee arena initialized and ready!")
	_try_begin_combat_phase()

func _try_begin_combat_phase() -> void:
	if players_ready_for_match.size() == 2 and _server_arena_ready:
		# Cancel the safety timer!
		if _loading_timeout:
			if _loading_timeout.timeout.is_connected(_on_handshake_timeout):
				_loading_timeout.timeout.disconnect(_on_handshake_timeout)
			_loading_timeout = null

		DebugLog.log("Server: Both players and referee arena loaded! Syncing initial state & starting combat...")
		# Sync Clash 1 priority_player & initial stats before Clash 1 begins
		GameManager.broadcast_state_snapshot()
		begin_combat_phase.rpc()

## 2. THE SERVER tells the clients to officially start the game.
@rpc("authority", "call_local", "reliable")
func begin_combat_phase() -> void:
	DebugLog.log("Network: Scene Sync complete. Starting combat!")
	GameManager.change_state(GameManager.State.SELECTION)

## 3. CLIENTS call this when they finish watching a combat animation.
@rpc("any_peer", "call_remote", "reliable")
func report_animation_done() -> void:
	if not multiplayer.is_server(): 
		return
		
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not server_players.has(sender_id):
		printerr("🚨 [SERVER] Ignored report_animation_done from non-participant peer ", sender_id)
		return

	if not anim_ready_players.has(sender_id):
		anim_ready_players.append(sender_id)
		
	DebugLog.log("Server: Player " + str(sender_id) + " finished watching the clash animation.")

	if anim_ready_players.size() == 2:
		# Cancel the safety timer!
		if _animation_timeout:
			if _animation_timeout.timeout.is_connected(_on_handshake_timeout):
				_animation_timeout.timeout.disconnect(_on_handshake_timeout)
			_animation_timeout = null
			
		anim_ready_players.clear()
		approve_state_advance.rpc()

## 4. THE SERVER tells the clients they can unpause and move to the next phase.
@rpc("authority", "call_local", "reliable")
func approve_state_advance() -> void:
	# Flip the safety flag BEFORE emitting the signal to prevent race conditions
	GameManager._is_sync_approved = true
	GameManager.emit_signal("sync_advance_approved")
	
	
func _on_handshake_timeout() -> void:
	printerr("🚨 [SERVER ALERT] Handshake Timeout! A client hung during loading or animation.")
	# Force the remaining connected player back to the menu
	return_to_lobby.rpc()
	_wipe_server_memory()
#endregion

#region Lobby & Cleanup
# ==========================================
# --- SERVER RESET & LOBBY LOGIC ---
# ==========================================

## A CLIENT calls this from the Game Over screen to ask the Server to reset the room.
@rpc("any_peer", "call_remote", "reliable")
func request_server_reset() -> void:
	if not multiplayer.is_server():
		return

	var sender_id: int = multiplayer.get_remote_sender_id()
	if not server_players.has(sender_id):
		printerr("🚨 [SERVER] Ignored unauthorized reset request from non-participant peer ", sender_id)
		return
		
	DebugLog.log("Server: Match ended normally. Resetting server state and returning players to lobby.")
	return_to_lobby.rpc()
	_wipe_server_memory()

## THE SERVER calls this. The CLIENTS execute it to disconnect safely and load the menu.
@rpc("authority", "call_local", "reliable")
func return_to_lobby() -> void:
	# THE SERVER IGNORES THIS PART: It needs to stay online!
	if multiplayer.is_server():
		return
		
	DebugLog.log("Client: Returning to lobby...")
	
	# 1. Safely cut the connection to the server
	_disconnect_local_peer()
	
	# 2. Reset leftover GameManager states so the next match starts fresh
	GameManager.bump_match_epoch()
	GameManager.state = MatchState.new()
	
	# 3. Return to unified Quick Match (Online 1v1) inside CarouselHub
	pending_online_lobby = true
	if RunManager != null:
		RunManager.return_to_carousel_slide = 1
	get_tree().change_scene_to_file("res://Scenes/CarouselHub.tscn")

# --- HELPER FUNCTIONS ---

#### Safely wipes all server memory tracking variables and resets match guards.
func _wipe_server_memory() -> void:
	# 0. Invalidate any in-flight GameManager reveal/sync coroutines
	GameManager.bump_match_epoch()

	# 1. Clear tracking collections
	server_players.clear()
	server_rooms.clear()
	_room_options.clear()
	_rematch_ready_peers.clear()
	players_ready_for_match.clear()
	anim_ready_players.clear()
	bo3_scores = { 1: 0, 2: 0 }
	
	# 2. Cancel and disconnect any pending handshake timers
	if _loading_timeout and _loading_timeout.timeout.is_connected(_on_handshake_timeout):
		_loading_timeout.timeout.disconnect(_on_handshake_timeout)
	_loading_timeout = null

	if _animation_timeout and _animation_timeout.timeout.is_connected(_on_handshake_timeout):
		_animation_timeout.timeout.disconnect(_on_handshake_timeout)
	_animation_timeout = null

	# 3. Unlock server for the next lobby
	_is_match_active = false
	_server_arena_ready = false
	
	DebugLog.log("Server: Memory wiped and match guards reset. Ready for new match.")

## Safely destroys the local peer connection for a client.
func _disconnect_local_peer() -> void:
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		peer.close()
	multiplayer.multiplayer_peer = null
#endregion

# ==========================================
# --- ANTI-IDLE HEARTBEAT ---
# ==========================================

func _send_heartbeat() -> void:
	# Only clients need to pulse the server to keep the internet tunnel alive
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			network_keep_alive.rpc_id(1)

# We use "unreliable" so it doesn't slow down actual game traffic
@rpc("any_peer", "call_remote", "unreliable")
func network_keep_alive() -> void:
	pass # The server does absolutely nothing. Receiving the packet is enough to reset the idle timer!
#test
