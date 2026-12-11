class_name StrategicOverlay
extends Control
## Strategic CRT mode tactical layer: one lightweight `_draw()` Control that projects every
## unit, structure, resource node and logistics link to screen space and draws crisp NATO-style
## symbols. Entities on the far side of the planet are skipped.

var main: Node
var camera: Camera3D
var planet: Planet


func setup(m: Node) -> void:
	main = m
	camera = m.camera
	planet = m.planet
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


## Horizon test: a point on the sphere surface is visible when its outward normal faces the camera.
static func facing_camera(cam_pos: Vector3, p: Vector3) -> bool:
	return p.normalized().dot(cam_pos - p) > 0.0


func project(p: Vector3) -> Variant:
	if camera.is_position_behind(p) or not facing_camera(camera.global_position, p):
		return null
	return camera.unproject_position(p)


func _draw() -> void:
	if main == null or camera == null or not camera.is_inside_tree():
		return
	_draw_links()
	for n in main.manager.resource_nodes:
		if is_instance_valid(n):
			var sp: Variant = project(n.position)
			if sp != null:
				_sym_resource_node(sp, n)
	for u in get_tree().get_nodes_in_group("units"):
		if not (u is UnitBase) or not is_instance_valid(u) or not u.is_alive():
			continue
		var sp2: Variant = project(u.position)
		if sp2 == null:
			continue
		_draw_unit(sp2, u)
	_draw_range_rings()
	for sel in main.get_selection():
		var ssp: Variant = project(sel.position)
		if ssp != null:
			_selection_brackets(ssp, 16.0 if not (sel is MountainExperimental) else 28.0)


## 2D-projected equivalents of the 3D range rings (which are hidden in Strategic CRT mode).
func _draw_range_rings() -> void:
	if main.range_overlay == null:
		return
	for r in main.range_overlay.ring_list():
		var pts: PackedVector3Array = r[0]
		var col: Color = r[1]
		var step := maxi(1, pts.size() / 64)
		var line := PackedVector2Array()
		var i := 0
		while i <= pts.size():
			var sp: Variant = project(pts[i % pts.size()])
			if sp == null:
				if line.size() >= 2:
					draw_polyline(line, col, 1.4)
				line = PackedVector2Array()
			else:
				line.append(sp)
			i += step
		if line.size() >= 2:
			draw_polyline(line, col, 1.4)


func _team_color(u: UnitBase) -> Color:
	return Palette.CYAN if u.team == 0 else Palette.RED


func _draw_unit(sp: Vector2, u: UnitBase) -> void:
	var col := _team_color(u)
	if u is MountainExperimental:
		_sym_titan(sp, col)
	elif u is SpiderBot:
		_sym_spider(sp, col)
	elif u is AirUnit:
		_sym_air(sp, col)
	elif u is NavalUnit:
		_sym_naval(sp, col)
	elif u is InfantryBattalion:
		_sym_infantry(sp, col)
	elif u is TankUnit:
		_sym_tank(sp, col)
	elif u is BuildingBase:
		match u.building_type:
			BuildingBase.BuildingType.MASS_EXTRACTOR: _sym_extractor(sp, Palette.AMBER)
			BuildingBase.BuildingType.MASS_STORAGE: _sym_storage(sp, col)
			BuildingBase.BuildingType.POWER_GENERATOR: _sym_power(sp, Palette.AMBER)
			BuildingBase.BuildingType.PROCESSOR: _sym_factory(sp, Palette.AMBER, false)
			BuildingBase.BuildingType.FACTORY: _sym_factory(sp, col, true)
			BuildingBase.BuildingType.POINT_DEFENSE: _sym_turret(sp, col)
			BuildingBase.BuildingType.SHIELD_GENERATOR: _sym_shield(sp, u)
			BuildingBase.BuildingType.WALL: _sym_wall(sp, u)
			BuildingBase.BuildingType.FABRICATOR: _sym_factory(sp, Palette.GREEN, false)
			BuildingBase.BuildingType.MONOLITH: _sym_monolith(sp)


# ---- symbols (all drawn with a soft glow pass + a crisp pass) ---------------------------

func _poly(points: PackedVector2Array, col: Color, w := 1.6) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, Color(col, 0.22), w * 3.0)
	draw_polyline(closed, col, w)


