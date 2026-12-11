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
		["Smelter", "build", B.PROCESSOR], ["Fabricator", "build", B.FABRICATOR], ["Monolith", "build", B.MONOLITH],
		["Point Defense", "build", B.POINT_DEFENSE], ["Shield Gen", "build", B.SHIELD_GENERATOR]],
	"PRODUCTION": [
		["Barracks", "factory", 0], ["Vehicle Fac.", "factory", 1], ["Airfield", "factory", 2],
		["Shipyard", "factory", 3], ["Logi Depot", "factory", 4]],
	"LOGISTICS": [
		["Lay Rail (Ore)", "rail", 0], ["Upgrade Extr.", "upgrade", 0], ["Delete Selected", "delete", 0]],
	"UNITS": [
		["Infantry Bn", "unit", "infantry"], ["Tank", "unit", "tank"], ["Spider Bot", "unit", "spider"],
		["VTOL Gunship", "unit", "air"], ["Frigate", "unit", "naval"]],
	"EXPERIMENTALS": [
		["Forge Titan", "unit", "titan"], ["Skirmish Targets", "skirmish", 0]],
}
const TAB_COLORS := {"BASIC": Palette.GREEN, "ADVANCED": Palette.CYAN, "LOGISTICS": Palette.CYAN, "PRODUCTION": Palette.AMBER, "UNITS": Palette.GREEN, "EXPERIMENTALS": Palette.AMBER}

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
var build_grid: Container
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
var world_label: RichTextLabel
var faction_panel: PanelContainer
var faction_text: RichTextLabel
var faction_buttons: Array[Button] = []
var shown_faction := 0
var filter_factory := -1                 ## FACTIONS drawer filter: factory role (-1 = all buildings)
var filter_tier := 0                     ## FACTIONS drawer filter: tier 1-5 (0 = all tiers)
var factory_type_opt: OptionButton
var factory_tier_opt: OptionButton
var factory_panel: PanelContainer
var factory_title: Label
var factory_sub: Label
var factory_upgrade_btn: Button
## Ironclad Logistics Station: train bay / car upgrades (instead of a train build button).
var station_box: VBoxContainer
var train_bays_label: Label
var train_bay_btn: Button
var train_cars_label: Label
var train_car_btn: Button
var factory_list: ItemList
var factory_list_ids: Array[String] = []     ## ItemList index -> unit id ("" for tier headers)
var _factory_sig := ""
var bottom_bar: HBoxContainer          ## card | build bar | command panel, laid out side by side (no overlap at 1280x720)
var menu_button: Button
var gameplay_panels: Array[Control] = []   ## hidden while the Start Menu is up
var menu_mode := false
var _root: Control
var command_panel: PanelContainer
var command_label: Label
var order_buttons := {}                ## "attack_move" / "patrol" / "stop" -> Button
var range_buttons := {}                ## "attack" / "sensor" / "shield" / "all" -> Button
const HOTKEY_HINT := "WASD/Arrows pan | Q/E rotate | Wheel zoom | RMB-drag orbit | LMB select, drag box, Shift add, dbl-click type | RMB move / attack | A Attack-Move | P Patrol | G Assist | T Stance | X Stop | F1-F4 ranges | Esc menu"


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
	_root = root
	_build_top(root)
	bottom_bar = HBoxContainer.new()
	bottom_bar.name = "BottomBar"
	bottom_bar.add_theme_constant_override("separation", 10)
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_bar)
	_place(bottom_bar, 0, 1, 1, 1, 10, -236, -10, -10)
	gameplay_panels.append(bottom_bar)
	_build_card(bottom_bar)
	_build_factory_panel(root)
	_build_build_panel(bottom_bar)
	_build_command_panel(bottom_bar)
	_build_multiplayer(root)
	_build_world(root)
	_build_factions(root)
	_dock_drawers()
	_refresh()


## Gameplay HUD (top bar, selection card, build bar, command panel, world readout) on / off.
## The multiplayer + faction drawers are separate: the Start Menu reuses them.
func set_gameplay_visible(v: bool) -> void:
	for p in gameplay_panels:
		p.visible = v
	if not v:
		factory_panel.visible = false


func on_world_built() -> void:
	set_gameplay_visible(true)
	_factory_sig = ""
	_prev_totals = {}
	_rates = {}
	_refresh()


func on_world_torn_down() -> void:
	set_gameplay_visible(false)
	factory_panel.visible = false


