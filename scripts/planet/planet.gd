class_name Planet
extends Node3D
## Spherical world centred on the origin. All surface math is exact (great circles); terrain comes
## from the deterministic PlanetGenerator (seed + preset), so host and clients build the identical
## planet from one int. Generation runs one cube face per WorkerThreadPool task (all cores) and the
## results are cached by (seed, preset, resolution, start sites).

signal terrain_regenerated

## 42 km^2 sphere: r = sqrt(A / 4pi) = 1828.18 m
@export var radius: float = 1828.18
@export var mesh_resolution: int = 192
@export var planet_seed: int = 1337
@export var preset: int = PlanetGenerator.Preset.TEMPERATE
## When false the planet is a smooth sphere at `radius` (no terrain).
@export var terrain_enabled := true
const SURFACE_SHADER := preload("res://shaders/planet_surface.gdshader")
const ATMOSPHERE_SHADER := preload("res://shaders/atmosphere.gdshader")
const SUN_DIRECTION := Vector3(0.45, 0.55, 0.7)   ## direction *toward* the sun
const FACES := [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
## Movement speed multipliers by terrain (LAND units; AIR ignores terrain).
const TT = PlanetGenerator.TerrainType
const TERRAIN_SPEED := [1.0, 1.0, 1.0, 0.8, 0.75, 0.6]

static var _cache := {}

var _mesh_built := false
## Faint build grid: 0 normally, fades in to GRID_PLACEMENT_OPACITY while a building is being placed.
const GRID_PLACEMENT_OPACITY := 0.15
var grid_opacity := 0.0
var _grid_wanted := false
## Truck-built RoadNetwork / Ironclad RailNetwork living on this planet (set by main / tests).
var road_network: RoadNetwork = null
var rail_network: RailNetwork = null
var atmosphere: MeshInstance3D
var surface: MeshInstance3D
var forest: ForestScatter
var generator: PlanetGenerator
var start_sites: Array[Vector3] = []
var _heights: Array = []          ## per face PackedFloat32Array (res+1)^2 of surface height (m, water clamped to 0)
var _res := 0
var _data_key := ""


func _ready() -> void:
	build_mesh()


static func clear_cache() -> void:
	_cache.clear()


## Surface area of the sphere in km^2 (42.0 for the default 1828.18 m radius).
func surface_area_km2() -> float:
	return 4.0 * PI * radius * radius / 1_000_000.0


func surface_normal(pos: Vector3) -> Vector3:
	return pos.normalized() if pos.length_squared() > 1e-8 else Vector3.UP


## Basis at `pos`: +Y = up (surface normal), -Z = north, +X = east.
func get_surface_basis(pos: Vector3) -> Basis:
	var up := surface_normal(pos)
	var ref := Vector3.UP
	if absf(up.dot(ref)) > 0.999:
		ref = Vector3.RIGHT
	var east := ref.cross(up).normalized()
	var z := east.cross(up)
	return Basis(east, up, z)


# ---- generation --------------------------------------------------------------------------------

func get_generator() -> PlanetGenerator:
	if generator == null or generator.seed_value != planet_seed or generator.preset != preset:
		generator = PlanetGenerator.new(planet_seed, preset, radius)
		for s in start_sites:
			generator.add_start_site(s)
	return generator


## Pick a flat buildable start site near `preferred` on this seed (deterministic).
func find_start_site(preferred: Vector3) -> Vector3:
	return get_generator().find_start_site(preferred)


## Terraform a start site (plateau + ridge + grove + hills + sea). Call before the mesh is built.
func add_start_site(dir: Vector3) -> void:
	start_sites.append(dir.normalized())
	get_generator().add_start_site(dir)
	_heights = []


func ensure_generated() -> void:
	if not terrain_enabled or not _heights.is_empty():
		return
	var gen := get_generator()
	_res = maxi(4, mesh_resolution)
	_data_key = gen.cache_key(_res)
	if not _cache.has(_data_key):
		_cache[_data_key] = _generate(gen, _res)
	_heights = _cache[_data_key].heights


## Build all six faces in parallel (one WorkerThreadPool task per face).
static func _generate(gen: PlanetGenerator, res: int) -> Dictionary:
	var results := []
	results.resize(6)
	var task := func(face: int) -> void:
		results[face] = _generate_face(gen.clone(), face, res)
	var gid := WorkerThreadPool.add_group_task(task, 6, -1, true, "planet faces")
	WorkerThreadPool.wait_for_group_task_completion(gid)
	var heights := []
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	for face in 6:
		var r: Dictionary = results[face]
		heights.append(r.heights)
		var base := verts.size()
		verts.append_array(r.verts)
		norms.append_array(r.norms)
		cols.append_array(r.cols)
		uvs.append_array(r.uvs)
		uv2s.append_array(r.uv2s)
		for i in r.idx.size():
			idx.append(r.idx[i] + base)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {"heights": heights, "mesh": mesh, "forest": null}


static func _face_axes(face: int) -> Array:
	var up: Vector3 = FACES[face]
	var a := Vector3(up.y, up.z, up.x)
	return [up, a, up.cross(a)]


static func _generate_face(gen: PlanetGenerator, face: int, res: int) -> Dictionary:
	var ax := _face_axes(face)
	var up: Vector3 = ax[0]
	var a: Vector3 = ax[1]
	var b: Vector3 = ax[2]
	var n := res + 1
	var pn := res + 3           # padded grid (1 extra ring) for seam-safe normals
	var ppos := PackedVector3Array()
	ppos.resize(pn * pn)
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	var cols := PackedColorArray()
	cols.resize(n * n)
	var uvs := PackedVector2Array()
	uvs.resize(n * n)
	var uv2s := PackedVector2Array()
	uv2s.resize(n * n)
	for py in pn:
		for px in pn:
			var x := px - 1
			var y := py - 1
			var cube: Vector3 = up + (x / float(res) - 0.5) * 2.0 * a + (y / float(res) - 0.5) * 2.0 * b
			var dir := cube.normalized()
			var s := gen.shape(dir)
			var h := maxf(s[0], 0.0)
			ppos[py * pn + px] = dir * (gen.radius + h)
			if x >= 0 and x <= res and y >= 0 and y <= res:
				var i := y * n + x
				heights[i] = h
				var cl := gen.climate(dir, s)
				var ter := PlanetGenerator.classify_terrain(s, cl)
				var col := gen.surface_color(dir, s, cl, ter, PlanetGenerator.classify_biome(ter, s, cl))
				cols[i] = col[0]
				uvs[i] = col[1]
				uv2s[i] = col[2]
	var verts := PackedVector3Array()
	verts.resize(n * n)
	var norms := PackedVector3Array()
	norms.resize(n * n)
	for y in n:
		for x in n:
			var c := (y + 1) * pn + (x + 1)
			var p := ppos[c]
			var dx := ppos[c + 1] - ppos[c - 1]
			var dy := ppos[c + pn] - ppos[c - pn]
			var nrm := dx.cross(dy).normalized()
			if nrm.dot(p) < 0.0:
				nrm = -nrm
			verts[y * n + x] = p
			norms[y * n + x] = nrm
	var idx := PackedInt32Array()
	for y in res:
		for x in res:
			var i0 := y * n + x
			var i1 := i0 + 1
			var i2 := i0 + n
			var i3 := i2 + 1
			_add_tri(idx, verts, i0, i1, i2)
			_add_tri(idx, verts, i1, i3, i2)
	return {"heights": heights, "verts": verts, "norms": norms, "cols": cols, "uvs": uvs, "uv2s": uv2s, "idx": idx}


static func _add_tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int) -> void:
	# Godot front faces are clockwise: make the geometric normal point inward-from-viewer.
	var n := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if n.dot(verts[a]) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


