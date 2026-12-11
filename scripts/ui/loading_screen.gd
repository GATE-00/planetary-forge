class_name LoadingScreen
extends CanvasLayer
## Full-screen dark-slate loading overlay (above every other UI layer, PROCESS_MODE_ALWAYS) used for
## New Match, Restart, planet regeneration and Return to Start Menu.
##
## Usage (all calls are safe to `await`, and complete synchronously in `fast` mode):
##     await loading.begin("DEPLOYING NEW MATCH", LoadingScreen.MATCH_STAGES)
##     await loading.stage(0)  ... do the real work for stage 0 ...
##     await loading.stage(1)  ...
##     await loading.finish()
## Each `stage()` updates the text, advances the bar and yields real frames so the UI keeps animating
## between the (heavy) generation steps. `fast` (headless / `--skip-menu`) skips fades, dwell and frame waits.

signal stage_changed(index: int, text: String, progress: float)
signal finished

const MATCH_STAGES: Array[String] = [
	"Initializing 42 km² spherical planet…",
	"Generating tectonic terrain & biomes…",
	"Scattering forests, ore veins & weather…",
	"Loading faction rosters & economy grid…",
	"Deploying command base & orbital camera…",
]
const MENU_STAGES: Array[String] = [
	"Saving session state…",
	"Standing down simulation & logistics grid…",
	"Releasing planet & unit resources…",
	"Rebuilding orbital backdrop…",
]
const PLANET_STAGES: Array[String] = [
	"Re-seeding tectonic plates…",
	"Generating tectonic terrain & biomes…",
	"Scattering forests, ore veins & weather…",
	"Re-seating structures & units on new terrain…",
]
const TIPS: Array[String] = [
	"ADJACENCY — Pack storage next to extractors (+12.5% each, up to +50%) and power generators next to factories (+15% speed, −10% energy).",
	"HELIOS ASCENDANCY — fields mobile shield generators in every tier from T1 on, the largest domes and fastest recharge of any faction.",
	"IRONCLAD SYNDICATE — mobile shields only at T3 and T5, and the T5 Siege Bastion's shield works only while it is stationary.",
	"ZEPHYR COLLECTIVE — every land unit is a six-legged spider bot that climbs mountains the other factions cannot cross.",
	"STRATEGIC CRT — zoom out past 450 m to drop into the tactical globe view; 3D detail is culled and the whole planet becomes readable.",
	"RANGE RINGS — F1 attack, F2 sensor, F3 shield, F4 all friendly vs. selection. Use them to find gaps between overlapping domes.",
	"CONTROLS — WASD or arrows pan, Q/E rotate, wheel zooms, drag a box to select, Shift queues orders and adds to the selection.",
	"ORDERS — A attack-move, P patrol, X stop. Hold Shift to queue waypoints and watch the colored order lines.",
	"UPGRADES — factories upgrade in place up to Tier 5 and keep every lower-tier unit buildable; spend metal + alloy + energy.",
	"LOGISTICS — Terran haul trucks, Zephyr airships, Ironclad rail + freight trains, Helios all-in-one Monolith. Mountains block trucks, not airships.",
	"SHIELDS — enemy shells hit friendly shield domes first, then unit shields, then hull. Stack domes: overlapping Helios domes share damage.",
	"WALLS — fortified walls next to turrets and shield generators add +15% HP and armor; build the line before the raid arrives.",
	"EXPERIMENTALS — the 60 m winged Forge Titan is roughly fifty soldiers tall. Protect its approach with flak and a shield umbrella.",
	"PAUSE — Esc cancels an armed order, then closes open drawers, then opens the pause menu. Multiplayer sessions never pause the simulation.",
]
const FADE_TIME := 0.28
const STAGE_DWELL := 0.22
const TIP_PERIOD := 4.5

var fast := false               ## no fades / dwell / frame waits (headless tests, --skip-menu)
var active := false
var title_text := ""
var stages: Array[String] = []
var progress := 0.0             ## displayed (eased) progress 0..1
var target := 0.0               ## real progress target 0..1
var stage_index := -1
var tip_index := 0
var log: Array = []             ## [{stage, text, progress}] in the order they were reached (tests / debugging)

