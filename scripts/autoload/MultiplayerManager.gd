extends Node

## MultiplayerManager: 2-4 Player Simultaneous Seed Race for RECOIL.
## Supports zero-setup LAN / Direct-IP via ENetMultiplayerPeer (up to 4 players)
## AND Internet Room-Code Relay via WebSocketPeer (compatible with server/recoil_relay.py).

signal lobby_updated()
signal match_started(seed_code: String)
signal progress_updated()
signal connection_status(msg: String, is_error: bool)
signal disconnected()

const DEFAULT_PORT: int = 7350
const MAX_PLAYERS: int = 4

var transport_mode: String = "none" # "none", "enet", "relay"
var is_host: bool = false
var room_code: String = ""
var local_id: int = 1
var local_name: String = "Player"
var match_seed: String = ""
var match_active: bool = false
var match_start_msec: int = 0
var players: Dictionary = {} # int -> {"id", "name", "arrows_left", "moves", "finished", "finish_ms"}

var _enet_peer: ENetMultiplayerPeer
var _ws_peer: WebSocketPeer
var _ws_create_room: bool = false
var _ws_joined: bool = false

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_enet_peer_connected)
	multiplayer.peer_disconnected.connect(_on_enet_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_enet_connected_to_server)
	multiplayer.connection_failed.connect(_on_enet_connection_failed)
	multiplayer.server_disconnected.connect(_on_enet_server_disconnected)

func is_in_session() -> bool:
	return transport_mode != "none"

func get_local_lan_ips() -> PackedStringArray:
	var out: PackedStringArray = []
	for addr in IP.get_local_addresses():
		if "." in addr and not addr.begins_with("127.") and not addr.begins_with("169.254."):
			out.append(addr)
	return out

func host_lan(p_name: String, port: int = DEFAULT_PORT) -> int:
	leave_match()
	local_name = p_name.strip_edges() if not p_name.strip_edges().is_empty() else "Host"
	_enet_peer = ENetMultiplayerPeer.new()
	var err: int = _enet_peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		connection_status.emit("Failed to bind port %d (err %d)" % [port, err], true)
		_enet_peer = null
		return err
	multiplayer.multiplayer_peer = _enet_peer
	transport_mode = "enet"
	is_host = true
	local_id = 1
	room_code = "LAN:%d" % port
	players.clear()
	players[1] = _make_player_dict(1, local_name)
	var ips := get_local_lan_ips()
	var ip_hint: String = ips[0] if not ips.is_empty() else "127.0.0.1"
	connection_status.emit("Hosting LAN on %s:%d (1/%d players)" % [ip_hint, port, MAX_PLAYERS], false)
	lobby_updated.emit()
	return OK

func join_lan(ip_addr: String, p_name: String, port: int = DEFAULT_PORT) -> int:
	leave_match()
	var clean_ip: String = ip_addr.strip_edges()
	if clean_ip.is_empty():
		clean_ip = "127.0.0.1"
	local_name = p_name.strip_edges() if not p_name.strip_edges().is_empty() else "Guest"
	_enet_peer = ENetMultiplayerPeer.new()
	var err: int = _enet_peer.create_client(clean_ip, port)
	if err != OK:
		connection_status.emit("Failed to connect to %s:%d" % [clean_ip, port], true)
		_enet_peer = null
		return err
	multiplayer.multiplayer_peer = _enet_peer
	transport_mode = "enet"
	is_host = false
	room_code = clean_ip
	players.clear()
	connection_status.emit("Connecting to %s:%d..." % [clean_ip, port], false)
	return OK