## Start Menu mode: drawers dock beside the menu column instead of under the in-game top bar.
func set_menu_mode(on: bool) -> void:
	menu_mode = on
	_dock_drawers()


func _dock_drawers() -> void:
	if menu_mode:
		_place(faction_panel, 0, 0, 0, 1, 540, 70, 1140, -50)
		_place(mp_panel, 0, 0, 0, 0, 540, 70, 950, 500)
	else:
		_place(faction_panel, 0, 0, 0, 1, 10, 168, 520, -150)
		_place(mp_panel, 1, 0, 1, 0, -400, 70, -10, 470)


func _build_top(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	gameplay_panels.append(p)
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
	econ_label.clip_contents = true
	econ_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(econ_label)
	var fb := _btn(row1, "FACTIONS", func(): faction_panel.visible = not faction_panel.visible, "Inspect the 4 factions and pick yours")
	fb.add_theme_color_override("font_color", Palette.GREEN)
	var mp := _btn(row1, "MULTIPLAYER", func(): mp_panel.visible = not mp_panel.visible, "Host a server or browse open servers")
	mp.add_theme_color_override("font_color", Palette.AMBER)
	menu_button = _btn(row1, "MENU [Esc]", func(): main.flow.toggle_pause(), "Pause menu (Esc)")
	menu_button.add_theme_font_size_override("font_size", 12)
	menu_button.add_theme_color_override("font_color", Color("8fb3cc"))
	menu_button.add_theme_color_override("font_hover_color", Color.WHITE)
	menu_button.add_theme_stylebox_override("normal", sb(Color("101a25"), Color("2f4a62"), 1, 12, 5))
	menu_button.add_theme_stylebox_override("hover", sb(Color("1d2d3f"), Palette.CYAN, 1, 12, 5))
	menu_button.add_theme_stylebox_override("pressed", sb(Color("0c3a48"), Palette.CYAN, 2, 12, 5))
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	stats_label = Label.new()
	stats_label.add_theme_color_override("font_color", Color("8fb3cc"))
	row2.add_child(stats_label)
	tool_label = Label.new()
	tool_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_label.add_theme_color_override("font_color", Palette.AMBER)
	tool_label.clip_text = true
	row2.add_child(tool_label)
	badge = Label.new()
	badge.text = "STRATEGIC CRT MODE (3D CULLED)"
	badge.add_theme_color_override("font_color", Palette.GREEN)
	badge.visible = false
	row2.add_child(badge)
	# camera shortcuts: compact pills on the second row so the top bar fits 1280 px
	var cams := ["1 Inf", "2 Tank", "3 Base", "4 Titan", "5 Orbit", "6 Ridge"]
	row2.add_theme_constant_override("separation", 4)
	for i in cams.size():
		var cb := _btn(row2, cams[i], func(): main.focus_preset(i + 1), "Camera focus (hotkey %d)" % (i + 1))
		cb.add_theme_font_size_override("font_size", 12)
		cb.add_theme_stylebox_override("normal", sb(Color("16212e"), Palette.HUD_BORDER, 1, 3, 2))
		cb.add_theme_stylebox_override("hover", sb(Color("1d2d3f"), Palette.CYAN, 1, 3, 2))
		cb.add_theme_stylebox_override("pressed", sb(Color("0c3a48"), Palette.CYAN, 2, 3, 2))


func _build_card(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	p.custom_minimum_size = Vector2(300, 0)
	p.size_flags_vertical = Control.SIZE_FILL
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


## Selected production building: role, "Tier X / 5", Upgrade button and its cumulative buildable units.
func _build_factory_panel(root: Control) -> void:
	factory_panel = PanelContainer.new()
	root.add_child(factory_panel)
	_place(factory_panel, 0, 1, 0, 1, 10, -566, 310, -246)
	factory_panel.visible = false
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	factory_panel.add_child(vb)
	factory_title = Label.new()
	factory_title.add_theme_font_size_override("font_size", 15)
	factory_title.add_theme_color_override("font_color", Palette.AMBER)
	vb.add_child(factory_title)
	factory_sub = Label.new()
	factory_sub.add_theme_font_size_override("font_size", 11)
	factory_sub.add_theme_color_override("font_color", Color("8fb3cc"))
	vb.add_child(factory_sub)
	factory_upgrade_btn = _btn(vb, "Upgrade", _on_factory_upgrade, "Upgrade this building in place: keeps every lower-tier unit")
	station_box = VBoxContainer.new()
	station_box.visible = false
	vb.add_child(station_box)
	train_bays_label = Label.new()
	train_bays_label.add_theme_font_size_override("font_size", 12)
	train_bays_label.add_theme_color_override("font_color", Palette.AMBER)
	station_box.add_child(train_bays_label)
	train_bay_btn = _btn(station_box, "+ Add Train Bay", func(): _station_cmd("train_bay"), "Adds a bay: exactly 1 more station-owned train")
	train_cars_label = Label.new()
	train_cars_label.add_theme_font_size_override("font_size", 12)
	train_cars_label.add_theme_color_override("font_color", Palette.CYAN)
	station_box.add_child(train_cars_label)
	train_car_btn = _btn(station_box, "+ Add Train Car", func(): _station_cmd("train_car"), "Adds a freight car to every train (cargo scales per car)")
	factory_list = ItemList.new()
	factory_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	factory_list.add_theme_font_size_override("font_size", 11)
	factory_list.item_selected.connect(_on_factory_unit_selected)
	vb.add_child(factory_list)


func _selected_factory() -> FactoryBuilding:
	var sel: Node = main.selected if main != null else null
	if sel != null and is_instance_valid(sel) and sel is FactoryBuilding:
		return sel
	return null


func _station_cmd(kind: String) -> void:
	var f := _selected_factory()
	if f != null and f.has_meta("net_id"):
		main.request_command({"type": kind, "id": int(f.get_meta("net_id"))})


func _refresh_station(f: FactoryBuilding) -> void:
	station_box.visible = f.is_rail_station()
	if not station_box.visible:
		return
	train_bays_label.text = "Train Bays: %d / %d (1 train/bay)   trains %d" % [f.train_bays, f.max_train_bays, f.active_trains.size()]
	train_bay_btn.text = "+ Add Train Bay  (%d metal)" % roundi(FactoryBuilding.BAY_COST_METAL) if f.train_bays < f.max_train_bays else "Train bays maxed"
	train_bay_btn.disabled = f.train_bays >= f.max_train_bays
	train_cars_label.text = "Train Cars: %d / %d   cargo %d per train" % [f.train_cars, f.max_train_cars, roundi(f.train_capacity())]
	train_car_btn.text = "+ Add Train Car  (%d metal)" % roundi(FactoryBuilding.CAR_COST_METAL) if f.train_cars < f.max_train_cars else "Train cars maxed"
	train_car_btn.disabled = f.train_cars >= f.max_train_cars


func _on_factory_upgrade() -> void:
	var f := _selected_factory()
	if f != null and f.has_meta("net_id"):
		main.request_command({"type": "upgrade", "id": int(f.get_meta("net_id"))})


func _on_factory_unit_selected(idx: int) -> void:
	var f := _selected_factory()
	if f != null and idx < factory_list_ids.size() and factory_list_ids[idx] != "":
		main.request_command({"type": "produce", "id": int(f.get_meta("net_id")), "unit": factory_list_ids[idx]})
	factory_list.deselect_all()


## One-line item text for a roster unit: name, role tag and special notes ([Stationary Shield], ...).
static func unit_line(d: Dictionary) -> String:
	var tags := FactionTypes.special_tags(d)
	return "%s  <%s>%s" % [d.name, d.role, " " + tags if tags != "" else ""]


func _refresh_factory_panel() -> void:
	var f := _selected_factory()
	factory_panel.visible = f != null
	if f == null:
		return
	_refresh_station(f)
	var sig := "%d|%d|%d|%d|%s|%d|%.0f" % [f.get_instance_id(), f.tech_tier, f.factory_role, f.faction_id, str(f.upgrading), f.queue.size(), f.upgrade_progress]
	var cost := f.next_upgrade_cost()
	factory_title.text = "%s  -  Tier %d / %d" % [FactoryBuilding.ROLE_NAMES[f.factory_role].to_upper(), f.tech_tier, f.max_tier]
	factory_sub.text = "%s | %d buildable (T1-T%d), %d locked | queue %d" % [f.faction_name(),
			f.get_available_units().size(), f.tech_tier, f.get_locked_units().size(), f.queue.size()]
	if f.tech_tier >= f.max_tier:
		factory_upgrade_btn.text = "Max tier reached (Tier %d)" % f.max_tier
		factory_upgrade_btn.disabled = true
	elif f.upgrading:
		factory_upgrade_btn.text = "Upgrading to Tier %d ... %d%%" % [f.upgrade_target,
				roundi(100.0 * f.upgrade_progress / FactoryBuilding.UPGRADE_COSTS[f.upgrade_target].time)]
		factory_upgrade_btn.disabled = true
	else:
		factory_upgrade_btn.text = "%s Tier %d  (%d metal, %d alloy, %d energy)" % ["Saving for" if f.upgrade_pending else "Upgrade to",
				f.tech_tier + 1, cost.metal, cost.alloy, cost.energy]
		factory_upgrade_btn.disabled = false
	if sig == _factory_sig and factory_list.item_count > 0:
		return
	_factory_sig = sig
	factory_list.clear()
	factory_list_ids.clear()
	var by_tier := f.get_available_units_by_tier()
	if f.is_rail_station():
		var hh := factory_list.add_item("Trains are station bays - use + Add Train Bay / + Add Train Car", null, false)
		factory_list.set_item_custom_fg_color(hh, Palette.AMBER)
		factory_list_ids.append("")
	for t in range(1, f.tech_tier + 1):
		var us: Array = by_tier[t]
		var h := factory_list.add_item("== T%d  (%d units) ==" % [t, us.size()], null, false)
		factory_list.set_item_custom_fg_color(h, Palette.CYAN)
		factory_list_ids.append("")
		for d in us:
			var i := factory_list.add_item(unit_line(d))
			factory_list.set_item_tooltip(i, "%s\ncost %d metal / %d alloy, %d HP" % [d.summary, d.cost_metal, d.cost_alloy, d.hp])
			factory_list_ids.append(d.id)


func _build_build_panel(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	p.name = "BuildPanel"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	var vb := VBoxContainer.new()
	p.add_child(vb)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	vb.add_child(tabs)
	for t in TABS:
		var b := _btn(tabs, t, func(): _select_tab(t))
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_buttons[t] = b
	build_grid = HFlowContainer.new()
	build_grid.add_theme_constant_override("h_separation", 6)
	build_grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(build_grid)
	var hint := Label.new()
	hint.text = HOTKEY_HINT
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(0, 0)
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("6f8aa0"))
	vb.add_child(hint)
	_select_tab("BASIC")


## Bottom-right RTS command card: order buttons + range-ring toggle pills.
func _build_command_panel(root: Control) -> void:
	command_panel = PanelContainer.new()
	root.add_child(command_panel)
	command_panel.custom_minimum_size = Vector2(380, 0)
	command_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	command_panel.add_child(vb)
	command_label = Label.new()
	command_label.add_theme_font_size_override("font_size", 12)
	command_label.add_theme_color_override("font_color", Color("8fb3cc"))
	vb.add_child(command_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	for o in [["attack_move", "ATK-MOVE [A]", Palette.RED], ["patrol", "PATROL [P]", Palette.CYAN],
			["assist", "ASSIST [G]", Color(1.0, 0.76, 0.22)], ["stop", "STOP [X]", Palette.AMBER]]:
		var b := _btn(row, o[1], func(): _on_order_button(o[0]), "Order for the selected units")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_color_override("font_color", o[2])
		order_buttons[o[0]] = b
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	vb.add_child(srow)
	stance_label = Label.new()
	stance_label.text = "STANCE [T]"
	stance_label.add_theme_font_size_override("font_size", 12)
	stance_label.add_theme_color_override("font_color", Color("8fb3cc"))
	srow.add_child(stance_label)
	for st in [[UnitBase.Stance.AGGRESSIVE, "AGG", Palette.RED], [UnitBase.Stance.DEFENSIVE, "DEF", Color(0.3, 1.0, 0.5)],
			[UnitBase.Stance.HOLD_FIRE, "HOLD", Palette.AMBER]]:
		var sbtn := _btn(srow, st[1], func(): main.set_stance_selected(st[0]), "Unit stance (T cycles)")
		sbtn.toggle_mode = true
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.add_theme_font_size_override("font_size", 12)
		sbtn.add_theme_color_override("font_color", st[2])
		sbtn.add_theme_stylebox_override("pressed", sb(Color(st[2], 0.25), st[2], 2, 4))
		stance_buttons[st[0]] = sbtn
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	vb.add_child(row2)
	for r in [["attack", "ATK RNG F1", Color(1.0, 0.45, 0.22)], ["sensor", "SEN RNG F2", Color(0.25, 0.92, 0.85)],
			["shield", "SHD RNG F3", Color(0.32, 0.62, 1.0)], ["all", "ALL F4", Color("cfe6f5")]]:
		var b2 := _btn(row2, r[1], func(): main.range_overlay.toggle(r[0]), "Toggle %s range rings" % r[0])
		b2.toggle_mode = true
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.add_theme_font_size_override("font_size", 12)
		b2.add_theme_color_override("font_color", r[2])
		b2.add_theme_stylebox_override("pressed", sb(Color(r[2], 0.22), r[2], 2, 10))
		b2.add_theme_stylebox_override("normal", sb(Color("16212e"), Color(r[2], 0.45), 1, 10))
		range_buttons[r[0]] = b2


var stance_buttons := {}
var stance_label: Label


## Rich status lines for the inspector: construction %, stall badge, internal storage bars with
## [URGENT] tags, assisting constructors and assigned logistics units.
func status_lines(u: UnitBase) -> Array[String]:
	var out: Array[String] = []
	if u is BuildingBase:
		var b: BuildingBase = u
		if b.is_under_construction:
			var pct := roundi(b.build_progress * 100.0)
			var bar := "|".repeat(pct / 5) + ".".repeat(20 - pct / 5)
			out.append("[color=#38d9ff]BUILDING %d%%[/color] [%s] %s  builders %d" % [pct, bar, b.build_phase().to_upper(), b.builders.size()])
		if b.is_stalled and (b.is_under_construction or b is FactoryBuilding):
			out.append("[color=#ff5a4a]STALLED: %s[/color]" % b.stall_reason)
		for k in b.demand_kinds():
			var cap: float = b.internal_capacity_of(k)
			if cap <= 0.0:
				continue
			var have: float = b.internal_amount(k)
			var f := clampf(have / cap, 0.0, 1.0)
			var urgent: bool = b.is_urgent(k)
			out.append("%s %d/%d  [%s]%s" % [ResourceTypes.SHORT[k].capitalize(), roundi(have), roundi(cap),
					"#".repeat(roundi(f * 12.0)) + "-".repeat(12 - roundi(f * 12.0)),
					"  [color=#ff5a4a]URGENT[/color]" if urgent else ""])
		if b is FactoryBuilding:
			out.append("[color=#ffc238]ASSISTING CONSTRUCTORS %d[/color]  speed x%.2f" % [b.active_assistants().size(), b.production_speed()])
		if main.logistics != null:
			var lu: Array = main.logistics.units_of(b)
			if not lu.is_empty():
				var states: Array[String] = []
				for x in lu:
					states.append("%s [%s]" % [LogisticsUnit.STATE_NAMES[x.state], x.specialty_name()])
				out.append("LOGISTICS UNITS %d: %s" % [lu.size(), ", ".join(states)])
		if b is FactoryBuilding and b.is_rail_station():
			out.append("[color=#ffc238]Train Bays: %d / %d (1 train/bay)  Train Cars: %d / %d[/color]" % [b.train_bays, b.max_train_bays, b.train_cars, b.max_train_cars])
	elif u is LogisticsUnit:
		out.append("[color=#38d9ff][%s][/color] %s  cargo %d/%d%s" % [u.specialty_name(), u.display_name, roundi(u.cargo), roundi(u.capacity),
				("  " + u.rail_status) if u.rail_status != "" else ""])
	elif u is ConstructorUnit:
		out.append(u.cargo_text())
		for k in [ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.ALLOY_COMPONENTS]:
			out.append("%s %d/%d%s" % [ResourceTypes.SHORT[k].capitalize(), roundi(u.internal_amount(k)), roundi(u.internal_capacity_of(k)),
					"  [color=#ff5a4a]URGENT[/color]" if u.is_urgent(k) else ""])
	return out


func _on_order_button(o: String) -> void:
	match o:
		"stop": main.stop_selected()
		_: if main.has_commandable_selection(): main.arm_order(o)


func _refresh_commands() -> void:
	if command_panel == null:
		return
	var n: int = main.commandable_units().size()
	var total: int = main.get_selection().size()
	command_label.text = "SELECTED %d  (%d commandable)   RANGE RINGS: %s" % [total, n,
			"ALL FRIENDLY" if main.range_overlay.show_all_ranges else "SELECTION"]
	for k in order_buttons:
		order_buttons[k].disabled = n == 0
		if k != "stop":
			order_buttons[k].set_pressed_no_signal(main.order_mode == k)
	for k in range_buttons:
		range_buttons[k].set_pressed_no_signal(main.range_overlay.is_enabled(k))
	var cu: Array = main.commandable_units()
	for k in stance_buttons:
		stance_buttons[k].disabled = n == 0
		stance_buttons[k].set_pressed_no_signal(not cu.is_empty() and cu.any(func(u): return u.stance == k))


func _select_tab(t: String) -> void:
	active_tab = t
	for k in tab_buttons:
		tab_buttons[k].set_pressed_no_signal(k == t)
		tab_buttons[k].add_theme_color_override("font_color", TAB_COLORS[k] if k == t else Color("8fb3cc"))
	for c in build_grid.get_children():
		c.queue_free()
	for item in TABS[t]:
		var b := _btn(build_grid, item[0], func(): _activate(item))
		b.custom_minimum_size = Vector2(100, 54)
		b.add_theme_stylebox_override("normal", sb(Color("16212e"), TAB_COLORS[t].darkened(0.35), 2))
	_refresh()


func _activate(item: Array) -> void:
	match item[1]:
		"build": main.begin_placing(item[2])
		"factory": main.begin_placing(B.FACTORY, item[2])
		"unit": main.begin_placing_unit(item[2])
		"rail": main.begin_rail_mode()
		"delete": main.delete_selected()
		"upgrade":
			if main.selected is MassExtractor:
				main.selected.upgrade()
		"skirmish": main.request_command({"type": "skirmish"})


func _build_multiplayer(root: Control) -> void:
	mp_panel = PanelContainer.new()
	root.add_child(mp_panel)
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
	if main == null or not main.world_ready:
		return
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
	for k in [ResourceTypes.Kind.RAW_METAL_ORE, ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.ALLOY_COMPONENTS]:
		if _prev_totals.has(k):
			var r: float = (t[k] - _prev_totals[k]) / dt
			_rates[k] = lerpf(_rates.get(k, r), r, 0.5)
		_prev_totals[k] = t[k]


func _rate_text(k: int) -> String:
	var r: float = _rates.get(k, 0.0)
	var col := "#46e07a" if r >= 0.0 else "#ff5a4a"
	return "[color=%s](%+.1f/s)[/color]" % [col, r]


func _refresh() -> void:
	if main == null or not main.world_ready:
		return
	var m = main.manager
	var t: Dictionary = m.totals()
	var eff: float = m.energy_satisfaction * 100.0
	var eff_col := "#46e07a" if eff >= 99.0 else ("#ffb830" if eff >= 60.0 else "#ff5a4a")
	econ_label.text = "[color=#ffb830]ORE[/color] %d %s   [color=#38d9ff]METAL[/color] %d %s   [color=#ffe066]ALLOY[/color] %d %s   [color=#ffe066]POWER[/color] %d/%d  [color=%s]GRID %d%%[/color]" % [
		t[ResourceTypes.Kind.RAW_METAL_ORE], _rate_text(ResourceTypes.Kind.RAW_METAL_ORE),
		t[ResourceTypes.Kind.REFINED_METAL], _rate_text(ResourceTypes.Kind.REFINED_METAL),
		t[ResourceTypes.Kind.ALLOY_COMPONENTS], _rate_text(ResourceTypes.Kind.ALLOY_COMPONENTS),
		m.energy_demand, m.energy_supply, eff_col, eff]
	var s: SimScheduler = m.scheduler
	var unit_count := 0
	for u in main.mobile_units:
		if is_instance_valid(u) and u.team == 0:
			unit_count += 1
	stats_label.text = "UNITS %d  STRUCTURES %d  |  CPU CORES %d  PARALLEL %.2f ms  JOBS %d  |  FPS %d" % [
		unit_count, m.buildings.size(), s.core_count, s.last_parallel_ms, s.total_jobs_run, Engine.get_frames_per_second()]
	badge.visible = main.strategic_mode
	_refresh_world()
	if main.placing_unit != "":
		tool_label.text = "Placing unit: %s (click planet, Esc cancels)" % main.placing_unit
	elif main.placing_type >= 0:
		tool_label.text = "Placing: %s blueprint - %s (LMB place, Shift queue, RMB / Esc cancel)" % [BuildingBase.TYPE_NAMES[main.placing_type],
				"VALID" if main.ghost != null and main.ghost.valid else "BLOCKED"]
	elif main.rail_mode:
		tool_label.text = "Lay rail track (costs raw ore): click first facility" if main.rail_source == null else "Lay rail track: click second facility  [%s]" % (main.rails.last_error if main.rails != null else "")
	elif main.order_mode != "":
		tool_label.text = "%s: left-click destination (Shift queues, Esc / RMB cancels)" % ({"attack_move": "ATTACK-MOVE", "patrol": "PATROL", "assist": "ASSIST (click friendly site / factory / unit)"}.get(main.order_mode, main.order_mode.to_upper()))
	else:
		tool_label.text = ""
	_refresh_card()
	_refresh_commands()
	_refresh_factory_panel()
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
	out.append_array(status_lines(u))
	var in_adj := false
	for i in range(3, lines.size()):
		var ln := lines[i]
		if ln.begins_with("Adjacency bonuses"):
			in_adj = true
			out.append("[color=#ffb830]ADJACENCY BONUSES[/color]")
		elif in_adj:
			out.append("[color=#46e07a]%s[/color]" % ln.replace("[", "(").replace("]", ")"))
		elif not (ln.begins_with("Internal ") or ln.begins_with("UNDER CONSTRUCTION")):
			out.append(ln.replace("[", "(").replace("]", ")"))
	card_text.text = "\n".join(out)


# ---- planet seed / biome / weather readout + switcher ------------------------------------------

func _build_world(root: Control) -> void:
	var p := PanelContainer.new()
	root.add_child(p)
	gameplay_panels.append(p)
	_place(p, 0, 0, 0, 0, 10, 70, 330, 160)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	p.add_child(vb)
	world_label = RichTextLabel.new()
	world_label.bbcode_enabled = true
	world_label.fit_content = true
	world_label.scroll_active = false
	world_label.add_theme_font_size_override("normal_font_size", 12)
	vb.add_child(world_label)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	vb.add_child(hb)
	_btn(hb, "Climate >", func(): main.request_planet(main.planet.planet_seed, (main.planet.preset + 1) % PlanetGenerator.PRESET_NAMES.size()),
			"Cycle Temperate / Arctic / Desert / Storm")
	_btn(hb, "New Seed", func(): main.request_planet(int(hash(main.planet.planet_seed + 7919)) % 100000, main.planet.preset),
			"Regenerate a new deterministic planet")
	_btn(hb, "Weather >", func(): main.weather.cycle_weather(), "Cycle Clear / Rain / Snow / Sandstorm")
	_btn(hb, "Auto", func(): main.weather.auto_mode = true, "Weather follows the biome under the camera")


func _refresh_world() -> void:
	if world_label == null or main.planet == null:
		return
	var pl: Planet = main.planet
	var focus: Vector3 = main.camera.focus_dir
	world_label.text = "[color=#46e07a]SEED[/color] %d  [color=#38d9ff]%s[/color]  42 km²\n[color=#8fb3cc]Terrain[/color] %s  [color=#8fb3cc]Biome[/color] %s\n[color=#8fb3cc]Weather[/color] %s%s" % [
		pl.planet_seed, PlanetGenerator.PRESET_NAMES[pl.preset].to_upper(), pl.terrain_name(focus), pl.biome_name(focus),
		main.weather.weather_name(), " (auto)" if main.weather.auto_mode else ""]


# ---- faction inspector -------------------------------------------------------------------------

func _build_factions(root: Control) -> void:
	faction_panel = PanelContainer.new()
	root.add_child(faction_panel)
	faction_panel.visible = false
	var vb := VBoxContainer.new()
	faction_panel.add_child(vb)
	var title := Label.new()
	title.text = "FACTIONS  (pick yours: sets your metal logistics system)"
	title.add_theme_color_override("font_color", Palette.GREEN)
	vb.add_child(title)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	for f in FactionDatabase.factions():
		var id: int = f.id
		var b := _btn(hb, f.name.split(" ")[0].to_upper(), func(): show_faction(id), f.tagline)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		faction_buttons.append(b)
	var fl := HBoxContainer.new()
	vb.add_child(fl)
	var lab := Label.new()
	lab.text = "Factory:"
	fl.add_child(lab)
	factory_type_opt = OptionButton.new()
	factory_type_opt.add_item("All buildings", 0)
	for r in FactionTypes.FACTORY_NAMES.size():
		factory_type_opt.add_item(FactionTypes.FACTORY_NAMES[r], r + 1)
	factory_type_opt.item_selected.connect(func(i): set_faction_filter(i - 1, filter_tier))
	fl.add_child(factory_type_opt)
	var lab2 := Label.new()
	lab2.text = " Tier:"
	fl.add_child(lab2)
	factory_tier_opt = OptionButton.new()
	factory_tier_opt.add_item("All tiers", 0)
	for t in range(1, 6):
		factory_tier_opt.add_item("T%d" % t, t)
	factory_tier_opt.item_selected.connect(func(i): set_faction_filter(filter_factory, i))
	fl.add_child(factory_tier_opt)
	faction_text = RichTextLabel.new()
	faction_text.bbcode_enabled = true
	faction_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	faction_text.add_theme_font_size_override("normal_font_size", 12)
	vb.add_child(faction_text)
	_btn(vb, "Play as this faction", func(): main.set_player_faction(shown_faction))
	show_faction(0)


func show_faction(id: int) -> void:
	shown_faction = id
	for i in faction_buttons.size():
		faction_buttons[i].set_pressed_no_signal(i == id)
	var f: Dictionary = FactionDatabase.get_faction(id)
	var acc: Color = f.palette.accent
	var lines: Array[String] = []
	lines.append("[color=#%s][b]%s[/b][/color] - %s%s" % [acc.to_html(false), f.name.to_upper(), f.tagline,
			"  [color=#46e07a](YOU)[/color]" if main != null and main.player_faction == id else ""])
	lines.append("[color=#8fb3cc]%s[/color]" % f.theme)
	lines.append("[color=#ffb830]Logistics:[/color] %s" % FactionTypes.LOGISTICS_NAMES[f.logistics_mode])
	for m in f.mechanics:
		lines.append(" - " + m)
	lines.append("[color=#ffb830]Mobile shields:[/color] %s" % shield_summary(id))
	lines.append("[color=#ffb830]Mountain climbing:[/color] %s" % ("all land units (spider bots)" if _climbs(id) else "none"))
	lines.append("")
	lines.append_array(roster_lines(id, filter_factory, filter_tier))
	faction_text.text = "\n".join(lines)


func set_faction_filter(factory_role: int, tier: int) -> void:
	filter_factory = factory_role
	filter_tier = tier
	if factory_type_opt != null:
		factory_type_opt.select(factory_role + 1)
		factory_tier_opt.select(tier)
	show_faction(shown_faction)


static func _climbs(id: int) -> bool:
	for x in FactionDatabase.get_faction(id).units:
		if x.can_climb_mountains:
			return true
	return false


## e.g. "T1, T2, T3, T4, T5 (strongest)" - tiers that field a mobile shield generator.
static func shield_summary(id: int) -> String:
	var parts: Array[String] = []
	for t in range(1, 6):
		var us := FactionDatabase.units_with_role(id, FactionTypes.UnitRole.MOBILE_SHIELD, t)
		if not us.is_empty():
			var stat := us.any(func(x): return x.special_rules.get("shield_stationary_only", false))
			parts.append("T%d%s x%d" % [t, " (stationary only)" if stat else "", us.size()])
	return ", ".join(parts) if not parts.is_empty() else "none"


## BBCode lines for the FACTIONS drawer: per factory type / tier, the exact unit counts and roles.
static func roster_lines(id: int, factory_role: int, tier: int) -> Array[String]:
	var out: Array[String] = []
	var roles: Array = range(FactionTypes.FACTORY_NAMES.size()) if factory_role < 0 else [factory_role]
	var tiers: Array = range(1, 6) if tier == 0 else [tier]
	for r in roles:
		var counts: Array[String] = []
		for t in range(1, 6):
			counts.append("T%d:%d" % [t, FactionDatabase.roster(id, r, t).size()])
		out.append("[color=#ffb830][b]%s[/b][/color]  units per tier  %s" % [FactionTypes.FACTORY_NAMES[r], "  ".join(counts)])
		for t in tiers:
			var us := FactionDatabase.roster(id, r, t)
			if us.is_empty():
				continue
			out.append("[color=#38d9ff]T%d - %d units[/color]" % [t, us.size()])
			for d in us:
				out.append("  " + unit_line(d).replace("[", "[lb]"))
	return out
