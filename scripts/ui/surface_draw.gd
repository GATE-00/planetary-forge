class_name SurfaceDraw
extends RefCounted
## Helpers that build crisp surface-conforming ribbons (range rings, order lines, waypoint and
## selection rings) into an ImmediateMesh. Points are sampled on the terrain and lifted slightly so
## nothing clips into hills or sinks below the planet's curvature.


static func make_material(no_depth := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = no_depth
	m.render_priority = 2
	return m


static func make_instance(parent: Node, no_depth := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mi.material_override = make_material(no_depth)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Lift above terrain: grows a little with radius so large rings stay above rolling hills.
static func lift_for(radius: float) -> float:
	return 0.35 + radius * 0.004


## Closed ring of `radius` meters (great-circle distance) around `center`, conforming to terrain.
static func ring_points(planet: Planet, center: Vector3, radius: float, segments := -1) -> PackedVector3Array:
	var pts := PackedVector3Array()
	if planet == null or radius <= 0.0:
		return pts
	var n := segments if segments > 0 else clampi(int(radius * 0.8), 40, 180)
	var lift := lift_for(radius)
	for k in n:
		var a := TAU * k / n
		var p := planet.point_from_offset(center, cos(a) * radius, sin(a) * radius)
		pts.append(planet.snap_to_surface(p, lift))
	return pts


## Great-circle path from a to b sampled every ~`step` meters, conforming to terrain.
static func path_points(planet: Planet, a: Vector3, b: Vector3, step := 3.0, lift := 0.45) -> PackedVector3Array:
	var pts := PackedVector3Array()
	if planet == null:
		return pts
	var da := a.normalized()
	var db := b.normalized()
	var dist := planet.great_circle_distance(a, b)
	var n := clampi(ceili(dist / step), 1, 120)
	for i in n + 1:
		var d := da.slerp(db, float(i) / n) if da.dot(db) < 0.999999 else da
		pts.append(planet.snap_to_surface(d, lift))
	return pts


## Flat ribbon lying on the surface along `pts` (closed = ring). `dash` > 0 skips every other segment.
static func ribbon(im: ImmediateMesh, pts: PackedVector3Array, width: float, color: Color, closed := false, dash := false) -> int:
	var n := pts.size()
	if n < 2:
		return 0
	var segs := n if closed else n - 1
	var drawn := 0
	for i in segs:
		if dash and i % 2 == 1:
			continue
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var t := b - a
		if t.length_squared() < 1e-8:
			continue
		var up := ((a + b) * 0.5).normalized()
		var side := t.cross(up).normalized() * width * 0.5
		im.surface_set_color(color)
		im.surface_add_vertex(a - side)
		im.surface_add_vertex(a + side)
		im.surface_add_vertex(b + side)
		im.surface_add_vertex(a - side)
		im.surface_add_vertex(b + side)
		im.surface_add_vertex(b - side)
		drawn += 1
	return drawn
