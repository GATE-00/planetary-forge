class_name RailNetwork
extends Node3D
## Ironclad Syndicate rail tracks: physical dual rails on cross-ties laid between two facilities.
## Laying track costs UNREFINED METAL (raw ore, ORE_PER_SEGMENT per SEGMENT_LEN m) drawn from the
## Storage Depots / extractor outputs - never refined metal. Refuses if there is not enough ore,
## if the route crosses mountains or sea, or if it is longer than MAX_LENGTH.
## Station-owned bay trains (FactoryBuilding rail stations) route along the track graph.

const SEGMENT_LEN := 8.0
const ORE_PER_SEGMENT := 2.0
const MAX_LENGTH := 700.0
const LIFT := 0.12

var planet: Planet
var manager: Node
var tracks: Array = []            ## [{a, b, length, points: Array[Vector3], cost, node}]
var ore_spent := 0.0
var last_error := ""


func setup(p: Planet, m: Node) -> void:
	planet = p
	manager = m
	p.rail_network = self
	if m != null:
		m.rail_network = self


static func ground_path_clear(p: Planet, a: BuildingBase, b: BuildingBase) -> bool:
	var dist := p.great_circle_distance(a.position, b.position)
	var da := a.position.normalized()
	var db := b.position.normalized()
	var steps := maxi(2, int(dist / 6.0))
	for i in range(1, steps):
		var t := i / float(steps)
		var along := t * dist
		if along < a.footprint_radius + 2.0 or dist - along < b.footprint_radius + 2.0:
			continue
		var dir := da.slerp(db, t) if da.dot(db) < 0.9999 else da
		var ter := p.get_terrain_at(dir)
		if ter == PlanetGenerator.TerrainType.MOUNTAINS or ter == PlanetGenerator.TerrainType.DEEP_SEA \
				or ter == PlanetGenerator.TerrainType.SHALLOW_SEA:
			return false
	return true


func track_cost(a: BuildingBase, b: BuildingBase) -> float:
	var l := planet.great_circle_distance(a.position, b.position)
	return ceilf(l / SEGMENT_LEN) * ORE_PER_SEGMENT


func has_track(a: BuildingBase, b: BuildingBase) -> bool:
	for t in tracks:
		if (t.a == a and t.b == b) or (t.a == b and t.b == a):
			return true
	return false


func can_lay(a: BuildingBase, b: BuildingBase) -> bool:
	last_error = ""
	if a == null or b == null or a == b or not is_instance_valid(a) or not is_instance_valid(b):
		last_error = "INVALID ENDPOINTS"
	elif has_track(a, b):
		last_error = "TRACK EXISTS"
	elif planet.great_circle_distance(a.position, b.position) > MAX_LENGTH:
		last_error = "TOO LONG"
	elif not ground_path_clear(planet, a, b):
		last_error = "BLOCKED BY TERRAIN"
	elif manager == null or manager.ore_available() + 1e-4 < track_cost(a, b):
		last_error = "NEED %d ORE" % roundi(track_cost(a, b))
	return last_error == ""


## Lay a track paid in raw ore. Returns true on success (see last_error otherwise).
func lay_track(a: BuildingBase, b: BuildingBase) -> bool:
	if not can_lay(a, b):
		return false
	var cost := track_cost(a, b)
	var paid: float = manager.spend_ore(cost)
	ore_spent += paid
	_add_track(a, b, cost)
	return true


func _add_track(a: BuildingBase, b: BuildingBase, cost: float) -> Dictionary:
	var l := planet.great_circle_distance(a.position, b.position)
	var pts: Array[Vector3] = []
	var steps := maxi(2, int(ceil(l / 3.0)))
	var da := a.position.normalized()
	var db := b.position.normalized()
	for i in steps + 1:
		var d := da.slerp(db, i / float(steps)) if da.dot(db) < 0.99999 else da
		pts.append(planet.snap_to_surface(d))
	var t := {"a": a, "b": b, "length": l, "points": pts, "cost": cost, "node": null}
	tracks.append(t)
	t.node = _build_visual(pts, l)
	return t


func _prune() -> void:
	for t in tracks.duplicate():
		if not is_instance_valid(t.a) or not is_instance_valid(t.b) or not t.a.is_alive() or not t.b.is_alive():
			if t.node != null and is_instance_valid(t.node):
				t.node.queue_free()
			tracks.erase(t)


func neighbors(b: BuildingBase) -> Array:
	var out: Array = []
	for t in tracks:
		if t.a == b:
			out.append(t.b)
		elif t.b == b:
			out.append(t.a)
	return out


func is_on_network(b: BuildingBase) -> bool:
	return not neighbors(b).is_empty()


