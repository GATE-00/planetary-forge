class_name SelectionOverlay
extends Control
## Screen-space RTS feedback: the dark-slate / cyan drag-selection marquee and the armed-order
## cursor hint ("ATTACK-MOVE: left-click destination").

const FILL := Color(0.07, 0.11, 0.15, 0.28)
const BORDER := Color(0.22, 0.85, 1.0, 0.95)

var main: Node


func setup(m: Node) -> void:
	main = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main == null:
		return
	if main.dragging:
		var r: Rect2 = main.drag_rect()
		draw_rect(r, FILL, true)
		draw_rect(r, Color(BORDER, 0.25), false, 4.0)
		draw_rect(r, BORDER, false, 1.5)
		var k := minf(10.0, minf(r.size.x, r.size.y) * 0.3)
		for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var sx := 1.0 if c.x == r.position.x else -1.0
			var sy := 1.0 if c.y == r.position.y else -1.0
			draw_line(c, c + Vector2(sx * k, 0), Color.WHITE, 2.0)
			draw_line(c, c + Vector2(0, sy * k), Color.WHITE, 2.0)
	if main.order_mode != "":
		var mp := get_viewport().get_mouse_position()
		var label := "ATTACK-MOVE" if main.order_mode == "attack_move" else "PATROL"
		var col := Palette.RED if main.order_mode == "attack_move" else Palette.CYAN
		draw_arc(mp, 9.0, 0.0, TAU, 24, col, 1.5)
		draw_line(mp + Vector2(-14, 0), mp + Vector2(-5, 0), col, 1.5)
		draw_line(mp + Vector2(5, 0), mp + Vector2(14, 0), col, 1.5)
		draw_string(get_theme_default_font(), mp + Vector2(16, -10), label + ": left-click target", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
