class_name FactoryBuilding
extends BuildingBase
## Dedicated production building. Each FactoryRole builds only its own unit class from
## ALLOY_COMPONENTS + REFINED_METAL + energy; adjacency speeds it up and cuts energy / metal cost.
##   BARRACKS         battalion infantry / light swarms
##   VEHICLE_FACTORY  tanks, armored ground units and Zephyr spider-bot walkers
##   AIRFIELD         interceptors, gunships, bombers
##   SHIPYARD         frigates, destroyers, cruisers (must touch the sea)
##   LOGISTICS_DEPOT  the faction's logistics carriers: haul trucks (Terran), cargo airships
##                    (Zephyr), freight trains (Ironclad) - each one adds route capacity

signal unit_built(unit_id: String, factory: FactoryBuilding)

enum FactoryRole { BARRACKS, VEHICLE_FACTORY, AIRFIELD, SHIPYARD, LOGISTICS_DEPOT }
const ROLE_NAMES := ["Barracks / Garrison", "Vehicle Factory", "Airfield / Hangar", "Shipyard / Drydock", "Logistics Depot"]
## Unit ids each role is allowed to produce.
const ROLE_UNITS := {
	FactoryRole.BARRACKS: ["infantry"],
	FactoryRole.VEHICLE_FACTORY: ["tank", "spider"],
	FactoryRole.AIRFIELD: ["air"],
	FactoryRole.SHIPYARD: ["naval"],
	FactoryRole.LOGISTICS_DEPOT: ["haul_truck", "cargo_airship", "freight_train"],
}
## Unit class produced by each id (UnitBase subclass name, or "LogisticsCarrier" for depot output).
const UNIT_CLASS := {"infantry": "InfantryBattalion", "tank": "TankUnit", "spider": "SpiderBot", "air": "AirUnit",
		"naval": "NavalUnit", "haul_truck": "LogisticsCarrier", "cargo_airship": "LogisticsCarrier",
		"freight_train": "LogisticsCarrier"}
## Logistics carrier id -> FactionTypes.LogisticsMode it reinforces.
const CARRIER_MODE := {"haul_truck": FactionTypes.LogisticsMode.TRUCK_ROUTE,
		"cargo_airship": FactionTypes.LogisticsMode.AIRSHIP_ROUTE, "freight_train": FactionTypes.LogisticsMode.RAIL_TRACK}
const UNIT_COSTS := {
	"infantry": {ResourceTypes.Kind.ALLOY_COMPONENTS: 2.0, ResourceTypes.Kind.REFINED_METAL: 1.0},
	"tank": {ResourceTypes.Kind.ALLOY_COMPONENTS: 4.0, ResourceTypes.Kind.REFINED_METAL: 3.0},
	"spider": {ResourceTypes.Kind.ALLOY_COMPONENTS: 4.0, ResourceTypes.Kind.REFINED_METAL: 2.0},
	"air": {ResourceTypes.Kind.ALLOY_COMPONENTS: 5.0, ResourceTypes.Kind.REFINED_METAL: 2.0},
	"naval": {ResourceTypes.Kind.ALLOY_COMPONENTS: 8.0, ResourceTypes.Kind.REFINED_METAL: 8.0},
	"haul_truck": {ResourceTypes.Kind.REFINED_METAL: 3.0},
	"cargo_airship": {ResourceTypes.Kind.ALLOY_COMPONENTS: 1.0, ResourceTypes.Kind.REFINED_METAL: 2.0},
	"freight_train": {ResourceTypes.Kind.REFINED_METAL: 6.0},
}
const BUILD_TIME := {"infantry": 4.0, "tank": 8.0, "spider": 7.0, "air": 9.0, "naval": 16.0,
		"haul_truck": 5.0, "cargo_airship": 6.0, "freight_train": 10.0}
const ENERGY_PER_SEC := 6.0

var factory_role: int = FactoryRole.VEHICLE_FACTORY
var queue: Array[String] = []
var current := ""
var progress := 0.0
var auto_build := false
var max_auto_queue := 1
var units_built := 0
var built_log: Array[String] = []


func _init() -> void:
	super._init()
	building_type = BuildingType.FACTORY
	footprint_radius = 4.5
	scale_meters = 11.0
	max_hp = 1400.0
	armor = 15.0
	accepts = [ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.ALLOY_COMPONENTS]
	set_role(FactoryRole.VEHICLE_FACTORY)
	reset_stats()


