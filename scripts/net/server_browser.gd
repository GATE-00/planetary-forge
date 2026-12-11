class_name ServerBrowser
extends Node
## Open-server discovery.
##  * LAN: hosts broadcast a UDP advertisement on port 42424; clients listen and fill the registry.
##  * Internet: pluggable master-server HTTP directory (`master_server_url`, GET returns a JSON
##    array of server dictionaries; hosts may POST their info to the same URL).
## Registry entries: {name, host, port, players, max_players, planet_radius, version, map_name}.

const DISCOVERY_PORT := 42424
const MAGIC := "PFORGE1"
const ADVERT_INTERVAL := 1.0
const STALE_AFTER_SEC := 6.0

signal servers_changed

var master_server_url := ""
var servers: Dictionary = {}          ## "host:port" -> info (+ "last_seen_ms")
var advertised_info: Dictionary = {}
var advertising := false
var listening := false
var _udp_send: PacketPeerUDP
var _udp_listen: PacketPeerUDP
var _advert_timer := 0.0
var _http: HTTPRequest


# ---- packet format -------------------------------------------------------------

static func serialize_packet(info: Dictionary) -> PackedByteArray:
	var clean := {}
	for k in ["name", "host", "port", "players", "max_players", "planet_radius", "version", "map_name", "planet_seed", "planet_preset"]:
		if info.has(k):
			clean[k] = info[k]
	return (MAGIC + JSON.stringify(clean)).to_utf8_buffer()


## Returns {} when the packet is not a valid Planetary Forge advertisement.
static func parse_packet(bytes: PackedByteArray) -> Dictionary:
	var text := bytes.get_string_from_utf8()
	if not text.begins_with(MAGIC):
		return {}
	var json := JSON.new()
	if json.parse(text.substr(MAGIC.length())) != OK:
		return {}
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY or not data.has("port") or not data.has("name"):
		return {}
	return data


static func server_key(info: Dictionary) -> String:
	return "%s:%d" % [info.get("host", ""), int(info.get("port", 0))]


# ---- registry ------------------------------------------------------------------

func register_server(info: Dictionary, now_ms := -1) -> void:
	var e := info.duplicate()
	e["last_seen_ms"] = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	servers[server_key(e)] = e
	servers_changed.emit()


func prune_stale(max_age_sec := STALE_AFTER_SEC, now_ms := -1) -> int:
	var now := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var removed := 0
	for k in servers.keys():
		if now - int(servers[k].get("last_seen_ms", 0)) > max_age_sec * 1000.0:
			servers.erase(k)
			removed += 1
	if removed > 0:
		servers_changed.emit()
	return removed


## Case-insensitive search over name/map/host; only_open hides full servers.
func search_servers(query := "", only_open := true) -> Array:
	var q := query.strip_edges().to_lower()
	var out: Array = []
	for k in servers:
		var s: Dictionary = servers[k]
		if only_open and int(s.get("players", 0)) >= int(s.get("max_players", 0)):
			continue
		if q != "" and not (str(s.get("name", "")).to_lower().contains(q)
				or str(s.get("map_name", "")).to_lower().contains(q)
				or str(s.get("host", "")).to_lower().contains(q)):
			continue
		out.append(s)
	out.sort_custom(func(a, b): return str(a.get("name", "")) < str(b.get("name", "")))
	return out


# ---- LAN advertise / discover ---------------------------------------------------

func start_advertising(info: Dictionary) -> void:
	advertised_info = info.duplicate()
	if _udp_send == null:
		_udp_send = PacketPeerUDP.new()
		_udp_send.set_broadcast_enabled(true)
		_udp_send.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	advertising = true
	_advert_timer = ADVERT_INTERVAL   # send immediately on next process


func update_advertised(info: Dictionary) -> void:
	advertised_info = info.duplicate()


func stop_advertising() -> void:
	advertising = false
	if _udp_send != null:
		_udp_send.close()
		_udp_send = null


func start_listening() -> Error:
	if listening:
		return OK
	_udp_listen = PacketPeerUDP.new()
	_udp_listen.set_broadcast_enabled(true)
	var err := _udp_listen.bind(DISCOVERY_PORT)
	if err == OK:
		listening = true
	else:
		_udp_listen = null
	return err


func stop_listening() -> void:
	listening = false
	if _udp_listen != null:
		_udp_listen.close()
		_udp_listen = null


func _process(delta: float) -> void:
	if advertising and _udp_send != null:
		_advert_timer += delta
		if _advert_timer >= ADVERT_INTERVAL:
			_advert_timer = 0.0
			_udp_send.put_packet(serialize_packet(advertised_info))
	if listening and _udp_listen != null:
		while _udp_listen.get_available_packet_count() > 0:
			var bytes := _udp_listen.get_packet()
			var ip := _udp_listen.get_packet_ip()
			var info := parse_packet(bytes)
			if not info.is_empty():
				info["host"] = ip
				register_server(info)
		prune_stale()


# ---- master-server hook ----------------------------------------------------------

func refresh_master() -> Error:
	if master_server_url == "":
		return ERR_UNCONFIGURED
	if _http == null:
		_http = HTTPRequest.new()
		add_child(_http)
		_http.request_completed.connect(_on_master_response)
	return _http.request(master_server_url)


func _on_master_response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	ingest_master_json(body.get_string_from_utf8())


func ingest_master_json(text: String) -> int:
	var json := JSON.new()
	var n := 0
	if json.parse(text) != OK:
		return 0
	var data: Variant = json.data
	if typeof(data) == TYPE_ARRAY:
		for item in data:
			if typeof(item) == TYPE_DICTIONARY and item.has("host") and item.has("port"):
				register_server(item)
				n += 1
	return n


func publish_to_master(info: Dictionary) -> Error:
	if master_server_url == "":
		return ERR_UNCONFIGURED
	if _http == null:
		_http = HTTPRequest.new()
		add_child(_http)
		_http.request_completed.connect(_on_master_response)
	return _http.request(master_server_url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(info))
