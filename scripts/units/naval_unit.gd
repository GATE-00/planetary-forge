class_name NavalUnit
extends UnitBase
## SEA domain prototype - Terran "Trident Frigate". Floats on the sea surface (Planet elevation is
## clamped to sea level over water), may only move over SHALLOW_SEA / DEEP_SEA and rolls gently
## in the swell (cosmetic; skipped in Strategic CRT mode).

const LENGTH := 32.0

var turrets: Array[Node3D] = []
var _t := 0.0


func _init() -> void:
	display_name = "Trident Frigate"
	faction_id = FactionTypes.FactionId.TERRAN_VANGUARD
	tier = ScaleTier.VEHICLE
	domain = UnitDomain.SEA
	scale_meters = LENGTH
	max_hp = 3200.0
	armor = 35.0
	move_speed = 11.0
	weapon_kind = Weapons.Kind.ARTILLERY
	attack_range = 90.0
	weapon_damage = 60.0
	weapon_cooldown = 3.5
	weapon_splash = 4.0
	sensor_range = 110.0
	reset_stats()


func _ready() -> void:
	if has_custom_model():
		return
	var hull := make_armor_material(Color("4b535c"), 0.36, 0.6)
	var dark := make_armor_material(Palette.OBSIDIAN, 0.42, 0.8)
	var deck := make_armor_material(Color("2c3238"), 0.5, 0.9)
	# hull: long tapered prism with a raked bow, sitting with its waterline at y = 0
	add_custom(MeshBuilder.tapered_box(Vector2(5.4, 26.0), Vector2(6.0, 28.0), 3.2, Vector3(0, 0, -0.5)), Vector3(0, 0.2, 1.0), hull)
	var bow := add_custom(MeshBuilder.tapered_box(Vector2(5.4, 4.0), Vector2(0.4, 0.6), 4.0), Vector3(0, 0.4, -13.8), hull)
	bow.rotation.x = -PI / 2.0
	add_custom(MeshBuilder.beveled_box(Vector3(5.8, 0.2, 27.0), 0.05), Vector3(0, 1.85, 0.8), deck)
	# superstructure + mast + radar
	add_custom(MeshBuilder.tapered_box(Vector2(4.2, 8.0), Vector2(3.4, 6.5), 3.0), Vector3(0, 3.4, 2.0), hull)
	add_custom(MeshBuilder.tapered_box(Vector2(3.0, 4.0), Vector2(2.2, 3.0), 2.0), Vector3(0, 5.9, 1.5), hull)
	add_box(Vector3(2.6, 0.25, 0.1), Vector3(0, 6.2, -0.05), Palette.CYAN, null, 1.2)   # bridge windows
	add_custom(MeshBuilder.limb(Vector3(0, 6.9, 2.0), Vector3(0, 11.5, 2.4), 0.3, 0.12, 6), Vector3.ZERO, dark)
	add_custom(MeshBuilder.beveled_box(Vector3(2.4, 0.5, 0.2), 0.05), Vector3(0, 10.4, 2.3), dark)
	add_custom(MeshBuilder.beveled_box(Vector3(1.8, 1.6, 2.2), 0.1), Vector3(0, 3.0, 8.0), dark)   # SAM cells
	add_custom(MeshBuilder.beveled_box(Vector3(4.0, 0.15, 5.0), 0.04), Vector3(0, 2.0, 11.5), deck)   # helipad
	# forward 76 mm turret + aft CIWS
	for spec in [[Vector3(0, 2.4, -7.5), 0.18, 3.4], [Vector3(0, 6.9, 4.0), 0.08, 1.2]]:
		var t := Node3D.new()
		t.position = spec[0]
		visual_root().add_child(t)
		add_custom(MeshBuilder.tapered_box(Vector2(1.8, 2.2), Vector2(1.2, 1.4), 0.9), Vector3(0, 0.3, 0), hull, t)
		var barrel := add_custom(MeshBuilder.tapered_cylinder(spec[1], spec[1] * 0.8, spec[2], 8), Vector3(0, 0.4, -spec[2] * 0.6), dark, t)
		barrel.rotation.x = PI / 2.0
		turrets.append(t)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var vr := visual_root()
	vr.rotation.z = sin(_t * 0.7) * 0.025
	vr.rotation.x = sin(_t * 0.5 + 1.0) * 0.012
	vr.position.y = sin(_t * 0.9) * 0.15 - 0.6 * visual_scale


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Length %.0f m - restricted to shallow & deep sea" % LENGTH)
	return l
