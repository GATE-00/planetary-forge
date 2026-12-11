class_name BuildingBase
extends UnitBase
## Base for every structure: footprint, item inventories, adjacency bonuses.

enum BuildingType { MASS_EXTRACTOR, MASS_STORAGE, POWER_GENERATOR, PROCESSOR, FACTORY,
		POINT_DEFENSE, SHIELD_GENERATOR, WALL, FABRICATOR, MONOLITH }
const TYPE_NAMES := ["Metal Extractor", "Metal Storage", "Power Generator", "Smelter / Refinery",
		"Land Factory", "Point Defense", "Shield Generator", "Fortified Wall", "Component Fabricator",
		"Helios Monolith Facility"]

var building_type: BuildingType = BuildingType.MASS_STORAGE
var footprint_radius := 4.0
var base_max_hp := 100.0
var base_armor := 0.0
var input: Dictionary = {}        ## ResourceTypes.Kind -> float
var output: Dictionary = {}       ## ResourceTypes.Kind -> float
var accepts: Array = []           ## kinds this building accepts as input
var input_cap := 40.0
var output_cap := 40.0
var output_reserve: Dictionary = {}  ## amount links must leave behind
var adjacency_bonuses: Dictionary = {}   ## key -> summed fraction (0.125 = +12.5%)
var adjacency_details: Array = []        ## [{source: BuildingBase, key, value}]
var neighbors: Array = []                ## adjacent BuildingBase (set by AdjacencySystem)
var energy_sat := 1.0                    ## 0..1 grid satisfaction (set by ResourceManager)
var manager: Node = null
## Offshore platforms (e.g. extractors on seabed deposits) may be built on SHALLOW/DEEP sea.
var allow_offshore := false
## Animated procedural architecture parts (see BuildingArt); empty for static structures.
var art: Dictionary = {}
var _art_t := 0.0


func _init() -> void:
	tier = ScaleTier.STRUCTURE
	scale_meters = 6.0
	visual_scale = 0.5
	sensor_range = 24.0


func is_structure() -> bool:
	return true


func _process(delta: float) -> void:
	recoil = maxf(0.0, recoil - delta * 4.0)
	if is_under_construction or _complete_pulse > 0.0:
		_update_build_visuals(delta)
	if art.is_empty() or not is_visible_in_tree():
		return
	_art_t += delta
	BuildingArt.animate(self, art, _art_t, delta)


## Number of MeshInstance3D pieces in the procedural model (used by tests / LOD budgeting).
func mesh_part_count() -> int:
	return visual_root().find_children("*", "MeshInstance3D", true, false).size()


func reset_stats() -> void:
	super.reset_stats()
	base_max_hp = max_hp
	base_armor = armor


func get_bonus(key: String) -> float:
	return adjacency_bonuses.get(key, 0.0)


## Called by AdjacencySystem after recalculation.
func apply_adjacency(bonuses: Dictionary, details: Array, nbrs: Array) -> void:
	adjacency_bonuses = bonuses
	adjacency_details = details
	neighbors = nbrs
	var fort := get_bonus("fortification")
	var ratio := hp / max_hp if max_hp > 0.0 else 1.0
	max_hp = base_max_hp * (1.0 + fort)
	armor = base_armor * (1.0 + fort)
	hp = max_hp * ratio


# ---- item flow ----------------------------------------------------------------

func can_accept(kind: int) -> bool:
	return kind in accepts and input.get(kind, 0.0) < input_cap - 0.001


func accept(kind: int, amount: float) -> float:
	if not can_accept(kind):
		return 0.0
	var room: float = input_cap - input.get(kind, 0.0)
	var taken := minf(room, amount)
	input[kind] = input.get(kind, 0.0) + taken
	return taken


## Remove up to `amount` of `kind` from the output buffer (respecting reserve). Returns amount taken.
func take_output(kind: int, amount: float) -> float:
	var avail: float = maxf(0.0, output.get(kind, 0.0) - output_reserve.get(kind, 0.0))
	var taken := minf(avail, amount)
	if taken > 0.0:
		output[kind] = output.get(kind, 0.0) - taken
	return taken


func output_total() -> float:
	var s := 0.0
	for k in output:
		s += output[k]
	return s


func add_output(kind: int, amount: float) -> float:
	var room: float = output_cap - output.get(kind, 0.0)
	var added := clampf(amount, 0.0, maxf(0.0, room))
	output[kind] = output.get(kind, 0.0) + added
	return added


func energy_demand() -> float:
	return 0.0


func sim_tick(_dt: float) -> void:
	pass


