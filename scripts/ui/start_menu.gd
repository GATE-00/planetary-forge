class_name StartMenu
extends CanvasLayer
## Start Menu: asymmetric RTS title screen drawn over the live orbiting planet backdrop.
##   left column  - title, subtitle, version badge, primary actions
##   right of it  - the active panel: inline Skirmish setup card, or the (reused) HUD drawers for
##                  Multiplayer / Servers and the Factions Codex, or the Settings modal.
## It only collects choices; `GameFlow` launches matches (via the Loading Screen) and owns state.

signal launch_requested(config: Dictionary)
signal settings_requested
signal quit_requested

const TRAITS := [
	"Haul-truck logistics · Combined Arms: +10% damage when land, air & sea fight together",
	"All-in-one Monolith logistics · Power Amplification ×1.5 · strongest mobile shields T1–T5",
	"Cargo-airship logistics · every land unit is a mountain-climbing spider bot",
	"Rail + freight-train logistics · Assembly Lines, +40% armor · shields only at T3 / T5",
]
const SUBTITLE := "ORBITAL REAL-TIME STRATEGY · 42 KM² SPHERICAL WARFARE"

var main: Node
var hud: Hud
var panel_name := ""                         ## "", "skirmish", "multiplayer", "codex"
var title_label: Label
var subtitle_label: Label
var badge_label: Label
var skirmish_btn: Button
var multiplayer_btn: Button
var codex_btn: Button
var settings_btn: Button
var quit_btn: Button
var setup_card: PanelContainer
var faction_buttons: Array[Button] = []
var climate_buttons: Array[Button] = []
var seed_edit: LineEdit
var randomize_btn: Button
var launch_btn: Button
var summary_label: Label
var selected_faction := 0
var selected_preset := 0
var _root: Control
var _column: VBoxContainer


func setup(m: Node, h: Hud) -> void:
	main = m
	hud = h
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "StartMenu"
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiStyle.theme()
	add_child(_root)
	# left-hand dark gradient so the planet stays clearly visible on the right
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.05, 0.08, 0.97), Color(0.04, 0.07, 0.1, 0.9), Color(0.04, 0.07, 0.1, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	gt.width = 256
	gt.height = 4
	var grad := TextureRect.new()
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grad.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	grad.offset_right = 620
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(grad)
	# thin cyan rule + bottom-left footer
	var rule := ColorRect.new()
	rule.color = Color(UiStyle.CYAN, 0.55)
	rule.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	rule.offset_left = 40
	rule.offset_right = 42
	rule.offset_top = 48
	rule.offset_bottom = -48
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rule)
	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_column.offset_left = 62
	_column.offset_right = 482
	_column.offset_top = 44
	_column.offset_bottom = -40
	_column.add_theme_constant_override("separation", 8)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_column)
	title_label = UiStyle.label("PLANETARY FORGE", 54, Color.WHITE, true, 3)
	title_label.name = "Title"
	_column.add_child(title_label)
	subtitle_label = UiStyle.label(SUBTITLE, 15, UiStyle.CYAN, true, 2)
	subtitle_label.name = "Subtitle"
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(subtitle_label)
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 8)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(badges)
	badge_label = _pill(badges, "v%s  ·  GODOT %s" % [NetworkManager.VERSION, _engine_version()], UiStyle.AMBER)
	badge_label.name = "VersionBadge"
	_pill(badges, "42 KM² WORLD", UiStyle.CYAN)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 26)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(sp)
	skirmish_btn = UiStyle.menu_button("SKIRMISH / NEW MATCH", "Configure faction, climate and seed", UiStyle.AMBER)
	skirmish_btn.pressed.connect(func(): show_panel("skirmish" if panel_name != "skirmish" else ""))
	_column.add_child(skirmish_btn)
	multiplayer_btn = UiStyle.menu_button("MULTIPLAYER / SERVERS", "Host an open server or join one")
	multiplayer_btn.pressed.connect(func(): show_panel("multiplayer" if panel_name != "multiplayer" else ""))
	_column.add_child(multiplayer_btn)
	codex_btn = UiStyle.menu_button("FACTIONS CODEX", "Browse all 4 factions and their T1–T5 rosters")
	codex_btn.pressed.connect(func(): show_panel("codex" if panel_name != "codex" else ""))
	_column.add_child(codex_btn)
	settings_btn = UiStyle.menu_button("SETTINGS & CONTROLS", "Camera, display and hotkey reference")
	settings_btn.pressed.connect(func(): settings_requested.emit())
	_column.add_child(settings_btn)
	quit_btn = UiStyle.menu_button("QUIT TO DESKTOP", "")
	quit_btn.add_theme_color_override("font_color", Palette.RED)
	quit_btn.pressed.connect(func(): quit_requested.emit())
	_column.add_child(quit_btn)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(fill)
	var foot := UiStyle.label("PROTOTYPE BUILD  ·  GATE-00  ·  Esc closes open panels", 14, UiStyle.TEXT_DIM, false, 1)
	_column.add_child(foot)
	_build_setup_card()