func set_role(r: int) -> void:
	factory_role = r
	display_name = ROLE_NAMES[r]


func can_produce(unit_id: String) -> bool:
	return unit_id in ROLE_UNITS[factory_role]


## Default unit for auto-build (logistics depots build the player faction's carrier).
func default_unit(logistics_mode := FactionTypes.LogisticsMode.TRUCK_ROUTE) -> String:
	if factory_role == FactoryRole.LOGISTICS_DEPOT:
		for k in CARRIER_MODE:
			if CARRIER_MODE[k] == logistics_mode:
				return k
	return ROLE_UNITS[factory_role][0]


static func unit_class_of(unit_id: String) -> String:
	return UNIT_CLASS.get(unit_id, "")


func queue_unit(unit_id: String) -> bool:
	if UNIT_COSTS.has(unit_id) and can_produce(unit_id):
		queue.append(unit_id)
		return true
	return false


## Cost after adjacency discounts (mass cost reduced by adjacent Mass Storages).
func cost_of(unit_id: String) -> Dictionary:
	var out := {}
	for k in UNIT_COSTS[unit_id]:
		var v: float = UNIT_COSTS[unit_id][k]
		if k == ResourceTypes.Kind.REFINED_METAL:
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
		queue_unit(default_unit())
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
			built_log.append(done)
			unit_built.emit(done, self)


func _ready() -> void:
	add_box(Vector3(18, 7, 14), Vector3(0, 3.5, 0), Palette.GUNMETAL)
	add_box(Vector3(10, 5, 10), Vector3(-3, 9.5, 0), Palette.OLIVE_STEEL)
	add_box(Vector3(6, 4, 1), Vector3(5, 3, 7.2), Palette.OBSIDIAN)
	add_box(Vector3(18.4, 0.5, 14.4), Vector3(0, 7.2, 0), Palette.OBSIDIAN)
	add_box(Vector3(5.2, 0.3, 0.3), Vector3(5, 5.2, 7.4), Palette.CYAN, null, 2.0)
	add_box(Vector3(18.2, 0.5, 0.5), Vector3(0, 6.6, 7.2), Palette.CYAN, null, 1.2)
	add_torus(1.6, 2.2, Vector3(6, 10.5, 0), Palette.AMBER, null, 1.8)
	_role_details()


## Role-specific silhouette details on top of the shared factory hall.
func _role_details() -> void:
	match factory_role:
		FactoryRole.BARRACKS:
			for i in 3:
				add_box(Vector3(3.0, 2.0, 3.0), Vector3(-6 + i * 4.0, 8.0, -4.0), Palette.OLIVE_STEEL)
		FactoryRole.AIRFIELD:
			add_box(Vector3(6.0, 0.25, 26.0), Vector3(14.0, 0.15, 0), Palette.OBSIDIAN)     # runway
			for i in 6:
				add_box(Vector3(0.4, 0.1, 1.6), Vector3(14.0, 0.32, -11 + i * 4.4), Palette.AMBER, null, 1.0)
			add_cylinder(0.5, 0.6, 9.0, Vector3(8.5, 4.5, -6.0), Palette.GUNMETAL)       # control tower
		FactoryRole.SHIPYARD:
			add_box(Vector3(3.0, 14.0, 3.0), Vector3(-8.0, 7.0, 8.5), Palette.AMBER.darkened(0.3))   # gantry crane
			add_box(Vector3(18.0, 1.4, 2.4), Vector3(-1.0, 13.5, 8.5), Palette.AMBER.darkened(0.3))
		FactoryRole.LOGISTICS_DEPOT:
			for i in 4:
				add_box(Vector3(3.6, 3.0, 0.4), Vector3(-6.0 + i * 4.0, 1.5, -7.2), Palette.OBSIDIAN)   # loading bays
			add_box(Vector3(14.0, 0.2, 0.3), Vector3(0, 3.4, -7.4), Palette.AMBER, null, 1.0)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Role: %s  produces: %s" % [ROLE_NAMES[factory_role], ", ".join(ROLE_UNITS[factory_role])])
	l.append("Queue: %d  Building: %s (%.0f%%)  Built: %d" % [queue.size(), current if current != "" else "idle",
			100.0 * progress / BUILD_TIME[current] if current != "" else 0.0, units_built])
	return l