func neighbors_of_type(t: int) -> Array:
	return neighbors.filter(func(n): return n.building_type == t)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	if is_under_construction:
		l.append("UNDER CONSTRUCTION %d%%  (%s)%s  builders %d" % [roundi(build_progress * 100.0), build_phase(),
				("  STALLED: " + stall_reason) if is_stalled else "", builders.size()])
	for sl in storage_lines():
		l.append("Internal " + sl)
	l.append("Footprint radius: %.1f m" % footprint_radius)
	if not input.is_empty():
		l.append("Input: " + _inv_text(input))
	if not output.is_empty():
		l.append("Output: " + _inv_text(output))
	if adjacency_details.is_empty():
		l.append("Adjacency: none")
	else:
		l.append("Adjacency bonuses:")
		for k in adjacency_bonuses:
			l.append("  %s: %+.1f%%" % [k, adjacency_bonuses[k] * 100.0])
		for d in adjacency_details:
			l.append("   - %s  %s %+.1f%%" % [d.source.display_name, d.key, d.value * 100.0])
	return l


func _inv_text(inv: Dictionary) -> String:
	var parts: Array[String] = []
	for k in inv:
		parts.append("%s %.1f" % [ResourceTypes.kind_name(k), inv[k]])
	return ", ".join(parts)


# ---- construction sites (constructor-built, PA-style wireframe -> solid fill) --------------------

const WIRE_SHADER := preload("res://shaders/build_wire.gdshader")
const FILL_SHADER := preload("res://shaders/build_fill.gdshader")
## Progress at which the wireframe hologram is complete and the solid armor starts filling in.
const WIRE_PHASE := 0.45
## Construction cost (metal / alloy, in stockpile items) per building type.
const BUILD_COSTS := {
	BuildingType.MASS_EXTRACTOR: {"metal": 30.0}, BuildingType.MASS_STORAGE: {"metal": 40.0},
	BuildingType.POWER_GENERATOR: {"metal": 36.0}, BuildingType.PROCESSOR: {"metal": 60.0},
	BuildingType.FACTORY: {"metal": 90.0, "alloy": 10.0}, BuildingType.POINT_DEFENSE: {"metal": 45.0},
	BuildingType.SHIELD_GENERATOR: {"metal": 70.0, "alloy": 12.0}, BuildingType.WALL: {"metal": 12.0},
	BuildingType.FABRICATOR: {"metal": 70.0}, BuildingType.MONOLITH: {"metal": 150.0, "alloy": 20.0},
}
## Construction energy draw (energy/s) while builders are working.
const BUILD_ENERGY := 4.0
const CONSTRUCTION_CAPACITY := {"metal": 40.0, "alloy": 12.0}

var is_under_construction := false
var build_progress := 1.0              ## 0..1
var is_stalled := false
var stall_reason := ""
var builders: Array = []               ## ConstructorUnits currently building / assisting this structure
var build_metal_used := 0.0
var _build_parts: Array = []           ## [{mi, mat}] original materials (restored at 100%)
var _wire_parts: Array = []
var _build_height := 1.0
var _complete_pulse := 0.0
var _pulse_mesh: MeshInstance3D


static func kind_of(key: String) -> int:
	return ResourceTypes.Kind.ALLOY_COMPONENTS if key == "alloy" else ResourceTypes.Kind.REFINED_METAL


func build_cost() -> Dictionary:
	return BUILD_COSTS.get(building_type, {"metal": 40.0})


## Turn this freshly placed structure into an unbuilt construction site (0%, low HP, inactive).
func begin_construction() -> void:
	is_under_construction = true
	build_progress = 0.0
	hp = max_hp * 0.1
	is_stalled = true
	stall_reason = "NO BUILDER"
	if is_inside_tree():
		_setup_build_visuals()


## Internal construction stock (metal / alloy) delivered by logistics units or constructors.
func site_amount(key: String) -> float:
	return input.get(kind_of(key), 0.0)


