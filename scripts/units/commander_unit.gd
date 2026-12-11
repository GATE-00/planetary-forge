class_name CommanderUnit
extends ConstructorUnit
## The player's Commander: a heavy bipedal command mech exactly 1.5x a 4.5 m tank (6.75 m).
## Strongest constructor (12 metal/s), 120 metal / 40 alloy internal storage, armed with a
## shoulder cannon. The 60 m Forge Titan is a separate T5 Experimental.

const TANK_SIZE := 4.5
const SIZE := TANK_SIZE * 1.5          ## 6.75 m


func _init() -> void:
	super._init()
	display_name = "Commander"
	tier = ScaleTier.VEHICLE
	scale_meters = SIZE
	visual_scale = SIZE / 6.75
	max_hp = 6000.0
	armor = 45.0
	move_speed = 7.5
	build_rate = 12.0
	build_range = 14.0
	internal_storage = {ResourceTypes.Kind.REFINED_METAL: 120.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 40.0}
	internal_capacity = internal_storage.duplicate()
	weapon_kind = Weapons.Kind.PLASMA
	attack_range = 30.0
	weapon_damage = 45.0
	weapon_cooldown = 1.0
	sensor_range = 70.0
	beam_color = Color(1.0, 0.72, 0.25)
	reset_stats()


## Model is authored at 6.75 m tall (feet at 0, sensor crest at 6.75 m).
func _build_engineer_model() -> void:
	var hull := make_armor_material(Color("3c4a5a") if team == 0 else Palette.GUNMETAL, 0.32, 1.3, Palette.CYAN, 1.2)
	var dark := make_armor_material(Palette.OBSIDIAN, 0.45, 1.6)
	var trim := make_armor_material(Palette.GUNMETAL, 0.3, 1.4)
	for sx in [-1.0, 1.0]:
		add_custom(MeshBuilder.beveled_box(Vector3(1.1, 0.5, 1.8), 0.1), Vector3(sx * 0.95, 0.25, -0.1), dark)   # feet
		add_strut(Vector3(sx * 0.95, 0.5, 0), Vector3(sx * 1.0, 1.9, 0.35), 0.32, Palette.GUNMETAL)               # shin
		add_strut(Vector3(sx * 1.0, 1.9, 0.35), Vector3(sx * 0.85, 3.2, 0), 0.36, Palette.GUNMETAL)               # thigh
		add_sphere(0.42, Vector3(sx * 1.0, 1.9, 0.35), Palette.OBSIDIAN)
	add_custom(MeshBuilder.beveled_box(Vector3(2.4, 0.7, 1.6), 0.12), Vector3(0, 3.35, 0), dark)                  # pelvis
	add_custom(MeshBuilder.tapered_box(Vector2(3.2, 2.2), Vector2(2.4, 1.6), 1.8), Vector3(0, 4.6, 0), hull)       # torso
	add_custom(MeshBuilder.beveled_box(Vector3(1.0, 0.7, 1.0), 0.1), Vector3(0, 5.85, -0.1), hull)                 # head
	add_box(Vector3(0.8, 0.14, 0.06), Vector3(0, 5.9, -0.62), Palette.CYAN, null, 3.5)                             # visor
	add_strut(Vector3(0.3, 6.2, 0.2), Vector3(0.3, 6.75, 0.3), 0.05, Palette.GUNMETAL)                              # antenna
	add_sphere(0.08, Vector3(0.3, 6.75, 0.3), Palette.AMBER, null, 3.0)
	for sx in [-1.0, 1.0]:
		add_custom(MeshBuilder.beveled_box(Vector3(1.0, 0.9, 1.4), 0.1), Vector3(sx * 2.0, 5.2, 0), trim)        # shoulders
	add_strut(Vector3(-2.0, 4.8, 0), Vector3(-2.1, 3.4, -0.6), 0.3, Palette.GUNMETAL)                               # nano arm
	add_sphere(0.3, Vector3(-2.1, 3.3, -0.75), beam_color, null, 3.5)
	add_strut(Vector3(2.0, 5.3, 0.2), Vector3(2.0, 5.3, -2.0), 0.22, Palette.OBSIDIAN)                              # cannon
	add_box(Vector3(1.6, 0.1, 0.1), Vector3(0, 4.2, -1.15), Palette.AMBER, null, 2.5)


func beam_origin() -> Vector3:
	var base := global_position if is_inside_tree() else position
	return base + base.normalized() * 3.4
