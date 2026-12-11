class_name ConstructorUnit
extends UnitBase
## Constructor bot (Engineer): builds construction sites, assists production facilities (adding its
## build power at a higher material cost) and repairs damaged friendlies. Carries a small internal
## metal / alloy storage so it can start a blueprint or boost a factory before logistics arrive.
## Projects an animated nano construction beam at its active job.

const REPAIR_HP_PER_METAL := 40.0

var build_rate := 6.0                  ## metal/s of build power
var build_range := 9.0                 ## surface distance to the target's footprint edge
var internal_storage := {ResourceTypes.Kind.REFINED_METAL: 60.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 20.0}
## BASE (standard-faction) capacity; the effective capacity applies the faction multiplier.
var internal_capacity := {ResourceTypes.Kind.REFINED_METAL: 60.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 20.0}
## Ironclad (train faction) and Helios (Monolith faction) constructors carry 2x internal storage.
const BOOSTED_STORAGE_MULT := 2.0
var _storage_filled := false
var beam: MeshInstance3D
var beam_active := false
var beam_color := Color(0.3, 0.95, 1.0)
var total_built := 0.0
var _beam_t := 0.0


func _init() -> void:
	display_name = "Engineer Bot"
	tier = ScaleTier.VEHICLE
	scale_meters = 3.0
	visual_scale = 1.0
	max_hp = 380.0
	armor = 10.0
	move_speed = 9.0
	sensor_range = 40.0
	reset_stats()


func is_constructor() -> bool:
	return true


func internal_amount(kind: int) -> float:
	return internal_storage.get(kind, 0.0)


static func storage_multiplier_for(fid: int) -> float:
	if fid == FactionTypes.FactionId.IRONCLAD_SYNDICATE or fid == FactionTypes.FactionId.HELIOS_ASCENDANCY:
		return BOOSTED_STORAGE_MULT
	return 1.0


func storage_multiplier() -> float:
	return storage_multiplier_for(faction_id)


func internal_capacity_of(kind: int) -> float:
	return internal_capacity.get(kind, 0.0) * storage_multiplier()


## Spawn stock: fill internal storage to the faction-scaled capacity (called once when entering play).
func apply_faction_storage() -> void:
	_storage_filled = true
	for k in internal_capacity:
		internal_storage[k] = internal_capacity_of(k)


func cargo_text() -> String:
	var m := ResourceTypes.Kind.REFINED_METAL
	var a := ResourceTypes.Kind.ALLOY_COMPONENTS
	return "Cargo: %d/%d Metal, %d/%d Alloy%s" % [roundi(internal_amount(m)), roundi(internal_capacity_of(m)),
			roundi(internal_amount(a)), roundi(internal_capacity_of(a)), "  (x2 faction storage)" if storage_multiplier() > 1.0 else ""]


## Take up to `amount` from the internal storage. Returns the amount drawn.
func draw_internal(kind: int, amount: float) -> float:
	var got := minf(internal_amount(kind), maxf(amount, 0.0))
	internal_storage[kind] = internal_amount(kind) - got
	return got


func receive_cargo(kind: int, amount: float) -> float:
	var room := internal_capacity_of(kind) - internal_amount(kind)
	var taken := clampf(amount, 0.0, maxf(0.0, room))
	internal_storage[kind] = internal_amount(kind) + taken
	return taken


func demand_kinds() -> Array:
	return internal_capacity.keys()


func is_actively_working() -> bool:
	return order == Order.ASSIST and in_build_range


func fill_ratio(kind: int) -> float:
	var c := internal_capacity_of(kind)
	return internal_amount(kind) / c if c > 0.0 else 1.0


func is_urgent(kind: int) -> bool:
	return is_actively_working() and fill_ratio(kind) < BuildingBase.URGENT_FILL


func _assist_tick(dt: float, foes: Array) -> UnitBase:
	if not _target_alive(assist_target) or assist_target == self:
		move_target = null
		_complete_order()
		return null
	var t: Node3D = assist_target
	var edge: float = t.footprint_radius if t is BuildingBase else t.scale_meters * 0.5
	var d := planet.great_circle_distance(position, t.position) - edge if planet != null else 0.0
	if d > build_range:
		in_build_range = false
		if t is BuildingBase:
			t.builders.erase(self)
		move_target = t.position
		return null
	move_target = null
	in_build_range = true
	_face(t.position)
	if t is BuildingBase and t.is_under_construction:
		if not t.builders.has(self):
			t.builders.append(self)
		_build_site(t, dt)
		if not t.is_under_construction:
			_complete_order()
		return null
	if t is FactoryBuilding:
		if not t.builders.has(self):
			t.builders.append(self)
		beam_active = t.current != "" and not t.is_stalled
		return null
	if t.hp < t.max_hp and t.team == team:
		var metal := draw_internal(ResourceTypes.Kind.REFINED_METAL, build_rate * 0.25 * dt)
		t.hp = minf(t.max_hp, t.hp + metal * REPAIR_HP_PER_METAL)
		beam_active = metal > 0.0
		return null
	# nothing left to do on this target (fully repaired non-factory): done
	beam_active = false
	_complete_order()
	return null