var _alpha := 0.0
var _fade_target := 0.0
var _root: Control
var _title: Label
var _stage_label: Label
var _percent: Label
var _tip_label: RichTextLabel
var _tip_tag: Label
var _tip_timer := 0.0
var _tip_alpha := 1.0
var _reticle: _Reticle
var _bar: _Bar
var _stage_list: VBoxContainer
var _time := 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.name = "LoadingRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiStyle.theme()
	add_child(_root)
	var bg := _Backdrop.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -110
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 6)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var brand := UiStyle.label("PLANETARY FORGE", 16, UiStyle.TEXT_DIM, true, 6)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(brand)
	_title = UiStyle.label("", 38, Color.WHITE, true, 4)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_title)
	_reticle = _Reticle.new()
	_reticle.owner_screen = self
	_reticle.custom_minimum_size = Vector2(250, 250)
	_reticle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_reticle)
	_stage_label = UiStyle.label("", 21, UiStyle.CYAN, true, 1)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_stage_label)
	var bar_row := HBoxContainer.new()
	bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_row.add_theme_constant_override("separation", 14)
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(bar_row)
	_bar = _Bar.new()
	_bar.owner_screen = self
	_bar.custom_minimum_size = Vector2(560, 16)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_child(_bar)
	_percent = UiStyle.label("0%", 24, Palette.AMBER, true, 1)
	_percent.custom_minimum_size = Vector2(64, 0)
	bar_row.add_child(_percent)
	_stage_list = VBoxContainer.new()
	_stage_list.add_theme_constant_override("separation", 0)
	_stage_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(_stage_list)
	# tactical tip footer
	var foot := VBoxContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -120
	foot.offset_bottom = -26
	foot.offset_left = 120
	foot.offset_right = -120
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 2)
	_root.add_child(foot)
	foot.add_child(UiStyle.hline())
	_tip_tag = UiStyle.label("TACTICAL TIP", 14, Palette.AMBER, true, 4)
	_tip_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(_tip_tag)
	_tip_label = RichTextLabel.new()
	_tip_label.fit_content = true
	_tip_label.scroll_active = false
	_tip_label.bbcode_enabled = true
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label.add_theme_font_override("normal_font", UiStyle.font(false))
	_tip_label.add_theme_font_size_override("normal_font_size", 19)
	_tip_label.add_theme_color_override("default_color", UiStyle.TEXT)
	_tip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_tip_label)
	_tip_label.text = ""
	_root.modulate.a = 0.0


# ---- sequence API -------------------------------------------------------------------------------

## Fade the overlay in and reset the progress state for a new transition.
func begin(title: String, stage_texts: Array[String]) -> void:
	title_text = title
	stages = stage_texts.duplicate()
	progress = 0.0
	target = 0.0
	stage_index = -1
	log.clear()
	log.append({"stage": -1, "text": title, "progress": 0.0})
	active = true
	visible = true
	tip_index = randi() % TIPS.size()
	_show_tip()
	_title.text = title
	_stage_label.text = "Preparing…"
	_percent.text = "0%"
	_rebuild_stage_list()
	_redraw()
	if fast:
		_alpha = 1.0
		_fade_target = 1.0
		_root.modulate.a = 1.0
		return
	_fade_target = 1.0
	while _alpha < 0.999:
		await get_tree().process_frame


## Enter stage `i` (0-based): show its text, aim the bar at the end of the stage and let the UI render.
func stage(i: int) -> void:
	stage_index = clampi(i, 0, maxi(0, stages.size() - 1))
	var n := maxi(1, stages.size())
	target = (float(stage_index) + 0.85) / float(n)
	var text := stages[stage_index] if not stages.is_empty() else ""
	_stage_label.text = text
	_update_stage_list()
	log.append({"stage": stage_index, "text": text, "progress": target})
	stage_changed.emit(stage_index, text, target)
	if fast:
		progress = target
		_refresh_readout()
		return
	# two real frames so this stage's text / bar is actually drawn before the heavy work runs
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(STAGE_DWELL, true).timeout


## Complete the bar (-> 100%), hold briefly and fade out.
func finish() -> void:
	target = 1.0
	log.append({"stage": stages.size(), "text": "Ready", "progress": 1.0})
	_stage_label.text = "Ready."
	stage_index = stages.size()
	_update_stage_list()
	stage_changed.emit(stages.size(), "Ready.", 1.0)
	if fast:
		progress = 1.0
		_refresh_readout()
		_end()
		return
	var guard := 0.0
	while progress < 0.995 and guard < 2.0:
		guard += get_process_delta_time()
		await get_tree().process_frame
	progress = 1.0
	_refresh_readout()
	await get_tree().create_timer(0.18, true).timeout
	_fade_target = 0.0
	while _alpha > 0.001:
		await get_tree().process_frame
	_end()


func _end() -> void:
	_clear_stage_list()
	active = false
	visible = false
	_alpha = 0.0
	_fade_target = 0.0
	_root.modulate.a = 0.0
	finished.emit()