func build_mesh() -> void:
	if _mesh_built:
		return
	_mesh_built = true
	var mesh: Mesh
	if terrain_enabled:
		ensure_generated()
		mesh = _cache[_data_key].mesh
	else:
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = 192
		sm.rings = 96
		mesh = sm
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE_SHADER
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("use_vertex_color", terrain_enabled)
	mat.set_shader_parameter("storm_world", preset == PlanetGenerator.Preset.STORM)
	mat.set_shader_parameter("grid_opacity", grid_opacity)
	surface = MeshInstance3D.new()
	surface.name = "Surface"
	surface.mesh = mesh
	surface.material_override = mat
	add_child(surface)
	if terrain_enabled:
		var fdata: Variant = _cache[_data_key].forest
		forest = ForestScatter.new()
		forest.name = "Forest"
		add_child(forest)
		_cache[_data_key].forest = forest.build(self, fdata)
	_build_atmosphere()


## Rebuild the planet for a new seed / climate preset (keeps the start sites).
func regenerate(new_seed: int, new_preset: int) -> void:
	planet_seed = new_seed
	preset = new_preset
	generator = null
	_heights = []
	for c in [surface, forest, atmosphere]:
		if c != null and is_instance_valid(c):
			remove_child(c)
			c.queue_free()
	surface = null
	forest = null
	atmosphere = null
	_mesh_built = false
	if is_inside_tree():
		build_mesh()
	terrain_regenerated.emit()


