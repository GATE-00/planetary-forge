class_name OrderVisuals
extends Node3D
## Selection rings under every selected unit/building plus surface-conforming order lines and pulsing
## waypoint rings: green = Move, red = Attack / Attack-Move, cyan = Patrol (queued legs included).

const MOVE_COLOR := Color(0.32, 1.0, 0.5, 0.9)
const ATTACK_COLOR := Color(1.0, 0.32, 0.26, 0.9)
const PATROL_COLOR := Color(0.28, 0.9, 1.0, 0.9)
const ASSIST_COLOR := Color(1.0, 0.76, 0.22, 0.9)
const SELECT_COLOR := Color(0.4, 1.0, 0.6, 0.95)
const ENEMY_SELECT_COLOR := Color(1.0, 0.35, 0.3, 0.95)

var main: Node
var planet: Planet
var mesh_instance: MeshInstance3D
var _t := 0.0
var last_selection_rings := 0
var last_order_lines := 0
var last_waypoints := 0
var last_line_colors: Array = []


func setup(m: Node) -> void:
	main = m
	planet = m.planet
	mesh_instance = SurfaceDraw.make_instance(self)


static func order_color(order: int) -> Color:
	match order:
		UnitBase.Order.ATTACK, UnitBase.Order.ATTACK_MOVE: return ATTACK_COLOR
		UnitBase.Order.PATROL: return PATROL_COLOR
		UnitBase.Order.ASSIST: return ASSIST_COLOR
	return MOVE_COLOR


static func selection_radius(u: UnitBase) -> float:
	if u is BuildingBase:
		return u.footprint_radius + 1.0
	return clampf(u.scale_meters * 0.6, 1.4, 60.0)


func _process(delta: float) -> void:
	_t += delta
	if main != null:
		rebuild()


func rebuild() -> void:
	if mesh_instance == null:
		return
	var im := mesh_instance.mesh as ImmediateMesh
	im.clear_surfaces()
	last_selection_rings = 0
	last_order_lines = 0
	last_waypoints = 0
	last_line_colors.clear()
	visible = not main.strategic_mode
	if main.strategic_mode:
		return
	var sel: Array = main.get_selection()
	if sel.is_empty():
		return
	var pulse := 0.5 + 0.5 * sin(_t * 6.0)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := 0
	for u in sel:
		var r := selection_radius(u)
		var col := SELECT_COLOR if u.team == 0 else ENEMY_SELECT_COLOR
		any += SurfaceDraw.ribbon(im, SurfaceDraw.ring_points(planet, u.position, r, clampi(int(r * 6.0), 24, 96)),
				clampf(r * 0.08, 0.12, 2.5), col, true)
		last_selection_rings += 1
		if u.is_structure() or u.team != 0:
			continue
		any += _draw_orders(im, u, pulse)
	if any == 0:
		# keep the surface valid: a degenerate, fully transparent triangle
		im.surface_set_color(Color(0, 0, 0, 0))
		for i in 3:
			im.surface_add_vertex(Vector3.ZERO)
	im.surface_end()


func _leg(im: ImmediateMesh, a: Vector3, b: Vector3, col: Color) -> int:
	last_order_lines += 1
	last_line_colors.append(col)
	return SurfaceDraw.ribbon(im, SurfaceDraw.path_points(planet, a, b, 3.0), 0.22, col)


func _waypoint(im: ImmediateMesh, p: Vector3, col: Color, pulse: float, base := 1.2) -> int:
	last_waypoints += 1
	var r := base + 0.35 * pulse
	return SurfaceDraw.ribbon(im, SurfaceDraw.ring_points(planet, p, r, 28), 0.2, Color(col, 0.55 + 0.4 * pulse), true)


func _draw_orders(im: ImmediateMesh, u: UnitBase, pulse: float) -> int:
	var n := 0
	var from := u.position
	match u.order:
		UnitBase.Order.MOVE, UnitBase.Order.ATTACK_MOVE:
			if u.order_point != null:
				var c := order_color(u.order)
				n += _leg(im, from, u.order_point, c)
				n += _waypoint(im, u.order_point, c, pulse)
				from = u.order_point
		UnitBase.Order.ATTACK:
			if u._target_alive(u.attack_target):
				var t: UnitBase = u.attack_target
				n += _leg(im, from, t.position, ATTACK_COLOR)
				n += _waypoint(im, t.position, ATTACK_COLOR, pulse, selection_radius(t) + 0.6)
				from = t.position
		UnitBase.Order.ASSIST:
			if u._target_alive(u.assist_target):
				var at: UnitBase = u.assist_target
				n += _leg(im, from, at.position, ASSIST_COLOR)
				n += _waypoint(im, at.position, ASSIST_COLOR, pulse, selection_radius(at) + 0.6)
				from = at.position
		UnitBase.Order.PATROL:
			if u.order_point != null and u.patrol_origin != null:
				n += _leg(im, from, u.order_point, PATROL_COLOR)
				n += _leg(im, u.order_point, u.patrol_origin, PATROL_COLOR)
				n += _waypoint(im, u.order_point, PATROL_COLOR, pulse)
				n += _waypoint(im, u.patrol_origin, PATROL_COLOR, pulse)
				from = u.order_point
	for q in u.order_queue:
		var c2 := order_color(q.order)
		var p: Variant = q.point
		if (q.order == UnitBase.Order.ATTACK or q.order == UnitBase.Order.ASSIST) and q.target != null and is_instance_valid(q.target):
			p = q.target.position
		if p == null:
			continue
		n += _leg(im, from, p, Color(c2, 0.6))
		n += _waypoint(im, p, c2, pulse, 0.9)
		from = p
	return n