static func _engine_version() -> String:
	var v := Engine.get_version_info()
	return "%d.%d" % [v.major, v.minor]


func _pill(parent: Control, text: String, color: Color) -> Label:
	var l := UiStyle.label(text, 14, color, true, 2)
	l.add_theme_stylebox_override("normal", UiStyle.box(Color(color, 0.1), Color(color, 0.7), 1, 10, 5))
	parent.add_child(l)
	return l


func _build_setup_card() -> void:
	setup_card = PanelContainer.new()
	setup_card.name = "SkirmishSetup"
	setup_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	setup_card.offset_left = 540
	setup_card.offset_top = 70
	setup_card.custom_minimum_size = Vector2(580, 0)
	_root.add_child(setup_card)
	setup_card.visible = false
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	setup_card.add_child(vb)
	vb.add_child(UiStyle.label("SKIRMISH / NEW MATCH", 26, Color.WHITE, true, 3))
	vb.add_child(UiStyle.hline())
	vb.add_child(UiStyle.section_title("FACTION"))
	var fgroup := ButtonGroup.new()
	for f in FactionDatabase.factions():
		var id: int = f.id
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = fgroup
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 58)
		var acc: Color = f.palette.accent
		b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.SLATE_RAISED, UiStyle.EDGE, 1, 2, 8))
		b.add_theme_stylebox_override("hover", UiStyle.box(Color("1e3144"), acc, 1, 2, 8))
		var ps := UiStyle.box(Color(acc, 0.16), acc, 2, 2, 8)
		b.add_theme_stylebox_override("pressed", ps)
		b.add_theme_stylebox_override("hover_pressed", ps)
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 12
		inner.offset_top = 4
		inner.add_theme_constant_override("separation", -2)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nm := UiStyle.label(str(f.name).to_upper(), 20, acc, true, 2)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(nm)
		var tr := UiStyle.label(TRAITS[id] if id < TRAITS.size() else str(f.tagline), 14, UiStyle.TEXT_DIM)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.clip_text = true
		inner.add_child(tr)
		b.add_child(inner)
		b.pressed.connect(func(): select_faction(id))
		vb.add_child(b)
		faction_buttons.append(b)
	vb.add_child(UiStyle.section_title("PLANET CLIMATE"))
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 6)
	vb.add_child(crow)
	var cgroup := ButtonGroup.new()
	var climate_colors := [Palette.GREEN, Color("9fdcff"), Palette.AMBER, Color("b69cff")]
	for i in PlanetGenerator.PRESET_NAMES.size():
		var cb := Button.new()
		cb.text = str(PlanetGenerator.PRESET_NAMES[i]).to_upper()
		cb.toggle_mode = true
		cb.button_group = cgroup
		cb.focus_mode = Control.FOCUS_NONE
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 40)
		cb.add_theme_font_override("font", UiStyle.font(true, 2))
		cb.add_theme_font_size_override("font_size", 18)
		var cc: Color = climate_colors[i]
		cb.add_theme_stylebox_override("pressed", UiStyle.box(Color(cc, 0.18), cc, 2, 2, 8))
		cb.add_theme_stylebox_override("hover_pressed", UiStyle.box(Color(cc, 0.18), cc, 2, 2, 8))
		var idx := i
		cb.pressed.connect(func(): select_preset(idx))
		crow.add_child(cb)
		climate_buttons.append(cb)
	vb.add_child(UiStyle.section_title("PLANET SEED"))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	vb.add_child(srow)
	seed_edit = LineEdit.new()
	seed_edit.text = "1337"
	seed_edit.max_length = 9
	seed_edit.placeholder_text = "seed"
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_edit.custom_minimum_size = Vector2(0, 40)
	seed_edit.add_theme_font_size_override("font_size", 20)
	seed_edit.text_changed.connect(_on_seed_text)
	srow.add_child(seed_edit)
	randomize_btn = Button.new()
	randomize_btn.text = "RANDOMIZE"
	randomize_btn.focus_mode = Control.FOCUS_NONE
	randomize_btn.custom_minimum_size = Vector2(140, 40)
	randomize_btn.pressed.connect(randomize_seed)
	srow.add_child(randomize_btn)
	summary_label = UiStyle.label("", 15, UiStyle.TEXT_DIM, true, 2)
	vb.add_child(summary_label)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	vb.add_child(brow)
	launch_btn = UiStyle.accent_button("LAUNCH MATCH  ▶")
	launch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	launch_btn.pressed.connect(func(): launch_requested.emit(config()))
	brow.add_child(launch_btn)
	var back := Button.new()
	back.text = "BACK"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(110, 50)
	back.pressed.connect(func(): show_panel(""))
	brow.add_child(back)
	select_faction(0)
	select_preset(0)


