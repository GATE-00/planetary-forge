class_name SettingsPanel
extends CanvasLayer
## Settings & Controls modal shared by the Start Menu and the Pause Menu (PROCESS_MODE_ALWAYS so it stays
## responsive while the tree is paused). Every change is applied live through `GameSettings.changed`
## and persisted to `user://settings.cfg` immediately.

signal closed

const CONTROLS := [
	["CAMERA", [
		["W A S D / Arrows", "Pan across the planet (speed scales with zoom altitude)"],
		["Q / E", "Rotate the camera around the surface normal"],
		["Mouse Wheel", "Zoom (6 m infantry view … full-globe orbit)"],
		["Right-Drag", "Orbit / tilt the camera"],
		["1 – 6", "Camera presets: infantry, tank, base, titan, orbit, ridge"],
		["Zoom out > 450 m", "Strategic CRT mode (3D culled, tactical overlay)"],
	]],
	["SELECTION & ORDERS", [
		["Left-Click", "Select unit / structure (generous pick radius)"],
		["Left-Drag", "Box-select (combat units preferred over structures)"],
		["Shift + Click", "Add to / remove from the selection"],
		["Double-Click", "Select every visible unit of that type"],
		["Right-Click", "Ground: move in formation · Enemy: attack"],
		["Shift + Right-Click", "Queue the order as a waypoint"],
		["A, then Left-Click", "Attack-Move (cancel with Esc / Right-Click)"],
		["P, then Left-Click", "Patrol between waypoints"],
		["X", "Stop all selected units"],
		["Ctrl + Left-Click", "Quick move order"],
		["Delete", "Remove the selected structure"],
	]],
	["OVERLAYS", [
		["F1", "Toggle attack-range rings"],
		["F2", "Toggle sensor-range rings"],
		["F3", "Toggle shield-range rings"],
		["F4", "Rings for all friendly units vs. selection only"],
	]],
	["SYSTEM", [
		["Esc", "Cancel armed order / placement → close open drawer → Pause Menu"],
	]],
]

var settings: GameSettings
var pan_slider: HSlider
var zoom_slider: HSlider
var crt_check: CheckButton
var bloom_check: CheckButton
var pan_value: Label
var zoom_value: Label
var _root: Control
var _syncing := false


func setup(s: GameSettings) -> void:
	settings = s
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "SettingsPanel"
	_build()
	sync_from_settings()
	visible = false
	settings.changed.connect(sync_from_settings)


func is_open() -> bool:
	return visible


func open() -> void:
	sync_from_settings()
	visible = true


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiStyle.theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var title := UiStyle.label("SETTINGS & CONTROLS", 30, Color.WHITE, true, 4)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Button.new()
	x.text = "CLOSE  [Esc]"
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	head.add_child(x)
	vb.add_child(UiStyle.hline())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	vb.add_child(cols)
	# left: live settings
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(330, 0)
	left.add_theme_constant_override("separation", 12)
	cols.add_child(left)
	left.add_child(UiStyle.section_title("GAMEPLAY"))
	pan_value = UiStyle.label("", 17, Palette.AMBER, true)
	pan_slider = _slider(left, "Camera Pan Speed", GameSettings.PAN_MIN, GameSettings.PAN_MAX, pan_value, "pan_speed")
	zoom_value = UiStyle.label("", 17, Palette.AMBER, true)
	zoom_slider = _slider(left, "Zoom Sensitivity", GameSettings.ZOOM_MIN, GameSettings.ZOOM_MAX, zoom_value, "zoom_sensitivity")
	left.add_child(UiStyle.section_title("DISPLAY"))
	crt_check = _toggle(left, "Strategic CRT Scanlines", "crt_scanlines")
	bloom_check = _toggle(left, "Bloom / Glow", "bloom")
	var note := UiStyle.label("Changes apply immediately and are saved to user://settings.cfg.", 14, UiStyle.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(320, 0)
	left.add_child(note)
	var reset := Button.new()
	reset.text = "RESET TO DEFAULTS"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func():
		settings.reset_defaults()
		settings.save())
	left.add_child(reset)
	# right: hotkey table
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(UiStyle.section_title("CONTROLS / HOTKEYS", Palette.AMBER))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var table := VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", 2)
	scroll.add_child(table)
	for group in CONTROLS:
		var gl := UiStyle.label(group[0], 14, UiStyle.CYAN, true, 3)
		gl.add_theme_constant_override("line_spacing", 0)
		table.add_child(gl)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 1)
		table.add_child(grid)
		for row in group[1]:
			var k := UiStyle.label(row[0], 16, Palette.AMBER, true)
			k.custom_minimum_size = Vector2(170, 0)
			grid.add_child(k)
			var d := UiStyle.label(row[1], 16, UiStyle.TEXT)
			d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(250, 0)
			grid.add_child(d)
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 6)
		table.add_child(sp)


func _slider(parent: Control, text: String, lo: float, hi: float, value_label: Label, key: String) -> HSlider:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)
	var head := HBoxContainer.new()
	row.add_child(head)
	var l := UiStyle.label(text, 17, UiStyle.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	head.add_child(value_label)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.custom_minimum_size = Vector2(0, 22)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(v: float):
		if _syncing:
			return
		settings.set_value(key, v)
		settings.save())
	row.add_child(s)
	return s


func _toggle(parent: Control, text: String, key: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 17)
	c.toggled.connect(func(on: bool):
		if _syncing:
			return
		settings.set_value(key, on)
		settings.save())
	parent.add_child(c)
	return c


## Push the current GameSettings values into the widgets (without re-triggering saves).
func sync_from_settings() -> void:
	if settings == null or pan_slider == null:
		return
	_syncing = true
	pan_slider.value = settings.pan_speed
	zoom_slider.value = settings.zoom_sensitivity
	crt_check.button_pressed = settings.crt_scanlines
	bloom_check.button_pressed = settings.bloom
	pan_value.text = "%.2f×" % settings.pan_speed
	zoom_value.text = "%.2f×" % settings.zoom_sensitivity
	_syncing = false
