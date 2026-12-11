class_name MountainExperimental
extends UnitBase
## "Forge Titan": a 60 m tall sculpted winged heavy experimental mech (~50x a soldier, ~13x a tank).
## Geometry is authored at the original 125 m modelling scale and resized by `visual_scale`,
## so `scale_meters` (60 m) is the true world height.
##
## Built procedurally from beveled boxes, tapered prisms, tapered cylinders and swept fins
## (see MeshBuilder) with the sci-fi armor PBR shader: articulated tapered legs with thruster
## plumes, sculpted torso with a recessed chest reactor, armored head crest with visor slit,
## layered pauldrons with sensor pods, dual heavy arm plasma cannons and a swept dorsal wing-fin array.

const HEIGHT := 60.0
const MODEL_HEIGHT := 125.0
const DOME_RADIUS := 38.0

var reactor_core: MeshInstance3D
var reactor_ring: MeshInstance3D
var shield_dome: MeshInstance3D
var wing_fins: Array[MeshInstance3D] = []
var thrusters: Array[MeshInstance3D] = []
var turret_hardpoints: Array[Node3D] = []
var _t := 0.0

var _obsidian: ShaderMaterial
var _gunmetal: ShaderMaterial
var _olive: ShaderMaterial
var _edge: ShaderMaterial
var _wing_mat: ShaderMaterial


func _init() -> void:
	display_name = "Forge Titan"
	tier = ScaleTier.EXPERIMENTAL
	scale_meters = HEIGHT
	visual_scale = HEIGHT / MODEL_HEIGHT
	max_hp = 60000.0
	armor = 250.0
	max_shield = 20000.0
	shield_recharge = 150.0
	move_speed = 3.0
	weapon_kind = Weapons.Kind.BEAM
	attack_range = 90.0
	weapon_damage = 160.0
	weapon_cooldown = 1.4
	weapon_splash = 3.0
	sensor_range = 160.0
	shield_range = 28.0
	reset_stats()


func _leg(sx: float, sz: float) -> void:
	var side := Node3D.new()
	visual_root().add_child(side)
	var hip := Vector3(sx * 20.0, 66.0, sz * 15.0)
	var knee := Vector3(sx * 31.0, 40.0, sz * 27.0)
	var ankle := Vector3(sx * 35.0, 9.0, sz * 31.0)
	# hip joint
	add_custom(MeshBuilder.tapered_cylinder(9.0, 9.0, 14.0, 20), hip, _gunmetal, side).rotation.z = PI / 2.0
	# thigh: angled tapered prism
	var thigh := add_custom(MeshBuilder.tapered_box(Vector2(15, 16), Vector2(11, 12), hip.distance_to(knee)), (hip + knee) * 0.5, _olive, side)
	thigh.basis = Basis(Quaternion(Vector3.UP, (hip - knee).normalized()))
	# knee guard: angled armor plate
	var knee_guard := armor_box(Vector3(17, 13, 8), knee + Vector3(sx * 4.0, 2.0, sz * 9.0), _gunmetal, side, 1.2)
	knee_guard.rotation.x = -sz * 0.35
	add_custom(_sphere_mesh(6.5), knee, _obsidian, side)
	add_torus(6.6, 7.6, knee, Palette.CYAN, side, 1.2).rotation.z = PI / 2.0
	# lower greave: tapered, wider at the knee, narrow at the ankle
	var greave := add_custom(MeshBuilder.tapered_box(Vector2(8, 9), Vector2(14, 15), knee.distance_to(ankle)), (knee + ankle) * 0.5, _obsidian, side)
	greave.basis = Basis(Quaternion(Vector3.UP, (knee - ankle).normalized()))
	# shin accent strip
	var strip := add_box(Vector3(1.2, knee.distance_to(ankle) * 0.7, 0.6), (knee + ankle) * 0.5 + Vector3(sx * 5.0, 0, sz * 7.5), Palette.CYAN, side, 1.5)
	strip.basis = Basis(Quaternion(Vector3.UP, (knee - ankle).normalized()))
	# foot: beveled, with toe plate
	armor_box(Vector3(20, 7, 30), ankle + Vector3(sx * 1.0, -5.5, sz * 4.0), _gunmetal, side, 1.5)
	var toe := add_custom(MeshBuilder.tapered_box(Vector2(18, 10), Vector2(12, 4), 6.0), ankle + Vector3(sx * 1.0, -5.0, sz * 20.0), _obsidian, side)
	toe.rotation.x = PI / 2.0 * 0.0
	# thruster: nozzle + glowing exhaust cone on the calf
	var nozzle_pos := (knee + ankle) * 0.5 + Vector3(sx * 7.5, 2.0, sz * 2.0)
	add_custom(MeshBuilder.tapered_cylinder(3.2, 4.2, 5.0, 14), nozzle_pos + Vector3(0, -3.0, 0), _gunmetal, side)
	var plume := add_custom(MeshBuilder.tapered_cylinder(3.0, 0.4, 16.0, 14), nozzle_pos + Vector3(0, -13.0, 0), make_thruster_material(), side)
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thrusters.append(plume)