## Static preview used by the screenshot tool: show the overlay frozen at `stage_i` / `prog`.
func show_preview(title: String, stage_texts: Array[String], stage_i: int, prog: float) -> void:
	title_text = title
	stages = stage_texts.duplicate()
	active = true
	visible = true
	_title.text = title
	stage_index = stage_i
	progress = prog
	target = prog
	_stage_label.text = stages[stage_i]
	_rebuild_stage_list()
	_update_stage_list()
	_alpha = 1.0
	_fade_target = 1.0
	_root.modulate.a = 1.0
	_show_tip()
	_refresh_readout()
	_redraw()


# ---- internals ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	if not fast:
		_alpha = move_toward(_alpha, _fade_target, delta / FADE_TIME)
		_root.modulate.a = _alpha
		var k := 1.0 - exp(-5.5 * delta)
		progress = minf(target, progress + maxf((target - progress) * k, 0.0) + (delta * 0.02 if progress < target else 0.0))
		_refresh_readout()
	# rotate the tip footer
	_tip_timer += delta
	if _tip_timer >= TIP_PERIOD:
		_tip_timer = 0.0
		tip_index = (tip_index + 1) % TIPS.size()
		_show_tip()
	_tip_alpha = minf(1.0, _tip_alpha + delta * 3.0)
	_tip_label.modulate.a = _tip_alpha
	_redraw()


func _show_tip() -> void:
	_tip_label.text = "[center]%s[/center]" % TIPS[tip_index]
	_tip_alpha = 0.0
	_tip_timer = 0.0


func _refresh_readout() -> void:
	_percent.text = "%d%%" % roundi(progress * 100.0)


func _redraw() -> void:
	if _reticle != null:
		_reticle.queue_redraw()
		_bar.queue_redraw()


func _rebuild_stage_list() -> void:
	_clear_stage_list()
	for i in stages.size():
		var l := UiStyle.label("", 14, UiStyle.TEXT_DIM, false, 1)
		l.name = "Stage%d" % i
		_stage_list.add_child(l)
	_update_stage_list()


func _clear_stage_list() -> void:
	for c in _stage_list.get_children():
		_stage_list.remove_child(c)
		c.free()


func _update_stage_list() -> void:
	for i in _stage_list.get_child_count():
		var l: Label = _stage_list.get_child(i)
		var mark := "·"
		var col := Color(UiStyle.TEXT_DIM, 0.6)
		if i < stage_index:
			mark = "✓"
			col = Palette.GREEN
		elif i == stage_index:
			mark = "▶"
			col = UiStyle.CYAN
		l.text = "%s  %s" % [mark, stages[i]]
		l.add_theme_color_override("font_color", col)


# ---- custom drawing ------------------------------------------------------------------------------------

## Dark slate backdrop: vertical gradient, faint tactical grid and a vignette.
class _Backdrop extends Control:
	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color("070b11"))
		# soft radial glow behind the reticle
		var c := Vector2(s.x * 0.5, s.y * 0.43)
		for i in 14:
			var r := lerpf(s.y * 0.62, 40.0, float(i) / 13.0)
			draw_circle(c, r, Color(0.09, 0.2, 0.28, 0.035))
		var step := 56.0
		var gc := Color(0.22, 0.34, 0.46, 0.07)
		var x := 0.0
		while x < s.x:
			draw_line(Vector2(x, 0), Vector2(x, s.y), gc, 1.0)
			x += step
		var y := 0.0
		while y < s.y:
			draw_line(Vector2(0, y), Vector2(s.x, y), gc, 1.0)
			y += step
		# header / footer rules and corner brackets
		var m := 34.0
		var bc := Color(0.22, 0.85, 1.0, 0.5)
		for corner in [Vector2(m, m), Vector2(s.x - m, m), Vector2(m, s.y - m), Vector2(s.x - m, s.y - m)]:
			var sx := 1.0 if corner.x < s.x * 0.5 else -1.0
			var sy := 1.0 if corner.y < s.y * 0.5 else -1.0
			draw_line(corner, corner + Vector2(36 * sx, 0), bc, 2.0)
			draw_line(corner, corner + Vector2(0, 36 * sy), bc, 2.0)
		# vignette
		for i in 10:
			var a := 0.05 * (1.0 - float(i) / 10.0)
			draw_rect(Rect2(Vector2(-i * 20, -i * 12), s + Vector2(i * 40, i * 24)), Color(0, 0, 0, a), false, 80.0)


