class_name AllInOneMetalFacility
extends BuildingBase
## Helios Ascendancy "Monolith" all-in-one metal facility (logistics mode ALL_IN_ONE).
## Sits on a metal deposit and extracts RAW_METAL_ORE, refines it to REFINED_METAL and fabricates
## ALLOY_COMPONENTS entirely inside one sealed building - zero exposed transit lines to raid.
## Finished metal is stored internally and handed directly to adjacent factories / storage.
## Trade-off: a heavy 18 energy/s draw; adjacent Power Generators boost it strongly
## (+25% production each, cap +100%, and cut its energy draw).

const ORE_RATE := 4.0              ## ore/s at 100% speed
const ORE_PER_METAL := 2.0
const METAL_PER_COMPONENT := 2.0
const ALLOY_SHARE := 0.4           ## fraction of refined metal turned into alloy components
const CAPACITY := 400.0
const ENERGY_DRAW := 18.0

var deposit: ResourceNode = null
var total_ore := 0.0
var total_metal := 0.0
var total_components := 0.0
var total_handed_off := 0.0
var _ore_buffer := 0.0
var _rr := 0


func _init() -> void:
	super._init()
	building_type = BuildingType.MONOLITH
	display_name = "Helios Monolith Facility"
	faction_id = FactionTypes.FactionId.HELIOS_ASCENDANCY
	footprint_radius = 3.5
	scale_meters = 9.0
	max_hp = 2600.0
	armor = 20.0
	max_shield = 600.0
	shield_recharge = 12.0
	reset_stats()


func bind_nearest_deposit(nodes: Array, max_dist := 12.0) -> bool:
	var best: ResourceNode = null
	var best_d := max_dist
	for n in nodes:
		if not n.is_metal() or n.is_offshore() or (n.claimed_by != null and n.claimed_by != self):
			continue
		var d := planet.great_circle_distance(position, n.position)
		if d <= best_d:
			best_d = d
			best = n
	if best != null:
		deposit = best
		best.claimed_by = self
	return best != null


func speed_multiplier() -> float:
	return (1.0 + get_bonus("production_speed")) * energy_sat


func stored_total() -> float:
	return output_total()


func energy_demand() -> float:
	return ENERGY_DRAW * (1.0 - get_bonus("energy_cost_reduction")) if deposit != null else 0.0


func sim_tick(dt: float) -> void:
	if deposit == null:
		return
	var room := CAPACITY - stored_total()
	if room <= 0.01:
		_hand_off()
		return
	var sp := speed_multiplier()
	var ore := ORE_RATE * deposit.richness * sp * dt
	total_ore += ore
	_ore_buffer += ore
	var metal := minf(_ore_buffer / ORE_PER_METAL, room)
	_ore_buffer -= metal * ORE_PER_METAL
	total_metal += metal
	var to_alloy := metal * ALLOY_SHARE
	var comps := to_alloy / METAL_PER_COMPONENT
	output[ResourceTypes.Kind.REFINED_METAL] = output.get(ResourceTypes.Kind.REFINED_METAL, 0.0) + metal - to_alloy
	output[ResourceTypes.Kind.ALLOY_COMPONENTS] = output.get(ResourceTypes.Kind.ALLOY_COMPONENTS, 0.0) + comps
	total_components += comps
	_hand_off()


## Direct hand-off into adjacent buildings (no routes, no carriers).
func _hand_off() -> void:
	var targets := neighbors.filter(func(n): return n is FactoryBuilding or n is MassStorage)
	if targets.is_empty():
		return
	for k in [ResourceTypes.Kind.ALLOY_COMPONENTS, ResourceTypes.Kind.REFINED_METAL]:
		for i in targets.size():
			var t: BuildingBase = targets[(_rr + i) % targets.size()]
			var avail: float = output.get(k, 0.0)
			if avail <= 0.001:
				break
			var moved := t.accept(k, minf(avail, 4.0))
			output[k] = avail - moved
			total_handed_off += moved
	_rr += 1


func _ready() -> void:
	var obs := make_armor_material(Color("101319"), 0.28, 1.4, Color("ffcf5a"), 0.6)
	var dark := make_armor_material(Color("1a1f27"), 0.32, 1.6)
	add_custom(MeshBuilder.tapered_box(Vector2(12, 12), Vector2(9, 9), 2.0), Vector3(0, 1.0, 0), dark)
	add_custom(MeshBuilder.tapered_box(Vector2(6.5, 6.5), Vector2(2.2, 2.2), 16.0), Vector3(0, 10.0, 0), obs)
	add_torus(4.2, 4.7, Vector3(0, 2.3, 0), Palette.CYAN, null, 1.4)
	add_sphere(0.9, Vector3(0, 18.6, 0), Color("ffcf5a"), null, 1.8)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.insert(3, "All-in-one: ore %.0f -> metal %.0f -> alloy %.1f   stored %.0f/%.0f" % [
			total_ore, total_metal, total_components, stored_total(), CAPACITY])
	return l
