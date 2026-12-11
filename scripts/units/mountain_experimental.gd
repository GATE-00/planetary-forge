class_name MountainExperimental
extends UnitBase
## "Forge Titan": a 125 m tall procedural colossus, an order of magnitude taller than
## buildings and ~70x taller than a soldier.

const HEIGHT := 125.0
const DOME_RADIUS := 80.0

var reactor_core: MeshInstance3D
var reactor_ring: MeshInstance3D
var halo: MeshInstance3D
var escort: Node3D
var shield_dome: MeshInstance3D
var turret_hardpoints: Array[Node3D] = []
var _t := 0.0


func _init() -> void:
	display_name = "Forge Titan"
	tier = ScaleTier.EXPERIMENTAL
	scale_meters = HEIGHT
	max_hp = 60000.0
	armor = 250.0
	max_shield = 20000.0
	shield_recharge = 150.0
	move_speed = 3.0
	reset_stats()


func _ready() -> void:
	var gun := Palette.GUNMETAL
	var obs := Palette.OBSIDIAN
	var oli := Palette.OLIVE_STEEL
	var cy := Palette.CYAN
	var am := Palette.AMBER
	# --- four-legged siege-walker undercarriage (feet -> shins -> knees -> thighs) ---
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var foot := Vector3(sx * 34.0, 0.0, sz * 30.0)
			var knee := Vector3(sx * 30.0, 50.0, sz * 26.0)
			var hip := Vector3(sx * 20.0, 68.0, sz * 16.0)
			add_box(Vector3(22, 6, 28), foot + Vector3(0, 3, 0), obs)
			add_box(Vector3(24, 2, 30), foot + Vector3(0, 6.5, 0), oli)
			add_strut(foot + Vector3(0, 6, 0), knee, 6.5, gun)
			add_box(Vector3(16, 14, 18), knee, oli)                         # knee armor
			add_box(Vector3(17, 1.4, 19), knee + Vector3(0, 7.2, 0), am, null, 2.0)
			add_strut(knee, hip, 7.5, obs)                                  # thigh
			add_sphere(8.5, hip, gun)                                       # hip joint
	# --- pelvis / chassis ---
	add_box(Vector3(70, 14, 62), Vector3(0, 70, 0), gun)
	add_box(Vector3(50, 8, 74), Vector3(0, 62, 0), obs)
	add_box(Vector3(72, 1.2, 64), Vector3(0, 77.4, 0), cy, null, 1.6)       # chassis light-strip
	# --- torso with armored glacis ---
	add_box(Vector3(52, 24, 46), Vector3(0, 90, 0), oli)
	var glacis := add_box(Vector3(56, 14, 30), Vector3(0, 94, -26), gun)
	glacis.rotation.x = 0.35
	# --- glowing central reactor ring + core ---
	reactor_core = add_sphere(6.5, Vector3(0, 90, -25), am, null, 5.0)
	reactor_ring = add_torus(9.0, 12.5, Vector3(0, 90, -24.5), cy, null, 4.5)
	reactor_ring.rotation.x = PI / 2.0
	var ring2 := add_torus(14.5, 15.5, Vector3(0, 90, -23.5), am, null, 3.0)
	ring2.rotation.x = PI / 2.0
	# --- shoulder pauldrons + twin heavy cannons ---
	for sx in [-1.0, 1.0]:
		var pauldron := add_box(Vector3(26, 18, 36), Vector3(sx * 40.0, 104.0, 2.0), oli)
		pauldron.rotation.z = -sx * 0.22
		var cap := add_box(Vector3(22, 3, 30), Vector3(sx * 40.0, 114.0, 2.0), gun)
		cap.rotation.z = -sx * 0.22
		add_box(Vector3(1.4, 14, 34), Vector3(sx * 53.0, 102.0, 2.0), am, null, 2.2)   # edge glow
		var mount := Node3D.new()
		mount.position = Vector3(sx * 40.0, 118.0, -6.0)
		add_child(mount)
		turret_hardpoints.append(mount)
		add_cylinder(7.0, 8.0, 7.0, Vector3.ZERO, obs, mount)
		add_box(Vector3(9, 8, 20), Vector3(0, 6, -2), gun, mount)
		add_strut(Vector3(0, 6, -10), Vector3(0, 6, -58), 3.0, obs, mount)            # barrel
		add_strut(Vector3(0, 6, -40), Vector3(0, 6, -46), 4.2, gun, mount)             # muzzle brake
		add_torus(2.2, 3.4, Vector3(0, 6, -58), cy, mount, 4.0).rotation.x = PI / 2.0  # muzzle glow
	# --- head / sensor pod ---
	add_box(Vector3(18, 10, 20), Vector3(0, 106, -16), gun)
	add_box(Vector3(14, 2.2, 1.0), Vector3(0, 107, -26.2), cy, null, 5.0)           # visor
	# --- dorsal superstructure, spire and halo ---
	add_box(Vector3(30, 10, 30), Vector3(0, 104, 16), obs)
	add_cylinder(8.0, 10.0, 18.0, Vector3(0, 112, 16), gun)
	add_cylinder(0.7, 1.2, 4.0, Vector3(0, 123, 16), obs)
	for i in 3:
		add_box(Vector3(2, 10, 2), Vector3(cos(i * TAU / 3.0) * 11.0, 113, 16 + sin(i * TAU / 3.0) * 11.0), am, null, 2.0)
	halo = add_torus(27.0, 28.6, Vector3(0, 119, 16), am, null, 3.5)
	# --- orbital ring-ship escort hovering over the colossus ---
	escort = Node3D.new()
	escort.position = Vector3(0, 165, 0)
	add_child(escort)
	var saucer := add_sphere(14.0, Vector3.ZERO, gun, escort)
	saucer.scale = Vector3(1.0, 0.22, 1.0)
	add_torus(14.0, 16.0, Vector3.ZERO, cy, escort, 3.5)
	add_sphere(4.0, Vector3(0, 3.0, 0), am, escort, 4.0)
	# --- shield dome (Fresnel rim shader) ---
	shield_dome = add_shield_dome(DOME_RADIUS, Vector3(0, 55, 0))


func _process(delta: float) -> void:
	regen_shield(delta)
	if not visible:
		return   # cosmetic animation skipped in Strategic CRT mode
	_t += delta
	if reactor_core != null:
		var s := 1.0 + 0.08 * sin(_t * 3.0)
		reactor_core.scale = Vector3(s, s, s)
		reactor_ring.rotate_z(delta * 0.8)
		halo.rotate_y(delta * 0.35)
		escort.position = Vector3(sin(_t * 0.2) * 40.0, 165.0 + sin(_t * 0.7) * 3.0, cos(_t * 0.2) * 40.0)
		escort.rotate_y(delta * 0.5)
	if shield_dome != null:
		shield_dome.visible = shield > 0.0


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("%.0fx taller than a soldier, %.0fx a tank" % [HEIGHT / InfantryBattalion.SOLDIER_HEIGHT, HEIGHT / TankUnit.LENGTH])
	return l