func connect_relay(url: String, code_in: String, create_room: bool, p_name: String) -> int:
	leave_match()
	var clean_url: String = url.strip_edges()
	if clean_url.is_empty():
		connection_status.emit("Enter a WebSocket relay URL first!", true)
		return ERR_INVALID_PARAMETER
	local_name = p_name.strip_edges() if not p_name.strip_edges().is_empty() else ("Host" if create_room else "Player")
	_ws_peer = WebSocketPeer.new()
	var err: int = _ws_peer.connect_to_url(clean_url)
	if err != OK:
		connection_status.emit("Relay connection failed (%d)" % err, true)
		_ws_peer = null
		return err
	transport_mode = "relay"
	is_host = create_room
	_ws_create_room = create_room
	_ws_joined = false
	room_code = code_in.strip_edges().to_upper()
	players.clear()
	connection_status.emit("Connecting to online relay...", false)
	return OK

func leave_match() -> void:
	if _enet_peer != null:
		_enet_peer.close()
		_enet_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	if _ws_peer != null:
		_ws_peer.close()
		_ws_peer = null
	transport_mode = "none"
	is_host = false
	_ws_joined = false
	match_active = false
	match_seed = ""
	room_code = ""
	players.clear()
	disconnected.emit()

func start_match(seed_code: String, initial_arrows: int) -> void:
	if not is_in_session() or not is_host:
		return
	var clean_seed: String = seed_code.strip_edges().to_upper()
	if clean_seed.is_empty():
		clean_seed = LevelBank.generate_random_seed_code("hard")
	if transport_mode == "enet":
		_rpc_start_match.rpc(clean_seed, initial_arrows)
	elif transport_mode == "relay" and _ws_peer != null:
		_ws_send({"type": "start_match", "seed": clean_seed, "arrows": initial_arrows})

func send_progress(arrows_left: int, moves: int, finished: bool) -> void:
	if not is_in_session() or not match_active:
		return
	var elapsed_ms: int = maxi(0, Time.get_ticks_msec() - match_start_msec)
	if transport_mode == "enet":
		_rpc_update_progress.rpc(local_id, arrows_left, moves, finished, elapsed_ms)
	elif transport_mode == "relay" and _ws_peer != null:
		_ws_send({
			"type": "progress",
			"arrows_left": arrows_left,
			"moves": moves,
			"finished": finished,
			"finish_ms": elapsed_ms
		})

func get_ranked_players() -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for pid in players.keys():
		arr.append(players[pid].duplicate(true))
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa: bool = bool(a.get("finished", false))
		var fb: bool = bool(b.get("finished", false))
		if fa != fb:
			return fa
		if fa and fb:
			if int(a["moves"]) != int(b["moves"]):
				return int(a["moves"]) < int(b["moves"])
			return int(a["finish_ms"]) < int(b["finish_ms"])
		if int(a["arrows_left"]) != int(b["arrows_left"]):
			return int(a["arrows_left"]) < int(b["arrows_left"])
		return int(a["moves"]) < int(b["moves"])
	)
	return arr

func _make_player_dict(pid: int, p_name: String) -> Dictionary:
	return {
		"id": pid,
		"name": p_name,
		"arrows_left": 0,
		"moves": 0,
		"finished": false,
		"finish_ms": 0
	}

# === ENET HANDLERS ===

func _on_enet_peer_connected(id: int) -> void:
	if is_host:
		if players.size() >= MAX_PLAYERS:
			return
		# Send existing lobby to newcomer once they register, or broadcast after hello
		connection_status.emit("Player #%d connected!" % id, false)

func _on_enet_peer_disconnected(id: int) -> void:
	players.erase(id)
	lobby_updated.emit()
	progress_updated.emit()
	connection_status.emit("Player #%d left (%d/%d)" % [id, players.size(), MAX_PLAYERS], false)

func _on_enet_connected_to_server() -> void:
	local_id = multiplayer.get_unique_id()
	_rpc_register_player.rpc_id(1, local_id, local_name)
	connection_status.emit("Joined LAN room! Waiting for Host...", false)

func _on_enet_connection_failed() -> void:
	connection_status.emit("Could not reach host IP.", true)
	leave_match()

func _on_enet_server_disconnected() -> void:
	connection_status.emit("Host closed the room.", true)
	leave_match()

