class_name LogisticsLink
extends Node3D
## Faction-specific metal logistics route between two buildings. There are no conveyor belts:
## every faction moves metal with its own carrier system (FactionTypes.LogisticsMode):
##
##   TRUCK_ROUTE   (Terran Vanguard)    haul trucks drive over plains / forest / hills; no track
##                                      needed, medium capacity, blocked by mountains and seas.
##   AIRSHIP_ROUTE (Zephyr Collective)  low-capacity cargo airships fly straight over impassable
##                                      mountains and seas at altitude (vulnerable to AA).
##   RAIL_TRACK    (Ironclad Syndicate) a physical dual-rail track is laid, then long armored
##                                      freight trains run on it - highest bulk throughput.
##   ALL_IN_ONE    (Helios Ascendancy)  no routes at all: see AllInOneMetalFacility.
##
## Carrier progress is stored in packed arrays and advanced in one parallel batch per tick by
## ResourceManager / SimScheduler; this node only dispatches, delivers and renders carriers.

const M := FactionTypes.LogisticsMode
const MAX_CARRIERS := 64
## Per-mode carrier stats: capacity per trip, dispatch interval (s), speed (m/s), max route length (m).
const MODE_STATS := {
	M.TRUCK_ROUTE: {"capacity": 3.0, "interval": 0.9, "speed": 12.0, "max_length": 420.0},
	M.AIRSHIP_ROUTE: {"capacity": 1.5, "interval": 0.8, "speed": 16.0, "max_length": 1400.0},
	M.RAIL_TRACK: {"capacity": 10.0, "interval": 2.0, "speed": 20.0, "max_length": 700.0},
}
const AIRSHIP_ALTITUDE := 22.0      ## above the highest terrain crossed
const ROAD_LIFT := 0.35

var mode: int = M.TRUCK_ROUTE
var from_b: BuildingBase
var to_b: BuildingBase
var kind_filter := -1            ## -1 = any kind the target accepts
var planet: Planet
var speed := 12.0
var capacity := 3.0
var interval := 0.9
var length := 1.0
var progress := PackedFloat32Array()
var kinds := PackedInt32Array()
var amounts := PackedFloat32Array()
var delivered_total := 0.0
var trips := 0
var _since_spawn := 0.0
var _rr := 0
var _mm: MultiMesh
var _dir_a: Vector3
var _dir_b: Vector3
var _cruise := 0.0


static func mode_name(m: int) -> String:
	return FactionTypes.LOGISTICS_NAMES[m]


static func route_length(p: Planet, a: BuildingBase, b: BuildingBase) -> float:
	return p.great_circle_distance(a.position, b.position)


## Ground routes (trucks, rail) need passable land the whole way; the endpoints' own footprints
## are ignored so an offshore platform can still be served from the beach.
static func ground_path_clear(p: Planet, a: BuildingBase, b: BuildingBase) -> bool:
	var dist := route_length(p, a, b)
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


## Can a route of `link_mode` connect a and b?
static func is_route_valid(p: Planet, a: BuildingBase, b: BuildingBase, link_mode: int) -> bool:
	if not MODE_STATS.has(link_mode) or a == b:
		return false
	if route_length(p, a, b) > float(MODE_STATS[link_mode].max_length):
		return false
	if link_mode == M.AIRSHIP_ROUTE:
		return true
	return ground_path_clear(p, a, b)


static func create(p: Planet, a: BuildingBase, b: BuildingBase, filter := -1, link_mode: int = M.TRUCK_ROUTE) -> LogisticsLink:
	var l := LogisticsLink.new()
	l.planet = p
	l.from_b = a
	l.to_b = b
	l.kind_filter = filter
	l.mode = link_mode if MODE_STATS.has(link_mode) else M.TRUCK_ROUTE
	var st: Dictionary = MODE_STATS[l.mode]
	l.capacity = st.capacity
	l.interval = st.interval
	l.speed = st.speed
	l.name = "%s_%s" % [mode_name(l.mode).replace(" ", ""), str(l.get_instance_id())]
	l.refresh_geometry()
	return l


func refresh_geometry() -> void:
	_dir_a = from_b.position.normalized()
	_dir_b = to_b.position.normalized()
	length = maxf(1.0, planet.great_circle_distance(from_b.position, to_b.position))
	if mode == M.AIRSHIP_ROUTE:
		var top := 0.0
		for i in 17:
			var t := i / 16.0
			var d := _dir_a.slerp(_dir_b, t) if _dir_a.dot(_dir_b) < 0.9999 else _dir_a
			top = maxf(top, planet.get_elevation_at(d))
		_cruise = top + AIRSHIP_ALTITUDE