# ---- selection / config ---------------------------------------------------------------------------

func select_faction(id: int) -> void:
	selected_faction = clampi(id, 0, faction_buttons.size() - 1)
	for i in faction_buttons.size():
		faction_buttons[i].set_pressed_no_signal(i == selected_faction)
	if main != null:
		main.player_faction = selected_faction
	_update_summary()


func select_preset(p: int) -> void:
	selected_preset = clampi(p, 0, climate_buttons.size() - 1)
	for i in climate_buttons.size():
		climate_buttons[i].set_pressed_no_signal(i == selected_preset)
	_update_summary()


func _on_seed_text(t: String) -> void:
	var clean := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			clean += ch
	if clean != t:
		var col := seed_edit.caret_column
		seed_edit.text = clean
		seed_edit.caret_column = mini(col, clean.length())
	_update_summary()


func randomize_seed() -> void:
	seed_edit.text = str(randi() % 100000)
	_update_summary()


func seed_value() -> int:
	return int(seed_edit.text) if seed_edit.text.is_valid_int() else 1337


func config() -> Dictionary:
	return {"faction": selected_faction, "preset": selected_preset, "seed": seed_value()}


func _update_summary() -> void:
	if summary_label == null:
		return
	summary_label.text = "%s  ·  %s  ·  SEED %d" % [str(FactionDatabase.get_faction(selected_faction).name).to_upper(),
			str(PlanetGenerator.PRESET_NAMES[selected_preset]).to_upper(), seed_value()]


# ---- panels -----------------------------------------------------------------------------------------

## Show exactly one content panel next to the action column ("" hides all of them).
func show_panel(which: String) -> void:
	panel_name = which
	if which == "skirmish" and main != null:
		select_faction(main.player_faction)
	setup_card.visible = which == "skirmish"
	if hud != null:
		hud.mp_panel.visible = which == "multiplayer"
		hud.faction_panel.visible = which == "codex"
	skirmish_btn.set_pressed_no_signal(which == "skirmish")


func close_panels() -> bool:
	if panel_name == "":
		return false
	show_panel("")
	return true


func open_menu() -> void:
	visible = true
	if hud != null:
		hud.set_menu_mode(true)
	show_panel("")


func close_menu() -> void:
	visible = false
	show_panel("")
	if hud != null:
		hud.set_menu_mode(false)