func _arm_cannon(sx: float) -> void:
	var mount := Node3D.new()
	mount.position = Vector3(sx * 44.0, 100.0, -4.0)
	visual_root().add_child(mount)
	turret_hardpoints.append(mount)
	# shoulder joint + upper arm
	add_custom(MeshBuilder.tapered_cylinder(8.0, 8.0, 12.0, 18), Vector3.ZERO, _gunmetal, mount).rotation.z = PI / 2.0
	armor_box(Vector3(12, 26, 14), Vector3(sx * 2.0, -12.0, 2.0), _olive, mount, 1.2)
	# cannon housing
	armor_box(Vector3(13, 12, 34), Vector3(0, -8.0, -12.0), _gunmetal, mount, 1.4)
	# multi-part tapered barrel along -Z
	var barrel := add_custom(MeshBuilder.tapered_cylinder(4.6, 3.4, 40.0, 18), Vector3(0, -8.0, -46.0), _obsidian, mount)
	barrel.rotation.x = PI / 2.0
	var barrel2 := add_custom(MeshBuilder.tapered_cylinder(3.4, 3.0, 14.0, 18), Vector3(0, -8.0, -70.0), _gunmetal, mount)
	barrel2.rotation.x = PI / 2.0
	# cooling fins along the barrel
	for i in 6:
		var fin := armor_box(Vector3(11.0, 0.9, 2.2), Vector3(0, -8.0, -32.0 - i * 5.0), _edge, mount, 0.2)
		fin.rotation.z = 0.0
	# muzzle brake + glowing muzzle ring / vent strips
	var brake := add_custom(MeshBuilder.tapered_cylinder(4.6, 4.2, 5.0, 18), Vector3(0, -8.0, -79.0), _obsidian, mount)
	brake.rotation.x = PI / 2.0
	var muzzle := add_torus(3.0, 4.4, Vector3(0, -8.0, -81.8), Palette.CYAN, mount, 2.5)
	muzzle.rotation.x = PI / 2.0
	for sy in [-1.0, 1.0]:
		add_box(Vector3(0.6, 0.8, 26.0), Vector3(sx * 6.6, -8.0 + sy * 3.5, -46.0), Palette.AMBER, mount, 1.8)
	# under-barrel sensor
	add_sphere(1.6, Vector3(0, -14.5, -28.0), Palette.CYAN, mount, 2.0)


