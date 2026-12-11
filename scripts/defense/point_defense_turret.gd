class_name PointDefenseTurret
extends BuildingBase
## Point-defense turret: acquires the nearest hostile in range, rotates and fires.
## Adjacent Power Generators raise fire rate (+15% each, cap +60%); adjacent Fortified
## Walls raise HP/armor.

const RANGE := 35.0
const BASE_COOLDOWN := 0.6
const DAMAGE := 25.0

var target: UnitBase = null
var cooldown := 0.0
var shots_fired := 0
var head: Node3D
var barrel: MeshInstance3D


func _init() -> void:
	super._init()
	building_type = BuildingType.POINT_DEFENSE
	display_name = "Point Defense Turret"
	footprint_radius = 1.5
	scale_meters = 5.0
	max_hp = 700.0
	armor = 25.0
	reset_stats()


func fire_interval() -> float:
	return BASE_COOLDOWN / (1.0 + get_bonus("fire_rate"))


func energy_demand() -> float:
	return 2.0 if target != null else 0.0


func in_range(u: UnitBase) -> bool:
	return planet != null and planet.great_circle_distance(position, u.position) <= RANGE


## Pick the closest living hostile within RANGE.
func acquire_target(candidates: Array) -> UnitBase:
	var best: UnitBase = null
	var best_d := INF
	for u in candidates:
		if not is_instance_valid(u) or not u.is_alive() or u.team == team or u == self:
			continue
		var d := planet.great_circle_distance(position, u.position)
		if d <= RANGE and d < best_d:
			best_d = d
			best = u
	return best


func fire_at(u: UnitBase) -> float:
	shots_fired += 1
	_spawn_tracer(u)
	return u.take_damage(DAMAGE)


func sim_tick(dt: float) -> void:
	cooldown = maxf(0.0, cooldown - dt)
	if target == null or not is_instance_valid(target) or not target.is_alive() or not in_range(target):
		var pool: Array = manager.hostiles_of(team) if manager != null else (get_tree().get_nodes_in_group("units") if is_inside_tree() else [])
		target = acquire_target(pool)
	if target == null:
		return
	_aim(target)
	if cooldown <= 0.0 and energy_sat > 0.05:
		fire_at(target)
		cooldown = fire_interval() / maxf(energy_sat, 0.25)


func _aim(u: UnitBase) -> void:
	if head != null and is_inside_tree() and u.is_inside_tree():
		var local := to_local(u.global_position)
		head.rotation.y = atan2(-local.x, -local.z)


func _spawn_tracer(u: UnitBase) -> void:
	if not is_inside_tree() or not u.is_inside_tree() or not is_visible_in_tree():
		return
	var from := global_position + global_transform.basis.y * 5.5
	var to := u.global_position + u.global_transform.basis.y * (u.scale_meters * 0.5)
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_LINES)
	m.surface_add_vertex(from)
	m.surface_add_vertex(to)
	m.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.3)
	mi.material_override = mat
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(mi)
	get_tree().create_timer(0.08).timeout.connect(mi.queue_free)


func _ready() -> void:
	add_cylinder(2.6, 3.2, 3.0, Vector3(0, 1.5, 0), Palette.GUNMETAL)
	add_torus(2.4, 2.8, Vector3(0, 3.1, 0), Palette.CYAN, null, 3.0)
	head = Node3D.new()
	head.position = Vector3(0, 4.0, 0)
	visual_root().add_child(head)
	add_box(Vector3(3, 2, 3.4), Vector3.ZERO, Palette.OLIVE_STEEL, head)
	barrel = add_cylinder(0.3, 0.3, 4.5, Vector3(0, 0.2, -3.2), Palette.OBSIDIAN, head)
	barrel.rotation.x = PI / 2.0
	add_torus(0.25, 0.5, Vector3(0, 0.2, -5.4), Palette.AMBER, head, 4.0).rotation.x = PI / 2.0


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Range %.0f m, fire interval %.2f s, dmg %.0f" % [RANGE, fire_interval(), DAMAGE])
	return l
