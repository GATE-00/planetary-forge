class_name ResourceManager
extends Node
## Drives the economy: energy grid, building ticks, logistics links (parallel packet
## progression through SimScheduler) and shield-dome damage routing.

var scheduler := SimScheduler.new()
var buildings: Array = []
var links: Array = []
var resource_nodes: Array = []
var auto_step := true
var energy_supply := 0.0
var energy_demand := 0.0
var energy_satisfaction := 1.0
## LogisticsNetwork dispatching physical logistics units (set by main / tests).
var logistics: Node = null


func register_building(b: BuildingBase) -> void:
	if b in buildings:
		return
	buildings.append(b)
	b.manager = self
	b.damage_filter = Callable(self, "_route_damage")
	b.died.connect(_on_building_died)


func unregister_building(b: BuildingBase) -> void:
	buildings.erase(b)
	for l in links.duplicate():
		if l.from_b == b or l.to_b == b:
			remove_link(l)
	if b.manager == self:
		b.manager = null


func register_unit(u: UnitBase) -> void:
	u.damage_filter = Callable(self, "_route_damage")


func register_link(l: LogisticsLink) -> void:
	if l not in links:
		links.append(l)


func remove_link(l: LogisticsLink) -> void:
	links.erase(l)
	if is_instance_valid(l):
		l.queue_free()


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
	# 3. Logistics: spawn packets, advance ALL packets in one parallel batch, deliver.
	var all_prog := PackedFloat32Array()
	var all_rate := PackedFloat32Array()
	var offsets: Array[int] = []
	for l in links:
		l.spawn_tick(dt)
		offsets.append(all_prog.size())
		all_prog.append_array(l.progress)
		var r: float = l.progress_rate()
		for _i in l.progress.size():
			all_rate.append(r)
	if all_prog.size() > 0:
		var out := scheduler.progress_batch(all_prog, all_rate, dt)
		for i in links.size():
			var n: int = links[i].progress.size()
			links[i].commit(out.slice(offsets[i], offsets[i] + n))


## Aggregated stock across all buildings, keyed by ResourceTypes.Kind.
func totals() -> Dictionary:
	var t := {ResourceTypes.Kind.RAW_METAL_ORE: 0.0, ResourceTypes.Kind.REFINED_METAL: 0.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 0.0}
	for b in buildings:
		for inv in [b.input, b.output]:
			for k in inv:
				t[k] = t.get(k, 0.0) + inv[k]
	t[ResourceTypes.Kind.ENERGY] = energy_supply - energy_demand
	return t