func _wing_array() -> void:
	# Swept dorsal wing-fin array: 8 angled tapered obsidian blades fanning out and back behind the shoulders.
	var root_node := Node3D.new()
	root_node.position = Vector3(0, 100.0, 18.0)
	visual_root().add_child(root_node)
	var count := 8
	for i in count:
		var side := -1.0 if i < count / 2 else 1.0
		var k := float(i % (count / 2)) / float(count / 2 - 1)    # 0 inner .. 1 outer
		var pivot := Node3D.new()
		pivot.position = Vector3(side * (5.0 + k * 14.0), 2.0 - k * 6.0, 0.0)
		root_node.add_child(pivot)
		# blade long axis fans outward/up; blade flat faces roughly forward
		var dir := Vector3(side * (0.3 + 0.95 * k), 1.0 - 0.3 * k, 0.45 + 0.2 * k).normalized()
		# plate normal points outward/sideways so the broad blade faces the viewer from front and rear
		var n_axis := Vector3(side * 0.3, 0.2, -1.0).normalized()   # broad blade faces the viewer
		n_axis = (n_axis - dir * n_axis.dot(dir)).normalized()
		var x_axis := dir.cross(n_axis).normalized()
		pivot.basis = Basis(x_axis, dir, n_axis)
		var length := 78.0 - k * 16.0
		var fin := add_custom(MeshBuilder.fin(length, 24.0 - k * 4.0, 0.28, side * (6.0 + k * 8.0), 2.6), Vector3.ZERO, _wing_mat, pivot)
		wing_fins.append(fin)
		# glowing energy edge along the leading edge
		var sweep := side * (6.0 + k * 8.0)
		var edge := add_box(Vector3(0.8, length * 0.95, 2.4), Vector3(sweep * 0.5, length * 0.5, 0), Palette.CYAN if int(k * 3.0) % 2 == 0 else Palette.AMBER, pivot, 1.5)
		edge.rotation.z = -atan2(sweep, length)


