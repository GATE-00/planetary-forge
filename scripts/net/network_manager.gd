class_name NetworkManager
extends Node
## Host-authoritative networking over ENet (listen-server or dedicated-server ready).
##
## All gameplay input is a *command* Dictionary. Clients send commands to the host; the host
## validates them and broadcasts the accepted command to every peer (including itself), where
## the game applies it via `command_applied`. Rendering never talks to the network directly.

const VERSION := "0.1.0"
const DEFAULT_PORT := 42500
const SERVER_ID := 1

signal command_applied(cmd: Dictionary, sender_id: int)
signal session_started(is_host: bool)
signal session_ended
signal player_count_changed(count: int)
signal connection_failed

var server_name := "Planetary Forge Server"
var map_name := "Prototype Planet"
var planet_radius := 1828.18
## Every peer regenerates the identical planet from these two ints (no terrain on the wire).
var planet_seed := 1337
var planet_preset := 0
var port := DEFAULT_PORT
var max_players := 8
var is_host := false
var active := false
var dedicated := false
var browser: ServerBrowser
var command_validator: Callable = Callable()   ## optional (cmd, sender_id) -> bool
var accepted_commands := 0
var rejected_commands := 0
var _peer: ENetMultiplayerPeer


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_changed)
	multiplayer.peer_disconnected.connect(_on_peer_changed)
	multiplayer.connected_to_server.connect(func(): session_started.emit(false))
	multiplayer.connection_failed.connect(func():
		active = false
		connection_failed.emit())
	multiplayer.server_disconnected.connect(disconnect_session)


func host_server(p: int = DEFAULT_PORT, s_name := "", max_p := 8, is_dedicated := false) -> Error:
	if active:
		disconnect_session()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(p, max_p)
	if err != OK:
		_peer = null
		return err
	port = p
	max_players = max_p
	if s_name != "":
		server_name = s_name
	dedicated = is_dedicated
	multiplayer.multiplayer_peer = _peer
	is_host = true
	active = true
	if browser != null:
		browser.start_advertising(get_server_info())
	session_started.emit(true)
	player_count_changed.emit(player_count())
	return OK


func join_server(address: String, p: int = DEFAULT_PORT) -> Error:
	if active:
		disconnect_session()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(address, p)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	is_host = false
	active = true
	return OK


func disconnect_session() -> void:
	if browser != null:
		browser.stop_advertising()
	if _peer != null:
		_peer.close()
	_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	var was := active
	active = false
	is_host = false
	if was:
		session_ended.emit()


func player_count() -> int:
	if not active or _peer == null:
		return 0
	# Dedicated servers do not count the host as a player.
	return multiplayer.get_peers().size() + (0 if dedicated else 1)


func get_server_info(host_address := "") -> Dictionary:
	return {"name": server_name, "host": host_address, "port": port, "players": player_count(),
			"max_players": max_players, "planet_radius": planet_radius, "version": VERSION,
			"map_name": map_name, "planet_seed": planet_seed, "planet_preset": planet_preset}


# ---- commands ---------------------------------------------------------------------
## Example commands:
##   {"type": "build", "building": BuildingBase.BuildingType.MASS_STORAGE, "pos": Vector3}
##   {"type": "order", "unit_path": NodePath, "target": Vector3}

func send_command(cmd: Dictionary) -> void:
	if not active:
		_host_process(cmd, SERVER_ID)         # offline/single-player: act as our own host
	elif is_host:
		_host_process(cmd, SERVER_ID)
	else:
		_rpc_submit.rpc_id(SERVER_ID, cmd)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit(cmd: Dictionary) -> void:
	if not is_host:
		return
	_host_process(cmd, multiplayer.get_remote_sender_id())


func _host_process(cmd: Dictionary, sender: int) -> void:
	if not _validate(cmd, sender):
		rejected_commands += 1
		return
	accepted_commands += 1
	if active and is_host:
		_rpc_apply.rpc(cmd, sender)   # to remote peers
	command_applied.emit(cmd, sender)  # host applies locally


@rpc("authority", "call_remote", "reliable")
func _rpc_apply(cmd: Dictionary, sender: int) -> void:
	command_applied.emit(cmd, sender)


func _validate(cmd: Dictionary, sender: int) -> bool:
	if not cmd.has("type"):
		return false
	if command_validator.is_valid():
		return command_validator.call(cmd, sender)
	return true


func _on_peer_changed(_id: int) -> void:
	player_count_changed.emit(player_count())
	if browser != null and is_host:
		browser.update_advertised(get_server_info())
