class_name ResourceManager
extends Node
## Drives the economy: energy grid (+ a small surplus energy bank that funds truck-built roads),
## physical logistics units (LogisticsNetwork), building ticks and shield-dome damage routing.
## There are NO automatic stream routes: every unit of ore / metal / alloy is carried by a truck,
## airship, hover skiff or station-owned bay train.

var scheduler := SimScheduler.new()
var buildings: Array = []
var resource_nodes: Array = []
var auto_step := true
var energy_supply := 0.0
var energy_demand := 0.0
var energy_satisfaction := 1.0
## LogisticsNetwork dispatching physical logistics units (set by main / tests).
var logistics: Node = null
var road_network: Node = null
var rail_network: Node = null
## Surplus energy bank (grid supply - demand accumulates here) used for road laying.
const ENERGY_BANK_CAP := 400.0
var energy_stored := 60.0


func register_building(b: BuildingBase) -> void:
	if b in buildings:
		return
	buildings.append(b)
	b.manager = self
	b.damage_filter = Callable(self, "_route_damage")
	b.died.connect(_on_building_died)


func unregister_building(b: BuildingBase) -> void:
	buildings.erase(b)
	if b.manager == self:
		b.manager = null


func register_unit(u: UnitBase) -> void:
	u.damage_filter = Callable(self, "_route_damage")


func register_resource_node(n: ResourceNode) -> void:
	resource_nodes.append(n)


func _on_building_died(u: UnitBase) -> void:
	if u is BuildingBase and is_instance_valid(u):
		unregister_building(u)
		u.queue_free()


func hostiles_of(team: int) -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	for u in get_tree().get_nodes_in_group("units"):
		if u is UnitBase and u.team != team and u.is_alive():
			out.append(u)
	return out


func _route_damage(unit: UnitBase, amount: float) -> float:
	for b in buildings:
		if b is ShieldGenerator and b != unit and b.team == unit.team and b.shield_hp > 0.0 and not b.is_under_construction and b.covers(unit):
			amount = b.absorb(amount)
			if amount <= 0.0:
				return 0.0
	return amount


func _process(delta: float) -> void:
	if auto_step:
		step(delta)


func step(dt: float) -> void:
	# 1. Energy grid
	energy_supply = 0.0
	energy_demand = 0.0
	for b in buildings:
		if b.is_under_construction:
			energy_demand += b.construction_energy_demand()
			continue
		if b is PowerGenerator:
			energy_supply += b.energy_output()
		energy_demand += b.energy_demand()
	energy_satisfaction = 1.0 if energy_demand <= 0.0 else minf(1.0, energy_supply / energy_demand)
	for b in buildings:
		b.energy_sat = energy_satisfaction
	# 1b. Physical logistics units (C&C-style trucks / airships / trains / skiffs).
	if logistics != null and is_instance_valid(logistics):
		logistics.step(dt)
	# 2. Building simulation
	for b in buildings.duplicate():
		if is_instance_valid(b) and not b.is_under_construction:
			b.sim_tick(dt)
	# 3. Bank the energy surplus (funds truck-built roads).
	energy_stored = clampf(energy_stored + maxf(0.0, energy_supply - energy_demand) * dt, 0.0, ENERGY_BANK_CAP)


## Spend banked grid energy (roads). Fails with no power at all or an empty bank.
func try_spend_energy(amount: float) -> bool:
	if energy_supply <= 0.0 or energy_satisfaction <= 0.0 or energy_stored + 1e-6 < amount:
		return false
	energy_stored -= amount
	return true


## Raw ore (unrefined metal) held by storage depots and extractor outputs.
func ore_available() -> float:
	var s := 0.0
	for b in buildings:
		if is_instance_valid(b) and not b.is_under_construction and (b is MassStorage or b is MassExtractor):
			s += b.output.get(ResourceTypes.Kind.RAW_METAL_ORE, 0.0)
	return s


## Draw raw ore (never refined metal) from storages first, then extractors. Returns the amount paid.
func spend_ore(amount: float) -> float:
	return spend_kind(ResourceTypes.Kind.RAW_METAL_ORE, amount)


func kind_available(kind: int) -> float:
	var s := 0.0
	for b in buildings:
		if is_instance_valid(b) and not b.is_under_construction and (b is MassStorage or b is MassExtractor):
			s += b.output.get(kind, 0.0)
	return s


func spend_kind(kind: int, amount: float) -> float:
	var need := amount
	var srcs := buildings.filter(func(b): return is_instance_valid(b) and not b.is_under_construction and b is MassStorage)
	srcs.append_array(buildings.filter(func(b): return is_instance_valid(b) and not b.is_under_construction and b is MassExtractor))
	for b in srcs:
		if need <= 1e-6:
			break
		var have: float = b.output.get(kind, 0.0)
		var take := minf(have, need)
		b.output[kind] = have - take
		need -= take
	return amount - need


## Aggregated stock across all buildings, keyed by ResourceTypes.Kind.
func totals() -> Dictionary:
	var t := {ResourceTypes.Kind.RAW_METAL_ORE: 0.0, ResourceTypes.Kind.REFINED_METAL: 0.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 0.0}
	for b in buildings:
		for inv in [b.input, b.output]:
			for k in inv:
				t[k] = t.get(k, 0.0) + inv[k]
	t[ResourceTypes.Kind.ENERGY] = energy_supply - energy_demand
	return t
