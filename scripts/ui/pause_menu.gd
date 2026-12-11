class_name PauseMenu
extends CanvasLayer
## Esc pause overlay (PROCESS_MODE_ALWAYS): Resume / Restart / Settings / Return to Start Menu / Quit.
## It only presents the choices; `GameFlow` owns the state machine and does the work.

signal resume_requested
signal restart_requested
signal settings_requested
signal menu_requested
signal quit_requested

var resume_btn: Button
var restart_btn: Button
var settings_btn: Button
var menu_btn: Button
var quit_btn: Button
var match_label: Label
var mp_note: Label
var _root: Control


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "PauseMenu"
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiStyle.theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	var ps := UiStyle.plate(Color(UiStyle.SLATE_PANEL, 0.97))
	ps.border_width_left = 3
	ps.border_color = UiStyle.CYAN
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	vb.add_child(UiStyle.label("PLANETARY FORGE", 14, UiStyle.TEXT_DIM, true, 6))
	vb.add_child(UiStyle.label("PAUSED", 46, Color.WHITE, true, 8))
	match_label = UiStyle.label("", 16, UiStyle.CYAN, true, 2)
	vb.add_child(match_label)
	mp_note = UiStyle.label("MULTIPLAYER ACTIVE — SIMULATION RUNNING", 15, Palette.AMBER, true, 2)
	mp_note.visible = false
	vb.add_child(mp_note)
	vb.add_child(UiStyle.hline())
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 4)
	vb.add_child(sp)
	resume_btn = _button(vb, "RESUME MATCH", "Esc", resume_requested)
	restart_btn = _button(vb, "RESTART MATCH", "same faction · climate · seed", restart_requested)
	settings_btn = _button(vb, "SETTINGS & CONTROLS", "", settings_requested)
	menu_btn = _button(vb, "RETURN TO START MENU", "", menu_requested)
	quit_btn = _button(vb, "QUIT TO DESKTOP", "", quit_requested)
	resume_btn.add_theme_color_override("font_color", Palette.GREEN)
	quit_btn.add_theme_color_override("font_color", Palette.RED)


func _button(parent: Control, text: String, sub: String, sig: Signal) -> Button:
	var b := UiStyle.menu_button(text, "", UiStyle.CYAN, 48)
	b.pressed.connect(func(): sig.emit())
	if sub != "":
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.offset_right = -12
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(sp)
		var l := UiStyle.label(sub, 14, UiStyle.TEXT_DIM, false, 1)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		b.add_child(row)
		b.tooltip_text = ""
	parent.add_child(b)
	return b


func show_menu(match_summary: String, multiplayer_active: bool) -> void:
	match_label.text = match_summary
	mp_note.visible = multiplayer_active
	visible = true


func hide_menu() -> void:
	visible = false
