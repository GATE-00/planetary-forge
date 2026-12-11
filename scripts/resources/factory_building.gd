class_name FactoryBuilding
extends BuildingBase
## Builds units from Components + Refined Mass + energy. Adjacency speeds it up and
## reduces its energy and mass costs.

signal unit_built(unit_id: String, factory: FactoryBuilding)

const UNIT_COSTS := {
	"tank": {ResourceTypes.Kind.COMPONENTS: 4.0, ResourceTypes.Kind.REFINED_MASS: 3.0},
	"infantry": {ResourceTypes.Kind.COMPONENTS: 2.0, ResourceTypes.Kind.REFINED_MASS: 1.0},
}
const BUILD_TIME := {"tank": 8.0, "infantry": 4.0}
const ENERGY_PER_SEC := 6.0

var queue: Array[String] = []
var current := ""
var progress := 0.0
var auto_build := false
var max_auto_queue := 1
var units_built := 0


func _init() -> void:
	super._init()
	building_type = BuildingType.FACTORY
	display_name = "Factory"
	footprint_radius = 4.5
	scale_meters = 11.0
	max_hp = 1400.0
	armor = 15.0
	accepts = [ResourceTypes.Kind.REFINED_MASS, ResourceTypes.Kind.COMPONENTS]
	reset_stats()


func queue_unit(unit_id: String) -> void:
	if UNIT_COSTS.has(unit_id):
		queue.append(unit_id)


## Cost after adjacency discounts (mass cost reduced by adjacent Mass Storages).
func cost_of(unit_id: String) -> Dictionary:
	var out := {}
	for k in UNIT_COSTS[unit_id]:
		var v: float = UNIT_COSTS[unit_id][k]
		if k == ResourceTypes.Kind.REFINED_MASS:
			v *= 1.0 - get_bonus("mass_cost_reduction")
		out[k] = v
	return out


func _has_inputs(cost: Dictionary) -> bool:
	for k in cost:
		if input.get(k, 0.0) < cost[k]:
			return false
	return true


func energy_demand() -> float:
	return ENERGY_PER_SEC * (1.0 - get_bonus("energy_cost_reduction")) if current != "" else 0.0


func sim_tick(dt: float) -> void:
	if current == "" and queue.is_empty() and auto_build and max_auto_queue > 0:
		queue_unit("tank")
	if current == "" and not queue.is_empty():
		var cost := cost_of(queue[0])
		if _has_inputs(cost):
			for k in cost:
				input[k] -= cost[k]
			current = queue.pop_front()
			progress = 0.0
	if current != "":
		progress += dt * (1.0 + get_bonus("production_speed")) * energy_sat
		if progress >= BUILD_TIME[current]:
			var done := current
			current = ""
			progress = 0.0
			units_built += 1
			unit_built.emit(done, self)


func _ready() -> void:
	add_box(Vector3(18, 7, 14), Vector3(0, 3.5, 0), Palette.GUNMETAL)
	add_box(Vector3(10, 5, 10), Vector3(-3, 9.5, 0), Palette.OLIVE_STEEL)
	add_box(Vector3(6, 4, 1), Vector3(5, 3, 7.2), Palette.OBSIDIAN)
	add_box(Vector3(18.4, 0.5, 14.4), Vector3(0, 7.2, 0), Palette.OBSIDIAN)
	add_box(Vector3(5.2, 0.3, 0.3), Vector3(5, 5.2, 7.4), Palette.CYAN, null, 4.0)
	add_box(Vector3(18.2, 0.5, 0.5), Vector3(0, 6.6, 7.2), Palette.CYAN, null, 2.5)
	add_torus(1.6, 2.2, Vector3(6, 10.5, 0), Palette.AMBER, null, 3.5)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Queue: %d  Building: %s (%.0f%%)  Built: %d" % [queue.size(), current if current != "" else "idle",
			100.0 * progress / BUILD_TIME[current] if current != "" else 0.0, units_built])
	return l