## Nominal metal throughput (units/s) when the source is saturated.
func nominal_throughput() -> float:
	return capacity / interval


func progress_rate() -> float:
	return speed / length


func arc_point(t: float) -> Vector3:
	var dir := _dir_a.slerp(_dir_b, t) if _dir_a.dot(_dir_b) < 0.9999 else _dir_a
	if mode == M.AIRSHIP_ROUTE:
		var a := planet.get_elevation_at(_dir_a) + 6.0
		var b := planet.get_elevation_at(_dir_b) + 6.0
		var climb := smoothstep(0.0, 0.18, t) * smoothstep(1.0, 0.82, t)
		return dir * lerpf(lerpf(a, b, t), _cruise, climb)
	return dir * (planet.get_elevation_at(dir) + ROAD_LIFT)


## Dispatch a carrier (truck / airship / train) loaded from the source if the target can take it.
func spawn_tick(dt: float) -> void:
	_since_spawn += dt
	if _since_spawn < interval or progress.size() >= MAX_CARRIERS:
		return
	var order: Array = [ResourceTypes.Kind.ALLOY_COMPONENTS, ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.RAW_METAL_ORE]
	if kind_filter >= 0:
		order = [kind_filter]
	for oi in order.size():
		var k: int = order[(oi + _rr) % order.size()]   # round-robin so no kind starves
		if not to_b.can_accept(k):
			continue
		var queued := 0.0
		for i in kinds.size():
			if kinds[i] == k:
				queued += amounts[i]
		if to_b.input.get(k, 0.0) + queued >= to_b.input_cap and not (to_b is MassStorage):
			continue
		var taken := from_b.take_output(k, capacity)
		if taken > 0.001:
			progress.append(0.0)
			kinds.append(k)
			amounts.append(taken)
			trips += 1
			_since_spawn = 0.0
			_rr = (_rr + oi + 1) % order.size()
			return


## Apply new progress values (from the parallel batch) and deliver arrived carriers.
func commit(new_progress: PackedFloat32Array) -> void:
	progress = new_progress
	var i := 0
	while i < progress.size():
		if progress[i] >= 1.0:
			var got := to_b.accept(kinds[i], amounts[i])
			delivered_total += got
			if got >= amounts[i] - 0.0001:
				progress.remove_at(i)
				kinds.remove_at(i)
				amounts.remove_at(i)
				continue
			amounts[i] -= got   # target full: the carrier waits at the unloading bay
		i += 1


# ---- visuals ---------------------------------------------------------------------------------

func _ready() -> void:
	match mode:
		M.TRUCK_ROUTE: _build_route_strip(2.2, Color(0.16, 0.15, 0.13), 0.0)
		M.RAIL_TRACK: _build_rail_track()
		M.AIRSHIP_ROUTE: _build_route_strip(0.12, Color(0.9, 0.6, 0.15), 0.4, true)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = carrier_mesh(mode)
	_mm.instance_count = MAX_CARRIERS
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.6
	mat.roughness = 0.45
	mmi.material_override = mat
	add_child(mmi)


## Carrier silhouettes (forward = -Z, up = +Y): haul truck, cargo airship, freight train car.
static func carrier_mesh(m: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match m:
		M.TRUCK_ROUTE:
			st.append_from(MeshBuilder.beveled_box(Vector3(1.5, 1.1, 1.3), 0.12), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, -1.2)))
			st.append_from(MeshBuilder.beveled_box(Vector3(1.6, 1.0, 2.4), 0.08), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0.75)))
			st.append_from(MeshBuilder.beveled_box(Vector3(1.7, 0.45, 3.6), 0.05), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0.1)))
		M.AIRSHIP_ROUTE:
			var hull := MeshBuilder.tapered_cylinder(0.9, 0.5, 6.0, 12)
			st.append_from(hull, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0)))
			st.append_from(MeshBuilder.beveled_box(Vector3(0.7, 0.5, 2.0), 0.08), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.95, 0.2)))
			st.append_from(MeshBuilder.fin(1.2, 1.0, 0.5, 0.6, 0.08), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 2.2)))
			st.append_from(MeshBuilder.beveled_box(Vector3(3.6, 0.08, 0.7), 0.02), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.4)))
		M.RAIL_TRACK:
			for c in 3:   # locomotive + two armored freight cars
				var z := -4.6 + c * 4.6
				st.append_from(MeshBuilder.beveled_box(Vector3(1.5, 1.3 if c == 0 else 1.1, 4.2), 0.1), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, z)))
				st.append_from(MeshBuilder.beveled_box(Vector3(1.2, 0.3, 4.4), 0.04), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, z)))
	st.generate_normals()
	return st.commit()