## Advance construction with `power` metal/s of build power. Draws metal/alloy continuously from the
## site's internal storage first, then from the assisting constructors' internal storage. Stalls on
## LOW METAL / LOW ALLOY / NO POWER. Returns the progress gained.
func advance_construction(power: float, dt: float, constructors: Array = []) -> float:
	if not is_under_construction:
		return 0.0
	if power <= 0.0:
		is_stalled = true
		stall_reason = "NO BUILDER"
		return 0.0
	if energy_sat < 0.05:
		is_stalled = true
		stall_reason = "NO POWER"
		return 0.0
	var cost := build_cost()
	var total_metal: float = maxf(float(cost.get("metal", 1.0)), 1.0)
	var dp := minf(power * energy_sat * dt / total_metal, 1.0 - build_progress)
	# limit by available material of every kind
	for key in cost:
		var need: float = float(cost[key]) * dp
		if need <= 0.0:
			continue
		var have := site_amount(key)
		for c in constructors:
			have += c.internal_amount(kind_of(key))
		if have + 1e-6 < need:
			dp = minf(dp, have / float(cost[key]))
			if dp <= 1e-6:
				is_stalled = true
				stall_reason = "LOW ALLOY" if key == "alloy" else "LOW METAL"
				return 0.0
	for key in cost:
		var need2: float = float(cost[key]) * dp
		var k := kind_of(key)
		var from_site := minf(site_amount(key), need2)
		input[k] = site_amount(key) - from_site
		need2 -= from_site
		for c in constructors:
			if need2 <= 0.0:
				break
			need2 -= c.draw_internal(k, need2)
		if key == "metal":
			build_metal_used += float(cost[key]) * dp
	is_stalled = false
	stall_reason = ""
	build_progress = minf(1.0, build_progress + dp)
	hp = minf(max_hp, hp + max_hp * 0.9 * dp)
	if build_progress >= 0.9999:
		finish_construction()
	return dp


func finish_construction() -> void:
	is_under_construction = false
	build_progress = 1.0
	is_stalled = false
	stall_reason = ""
	hp = maxf(hp, max_hp)
	input.clear()
	_restore_build_visuals()
	_complete_pulse = 0.6
	construction_completed.emit(self)


signal construction_completed(b: BuildingBase)


func construction_energy_demand() -> float:
	return BUILD_ENERGY if not builders.is_empty() else 0.0


## Animation phase for the HUD / tests: "wireframe" (0-45%), "fill" (45-100%), "complete".
func build_phase() -> String:
	if not is_under_construction:
		return "complete"
	return "wireframe" if build_progress < WIRE_PHASE else "fill"


func _setup_build_visuals() -> void:
	if not _build_parts.is_empty():
		return
	var lo := INF
	var hi := -INF
	var inv := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	for mi in visual_root().find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var aabb: AABB = mi.mesh.get_aabb()
		var xf: Transform3D = (inv * mi.global_transform) if is_inside_tree() else mi.transform
		var box := xf * aabb
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
		var base_col := Color(0.36, 0.38, 0.42)
		var om: Material = mi.material_override
		if om is StandardMaterial3D:
			base_col = om.albedo_color
		elif om is ShaderMaterial and om.get_shader_parameter("armor_color") != null:
			base_col = om.get_shader_parameter("armor_color")
		_build_parts.append({"mi": mi, "mat": om})
		var fill := ShaderMaterial.new()
		fill.shader = FILL_SHADER
		fill.set_shader_parameter("base_color", Color(base_col.r, base_col.g, base_col.b, 1.0))
		mi.material_override = fill
		var w := MeshInstance3D.new()
		w.name = "BuildWire"
		w.mesh = wire_mesh_of(mi.mesh)
		var wm := ShaderMaterial.new()
		wm.shader = WIRE_SHADER
		wm.set_shader_parameter("wire_color", Color(0.3, 0.9, 1.0, 0.9) if team == 0 else Color(1.0, 0.65, 0.2, 0.9))
		w.material_override = wm
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(w)
		_wire_parts.append(w)
	_build_height = maxf(hi - minf(lo, 0.0), 1.0) if hi > -INF else maxf(scale_meters, 1.0)
	_update_build_visuals(0.0)


