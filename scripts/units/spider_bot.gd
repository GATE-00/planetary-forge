class_name SpiderBot
extends UnitBase
## Zephyr Collective "Talon Spider Bot" (T2): a six-legged all-terrain assault walker and the only
## ground unit that may cross impassable MOUNTAINS (`can_climb_mountains = true`). Its body tilts to
## the local terrain normal so it visibly clings to slopes and ridgelines, and its legs run a
## procedural alternating-tripod gait while moving (skipped in Strategic CRT mode).

const BODY_LENGTH := 3.2
const LEG_COUNT := 6
const ATTACK_RANGE := 34.0
const ATTACK_DAMAGE := 16.0

var legs: Array[Node3D] = []
var turret: Node3D
var _t := 0.0
var _hull: ShaderMaterial
var _dark: ShaderMaterial


func _init() -> void:
	display_name = "Talon Spider Bot"
	faction_id = FactionTypes.FactionId.ZEPHYR_COLLECTIVE
	tier = ScaleTier.VEHICLE
	domain = UnitDomain.LAND
	can_climb_mountains = true
	scale_meters = BODY_LENGTH
	max_hp = 1100.0
	armor = 25.0
	move_speed = 9.0
	reset_stats()


## Spiders cling to the slope: blend radial up with the terrain normal.
func orient_up() -> void:
	if planet == null:
		return
	var up := planet.surface_normal(position)
	var tn := planet.get_terrain_normal(up) if planet.terrain_enabled else up
	var u := up.lerp(tn, 0.7).normalized()
	var b := planet.get_surface_basis(position)
	var fwd := (b * Basis(Vector3.UP, heading)).z
	fwd = (fwd - u * fwd.dot(u)).normalized()
	var right := u.cross(fwd).normalized()
	transform.basis = Basis(right, u, fwd)


func _ready() -> void:
	if has_custom_model():
		return
	_hull = make_armor_material(Color("3a434f"), 0.32, 2.2)
	_dark = make_armor_material(Palette.OBSIDIAN, 0.4, 2.6)
	var trim := make_armor_material(Color("cfd8e0"), 0.3, 2.0)
	var accent := Palette.GREEN
	var body := Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 1.35, 0)
	visual_root().add_child(body)
	# thorax + armored abdomen + sensor head
	add_custom(MeshBuilder.tapered_box(Vector2(1.5, 1.6), Vector2(1.1, 1.2), 0.7), Vector3(0, 0, -0.2), _hull, body)
	add_custom(MeshBuilder.tapered_box(Vector2(1.7, 1.9), Vector2(1.0, 1.3), 0.9, Vector3(0, 0.1, 0.2)), Vector3(0, 0.15, 1.3), _dark, body)
	add_custom(MeshBuilder.beveled_box(Vector3(1.1, 0.12, 1.5), 0.04), Vector3(0, 0.66, 1.35), trim, body)
	add_custom(MeshBuilder.tapered_box(Vector2(0.8, 0.7), Vector2(0.5, 0.35), 0.45, Vector3(0, 0, -0.1)), Vector3(0, 0.05, -1.25), _hull, body)
	add_box(Vector3(0.5, 0.06, 0.05), Vector3(0, 0.12, -1.6), accent, body, 1.6)      # visor slit
	for sx in [-1.0, 1.0]:
		add_sphere(0.07, Vector3(sx * 0.2, 0.02, -1.58), accent, body, 1.6)
	# dorsal twin autocannon turret
	turret = Node3D.new()
	turret.position = Vector3(0, 0.45, -0.2)
	body.add_child(turret)
	add_custom(MeshBuilder.tapered_box(Vector2(0.9, 1.0), Vector2(0.6, 0.7), 0.35), Vector3(0, 0.15, 0), _dark, turret)
	for sx in [-1.0, 1.0]:
		var barrel := add_custom(MeshBuilder.tapered_cylinder(0.06, 0.05, 1.3, 8), Vector3(sx * 0.18, 0.2, -0.8), _dark, turret)
		barrel.rotation.x = PI / 2.0
	add_custom(MeshBuilder.limb(Vector3(0.25, 0.3, 0.3), Vector3(0.35, 1.0, 0.6), 0.025, 0.012, 5), Vector3.ZERO, trim, turret)  # antenna
	# six articulated legs, each on its own hip pivot so the gait can animate it
	for i in LEG_COUNT:
		var side := -1.0 if i < 3 else 1.0
		var row := i % 3
		var z := -0.7 + row * 0.75
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.7, 0.0, z)
		body.add_child(pivot)
		var splay := (row - 1) * 0.5
		var out := Vector3(side, 0, splay).normalized()
		var hip := Vector3.ZERO
		var knee := out * 0.95 + Vector3(0, 0.75, 0)
		var ankle := out * 1.9 + Vector3(0, 0.1, 0)
		var foot := out * 2.15 + Vector3(0, -1.32, 0)
		add_custom(MeshBuilder.articulated_leg(hip, knee, ankle, foot, 0.11), Vector3.ZERO, _hull if row != 1 else _dark, pivot)
		add_sphere(0.05, knee + Vector3(0, 0.12, 0), accent, pivot, 1.2)
		legs.append(pivot)


func _process(delta: float) -> void:
	if not visible or legs.is_empty():
		return
	_t += delta * (9.0 if move_target != null else 1.5)
	for i in legs.size():
		var phase := _t + (PI if (i % 2 == 0) != (i < 3) else 0.0)   # alternating tripods
		var lift := maxf(0.0, sin(phase)) * (0.28 if move_target != null else 0.03)
		legs[i].rotation = Vector3(0, cos(phase) * (0.22 if move_target != null else 0.02), (1.0 if i >= 3 else -1.0) * lift)


func aim_at_world(point: Vector3) -> void:
	if turret == null or not is_inside_tree():
		return
	var local := to_local(point)
	turret.rotation.y = atan2(-local.x, -local.z)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	var where := planet.terrain_name(position) if planet != null else "?"
	l.append("Six-legged mountain climber - standing on %s" % where)
	return l


## Auto-combat: twin autocannons engage the nearest enemy in range (+20% range on high ground).
var attack_timer := 0.0
var shots_fired := 0


func auto_combat(dt: float, enemies: Array) -> UnitBase:
	attack_timer = maxf(0.0, attack_timer - dt)
	var high := planet != null and planet.get_terrain_at(position) in [PlanetGenerator.TerrainType.MOUNTAINS, PlanetGenerator.TerrainType.HILLS]
	var best: UnitBase = null
	var best_d := ATTACK_RANGE * (1.2 if high else 1.0)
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
			attack_timer = 0.8
			shots_fired += 1
			best.take_damage(ATTACK_DAMAGE * (1.15 if high else 1.0))
	return best
