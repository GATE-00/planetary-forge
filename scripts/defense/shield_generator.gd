class_name ShieldGenerator
extends BuildingBase
## Projects a translucent dome that absorbs damage for everything inside it. Recharges from
## the energy grid; adjacent Power Generators boost recharge (+20% each, cap +60%).

const DOME_RADIUS := 30.0
const MAX_SHIELD := 2000.0
const BASE_RECHARGE := 80.0

var shield_hp := MAX_SHIELD
var dome: MeshInstance3D
var absorbed_total := 0.0


func _init() -> void:
	super._init()
	building_type = BuildingType.SHIELD_GENERATOR
	display_name = "Shield Generator"
	footprint_radius = 4.0
	scale_meters = 10.0
	max_hp = 800.0
	armor = 20.0
	reset_stats()


func recharge_rate() -> float:
	return BASE_RECHARGE * (1.0 + get_bonus("shield_recharge")) * energy_sat


func energy_demand() -> float:
	return 8.0 if shield_hp < MAX_SHIELD else 1.0


func covers(u: UnitBase) -> bool:
	return planet != null and planet.great_circle_distance(position, u.position) <= DOME_RADIUS


## Absorb damage; returns the damage that leaks through.
func absorb(amount: float) -> float:
	var taken := minf(shield_hp, amount)
	shield_hp -= taken
	absorbed_total += taken
	return amount - taken


func sim_tick(dt: float) -> void:
	shield_hp = minf(MAX_SHIELD, shield_hp + recharge_rate() * dt)
	if dome != null and visible:
		dome.visible = shield_hp > 1.0
		(dome.material_override as ShaderMaterial).set_shader_parameter("strength", 0.35 + 0.65 * (shield_hp / MAX_SHIELD))


func _ready() -> void:
	add_cylinder(2.0, 3.8, 4.0, Vector3(0, 2, 0), Palette.OBSIDIAN)
	add_torus(2.4, 3.0, Vector3(0, 4.2, 0), Palette.CYAN, null, 4.0)
	add_sphere(1.6, Vector3(0, 6.0, 0), Palette.CYAN, null, 6.0)
	dome = add_shield_dome(DOME_RADIUS, Vector3(0, 0, 0))


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Dome %.0f m radius: %d / %d  (+%.0f/s)" % [DOME_RADIUS, roundi(shield_hp), roundi(MAX_SHIELD), recharge_rate()])
	return l
