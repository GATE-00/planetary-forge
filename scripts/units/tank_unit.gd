class_name TankUnit
extends UnitBase
## 7 m armored vehicle: hull, rotating turret and barrel.

const LENGTH := 7.0

var turret: Node3D
var barrel: MeshInstance3D
var turret_yaw := 0.0
const ATTACK_RANGE := 45.0
const ATTACK_DAMAGE := 20.0
const ATTACK_COOLDOWN := 1.2
var attack_timer := 0.0
var shots_fired := 0


func _init() -> void:
	display_name = "Tank"
	tier = ScaleTier.VEHICLE
	scale_meters = LENGTH
	max_hp = 900.0
	armor = 30.0
	move_speed = 14.0
	reset_stats()


func _ready() -> void:
	var accent := Palette.CYAN if team == 0 else Palette.AMBER
	var hull := Palette.OLIVE_STEEL if team == 0 else Palette.GUNMETAL
	add_box(Vector3(3.4, 1.1, LENGTH), Vector3(0, 0.9, 0), hull)
	add_box(Vector3(3.0, 0.3, LENGTH - 0.6), Vector3(0, 1.55, 0), Palette.OBSIDIAN)
	add_box(Vector3(0.7, 0.9, LENGTH + 0.4), Vector3(-1.8, 0.55, 0), Palette.OBSIDIAN)
	add_box(Vector3(0.7, 0.9, LENGTH + 0.4), Vector3(1.8, 0.55, 0), Palette.OBSIDIAN)
	add_box(Vector3(0.1, 0.12, LENGTH - 1.0), Vector3(-1.72, 1.1, 0), accent, null, 3.0)
	add_box(Vector3(0.1, 0.12, LENGTH - 1.0), Vector3(1.72, 1.1, 0), accent, null, 3.0)
	turret = Node3D.new()
	turret.position = Vector3(0, 1.7, 0.3)
	add_child(turret)
	add_box(Vector3(2.2, 0.9, 2.6), Vector3(0, 0.45, 0), Palette.GUNMETAL, turret)
	add_box(Vector3(1.0, 0.12, 0.12), Vector3(0, 0.95, -0.9), accent, turret, 4.0)
	barrel = add_cylinder(0.14, 0.14, 4.0, Vector3(0, 0.55, -2.8), Palette.OBSIDIAN, turret)
	barrel.rotation.x = PI / 2.0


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
