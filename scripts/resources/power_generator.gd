class_name PowerGenerator
extends BuildingBase
## Produces Energy for the planetary grid; boosts adjacent factories/processors/defenses.

const BASE_OUTPUT := 25.0
var vent: ResourceNode = null


func _init() -> void:
	super._init()
	building_type = BuildingType.POWER_GENERATOR
	display_name = "Power Generator"
	footprint_radius = 2.5
	scale_meters = 5.0
	max_hp = 500.0
	armor = 8.0
	reset_stats()


func bind_nearest_vent(nodes: Array, max_dist := 12.0) -> bool:
	for n in nodes:
		if n.node_kind == ResourceNode.NodeKind.ENERGY_VENT and planet.great_circle_distance(position, n.position) <= max_dist:
			vent = n
			return true
	return false


func energy_output() -> float:
	return BASE_OUTPUT * (vent.richness if vent != null else 1.0)


func _ready() -> void:
	art = BuildingArt.power_generator(self)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.insert(3, "Output: %.0f energy/s" % energy_output())
	return l