## Building sequence a .. b over the track graph (BFS), or [] when not connected.
func building_path(a: BuildingBase, b: BuildingBase) -> Array:
	_prune()
	if a == b:
		return [a]
	var prev := {a: null}
	var q: Array = [a]
	while not q.is_empty():
		var c = q.pop_front()
		for n in neighbors(c):
			if not prev.has(n):
				prev[n] = c
				if n == b:
					var out: Array = [b]
					var x = c
					while x != null:
						out.push_front(x)
						x = prev[x]
					return out
				q.append(n)
	return []


func connected(a: BuildingBase, b: BuildingBase) -> bool:
	return not building_path(a, b).is_empty()


## Dense surface waypoints along the tracks from a to b ([] when not connected).
func path_points(a: BuildingBase, b: BuildingBase) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var bp := building_path(a, b)
	for i in range(bp.size() - 1):
		for t in tracks:
			if t.a == bp[i] and t.b == bp[i + 1]:
				out.append_array(t.points)
			elif t.b == bp[i] and t.a == bp[i + 1]:
				var r: Array[Vector3] = t.points.duplicate()
				r.reverse()
				out.append_array(r)
	return out


## Nearest building on the rail graph to `p` (or null).
func nearest_rail_building(p: Vector3) -> BuildingBase:
	var best: BuildingBase = null
	var bd := INF
	for t in tracks:
		for b in [t.a, t.b]:
			if is_instance_valid(b):
				var d := planet.great_circle_distance(p, b.position)
				if d < bd:
					bd = d
					best = b
	return best


func total_length() -> float:
	var s := 0.0
	for t in tracks:
		s += t.length
	return s


func _build_visual(pts: Array[Vector3], length: float) -> Node3D:
	var root := Node3D.new()
	root.name = "RailTrack%d" % tracks.size()
	add_child(root)
	var ties := SurfaceTool.new()
	ties.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails := SurfaceTool.new()
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ballast := SurfaceTool.new()
	ballast.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frames: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[mini(i + 1, pts.size() - 1)] if i < pts.size() - 1 else p + (p - pts[i - 1])
		var up := p.normalized()
		var tng := (q - p)
		tng = (tng - up * tng.dot(up)).normalized()
		var side := tng.cross(up).normalized()
		frames.append([p + up * LIFT, side, tng, up])
	var n_ties := maxi(4, int(length / 1.5))
	for s in n_ties + 1:
		var fi := clampi(int(round(s / float(n_ties) * (frames.size() - 1))), 0, frames.size() - 1)
		var f: Array = frames[fi]
		var c: Vector3 = f[0]
		var b := Basis(f[1], f[3], (f[1] as Vector3).cross(f[3]))
		ties.append_from(MeshBuilder.beveled_box(Vector3(2.4, 0.18, 0.35), 0.02), 0, Transform3D(b, c + (f[3] as Vector3) * 0.05))
	for i in range(1, frames.size()):
		var f0: Array = frames[i - 1]
		var f1: Array = frames[i]
		for side in [-0.6, 0.6]:
			var c0: Vector3 = f0[0] + f0[1] * side + f0[3] * 0.22
			var c1: Vector3 = f1[0] + f1[1] * side + f1[3] * 0.22
			rails.set_normal(f1[3])
			for v in [c0 - f0[1] * 0.07, c0 + f0[1] * 0.07, c1 - f1[1] * 0.07, c0 + f0[1] * 0.07, c1 + f1[1] * 0.07, c1 - f1[1] * 0.07]:
				rails.add_vertex(v)
		ballast.set_normal(f1[3])
		var w := 1.7
		for v in [f0[0] - f0[1] * w, f0[0] + f0[1] * w, f1[0] - f1[1] * w, f0[0] + f0[1] * w, f1[0] + f1[1] * w, f1[0] - f1[1] * w]:
			ballast.add_vertex(v - (f1[3] as Vector3) * 0.04)
	_add_mesh(root, ballast.commit(), Color(0.2, 0.19, 0.18), 0.0, 0.1)
	_add_mesh(root, ties.commit(), Color(0.22, 0.18, 0.14), 0.0, 0.2)
	_add_mesh(root, rails.commit(), Color(0.62, 0.64, 0.68), 0.0, 0.9)
	return root


func _add_mesh(parent: Node3D, mesh: Mesh, color: Color, emission: float, metallic := 0.2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Re-lay every track on regenerated terrain.
func rebuild_visuals() -> void:
	var old := tracks.duplicate()
	tracks.clear()
	for t in old:
		if t.node != null and is_instance_valid(t.node):
			t.node.free()
		if is_instance_valid(t.a) and is_instance_valid(t.b):
			_add_track(t.a, t.b, t.cost)
