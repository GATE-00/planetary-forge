class_name Hud
extends CanvasLayer
## Code-built HUD: resource/CPU bar, build toolbar, inspector, camera buttons and the
## multiplayer / server-browser drawer.

const B := BuildingBase.BuildingType
const BUILD_BUTTONS := [
	["Extractor", B.MASS_EXTRACTOR], ["Storage", B.MASS_STORAGE], ["Power", B.POWER_GENERATOR],
	["Smelter", B.PROCESSOR], ["Factory", B.FACTORY], ["Turret", B.POINT_DEFENSE],
	["Shield", B.SHIELD_GENERATOR], ["Wall", B.WALL],
]

var main: Node
var stats_label: Label
var resource_label: Label
var tool_label: Label
var inspector: RichTextLabel
var mp_panel: PanelContainer
var mp_status: Label
var server_list: ItemList
var search_edit: LineEdit
var name_edit: LineEdit
var ip_edit: LineEdit
var port_edit: LineEdit
var _shown_servers: Array = []
var _timer := 0.0


func setup(m: Node) -> void:
	main = m
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top(root)
	_build_bottom(root)
	_build_inspector(root)
	_build_multiplayer(root)
	_refresh()


func _panel(parent: Control, preset: int) -> PanelContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	p.set_anchors_and_offsets_preset(preset)
	return p


func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b


func _build_top(root: Control) -> void:
	var p := _panel(root, Control.PRESET_TOP_WIDE)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 40)
	p.add_child(hb)
	resource_label = Label.new()
	hb.add_child(resource_label)
	stats_label = Label.new()
	hb.add_child(stats_label)
	tool_label = Label.new()
	tool_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(tool_label)


func _build_bottom(root: Control) -> void:
	var p := _panel(root, Control.PRESET_BOTTOM_WIDE)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var vb := VBoxContainer.new()
	p.add_child(vb)
	var row1 := HBoxContainer.new()
	vb.add_child(row1)
	var l := Label.new()
	l.text = "Build: "
	row1.add_child(l)
	for e in BUILD_BUTTONS:
		_btn(row1, e[0], func(): main.begin_placing(e[1]))
	_btn(row1, "Logistics Link", func(): main.begin_link_mode())
	_btn(row1, "Delete (Del)", func(): main.delete_selected())
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	var l2 := Label.new()
	l2.text = "Camera: "
	row2.add_child(l2)
	var names := ["1 Infantry", "2 Tank", "3 Base", "4 Titan", "5 Orbit"]
	for i in names.size():
		_btn(row2, names[i], func(): main.focus_preset(i + 1))
	_btn(row2, "Spawn Skirmish Targets", func(): main.request_command({"type": "skirmish"}))
	_btn(row2, "Multiplayer", func(): mp_panel.visible = not mp_panel.visible)
	var hint := Label.new()
	hint.text = "   RMB drag: orbit | WASD: pan | Wheel: zoom | LMB: select/place | Ctrl+LMB: move order | Esc: cancel"
	row2.add_child(hint)


func _build_inspector(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	p.position = Vector2(-340, 48)
	p.custom_minimum_size = Vector2(330, 260)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	inspector = RichTextLabel.new()
	inspector.fit_content = false
	inspector.scroll_active = true
	inspector.custom_minimum_size = Vector2(320, 250)
	inspector.bbcode_enabled = false
	p.add_child(inspector)


func _build_multiplayer(root: Control) -> void:
	mp_panel = PanelContainer.new()
	root.add_child(mp_panel)
	mp_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mp_panel.position = Vector2(10, 52)
	mp_panel.custom_minimum_size = Vector2(380, 380)
	mp_panel.visible = false
	var vb := VBoxContainer.new()
	mp_panel.add_child(vb)
	var title := Label.new()
	title.text = "Multiplayer / Server Browser"
	vb.add_child(title)
	name_edit = LineEdit.new()
	name_edit.text = "Forge Open Server"
	name_edit.placeholder_text = "Server name"
	vb.add_child(name_edit)
	_btn(vb, "Host Open Server", _on_host)
	_btn(vb, "Stop Hosting / Disconnect", func(): main.network.disconnect_session(); _refresh_mp())
	search_edit = LineEdit.new()
	search_edit.placeholder_text = "Search open servers..."
	search_edit.text_changed.connect(func(_t): _refresh_server_list())
	vb.add_child(search_edit)
	_btn(vb, "Refresh / Search Open Servers", _on_refresh)
	server_list = ItemList.new()
	server_list.custom_minimum_size = Vector2(360, 130)
	vb.add_child(server_list)
	_btn(vb, "Join Selected", _on_join_selected)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Direct IP"
	ip_edit.text = "127.0.0.1"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ip_edit)
	port_edit = LineEdit.new()
	port_edit.text = str(NetworkManager.DEFAULT_PORT)
	port_edit.custom_minimum_size = Vector2(70, 0)
	hb.add_child(port_edit)
	_btn(hb, "Join IP", _on_join_ip)
	mp_status = Label.new()
	mp_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(mp_status)