func _sym_infantry(c: Vector2, col: Color) -> void:
	var s := 6.0
	for dy in [-2.5, 2.5]:
		var pts := PackedVector2Array([c + Vector2(-s, s * 0.55 + dy), c + Vector2(0, -s * 0.55 + dy), c + Vector2(s, s * 0.55 + dy)])
		draw_polyline(pts, Color(col, 0.22), 4.5)
		draw_polyline(pts, col, 1.6)
	draw_circle(c + Vector2(0, -s - 2), 1.6, col)


func _sym_tank(c: Vector2, col: Color) -> void:
	var s := 6.5
	_poly(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), col)
	draw_circle(c, 1.8, col)


func _sym_titan(c: Vector2, col: Color) -> void:
	for ring in [[20.0, 2.2], [12.0, 1.8]]:
		var pts := PackedVector2Array()
		for i in 6:
			var a := i * TAU / 6.0 + PI / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * ring[0])
		_poly(pts, col, ring[1])
	for i in 6:
		var a := i * TAU / 6.0 + PI / 6.0
		draw_line(c + Vector2(cos(a), sin(a)) * 12.0, c + Vector2(cos(a), sin(a)) * 20.0, Color(col, 0.8), 1.2)
	draw_circle(c, 7.0, Color(Palette.AMBER, 0.25))
	draw_circle(c, 4.0, Palette.AMBER)
	draw_arc(c, 27.0, 0, TAU, 48, Color(col, 0.18), 1.0)    # shield halo


func _sym_extractor(c: Vector2, col: Color) -> void:
	var s := 6.0
	_poly(PackedVector2Array([c + Vector2(-s, -s), c + Vector2(s, -s), c + Vector2(s, s), c + Vector2(-s, s)]), col)
	draw_arc(c, 3.2, 0, TAU, 20, col, 1.5)


func _sym_resource_node(c: Vector2, n: ResourceNode) -> void:
	var col := Palette.CYAN.lerp(Palette.GREEN, 0.3) if n.node_kind == ResourceNode.NodeKind.METAL_DEPOSIT else Palette.AMBER
	draw_arc(c, 7.0, 0, TAU, 24, Color(col, 0.25), 4.0)
	draw_arc(c, 7.0, 0, TAU, 24, col, 1.3)
	draw_circle(c, 1.6, col)


func _sym_storage(c: Vector2, col: Color) -> void:
	draw_rect(Rect2(c - Vector2(3.5, 3.5), Vector2(7, 7)), Color(col, 0.25).lightened(0.1))
	draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), col)


func _sym_power(c: Vector2, col: Color) -> void:
	var s := 6.5
	var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
	draw_colored_polygon(pts, Color(col, 0.85))
	draw_polyline(PackedVector2Array([c + Vector2(1.5, -4), c + Vector2(-1.5, 0.5), c + Vector2(1.5, 0.5), c + Vector2(-1.5, 4.5)]), Palette.OBSIDIAN, 1.6)


func _sym_factory(c: Vector2, col: Color, is_factory: bool) -> void:
	var pts := PackedVector2Array([c + Vector2(-7, 5), c + Vector2(-5, -4), c + Vector2(5, -4), c + Vector2(7, 5)])
	_poly(pts, col)
	if is_factory:
		draw_polyline(PackedVector2Array([c + Vector2(-5, -4), c + Vector2(-2.5, -7), c + Vector2(0, -4), c + Vector2(2.5, -7), c + Vector2(5, -4)]), col, 1.4)
	else:
		draw_line(c + Vector2(3, -4), c + Vector2(3, -8), col, 2.0)
	draw_circle(c + Vector2(0, 1), 1.6, col)


func _sym_turret(c: Vector2, col: Color) -> void:
	draw_arc(c, 5.0, 0, TAU, 20, col, 1.4)
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * 3.0, c + d * 8.0, col, 1.4)
	draw_circle(c, 1.2, col)


func _sym_shield(c: Vector2, b: BuildingBase) -> void:
	var r := _screen_radius(b, ShieldGenerator.DOME_RADIUS)
	draw_arc(c, r, 0, TAU, 48, Color(Palette.CYAN, 0.12), 6.0)
	draw_arc(c, r, 0, TAU, 48, Color(Palette.CYAN, 0.55), 1.2)
	draw_arc(c, 6.0, PI, TAU, 16, Palette.CYAN, 2.0)
	draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), Palette.CYAN, 1.4)