## Strategic CRT mode: cull forests (and the atmosphere halo).
func set_strategic(on: bool) -> void:
	if forest != null:
		forest.visible = not on
	if atmosphere != null:
		atmosphere.visible = not on


## Fresnel-glow atmosphere halo: slightly larger transparent sphere.
func _build_atmosphere() -> void:
	var sm := SphereMesh.new()
	sm.radius = radius * 1.03
	sm.height = radius * 2.06
	sm.radial_segments = 96
	sm.rings = 48
	atmosphere = MeshInstance3D.new()
	atmosphere.name = "Atmosphere"
	atmosphere.mesh = sm
	atmosphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = ATMOSPHERE_SHADER
	mat.set_shader_parameter("sun_dir_world", SUN_DIRECTION.normalized())
	atmosphere.material_override = mat
	add_child(atmosphere)


## Ask for the faint placement grid (on while placing a building / rail, off otherwise).
func set_placement_grid(on: bool) -> void:
	_grid_wanted = on


func _process(dt: float) -> void:
	var target := GRID_PLACEMENT_OPACITY if _grid_wanted else 0.0
	if not is_equal_approx(grid_opacity, target):
		grid_opacity = move_toward(grid_opacity, target, dt * 0.45)
		if surface != null and surface.material_override is ShaderMaterial:
			(surface.material_override as ShaderMaterial).set_shader_parameter("grid_opacity", grid_opacity)


# ---- terrain queries -----------------------------------------------------------------------------

## Height (m above sea level, water clamped to 0) interpolated from the generated surface mesh grid,
## so units sit exactly on the rendered triangles.
func get_surface_height(dir: Vector3) -> float:
	if not terrain_enabled:
		return 0.0
	ensure_generated()
	var d := dir.normalized()
	var ad := d.abs()
	var face := 0
	if ad.x >= ad.y and ad.x >= ad.z:
		face = 3 if d.x > 0.0 else 2
	elif ad.y >= ad.z:
		face = 0 if d.y > 0.0 else 1
	else:
		face = 5 if d.z > 0.0 else 4
	var ax := _face_axes(face)
	var cube := d / d.dot(ax[0])
	var fx := clampf((cube.dot(ax[1]) + 1.0) * 0.5 * _res, 0.0, _res - 1e-4)
	var fy := clampf((cube.dot(ax[2]) + 1.0) * 0.5 * _res, 0.0, _res - 1e-4)
	var x := int(fx)
	var y := int(fy)
	var tx := fx - x
	var ty := fy - y
	var n := _res + 1
	var h: PackedFloat32Array = _heights[face]
	var h0 := h[y * n + x]
	var h1 := h[y * n + x + 1]
	var h2 := h[(y + 1) * n + x]
	var h3 := h[(y + 1) * n + x + 1]
	if tx + ty <= 1.0:
		return h0 + (h1 - h0) * tx + (h2 - h0) * ty
	return h3 + (h2 - h3) * (1.0 - tx) + (h1 - h3) * (1.0 - ty)


## Surface radius (planet radius + terrain height; water is clamped at sea level).
func get_elevation_at(dir: Vector3) -> float:
	return radius + get_surface_height(dir)


## Raw terrain height relative to sea level (negative = water depth).
func get_height_at(dir: Vector3) -> float:
	return get_generator().height_at(dir) if terrain_enabled else 0.0


func get_terrain_at(dir: Vector3) -> int:
	return get_generator().terrain_at(dir) if terrain_enabled else PlanetGenerator.TerrainType.PLAINS


func get_biome_at(dir: Vector3) -> int:
	return get_generator().biome_at(dir) if terrain_enabled else PlanetGenerator.BiomeType.GRASSLAND


func terrain_name(dir: Vector3) -> String:
	return PlanetGenerator.TERRAIN_NAMES[get_terrain_at(dir)]


func biome_name(dir: Vector3) -> String:
	return PlanetGenerator.BIOME_NAMES[get_biome_at(dir)]


## Approximate terrain normal from central differences of the surface height.
func get_terrain_normal(dir: Vector3, step_m := 4.0) -> Vector3:
	var d := dir.normalized()
	var b := get_surface_basis(d)
	var e := step_m / radius
	var pe := (d + b.x * e).normalized()
	var pw := (d - b.x * e).normalized()
	var pn := (d - b.z * e).normalized()
	var ps := (d + b.z * e).normalized()
	var ve := pe * get_elevation_at(pe) - pw * get_elevation_at(pw)
	var vn := pn * get_elevation_at(pn) - ps * get_elevation_at(ps)
	var nrm := vn.cross(ve).normalized()
	return nrm if nrm.dot(d) > 0.0 else -nrm