## Combined build power of every in-range builder is applied once per tick by the first builder.
func _build_site(site: BuildingBase, dt: float) -> void:
	var active: Array = site.builders.filter(func(c): return is_instance_valid(c) and c.is_alive() and c.assist_target == site and c.in_build_range)
	site.builders = active
	if active.is_empty() or active[0] != self:
		beam_active = not site.is_stalled
		return
	var power := 0.0
	for c in active:
		power += c.build_rate
	var before: float = site.build_progress
	site.advance_construction(power, dt, active)
	total_built += site.build_progress - before
	for c in active:
		c.beam_active = not site.is_stalled or site.build_progress > before


func _face(p: Vector3) -> void:
	if planet == null:
		return
	var local := planet.get_surface_basis(position).inverse() * (p - position)
	heading = atan2(-local.x, -local.z)
	orient_up()


func order_tick(dt: float, foes: Array) -> void:
	if order != Order.ASSIST:
		beam_active = false
	super.order_tick(dt, foes)


func beam_origin() -> Vector3:
	var base := global_position if is_inside_tree() else position
	return base + base.normalized() * scale_meters * 0.8


func _process(delta: float) -> void:
	_beam_t += delta
	if beam == null:
		return
	var t = assist_target
	beam.visible = beam_active and t != null and is_instance_valid(t) and visible
	if not beam.visible:
		return
	var a := beam_origin()
	var tb: Vector3 = t.global_position
	var b: Vector3 = tb + tb.normalized() * (t.scale_meters * (0.35 + 0.2 * sin(_beam_t * 3.0)))
	var mid := (a + b) * 0.5
	var len := a.distance_to(b)
	var w := 1.0 + 0.3 * sin(_beam_t * 31.0)
	beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3(w, len, w)), mid)


func _make_beam() -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.12
	m.bottom_radius = 0.22
	m.height = 1.0
	m.radial_segments = 8
	m.rings = 1
	beam = MeshInstance3D.new()
	beam.name = "NanoBeam"
	beam.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(beam_color.r, beam_color.g, beam_color.b, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = beam_color
	mat.emission_energy_multiplier = 4.0
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.top_level = true
	beam.visible = false
	add_child(beam)


func _ready() -> void:
	if not _storage_filled:
		apply_faction_storage()
	_make_beam()
	if has_custom_model():
		return
	_build_engineer_model()


## Compact tracked engineering vehicle with a nano-lathe arm.
func _build_engineer_model() -> void:
	var hull := make_armor_material(Color("5a5236") if team == 0 else Palette.GUNMETAL, 0.4, 1.4)
	var dark := make_armor_material(Palette.OBSIDIAN, 0.45, 1.6)
	for sx in [-1.0, 1.0]:
		add_custom(MeshBuilder.beveled_box(Vector3(0.5, 0.6, 2.6), 0.1), Vector3(sx * 0.8, 0.3, 0), dark)
	add_custom(MeshBuilder.beveled_box(Vector3(1.4, 0.8, 2.2), 0.12), Vector3(0, 0.9, 0), hull)
	add_custom(MeshBuilder.beveled_box(Vector3(0.9, 0.6, 0.9), 0.08), Vector3(0, 1.6, 0.3), hull)
	add_strut(Vector3(0, 1.8, 0.1), Vector3(0, 2.6, -0.8), 0.12, Palette.GUNMETAL)
	add_sphere(0.22, Vector3(0, 2.6, -0.9), beam_color, null, 3.0)
	add_box(Vector3(1.0, 0.08, 0.08), Vector3(0, 1.32, -1.12), Palette.AMBER, null, 2.5)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Build power: %.1f metal/s   range %.0f m" % [build_rate, build_range])
	l.append(cargo_text())
	l.append("Internal: Metal %d/%d  Alloy %d/%d" % [roundi(internal_amount(ResourceTypes.Kind.REFINED_METAL)),
			roundi(internal_capacity_of(ResourceTypes.Kind.REFINED_METAL)), roundi(internal_amount(ResourceTypes.Kind.ALLOY_COMPONENTS)),
			roundi(internal_capacity_of(ResourceTypes.Kind.ALLOY_COMPONENTS))])
	return l