func _ready() -> void:
	if has_custom_model():
		return
	_obsidian = make_armor_material(Color("0f1116"), 0.3, 0.09)
	_gunmetal = make_armor_material(Color("232932"), 0.36, 0.08)
	_olive = make_armor_material(Color("3a4133"), 0.4, 0.08)
	_edge = make_armor_material(Color("3a434d"), 0.28, 0.12)
	
	_wing_mat = make_armor_material(Color("363f4c"), 0.32, 0.07)
	_wing_mat.set_shader_parameter("rim_strength", 1.2)

	_wing_mat.set_shader_parameter("rim_color", Color("7fb8ff"))
	var cy := Palette.CYAN
	var am := Palette.AMBER

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_leg(sx, sz)

	# --- pelvis / waist ---
	add_custom(MeshBuilder.tapered_box(Vector2(44, 40), Vector2(58, 50), 14.0), Vector3(0, 70.0, 0), _gunmetal)
	armor_box(Vector3(40, 6, 46), Vector3(0, 62.0, 0), _obsidian, null, 1.2)
	add_box(Vector3(50, 1.0, 1.0), Vector3(0, 72.0, -24.5), cy, null, 2.5)

	# --- sculpted torso: angled chest plates ---
	add_custom(MeshBuilder.tapered_box(Vector2(54, 42), Vector2(66, 40), 30.0), Vector3(0, 92.0, 0), _olive)
	var chest_l := add_custom(MeshBuilder.tapered_box(Vector2(24, 8), Vector2(28, 6), 26.0), Vector3(-15.0, 94.0, -21.0), _gunmetal)
	chest_l.rotation.y = 0.18
	var chest_r := add_custom(MeshBuilder.tapered_box(Vector2(24, 8), Vector2(28, 6), 26.0), Vector3(15.0, 94.0, -21.0), _gunmetal)
	chest_r.rotation.y = -0.18
	var glacis := armor_box(Vector3(58, 10, 10), Vector3(0, 80.0, -22.0), _obsidian, null, 1.5)
	glacis.rotation.x = 0.5
	# collar
	add_custom(MeshBuilder.tapered_box(Vector2(40, 30), Vector2(30, 24), 8.0), Vector3(0, 109.0, -2.0), _gunmetal)

	# --- recessed chest reactor: white-cyan core inside a ring ---
	var recess := add_custom(MeshBuilder.tapered_cylinder(11.0, 12.5, 4.0, 28), Vector3(0, 95.0, -24.0), _obsidian)
	recess.rotation.x = PI / 2.0
	reactor_ring = add_torus(8.5, 11.0, Vector3(0, 95.0, -26.0), cy, null, 2.0)
	reactor_ring.rotation.x = PI / 2.0
	reactor_core = add_sphere(6.5, Vector3(0, 95.0, -26.5), Color(0.8, 0.97, 1.0), null, 2.6)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		add_box(Vector3(1.2, 5.0, 1.0), Vector3(cos(a) * 13.5, 95.0 + sin(a) * 13.5, -24.5), am, null, 3.0).rotation.z = -a

	# --- head crest with visor slit ---
	var head := Node3D.new()
	head.position = Vector3(0, 116.0, -8.0)
	visual_root().add_child(head)
	add_custom(MeshBuilder.tapered_box(Vector2(16, 18), Vector2(12, 14), 12.0), Vector3.ZERO, _obsidian, head)
	var crest := add_custom(MeshBuilder.fin(12.0, 10.0, 0.25, -6.0, 2.0), Vector3(0, 5.0, 2.0), _obsidian, head)
	crest.rotation.x = -PI / 2.0
	crest.rotation.y = PI / 2.0
	add_box(Vector3(11.0, 1.3, 0.8), Vector3(0, 1.0, -9.0), cy, head, 2.6)      # visor slit
	for sx in [-1.0, 1.0]:
		var cheek := armor_box(Vector3(3, 7, 12), Vector3(sx * 8.5, -1.0, -1.0), _obsidian, head, 0.6)
		cheek.rotation.z = sx * 0.2

	# --- layered shoulder pauldrons with missile / sensor pods ---
	for sx in [-1.0, 1.0]:
		var p1 := add_custom(MeshBuilder.tapered_box(Vector2(30, 38), Vector2(22, 30), 12.0), Vector3(sx * 42.0, 112.0, 2.0), _olive)
		p1.rotation.z = -sx * 0.28
		var p2 := add_custom(MeshBuilder.tapered_box(Vector2(26, 32), Vector2(18, 24), 6.0), Vector3(sx * 45.0, 119.0, 2.0), _gunmetal)
		p2.rotation.z = -sx * 0.28
		add_box(Vector3(1.2, 8.0, 30.0), Vector3(sx * 57.0, 110.0, 2.0), am, null, 2.5)
		# missile pod on top of the pauldron
		var pod := armor_box(Vector3(12, 8, 18), Vector3(sx * 44.0, 124.0, 6.0), _obsidian, null, 0.8)
		pod.rotation.z = -sx * 0.2
		for i in 6:
			var mx: float = sx * 44.0 + (i % 3 - 1) * 3.4
			var my := 124.0 + (i / 3 - 0.5) * 3.0
			var tube := add_custom(MeshBuilder.tapered_cylinder(1.2, 1.2, 1.5, 10), Vector3(mx, my, -3.6), _gunmetal)
			tube.rotation.x = PI / 2.0
			add_sphere(0.7, Vector3(mx, my, -4.4), am, null, 3.0)
		# sensor pod
		add_sphere(2.4, Vector3(sx * 50.0, 121.0, -12.0), cy, null, 2.0)
		_arm_cannon(sx)

	_wing_array()

	# dorsal spine vents
	for i in 3:
		add_box(Vector3(14.0 - i * 3.0, 1.0, 2.0), Vector3(0, 100.0 - i * 5.0, 21.0), am, null, 2.5)

	shield_dome = add_shield_dome(DOME_RADIUS, Vector3(0, 30, 0))


func _process(delta: float) -> void:
	regen_shield(delta)
	if not visible:
		return   # cosmetic animation skipped in Strategic CRT mode
	_t += delta
	if reactor_core != null:
		var s := 1.0 + 0.06 * sin(_t * 3.0)
		reactor_core.scale = Vector3(s, s, s)
		reactor_ring.rotate_z(delta * 0.8)
	for i in thrusters.size():
		var f := 1.0 + 0.12 * sin(_t * 11.0 + i * 1.7)
		thrusters[i].scale = Vector3(1.0, f, 1.0)
	if shield_dome != null:
		shield_dome.visible = shield > 0.0


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("%.0fx taller than a soldier, %.0fx a tank" % [HEIGHT / InfantryBattalion.SOLDIER_HEIGHT, HEIGHT / TankUnit.LENGTH])
	return l


static func _sphere_mesh(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m
