class_name AirUnit
extends UnitBase
## AIR domain prototype - Zephyr "Wisp" VTOL gunship. Cruises at `cruise_altitude` above the
## terrain (or the sea surface), crosses MOUNTAINS and DEEP_SEA freely, banks into turns and bobs
## on its tilt-thrusters (cosmetics skipped in Strategic CRT mode).

const LENGTH := 6.0

var rotors: Array[Node3D] = []
var _t := 0.0


func _init() -> void:
	display_name = "Wisp VTOL Gunship"
	faction_id = FactionTypes.FactionId.ZEPHYR_COLLECTIVE
	tier = ScaleTier.VEHICLE
	domain = UnitDomain.AIR
	cruise_altitude = 26.0
	scale_meters = LENGTH
	max_hp = 380.0
	armor = 5.0
	move_speed = 30.0
	weapon_kind = Weapons.Kind.MISSILE
	attack_range = 32.0
	weapon_damage = 30.0
	weapon_cooldown = 2.0
	weapon_splash = 0.0
	sensor_range = 80.0
	reset_stats()


func _ready() -> void:
	if has_custom_model():
		return
	var hull := make_armor_material(Color("434d58"), 0.3, 1.8)
	var dark := make_armor_material(Palette.OBSIDIAN, 0.38, 2.2)
	var light := make_armor_material(Color("cfd8e0"), 0.3, 1.6)
	# fuselage: tapered nose + main body + tail boom
	add_custom(MeshBuilder.tapered_box(Vector2(1.3, 2.6), Vector2(0.9, 2.0), 1.0, Vector3(0, 0.1, 0)), Vector3(0, 0, 0), hull)
	var nose := add_custom(MeshBuilder.tapered_cylinder(0.6, 0.15, 1.6, 10), Vector3(0, -0.05, -2.0), dark)
	nose.rotation.x = -PI / 2.0
	add_custom(MeshBuilder.beveled_box(Vector3(0.8, 0.35, 1.0), 0.08), Vector3(0, 0.55, -0.7), dark)   # canopy
	add_box(Vector3(0.7, 0.05, 0.6), Vector3(0, 0.74, -0.75), Palette.GREEN, null, 1.4)
	var boom := add_custom(MeshBuilder.tapered_cylinder(0.35, 0.15, 2.6, 8), Vector3(0, 0.15, 2.4), hull)
	boom.rotation.x = PI / 2.0
	add_custom(MeshBuilder.fin(1.0, 0.8, 0.5, 0.5, 0.06), Vector3(0, 0.25, 3.2), light)
	# stub wings with tilt-rotor nacelles + rocket pods
	for sx in [-1.0, 1.0]:
		add_custom(MeshBuilder.beveled_box(Vector3(2.2, 0.12, 0.8), 0.04), Vector3(sx * 1.6, 0.2, 0.0), light)
		var nac := Node3D.new()
		nac.position = Vector3(sx * 2.75, 0.25, 0.0)
		visual_root().add_child(nac)
		add_custom(MeshBuilder.tapered_cylinder(0.32, 0.28, 1.0, 10), Vector3.ZERO, dark, nac)
		var rotor := add_custom(MeshBuilder.beveled_box(Vector3(2.6, 0.03, 0.18), 0.01), Vector3(0, 0.55, 0), light, nac)
		rotors.append(rotor)
		var pod := add_custom(MeshBuilder.tapered_cylinder(0.14, 0.14, 0.9, 8), Vector3(sx * 1.2, -0.1, -0.2), dark)
		pod.rotation.x = PI / 2.0
	var gun := add_custom(MeshBuilder.tapered_cylinder(0.07, 0.06, 0.9, 8), Vector3(0, -0.55, -1.6), dark)
	gun.rotation.x = PI / 2.0


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for r in rotors:
		r.rotation.y += delta * 30.0
	var vr := visual_root()
	vr.position.y = sin(_t * 1.7) * 0.25
	vr.rotation.z = lerpf(vr.rotation.z, 0.18 if move_target != null else 0.0, 1.0 - exp(-3.0 * delta))


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Cruise altitude %.0f m - ignores mountains and seas" % cruise_altitude)
	return l