func _carrier_color(k: int) -> Color:
	var base := Color(0.28, 0.3, 0.32) if mode != M.AIRSHIP_ROUTE else Color(0.55, 0.57, 0.6)
	return base.lerp(ResourceTypes.kind_color(k), 0.35)


func _process(_dt: float) -> void:
	if _mm == null or not visible:
		return
	var n := progress.size()
	_mm.visible_instance_count = n
	for i in n:
		var t := clampf(progress[i], 0.0, 1.0)
		var p := arc_point(t)
		var p2 := arc_point(minf(1.0, t + 0.01)) if t < 0.99 else p + (p - arc_point(t - 0.01))
		var fwd := (p2 - p)
		var up := p.normalized()
		fwd = (fwd - up * fwd.dot(up)).normalized() if fwd.length_squared() > 1e-8 else planet.get_surface_basis(p).z
		var right := fwd.cross(up).normalized()
		_mm.set_instance_transform(i, Transform3D(Basis(right, up, -fwd), p))
		_mm.set_instance_color(i, _carrier_color(kinds[i]))


func _sample_frame(t: float) -> Array:
	var p := arc_point(t)
	var p2 := arc_point(minf(1.0, t + 0.01)) if t < 0.99 else arc_point(t - 0.01)
	var tng := (p2 - p).normalized() * (1.0 if t < 0.99 else -1.0)
	var side := tng.cross(p.normalized()).normalized()
	return [p, side, tng]


## Haul road (trucks) or dashed beacon lane (airships).
func _build_route_strip(width: float, color: Color, emission: float, dashed := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := maxi(6, int(length / 3.0))
	var prev: Array = []
	for s in range(segs + 1):
		var f := _sample_frame(s / float(segs))
		var l: Vector3 = f[0] - f[1] * width * 0.5
		var r: Vector3 = f[0] + f[1] * width * 0.5
		if s > 0 and (not dashed or s % 2 == 0):
			st.set_normal((f[0] as Vector3).normalized())
			for v in [prev[0], prev[1], l, prev[1], r, l]:
				st.add_vertex(v)
		prev = [l, r]
	_add_mesh(st.commit(), color, emission)


## Physical dual rails on cross-ties (Ironclad rail track).
func _build_rail_track() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ties := maxi(4, int(length / 1.5))
	for s in range(ties + 1):
		var f := _sample_frame(s / float(ties))
		var c: Vector3 = f[0]
		var up := c.normalized()
		var b := Basis(f[1], up, (f[1] as Vector3).cross(up))
		st.append_from(MeshBuilder.beveled_box(Vector3(2.4, 0.18, 0.35), 0.02), 0, Transform3D(b, c + up * 0.05))
	var rail_st := SurfaceTool.new()
	rail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := maxi(6, int(length / 2.0))
	for side in [-0.6, 0.6]:
		var prev: Array = []
		for s in range(segs + 1):
			var f := _sample_frame(s / float(segs))
			var up: Vector3 = (f[0] as Vector3).normalized()
			var c: Vector3 = f[0] + f[1] * side + up * 0.22
			var l: Vector3 = c - f[1] * 0.07
			var r: Vector3 = c + f[1] * 0.07
			if s > 0:
				rail_st.set_normal(up)
				for v in [prev[0], prev[1], l, prev[1], r, l]:
					rail_st.add_vertex(v)
			prev = [l, r]
	_add_mesh(st.commit(), Color(0.22, 0.18, 0.14), 0.0)
	_add_mesh(rail_st.commit(), Color(0.55, 0.57, 0.6), 0.0, 0.9)


func _add_mesh(mesh: Mesh, color: Color, emission: float, metallic := 0.2) -> void:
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
	add_child(mi)


## Logistics carriers built at a Logistics Depot add +5% capacity each to routes of their mode (cap +50%).
func apply_fleet(carriers: int) -> void:
	capacity = float(MODE_STATS[mode].capacity) * (1.0 + minf(0.05 * carriers, 0.5))


## Re-lay the route visuals (after the planet terrain was regenerated).
func rebuild_visuals() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	refresh_geometry()
	_ready()


func info_lines() -> Array[String]:
	return ["%s  %.0f m  cap %.1f/trip  %.1f/s nominal  trips %d  delivered %.0f" % [
			mode_name(mode), length, capacity, nominal_throughput(), trips, delivered_total]]
