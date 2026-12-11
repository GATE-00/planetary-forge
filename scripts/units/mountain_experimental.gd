class_name MountainExperimental
extends UnitBase
## "Forge Titan": a 125 m tall procedural colossus, an order of magnitude taller than
## buildings and ~70x taller than a soldier.

const HEIGHT := 125.0
const DOME_RADIUS := 80.0

var reactor_core: MeshInstance3D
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
	var steel := Color(0.3, 0.32, 0.36)
	var dark := Color(0.18, 0.19, 0.22)
	# Four armored legs (60 m) with knee armor and foot pads.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lx: float = sx * 26.0
			var lz: float = sz * 22.0
			add_box(Vector3(18, 6, 22), Vector3(lx, 3, lz), dark)
			add_cylinder(6.0, 8.0, 56.0, Vector3(lx, 34, lz), steel)
			add_box(Vector3(14, 10, 14), Vector3(lx * 0.95, 58, lz * 0.95), dark)
	# Chassis and upper hull.
	add_box(Vector3(78, 14, 66), Vector3(0, 67, 0), steel)
	add_box(Vector3(54, 22, 48), Vector3(0, 85, 0), steel.lightened(0.08))
	add_box(Vector3(30, 16, 30), Vector3(0, 106, 0), dark)
	# Glowing reactor core.
	reactor_core = add_sphere(9.0, Vector3(0, 86, -24), Color(1.0, 0.55, 0.15), null, 4.0)
	add_cylinder(10.5, 10.5, 3.0, Vector3(0, 86, -23), dark).rotation.x = PI / 2.0
	# Heavy turret hardpoints on the crown (top reaches 125 m).
	for i in 4:
		var hp_node := Node3D.new()
		var ang := i * PI * 0.5 + PI * 0.25
		hp_node.position = Vector3(cos(ang) * 17.0, 114.0, sin(ang) * 17.0)
		add_child(hp_node)
		add_cylinder(5.0, 6.0, 8.0, Vector3.ZERO, steel, hp_node)
		var gun := add_cylinder(1.2, 1.4, 22.0, Vector3(0, 3, -12), dark, hp_node)
		gun.rotation.x = PI / 2.0
		turret_hardpoints.append(hp_node)
	add_cylinder(0.6, 1.0, 12.0, Vector3(0, 119, 0), dark)  # antenna spire -> 125 m
	# Shield dome.
	shield_dome = add_sphere(DOME_RADIUS, Vector3(0, 55, 0), Color(0.3, 0.7, 1.0), null, 0.6, 0.12)


func _process(delta: float) -> void:
	_t += delta
	if reactor_core != null:
		var s := 1.0 + 0.08 * sin(_t * 3.0)
		reactor_core.scale = Vector3(s, s, s)
	regen_shield(delta)
	if shield_dome != null:
		shield_dome.visible = shield > 0.0


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("%.0fx taller than a soldier, %.0fx a tank" % [HEIGHT / InfantryBattalion.SOLDIER_HEIGHT, HEIGHT / TankUnit.LENGTH])
	return l