func _port() -> int:
	return int(port_edit.text) if port_edit.text.is_valid_int() else NetworkManager.DEFAULT_PORT


func _on_host() -> void:
	var err: Error = main.network.host_server(_port(), name_edit.text, 8)
	mp_status.text = "Hosting '%s' on UDP %d (advertising on LAN :%d)" % [name_edit.text, _port(), ServerBrowser.DISCOVERY_PORT] if err == OK else "Host failed: %s" % error_string(err)
	_refresh_mp()


func _on_refresh() -> void:
	var err: Error = main.browser.start_listening()
	if main.browser.master_server_url != "":
		main.browser.refresh_master()
	mp_status.text = "Listening for LAN servers..." if err == OK else "LAN listen failed: %s" % error_string(err)
	_refresh_server_list()


func _on_join_selected() -> void:
	var sel := server_list.get_selected_items()
	if sel.is_empty() or sel[0] >= _shown_servers.size():
		mp_status.text = "Select a server first."
		return
	var s: Dictionary = _shown_servers[sel[0]]
	var err: Error = main.network.join_server(str(s.host), int(s.port))
	mp_status.text = "Joining %s ..." % s.name if err == OK else "Join failed: %s" % error_string(err)


func _on_join_ip() -> void:
	var err: Error = main.network.join_server(ip_edit.text, _port())
	mp_status.text = "Joining %s:%d ..." % [ip_edit.text, _port()] if err == OK else "Join failed: %s" % error_string(err)


func _refresh_server_list() -> void:
	server_list.clear()
	_shown_servers = main.browser.search_servers(search_edit.text, true)
	for s in _shown_servers:
		server_list.add_item("%s  %s:%d  %d/%d  %s" % [s.name, s.host, int(s.port), int(s.players), int(s.max_players), s.get("map_name", "")])


func _refresh_mp() -> void:
	var n: NetworkManager = main.network
	if n.active:
		mp_status.text += "\nSession: %s, players %d/%d" % ["HOST" if n.is_host else "CLIENT", n.player_count(), n.max_players]


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.25:
		_timer = 0.0
		_refresh()


func _refresh() -> void:
	if main == null:
		return
	var t: Dictionary = main.manager.totals()
	resource_label.text = "Ore %d | Mass %d | Components %d | Energy %d/%d" % [
		t[ResourceTypes.Kind.RAW_ORE], t[ResourceTypes.Kind.REFINED_MASS], t[ResourceTypes.Kind.COMPONENTS],
		main.manager.energy_demand, main.manager.energy_supply]
	var s: SimScheduler = main.manager.scheduler
	stats_label.text = "CPU cores: %d | Parallel: %.2f ms | Jobs: %d | FPS: %d" % [
		s.core_count, s.last_parallel_ms, s.total_jobs_run, Engine.get_frames_per_second()]
	if main.placing_type >= 0:
		tool_label.text = "Placing: %s (click planet, Esc cancels)" % BuildingBase.TYPE_NAMES[main.placing_type]
	elif main.link_mode:
		tool_label.text = "Link: click source then target building" if main.link_source == null else "Link: click target building"
	else:
		tool_label.text = ""
	var sel: Node = main.selected
	if sel != null and is_instance_valid(sel) and sel is UnitBase:
		inspector.text = "\n".join(sel.info_lines())
	else:
		inspector.text = "Nothing selected.\nClick a unit or building to inspect its scale and adjacency bonuses."
	if main.browser.listening:
		_refresh_server_list()
