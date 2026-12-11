class_name Hud
extends CanvasLayer
## Dark-slate metallic RTS command interface (SC:FA / Planetary Annihilation inspired):
##  * top bar      - stockpiles with live income, power-grid efficiency, unit count, CPU stats,
##                   camera shortcuts and the MULTIPLAYER / SERVERS drawer button
##  * bottom-left  - selected unit/building card (scale, health, adjacency bonuses)
##  * bottom-center- categorized build tabs: BASIC / ADVANCED / LOGISTICS / EXPERIMENTALS
##  * drawer       - host + open-server browser

const B := BuildingBase.BuildingType
const TABS := {
	"BASIC": [
		["Extractor", "build", B.MASS_EXTRACTOR], ["Storage", "build", B.MASS_STORAGE],
		["Power Gen", "build", B.POWER_GENERATOR], ["Fort Wall", "build", B.WALL]],
	"ADVANCED": [
		["Smelter", "build", B.PROCESSOR], ["Factory", "build", B.FACTORY],
		["Point Defense", "build", B.POINT_DEFENSE], ["Shield Gen", "build", B.SHIELD_GENERATOR]],
	"LOGISTICS": [
		["Logistics Link", "link", 0], ["Delete Selected", "delete", 0]],
	"EXPERIMENTALS": [
		["Forge Titan", "unit", "titan"], ["Tank", "unit", "tank"],
		["Infantry Bn", "unit", "infantry"], ["Skirmish Targets", "skirmish", 0]],
}
const TAB_COLORS := {"BASIC": Palette.GREEN, "ADVANCED": Palette.CYAN, "LOGISTICS": Palette.CYAN, "EXPERIMENTALS": Palette.AMBER}

var main: Node
var econ_label: RichTextLabel
var stats_label: Label
var tool_label: Label
var badge: Label
var card_title: Label
var card_sub: Label
var hp_bar: ProgressBar
var shield_bar: ProgressBar
var card_text: RichTextLabel
var build_grid: HBoxContainer
var tab_buttons := {}
var active_tab := "BASIC"
var mp_panel: PanelContainer
var mp_status: Label
var server_list: ItemList
var search_edit: LineEdit
var name_edit: LineEdit
var ip_edit: LineEdit
var port_edit: LineEdit
var _shown_servers: Array = []
var _timer := 0.0
var _rate_timer := 0.0
var _prev_totals := {}
var _rates := {}


# ---- styling ---------------------------------------------------------------------------