## Domain traversal rules for a terrain type:
##   LAND        PLAINS/FOREST/HILLS; MOUNTAINS only if climbs; never sea
##   AIR         everything
##   SEA         DEEP_SEA / SHALLOW_SEA only
##   AMPHIBIOUS  everything except MOUNTAINS
static func domain_can_traverse(domain: int, climbs: bool, terrain: int) -> bool:
	var water := terrain == TT.DEEP_SEA or terrain == TT.SHALLOW_SEA
	match domain:
		UnitBase.UnitDomain.AIR:
			return true
		UnitBase.UnitDomain.SEA:
			return water
		UnitBase.UnitDomain.AMPHIBIOUS:
			return terrain != TT.MOUNTAINS
		_:
			if water:
				return false
			return terrain != TT.MOUNTAINS or climbs


func can_unit_traverse(unit: UnitBase, dir: Vector3) -> bool:
	if not terrain_enabled:
		return true
	return domain_can_traverse(unit.domain, unit.can_climb_mountains, get_terrain_at(dir))


func terrain_speed_multiplier(unit: UnitBase, dir: Vector3) -> float:
	if not terrain_enabled or unit.domain == UnitBase.UnitDomain.AIR or unit.domain == UnitBase.UnitDomain.SEA:
		return 1.0
	return TERRAIN_SPEED[get_terrain_at(dir)]


## Land structures cannot go on DEEP_SEA, SHALLOW_SEA or MOUNTAINS.
## `offshore` = platform buildings (offshore extractors) which may sit on the sea instead.
func can_build_at(dir: Vector3, offshore := false) -> bool:
	if not terrain_enabled:
		return true
	var t := get_terrain_at(dir)
	if t == TT.MOUNTAINS:
		return false
	var water := t == TT.DEEP_SEA or t == TT.SHALLOW_SEA
	return water if offshore else not water


func snap_to_surface(pos: Vector3, height: float = 0.0) -> Vector3:
	var n := surface_normal(pos)
	return n * (get_elevation_at(n) + height)


## Exact great-circle (surface) distance in meters.
func great_circle_distance(a: Vector3, b: Vector3) -> float:
	var na := surface_normal(a)
	var nb := surface_normal(b)
	return radius * atan2(na.cross(nb).length(), na.dot(nb))


## Point reached by travelling `dist` meters from `origin` along compass-like heading
## given as tangent-plane vector components (east, north).
func point_from_offset(origin: Vector3, east: float, north: float) -> Vector3:
	var dist := Vector2(east, north).length()
	var o := surface_normal(origin)
	if dist < 1e-6:
		return o * radius
	var b := get_surface_basis(o)
	var dir := (b.x * east + (-b.z) * north).normalized()
	var axis := o.cross(dir)
	return o.rotated(axis.normalized(), dist / radius) * radius


static func _sphere_t(origin: Vector3, d: Vector3, r: float) -> float:
	var b := origin.dot(d)
	var c := origin.dot(origin) - r * r
	var disc := b * b - c
	if disc < 0.0:
		return -1.0
	var t := -b - sqrt(disc)
	return t if t >= 0.0 else (-b + sqrt(disc) if c < 0.0 else -1.0)


## Ray / terrain hit: march from the terrain's outer bound, then bisect. Returns Vector3 or null.
func ray_hit(origin: Vector3, direction: Vector3) -> Variant:
	var d := direction.normalized()
	if not terrain_enabled:
		var t0 := _sphere_t(origin, d, radius)
		return origin + d * t0 if t0 >= 0.0 else null
	# Inside the terrain's outer bound (low RTS camera): march from the eye, not from the far exit point.
	var inside_bound := origin.length() <= radius + PlanetGenerator.MAX_HEIGHT
	var t_start := 0.0 if inside_bound else maxf(0.0, _sphere_t(origin, d, radius + PlanetGenerator.MAX_HEIGHT))
	if _sphere_t(origin, d, radius + PlanetGenerator.MAX_HEIGHT) < 0.0 and origin.length() > radius + PlanetGenerator.MAX_HEIGHT:
		return null
	var t_end := _sphere_t(origin, d, radius)
	if t_end < 0.0:
		t_end = t_start + 2.0 * (radius + PlanetGenerator.MAX_HEIGHT)
	var step := 4.0
	var prev := t_start
	var t := t_start
	while t <= t_end + step:
		var p := origin + d * t
		if p.length() <= get_elevation_at(p):
			var lo := prev
			var hi := t
			for _i in 12:
				var mid := (lo + hi) * 0.5
				var pm := origin + d * mid
				if pm.length() <= get_elevation_at(pm):
					hi = mid
				else:
					lo = mid
			return origin + d * hi
		prev = t
		t += step
	return null