## PRIMITIVE_LINES edge mesh of `mesh` (triangle edges, de-duplicated for indexed meshes). Falls
## back to the 12 AABB edges when the vertex data is unavailable (e.g. headless dummy renderer).
static func wire_mesh_of(mesh: Mesh) -> ArrayMesh:
	var verts := PackedVector3Array()
	var arrays: Array = []
	if mesh is PrimitiveMesh:
		arrays = (mesh as PrimitiveMesh).get_mesh_arrays()
	elif mesh is ArrayMesh and mesh.get_surface_count() > 0 and DisplayServer.get_name() != "headless":
		arrays = mesh.surface_get_arrays(0)
	if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_VERTEX] != null:
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var seen := {}
		var tri_n := (idx.size() if not idx.is_empty() else v.size()) / 3
		for t in mini(tri_n, 4000):
			var ids := [t * 3, t * 3 + 1, t * 3 + 2]
			if not idx.is_empty():
				ids = [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]]
			for e in 3:
				var a: int = ids[e]
				var b: int = ids[(e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if seen.has(key):
					continue
				seen[key] = true
				verts.append(v[a])
				verts.append(v[b])
	if verts.is_empty():
		var bx := mesh.get_aabb()
		var c := []
		for i in 8:
			c.append(bx.position + Vector3(bx.size.x * (i & 1), bx.size.y * ((i >> 1) & 1), bx.size.z * ((i >> 2) & 1)))
		for pr in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
			verts.append(c[pr[0]])
			verts.append(c[pr[1]])
	var out := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	out.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	return out


func wire_part_count() -> int:
	return _wire_parts.size()


func _update_build_visuals(delta: float) -> void:
	if is_under_construction and _build_parts.is_empty() and is_inside_tree():
		_setup_build_visuals()
	if is_under_construction:
		var origin := global_position if is_inside_tree() else position
		var up := origin.normalized()
		var rise := clampf(build_progress / WIRE_PHASE, 0.0, 1.0) * _build_height * 1.05
		var fill := -1.0 if build_progress < WIRE_PHASE else (build_progress - WIRE_PHASE) / (1.0 - WIRE_PHASE) * _build_height * 1.05
		for p in _build_parts:
			if is_instance_valid(p.mi):
				var m: ShaderMaterial = p.mi.material_override
				m.set_shader_parameter("build_origin", origin)
				m.set_shader_parameter("build_up", up)
				m.set_shader_parameter("fill_height", fill)
		for w in _wire_parts:
			if is_instance_valid(w):
				var wm: ShaderMaterial = w.material_override
				wm.set_shader_parameter("build_origin", origin)
				wm.set_shader_parameter("build_up", up)
				wm.set_shader_parameter("rise_height", rise)
				wm.set_shader_parameter("fill_height", fill)
	if _complete_pulse > 0.0:
		_complete_pulse = maxf(0.0, _complete_pulse - delta)
		if _pulse_mesh == null:
			_pulse_mesh = add_sphere(footprint_radius * 1.2, Vector3(0, 1.0, 0), Palette.CYAN, null, 3.0, 0.35)
			_pulse_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var k := _complete_pulse / 0.6
		_pulse_mesh.scale = Vector3.ONE * (1.0 + (1.0 - k) * 0.8)
		_pulse_mesh.visible = _complete_pulse > 0.0
		if _complete_pulse <= 0.0:
			_pulse_mesh.queue_free()
			_pulse_mesh = null


func _restore_build_visuals() -> void:
	for p in _build_parts:
		if is_instance_valid(p.mi):
			p.mi.material_override = p.mat
	for w in _wire_parts:
		if is_instance_valid(w):
			w.queue_free()
	_build_parts.clear()
	_wire_parts.clear()


# ---- internal storage + logistics requests --------------------------------------------------------

## Logistics priority classes (lower = served first).
enum Priority { URGENT, NORMAL, HAUL }
const URGENT_FILL := 0.25
const TOPUP_FILL := 0.75


func internal_amount(kind: int) -> float:
	return input.get(kind, 0.0)


func internal_capacity_of(kind: int) -> float:
	if is_under_construction:
		var key := "alloy" if kind == ResourceTypes.Kind.ALLOY_COMPONENTS else "metal"
		return CONSTRUCTION_CAPACITY[key] if build_cost().has(key) else 0.0
	return input_cap if kind in accepts else 0.0


## Kinds this building wants delivered by logistics units right now.
func demand_kinds() -> Array:
	if is_under_construction:
		var out: Array = []
		for key in build_cost():
			out.append(kind_of(key))
		return out
	return []


## Actively producing / under construction: these post URGENT requests when below 25%.
func is_actively_working() -> bool:
	return is_under_construction


func receive_cargo(kind: int, amount: float) -> float:
	var room := internal_capacity_of(kind) - internal_amount(kind)
	var taken := clampf(amount, 0.0, maxf(0.0, room))
	if taken > 0.0:
		input[kind] = internal_amount(kind) + taken
	return taken


func fill_ratio(kind: int) -> float:
	var cap := internal_capacity_of(kind)
	return internal_amount(kind) / cap if cap > 0.0 else 1.0


func is_urgent(kind: int) -> bool:
	return is_actively_working() and fill_ratio(kind) < URGENT_FILL


func storage_lines() -> Array[String]:
	var l: Array[String] = []
	for k in demand_kinds():
		l.append("%s %d/%d%s" % [ResourceTypes.SHORT[k].capitalize(), roundi(internal_amount(k)),
				roundi(internal_capacity_of(k)), "  [URGENT]" if is_urgent(k) else ""])
	return l