@rpc("any_peer", "reliable")
func _rpc_register_player(pid: int, p_name: String) -> void:
	if not is_host:
		return
	players[pid] = _make_player_dict(pid, p_name)
	_rpc_sync_lobby.rpc(players)
	connection_status.emit("%s joined (%d/%d players)" % [p_name, players.size(), MAX_PLAYERS], false)

@rpc("authority", "call_local", "reliable")
func _rpc_sync_lobby(lobby_dict: Dictionary) -> void:
	players = lobby_dict.duplicate(true)
	lobby_updated.emit()

@rpc("authority", "call_local", "reliable")
func _rpc_start_match(seed_code: String, initial_arrows: int) -> void:
	_begin_local_match(seed_code, initial_arrows)

@rpc("any_peer", "call_local", "reliable")
func _rpc_update_progress(pid: int, arrows_left: int, moves: int, finished: bool, elapsed_ms: int) -> void:
	if not players.has(pid):
		players[pid] = _make_player_dict(pid, "P%d" % pid)
	var p: Dictionary = players[pid]
	p["arrows_left"] = arrows_left
	p["moves"] = moves
	p["finished"] = finished
	if finished and int(p.get("finish_ms", 0)) == 0:
		p["finish_ms"] = elapsed_ms
	players[pid] = p
	progress_updated.emit()

func _begin_local_match(seed_code: String, initial_arrows: int) -> void:
	match_seed = seed_code
	match_active = true
	match_start_msec = Time.get_ticks_msec()
	for pid in players.keys():
		players[pid]["arrows_left"] = initial_arrows
		players[pid]["moves"] = 0
		players[pid]["finished"] = false
		players[pid]["finish_ms"] = 0
	match_started.emit(seed_code)
	progress_updated.emit()

# === WEBSOCKET RELAY POLLING ===

func _process(_delta: float) -> void:
	if transport_mode != "relay" or _ws_peer == null:
		return
	_ws_peer.poll()
	var st: int = _ws_peer.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _ws_joined:
			_ws_joined = true
			if _ws_create_room:
				_ws_send({"type": "create", "name": local_name})
			else:
				_ws_send({"type": "join", "room": room_code, "name": local_name})
		while _ws_peer.get_available_packet_count() > 0:
			var raw: String = _ws_peer.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary:
				_handle_ws_msg(parsed)
	elif st == WebSocketPeer.STATE_CLOSED:
		connection_status.emit("Relay disconnected.", true)
		leave_match()

func _ws_send(d: Dictionary) -> void:
	if _ws_peer != null and _ws_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws_peer.send_text(JSON.stringify(d))

func _handle_ws_msg(msg: Dictionary) -> void:
	var kind: String = str(msg.get("type", ""))
	if kind == "error":
		connection_status.emit(str(msg.get("message", "Relay error")), true)
	elif kind == "room_state":
		room_code = str(msg.get("room", room_code))
		local_id = int(msg.get("you", local_id))
		is_host = (int(msg.get("host_id", 1)) == local_id)
		var plist: Array = msg.get("players", [])
		players.clear()
		for item in plist:
			var pid: int = int(item["id"])
			players[pid] = {
				"id": pid,
				"name": str(item.get("name", "Player")),
				"arrows_left": int(item.get("arrows_left", 0)),
				"moves": int(item.get("moves", 0)),
				"finished": bool(item.get("finished", false)),
				"finish_ms": int(item.get("finish_ms", 0))
			}
		connection_status.emit("Room %s (%d/%d players)" % [room_code, players.size(), MAX_PLAYERS], false)
		lobby_updated.emit()
		progress_updated.emit()
	elif kind == "start_match":
		_begin_local_match(str(msg.get("seed", "")), int(msg.get("arrows", 0)))
	elif kind == "progress":
		var pid: int = int(msg.get("id", 0))
		if players.has(pid):
			players[pid]["arrows_left"] = int(msg.get("arrows_left", 0))
			players[pid]["moves"] = int(msg.get("moves", 0))
			players[pid]["finished"] = bool(msg.get("finished", false))
			players[pid]["finish_ms"] = int(msg.get("finish_ms", 0))
			progress_updated.emit()