func _sym_wall(c: Vector2, b: BuildingBase) -> void:
	var east := b.global_transform.basis.x * 6.0
	var a: Variant = project(b.position - east)
	var z: Variant = project(b.position + east)
	if a == null or z == null:
		a = c + Vector2(-5, 0)
		z = c + Vector2(5, 0)
	draw_line(a, z, Color(Palette.STEEL, 0.35), 7.0)
	draw_line(a, z, Palette.STEEL.lightened(0.25), 3.0)


func _screen_radius(b: BuildingBase, meters: float) -> float:
	var tangent := b.global_transform.basis.x * meters
	var p0: Variant = project(b.position)
	var p1 := camera.unproject_position(b.position + tangent)
	return (p1 - p0).length() if p0 != null else 10.0


func _selection_brackets(c: Vector2, r: float) -> void:
	var l := r * 0.5
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := c + Vector2(sx * r, sy * r)
			draw_line(corner, corner - Vector2(sx * l, 0), Palette.GREEN, 1.6)
			draw_line(corner, corner - Vector2(0, sy * l), Palette.GREEN, 1.6)


## Rail tracks + truck-built roads drawn as glowing lines (there are no stream routes any more).
func _draw_links() -> void:
	if main.rails != null:
		for t in main.rails.tracks:
			_draw_polyline3d(t.points)
	if main.roads != null:
		var rn: RoadNetwork = main.roads
		for i in rn.nodes.size():
			for j in rn.edges[i]:
				if j > i:
					_draw_polyline3d([rn.nodes[i], rn.nodes[j]], true)


func _draw_polyline3d(points: Array, subtle := false) -> void:
	var pts := PackedVector2Array()
	var stride := maxi(1, points.size() / 12)
	for k in range(0, points.size(), stride):
		var sp: Variant = project(points[k])
		if sp == null:
			if pts.size() > 1:
				_draw_line_glow(pts, subtle)
			pts = PackedVector2Array()
			continue
		pts.append(sp)
	var last: Variant = project(points[-1])
	if last != null:
		pts.append(last)
	if pts.size() > 1:
		_draw_line_glow(pts, subtle)


## Rail lines keep the cyan glow; roads are drawn as quiet weathered-grey lines.
func _draw_line_glow(pts: PackedVector2Array, subtle := false) -> void:
	if subtle:
		draw_polyline(pts, Color(0.62, 0.66, 0.7, 0.10), 3.0)
		draw_polyline(pts, Color(0.68, 0.72, 0.76, 0.42), 1.0)
		return
	draw_polyline(pts, Color(Palette.CYAN, 0.16), 4.0)
	draw_polyline(pts, Color(Palette.CYAN, 0.65), 1.0)


func _sym_spider(c: Vector2, col: Color) -> void:
	draw_circle(c, 2.6, col)
	for i in 6:
		var a := i * TAU / 6.0 + PI / 6.0
		var k := c + Vector2(cos(a), sin(a)) * 5.0 + Vector2(0, -2.0)
		var f := c + Vector2(cos(a), sin(a)) * 8.0
		draw_polyline(PackedVector2Array([c, k, f]), Color(col, 0.22), 4.0)
		draw_polyline(PackedVector2Array([c, k, f]), col, 1.3)


func _sym_air(c: Vector2, col: Color) -> void:
	_poly(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 5), c + Vector2(0, 2), c + Vector2(-7, 5)]), col)


func _sym_naval(c: Vector2, col: Color) -> void:
	_poly(PackedVector2Array([c + Vector2(-9, -2), c + Vector2(9, -2), c + Vector2(6, 4), c + Vector2(-6, 4)]), col)
	draw_line(c + Vector2(0, -2), c + Vector2(0, -7), col, 1.4)


func _sym_monolith(c: Vector2) -> void:
	var col := Color("ffcf5a")
	_poly(PackedVector2Array([c + Vector2(0, -10), c + Vector2(6, 6), c + Vector2(-6, 6)]), col, 1.8)
	draw_circle(c + Vector2(0, 1), 2.0, Palette.CYAN)