## Rotating tactical orbital reticle around a small planetary emblem; the amber arc tracks progress.
class _Reticle extends Control:
	var owner_screen: LoadingScreen

	func _draw() -> void:
		if owner_screen == null:
			return
		var t := owner_screen._time
		var c := size * 0.5
		var cy := Color(0.22, 0.85, 1.0)
		var dim := Color(0.22, 0.85, 1.0, 0.25)
		var am := Color(1.0, 0.72, 0.19)
		# planetary emblem: globe disc + lat/long ellipses
		var gr := 52.0
		draw_circle(c, gr, Color(0.06, 0.13, 0.19, 0.95))
		draw_arc(c, gr, 0, TAU, 64, Color(cy, 0.9), 2.0, true)
		for k in [-0.55, 0.0, 0.55]:
			var yy: float = c.y + k * gr
			var hw: float = gr * sqrt(maxf(0.0, 1.0 - k * k))
			draw_line(Vector2(c.x - hw, yy), Vector2(c.x + hw, yy), dim, 1.0)
		for k in 3:
			var ph := t * 0.9 + k * PI / 3.0
			var pts := PackedVector2Array()
			for j in 33:
				var a := -PI * 0.5 + PI * float(j) / 32.0
				pts.append(c + Vector2(sin(ph) * cos(a) * gr, sin(a) * gr))
			draw_polyline(pts, dim, 1.0, true)
		# static outer ring with 4 notches
		var r1 := 82.0
		draw_arc(c, r1, 0, TAU, 96, Color(cy, 0.35), 1.5, true)
		# rotating tick ring
		var r2 := 98.0
		for i in 48:
			var a := t * 0.5 + TAU * float(i) / 48.0
			var long := i % 4 == 0
			var d := Vector2(cos(a), sin(a))
			draw_line(c + d * (r2 - (9.0 if long else 4.0)), c + d * r2, Color(cy, 0.85 if long else 0.4), 2.0 if long else 1.0)
		# counter-rotating dashed ring
		var r3 := 114.0
		for i in 12:
			var a0 := -t * 0.8 + TAU * float(i) / 12.0
			draw_arc(c, r3, a0, a0 + TAU / 12.0 * 0.55, 8, Color(cy, 0.55), 2.0, true)
		# amber progress arc (starts at 12 o'clock)
		var r4 := 126.0
		draw_arc(c, r4, 0, TAU, 96, Color(1, 1, 1, 0.07), 4.0, true)
		var p := clampf(owner_screen.progress, 0.0, 1.0)
		if p > 0.002:
			draw_arc(c, r4, -PI * 0.5, -PI * 0.5 + TAU * p, maxi(8, int(96 * p)), am, 4.0, true)
			var tip := c + Vector2(cos(-PI * 0.5 + TAU * p), sin(-PI * 0.5 + TAU * p)) * r4
			draw_circle(tip, 5.0, Color.WHITE)
		# orbiting satellite
		var oa := t * 1.6
		var orbit := Vector2(cos(oa) * 70.0, sin(oa) * 22.0).rotated(-0.45)
		draw_circle(c + orbit, 4.0, am)
		# crosshair ticks
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var d2 := Vector2(cos(a), sin(a))
			draw_line(c + d2 * (r4 + 8.0), c + d2 * (r4 + 22.0), Color(cy, 0.9), 2.0)


## Segmented progress bar: slate track, cyan fill with moving highlight stripes and a bright leading edge.
class _Bar extends Control:
	var owner_screen: LoadingScreen

	func _draw() -> void:
		if owner_screen == null:
			return
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color("0a1118"))
		draw_rect(Rect2(Vector2.ZERO, s), Color("2b4258"), false, 1.0)
		var p := clampf(owner_screen.progress, 0.0, 1.0)
		var w := (s.x - 4.0) * p
		if w > 1.0:
			draw_rect(Rect2(2, 2, w, s.y - 4), Color(0.17, 0.68, 0.84))
			var off := fmod(owner_screen._time * 40.0, 24.0)
			var x := -24.0 + off
			while x < w:
				var x0 := maxf(0.0, x)
				var x1 := minf(w, x + 10.0)
				if x1 > x0:
					draw_rect(Rect2(2 + x0, 2, x1 - x0, s.y - 4), Color(1, 1, 1, 0.12))
				x += 24.0
			draw_rect(Rect2(2 + w - 3.0, 2, 3.0, s.y - 4), Color(0.85, 0.97, 1.0))
		# segment ticks every 10%
		for i in range(1, 10):
			var xx := 2.0 + (s.x - 4.0) * float(i) / 10.0
			draw_line(Vector2(xx, 2), Vector2(xx, s.y - 2), Color(0, 0, 0, 0.35), 1.0)