static func sb(bg: Color, border: Color = Palette.HUD_BORDER, bw := 1, radius := 3, margin := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	var txt := Color("cfe6f5")
	t.set_color("font_color", "Label", txt)
	t.set_color("default_color", "RichTextLabel", txt)
	t.set_stylebox("panel", "PanelContainer", sb(Color(Palette.HUD_BG, 0.92), Palette.HUD_BORDER, 1, 4, 8))
	t.set_stylebox("normal", "Button", sb(Color("16212e"), Palette.HUD_BORDER))
	t.set_stylebox("hover", "Button", sb(Color("1d2d3f"), Palette.CYAN))
	t.set_stylebox("pressed", "Button", sb(Color("0c3a48"), Palette.CYAN, 2))
	t.set_stylebox("focus", "Button", sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	t.set_color("font_color", "Button", txt)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_stylebox("normal", "LineEdit", sb(Color("0a1018"), Palette.HUD_BORDER))
	t.set_color("font_color", "LineEdit", txt)
	t.set_stylebox("panel", "ItemList", sb(Color("0a1018"), Palette.HUD_BORDER))
	t.set_stylebox("selected", "ItemList", sb(Color("0c3a48"), Palette.CYAN))
	t.set_stylebox("selected_focus", "ItemList", sb(Color("0c3a48"), Palette.CYAN))
	t.set_color("font_color", "ItemList", txt)
	return t


func _bar(fill: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 12)
	b.add_theme_stylebox_override("background", sb(Color("0a1018"), Palette.HUD_BORDER, 1, 2, 0))
	b.add_theme_stylebox_override("fill", sb(fill, fill.darkened(0.3), 0, 2, 0))
	return b


func _btn(parent: Node, text: String, cb: Callable, tooltip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tooltip
	parent.add_child(b)
	return b


func _place(p: Control, l: float, t: float, r: float, b: float, ol: float, ot: float, or_: float, ob: float) -> void:
	p.anchor_left = l
	p.anchor_top = t
	p.anchor_right = r
	p.anchor_bottom = b
	p.offset_left = ol
	p.offset_top = ot
	p.offset_right = or_
	p.offset_bottom = ob


# ---- construction ----------------------------------------------------------------------

func setup(m: Node) -> void:
	main = m
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)
	_build_top(root)
	_build_card(root)
	_build_build_panel(root)
	_build_multiplayer(root)
	_refresh()


func _build_top(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	_place(p, 0, 0, 1, 0, 0, 0, 0, 62)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	p.add_child(vb)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	vb.add_child(row1)
	econ_label = RichTextLabel.new()
	econ_label.bbcode_enabled = true
	econ_label.fit_content = true
	econ_label.scroll_active = false
	econ_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	econ_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(econ_label)
	var cams := ["1 Infantry", "2 Tank", "3 Base", "4 Titan", "5 Orbit"]
	for i in cams.size():
		_btn(row1, cams[i], func(): main.focus_preset(i + 1), "Camera focus (hotkey %d)" % (i + 1))
	var mp := _btn(row1, "MULTIPLAYER / SERVERS", func(): mp_panel.visible = not mp_panel.visible, "Host a server or browse open servers")
	mp.add_theme_color_override("font_color", Palette.AMBER)
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	stats_label = Label.new()
	stats_label.add_theme_color_override("font_color", Color("8fb3cc"))
	row2.add_child(stats_label)
	tool_label = Label.new()
	tool_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_label.add_theme_color_override("font_color", Palette.AMBER)
	row2.add_child(tool_label)
	badge = Label.new()
	badge.text = "STRATEGIC CRT MODE (3D CULLED)"
	badge.add_theme_color_override("font_color", Palette.GREEN)
	badge.visible = false
	row2.add_child(badge)


func _build_card(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	_place(p, 0, 1, 0, 1, 10, -236, 400, -10)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	p.add_child(vb)
	card_title = Label.new()
	card_title.add_theme_font_size_override("font_size", 18)
	vb.add_child(card_title)
	card_sub = Label.new()
	card_sub.add_theme_color_override("font_color", Color("8fb3cc"))
	vb.add_child(card_sub)
	hp_bar = _bar(Palette.GREEN)
	vb.add_child(hp_bar)
	shield_bar = _bar(Palette.CYAN)
	vb.add_child(shield_bar)
	card_text = RichTextLabel.new()
	card_text.bbcode_enabled = true
	card_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(card_text)


func _build_build_panel(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	_place(p, 0.5, 1, 0.5, 1, -250, -126, 330, -10)
	var vb := VBoxContainer.new()
	p.add_child(vb)
	var tabs := HBoxContainer.new()
	vb.add_child(tabs)
	for t in TABS:
		var b := _btn(tabs, t, func(): _select_tab(t))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_buttons[t] = b
	build_grid = HBoxContainer.new()
	build_grid.add_theme_constant_override("separation", 6)
	vb.add_child(build_grid)
	var hint := Label.new()
	hint.text = "RMB orbit | WASD pan | Wheel zoom | LMB select/place | Ctrl+LMB move | Esc cancel"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("6f8aa0"))
	vb.add_child(hint)
	_select_tab("BASIC")


func _select_tab(t: String) -> void:
	active_tab = t
	for k in tab_buttons:
		tab_buttons[k].set_pressed_no_signal(k == t)
		tab_buttons[k].add_theme_color_override("font_color", TAB_COLORS[k] if k == t else Color("8fb3cc"))
	for c in build_grid.get_children():
		c.queue_free()
	for item in TABS[t]:
		var b := _btn(build_grid, item[0], func(): _activate(item))
		b.custom_minimum_size = Vector2(110, 54)
		b.add_theme_stylebox_override("normal", sb(Color("16212e"), TAB_COLORS[t].darkened(0.35), 2))
	_refresh()


func _activate(item: Array) -> void:
	match item[1]:
		"build": main.begin_placing(item[2])
		"unit": main.begin_placing_unit(item[2])
		"link": main.begin_link_mode()
		"delete": main.delete_selected()
		"skirmish": main.request_command({"type": "skirmish"})


func _build_multiplayer(root: Control) -> void:
	mp_panel = PanelContainer.new()
	root.add_child(mp_panel)
	_place(mp_panel, 1, 0, 1, 0, -400, 70, -10, 470)
	mp_panel.visible = false
	var vb := VBoxContainer.new()
	mp_panel.add_child(vb)
	var title := Label.new()
	title.text = "MULTIPLAYER / SERVERS"
	title.add_theme_color_override("font_color", Palette.AMBER)
	vb.add_child(title)
	name_edit = LineEdit.new()
	name_edit.text = "Forge Open Server"
	name_edit.placeholder_text = "Server name"
	vb.add_child(name_edit)
	_btn(vb, "Host Open Server", _on_host)
	_btn(vb, "Stop Hosting / Disconnect", func(): main.network.disconnect_session(); mp_status.text = "Disconnected.")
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


# ---- multiplayer callbacks -----------------------------------------------------------------

func _port() -> int:
	return int(port_edit.text) if port_edit.text.is_valid_int() else NetworkManager.DEFAULT_PORT


func _on_host() -> void:
	var err: Error = main.network.host_server(_port(), name_edit.text, 8)
	if err == OK:
		mp_status.text = "Hosting '%s' on UDP %d (LAN advert :%d)" % [name_edit.text, _port(), ServerBrowser.DISCOVERY_PORT]
	else:
		mp_status.text = "Host failed: %s" % error_string(err)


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


# ---- live updates ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_timer += delta
	_rate_timer += delta
	if _rate_timer >= 1.0:
		_update_rates(_rate_timer)
		_rate_timer = 0.0
	if _timer >= 0.2:
		_timer = 0.0
		_refresh()


func _update_rates(dt: float) -> void:
	var t: Dictionary = main.manager.totals()
	for k in [ResourceTypes.Kind.RAW_ORE, ResourceTypes.Kind.REFINED_MASS, ResourceTypes.Kind.COMPONENTS]:
		if _prev_totals.has(k):
			var r: float = (t[k] - _prev_totals[k]) / dt
			_rates[k] = lerpf(_rates.get(k, r), r, 0.5)
		_prev_totals[k] = t[k]


func _rate_text(k: int) -> String:
	var r: float = _rates.get(k, 0.0)
	var col := "#46e07a" if r >= 0.0 else "#ff5a4a"
	return "[color=%s](%+.1f/s)[/color]" % [col, r]


func _refresh() -> void:
	if main == null:
		return
	var m = main.manager
	var t: Dictionary = m.totals()
	var eff: float = m.energy_satisfaction * 100.0
	var eff_col := "#46e07a" if eff >= 99.0 else ("#ffb830" if eff >= 60.0 else "#ff5a4a")
	econ_label.text = "[color=#ffb830]ORE[/color] %d %s   [color=#38d9ff]MASS[/color] %d %s   [color=#ffe066]COMP[/color] %d %s   [color=#ffe066]POWER[/color] %d/%d  [color=%s]GRID %d%%[/color]" % [
		t[ResourceTypes.Kind.RAW_ORE], _rate_text(ResourceTypes.Kind.RAW_ORE),
		t[ResourceTypes.Kind.REFINED_MASS], _rate_text(ResourceTypes.Kind.REFINED_MASS),
		t[ResourceTypes.Kind.COMPONENTS], _rate_text(ResourceTypes.Kind.COMPONENTS),
		m.energy_demand, m.energy_supply, eff_col, eff]
	var s: SimScheduler = m.scheduler
	var unit_count := 0
	for u in main.mobile_units:
		if is_instance_valid(u) and u.team == 0:
			unit_count += 1
	stats_label.text = "UNITS %d  STRUCTURES %d  |  CPU CORES %d  PARALLEL %.2f ms  JOBS %d  |  FPS %d" % [
		unit_count, m.buildings.size(), s.core_count, s.last_parallel_ms, s.total_jobs_run, Engine.get_frames_per_second()]
	badge.visible = main.strategic_mode
	if main.placing_unit != "":
		tool_label.text = "Placing unit: %s (click planet, Esc cancels)" % main.placing_unit
	elif main.placing_type >= 0:
		tool_label.text = "Placing: %s (click planet, Esc cancels)" % BuildingBase.TYPE_NAMES[main.placing_type]
	elif main.link_mode:
		tool_label.text = "Link: click source building" if main.link_source == null else "Link: click target building"
	else:
		tool_label.text = ""
	_refresh_card()
	if main.browser.listening:
		_refresh_server_list()


func _refresh_card() -> void:
	var sel: Node = main.selected
	if sel == null or not is_instance_valid(sel) or not (sel is UnitBase):
		card_title.text = "NO SELECTION"
		card_sub.text = "Click a unit or structure"
		hp_bar.visible = false
		shield_bar.visible = false
		card_text.text = "[color=#6f8aa0]Adjacency bonuses, scale and health appear here.[/color]"
		return
	var u: UnitBase = sel
	card_title.text = u.display_name.to_upper()
	card_title.add_theme_color_override("font_color", Palette.CYAN if u.team == 0 else Palette.RED)
	card_sub.text = "%s  |  Scale %.1f m" % [u.tier_name(), u.scale_meters]
	hp_bar.visible = true
	hp_bar.max_value = u.max_hp
	hp_bar.value = u.hp
	shield_bar.visible = u.max_shield > 0.0
	shield_bar.max_value = maxf(1.0, u.max_shield)
	shield_bar.value = u.shield
	var lines: Array[String] = u.info_lines()
	var out: Array[String] = ["HP %d / %d   Armor %d" % [roundi(u.hp), roundi(u.max_hp), roundi(u.armor)]]
	var in_adj := false
	for i in range(3, lines.size()):
		var ln := lines[i]
		if ln.begins_with("Adjacency bonuses"):
			in_adj = true
			out.append("[color=#ffb830]ADJACENCY BONUSES[/color]")
		elif in_adj:
			out.append("[color=#46e07a]%s[/color]" % ln.replace("[", "(").replace("]", ")"))
		else:
			out.append(ln.replace("[", "(").replace("]", ")"))
	card_text.text = "\n".join(out)
