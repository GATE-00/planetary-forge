class_name TankUnit
extends UnitBase
## 4.5 m armored vehicle: hull, rotating turret and barrel.

const LENGTH := 4.5

var turret: Node3D
var barrel: MeshInstance3D
var turret_yaw := 0.0
const ATTACK_RANGE := 28.0
const ATTACK_DAMAGE := 20.0
const ATTACK_COOLDOWN := 1.2
var attack_timer := 0.0
var shots_fired := 0


func _init() -> void:
	display_name = "Tank"
	tier = ScaleTier.VEHICLE
	scale_meters = LENGTH
	visual_scale = LENGTH / 7.0
	max_hp = 900.0
	armor = 30.0
	move_speed = 10.0
	reset_stats()


func _ready() -> void:
	if has_custom_model():
		return
	var accent := Palette.CYAN if team == 0 else Palette.AMBER
	var hull_mat := make_armor_material(Color("3d4536") if team == 0 else Palette.GUNMETAL, 0.38, 1.2)
	var dark_mat := make_armor_material(Palette.OBSIDIAN, 0.45, 1.6)
	var trim_mat := make_armor_material(Palette.GUNMETAL, 0.3, 1.4)
	# lower hull + tracks
	add_custom(MeshBuilder.beveled_box(Vector3(3.0, 0.7, 6.6), 0.12), Vector3(0, 0.55, 0.1), dark_mat)
	for sx in [-1.0, 1.0]:
		add_custom(MeshBuilder.beveled_box(Vector3(0.8, 0.95, 7.0), 0.2), Vector3(sx * 1.75, 0.5, 0), dark_mat)
		# road wheels
		for i in 6:
			var w := add_custom(MeshBuilder.tapered_cylinder(0.34, 0.34, 0.2, 12), Vector3(sx * 2.12, 0.42, -2.7 + i * 1.08), trim_mat)
			w.rotation.z = PI / 2.0
		# armored side skirts with reactive blocks
		add_custom(MeshBuilder.beveled_box(Vector3(0.18, 0.7, 6.4), 0.05), Vector3(sx * 2.2, 0.95, 0), hull_mat)
		for i in 5:
			add_custom(MeshBuilder.beveled_box(Vector3(0.16, 0.42, 0.9), 0.04), Vector3(sx * 2.32, 1.0, -2.4 + i * 1.2), trim_mat)
		add_box(Vector3(0.06, 0.08, 5.6), Vector3(sx * 2.31, 1.3, 0), accent, null, 3.0)
	# sloped glacis hull (wedge: narrow nose at the front/-Z top)
	var hull := add_custom(MeshBuilder.tapered_box(Vector2(3.3, 6.4), Vector2(2.6, 4.2), 0.9, Vector3(0, 0, 0.6)), Vector3(0, 1.25, 0), hull_mat)
	var glacis := add_custom(MeshBuilder.tapered_box(Vector2(3.2, 2.2), Vector2(2.6, 1.4), 0.25), Vector3(0, 1.45, -2.3), hull_mat)
	glacis.rotation.x = -0.55
	# front reactive armor blocks + headlights
	for i in 3:
		add_custom(MeshBuilder.beveled_box(Vector3(0.8, 0.3, 0.5), 0.05), Vector3((i - 1) * 0.95, 1.2, -3.25), trim_mat)
	for sx in [-1.0, 1.0]:
		add_box(Vector3(0.3, 0.12, 0.1), Vector3(sx * 1.25, 1.55, -3.05), Color(1, 0.95, 0.8), null, 4.0)
	# engine deck vents (rear)
	add_custom(MeshBuilder.beveled_box(Vector3(2.4, 0.12, 1.4), 0.03), Vector3(0, 1.72, 2.3), dark_mat)
	for i in 4:
		add_box(Vector3(2.0, 0.05, 0.12), Vector3(0, 1.8, 1.8 + i * 0.32), accent, null, 2.5)
	# low-profile sloped turret
	turret = Node3D.new()
	turret.position = Vector3(0, 1.7, 0.4)
	visual_root().add_child(turret)
	add_custom(MeshBuilder.tapered_box(Vector2(2.5, 3.0), Vector2(1.7, 2.2), 0.85, Vector3(0, 0, 0.25)), Vector3(0, 0.42, 0), hull_mat, turret)
	add_custom(MeshBuilder.beveled_box(Vector3(1.9, 0.5, 0.9), 0.08), Vector3(0, 0.5, -1.45), trim_mat, turret)   # mantlet
	for sx in [-1.0, 1.0]:
		add_custom(MeshBuilder.beveled_box(Vector3(0.35, 0.45, 1.6), 0.06), Vector3(sx * 1.2, 0.4, 0.2), trim_mat, turret)
	add_custom(MeshBuilder.beveled_box(Vector3(0.7, 0.3, 0.7), 0.06), Vector3(0.45, 0.98, 0.5), dark_mat, turret)  # commander hatch
	add_box(Vector3(0.9, 0.1, 0.1), Vector3(-0.4, 0.9, -0.6), accent, turret, 4.0)
	# reinforced barrel with muzzle brake
	barrel = add_custom(MeshBuilder.tapered_cylinder(0.17, 0.14, 3.8, 12), Vector3(0, 0.5, -3.4), dark_mat, turret)
	barrel.rotation.x = PI / 2.0
	var brake := add_custom(MeshBuilder.tapered_cylinder(0.24, 0.22, 0.55, 12), Vector3(0, 0.5, -5.45), trim_mat, turret)
	brake.rotation.x = PI / 2.0
	add_custom(MeshBuilder.tapered_cylinder(0.2, 0.2, 0.5, 12), Vector3(0, 0.5, -1.9), trim_mat, turret).rotation.x = PI / 2.0


func aim_at_world(point: Vector3) -> void:
	if turret == null or not is_inside_tree():
		return
	var local := to_local(point)
	turret_yaw = atan2(-local.x, -local.z)
	turret.rotation.y = turret_yaw


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Length: %.1f m, 1 rotating turret" % LENGTH)
	return l


## Simple auto-combat: shoot the nearest enemy in range (used for skirmish raiders and friendly tanks).
func auto_combat(dt: float, enemies: Array) -> UnitBase:
	attack_timer = maxf(0.0, attack_timer - dt)
	var best: UnitBase = null
	var best_d := ATTACK_RANGE
	for e in enemies:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		var d: float = planet.great_circle_distance(position, e.position) - e.scale_meters * 0.25
		if d <= best_d:
			best_d = d
			best = e
	if best != null:
		aim_at_world(best.global_position if best.is_inside_tree() else best.position)
		if attack_timer <= 0.0:
			attack_timer = ATTACK_COOLDOWN
			shots_fired += 1
			best.take_damage(ATTACK_DAMAGE)
	return best
