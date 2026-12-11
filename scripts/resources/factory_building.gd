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
##
## TIER UPGRADES (cumulative, in place): every factory starts at tech_tier 1 and upgrades up to max_tier 5.
## A factory at tech_tier N builds ALL units of tiers 1..N that belong to its (faction, role) - see
## FactionDatabase / docs/FACTIONS.md. Units above tech_tier are rejected by queue_unit().

signal unit_built(unit_id: String, factory: FactoryBuilding)
signal tier_upgraded(new_tier: int, factory: FactoryBuilding)
## Ironclad Logistics Station spawned a station-owned bay train (main registers it).
signal train_spawned(train: LogisticsUnit, station: FactoryBuilding)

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
## FactionDatabase costs are RTS-scale; one stockpile item (refined metal / alloy) covers this much cost.
const COST_PER_ITEM := 50.0
## In-place upgrade costs keyed by the TARGET tier, in stockpile items (metal = refined metal, alloy =
## alloy components) plus the total energy drawn from the grid over `time` seconds (timed path).
const UPGRADE_COSTS := {
	2: {"metal": 40.0, "alloy": 8.0, "energy": 300.0, "time": 12.0},
	3: {"metal": 90.0, "alloy": 30.0, "energy": 900.0, "time": 20.0},
	4: {"metal": 200.0, "alloy": 90.0, "energy": 2500.0, "time": 35.0},
	5: {"metal": 400.0, "alloy": 200.0, "energy": 7000.0, "time": 60.0},
}
const BASE_FACTORY_HP := 1400.0
const BASE_INPUT_CAP := 40.0

var factory_role: int = FactoryRole.VEHICLE_FACTORY
var queue: Array[String] = []
var current := ""
var progress := 0.0
var auto_build := false
var max_auto_queue := 1
var units_built := 0
var built_log: Array[String] = []
## Cumulative tech tier (1..max_tier). Unlocks every unit of tiers <= tech_tier for this faction + role.
var tech_tier := 1
var max_tier := 5
var upgrading := false
var upgrade_target := 0
var upgrade_progress := 0.0
## Player asked for an upgrade the stockpile can't pay yet: the input cap rises to the upgrade cost so
## the factory can save up, then the upgrade starts automatically.
var upgrade_pending := false

# ---- Ironclad Logistics Station: station-owned bay trains (trains are NOT buildable units) ------------
## Strictly 1 train per bay. Each train = 1 locomotive + train_cars freight cars (cargo scales per car).
var train_bays := 1
var max_train_bays := 6
var train_cars := 1
var max_train_cars := 6
var active_trains: Array = []
const BAY_COST_METAL := 30.0
const CAR_COST_METAL := 12.0


func _init() -> void:
	super._init()
	building_type = BuildingType.FACTORY
	footprint_radius = 4.5
	scale_meters = 11.0
	max_hp = BASE_FACTORY_HP
	armor = 15.0
	accepts = [ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.ALLOY_COMPONENTS]
	set_role(FactoryRole.VEHICLE_FACTORY)
	reset_stats()


func set_role(r: int) -> void:
	factory_role = r
	display_name = ROLE_NAMES[r]


func can_produce(unit_id: String) -> bool:
	if is_rail_station() and unit_id == "freight_train":
		return false        # trains are station bays, never queued units
	return unit_id in ROLE_UNITS[factory_role]


## Ironclad Syndicate Logistics Depot = Logistics Station with upgradeable train bays / cars.
func is_rail_station() -> bool:
	return factory_role == FactoryRole.LOGISTICS_DEPOT and faction_id == FactionTypes.FactionId.IRONCLAD_SYNDICATE


static func is_train_def(d: Dictionary) -> bool:
	return not d.is_empty() and int(d.unit_role) == FactionTypes.UnitRole.LOGISTICS_CARRIER \
			and int(d.special_rules.get("carrier_mode", -1)) == FactionTypes.LogisticsMode.RAIL_TRACK


func _station_metal_ok(cost: float) -> bool:
	var have := internal_amount(ResourceTypes.Kind.REFINED_METAL)
	if manager != null and is_instance_valid(manager):
		have += manager.kind_available(ResourceTypes.Kind.REFINED_METAL)
	return have + 1e-4 >= cost


func _pay_station(cost: float) -> void:
	var from_self := minf(internal_amount(ResourceTypes.Kind.REFINED_METAL), cost)
	input[ResourceTypes.Kind.REFINED_METAL] = internal_amount(ResourceTypes.Kind.REFINED_METAL) - from_self
	if cost - from_self > 0.0 and manager != null:
		manager.spend_kind(ResourceTypes.Kind.REFINED_METAL, cost - from_self)


## Add one train bay (1 more station-owned train). Pays refined metal unless `free`.
func upgrade_train_bays(free := false) -> bool:
	if not is_rail_station() or train_bays >= max_train_bays:
		return false
	if not free:
		if not _station_metal_ok(BAY_COST_METAL):
			return false
		_pay_station(BAY_COST_METAL)
	train_bays += 1
	sync_trains()
	return true


## Add one freight car to every train of this station (cargo = base * cars). Pays unless `free`.
func upgrade_train_cars(free := false) -> bool:
	if not is_rail_station() or train_cars >= max_train_cars:
		return false
	if not free:
		if not _station_metal_ok(CAR_COST_METAL):
			return false
		_pay_station(CAR_COST_METAL)
	train_cars += 1
	for t in active_trains:
		if is_instance_valid(t):
			t.set_train_cars(train_cars)
	return true


func train_capacity() -> float:
	return LogisticsUnit.BASE_CAR_CAPACITY * train_cars


## Keep exactly one train per bay. Even-numbered bays run dedicated METAL_SUPPLY trains.
func sync_trains() -> void:
	if not is_rail_station():
		return
	active_trains = active_trains.filter(func(t): return is_instance_valid(t) and t.is_alive())
	while active_trains.size() < train_bays:
		var t := LogisticsUnit.new()
		t.setup_carrier(LogisticsUnit.Carrier.FREIGHT_TRAIN)
		t.faction_id = faction_id
		t.team = team
		t.home = self
		t.rail_at = self
		t.set_train_cars(train_cars)
		var bay := active_trains.size()
		t.set_specialty(LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY if bay % 2 == 1 else LogisticsUnit.LogisticsSpecialty.GENERAL)
		t.display_name = "%s (Bay %d)" % [t.display_name, bay + 1]
		if planet != null:
			t.place_on_planet(planet, planet.point_from_offset(position, -footprint_radius - 3.0 - bay * 3.2, 2.0))
		active_trains.append(t)
		if manager != null and is_instance_valid(manager) and manager.logistics != null:
			manager.logistics.add_unit(t)
		train_spawned.emit(t, self)
		if t.get_parent() == null:
			var host: Node = get_parent() if get_parent() != null else self
			host.add_child(t)
	while active_trains.size() > train_bays:
		var x = active_trains.pop_back()
		x.queue_free()


# ---- cumulative tier access (FactionDatabase rosters) ---------------------------------------------

## Every unit this factory can build right now: its (faction, role) units of tiers 1..tech_tier.
func get_available_units() -> Array:
	return FactionDatabase.available_units(faction_id, factory_role, tech_tier)


## Same units grouped as {tier: [unit defs]} with a key for every tier 1..tech_tier.
func get_available_units_by_tier() -> Dictionary:
	return FactionDatabase.available_units_by_tier(faction_id, factory_role, tech_tier)


## True iff the unit belongs to this factory's faction + role and unit.tier <= tech_tier.
func can_produce_unit(unit_id: String) -> bool:
	var d := FactionDatabase.find_unit(unit_id)
	if is_train_def(d):
		return false        # trains are station-owned bays, not buildable units
	return not d.is_empty() and d.faction_id == faction_id and d.factory_role == factory_role and d.tier <= tech_tier


## Units of this faction + role that are still locked behind a higher tier.
func get_locked_units() -> Array:
	return FactionDatabase.get_faction(faction_id).units.filter(
			func(x): return x.factory_role == factory_role and x.tier > tech_tier)


# ---- in-place tier upgrades -----------------------------------------------------------------------

func next_upgrade_cost() -> Dictionary:
	return UPGRADE_COSTS.get(tech_tier + 1, {})


func _upgrade_inputs_ok(c: Dictionary) -> bool:
	return input.get(ResourceTypes.Kind.REFINED_METAL, 0.0) >= c.metal and input.get(ResourceTypes.Kind.ALLOY_COMPONENTS, 0.0) >= c.alloy


func _pay_upgrade(c: Dictionary) -> void:
	input[ResourceTypes.Kind.REFINED_METAL] = input.get(ResourceTypes.Kind.REFINED_METAL, 0.0) - c.metal
	input[ResourceTypes.Kind.ALLOY_COMPONENTS] = input.get(ResourceTypes.Kind.ALLOY_COMPONENTS, 0.0) - c.alloy


func can_upgrade() -> bool:
	return tech_tier < max_tier and not upgrading and _upgrade_inputs_ok(next_upgrade_cost())


## Timed upgrade: pays metal + alloy now, then the factory spends `time` seconds drawing the energy
## cost from the grid (production pauses meanwhile). Returns false if maxed / busy / unaffordable.
func start_upgrade() -> bool:
	if not can_upgrade():
		return false
	upgrade_pending = false
	var c := next_upgrade_cost()
	_pay_upgrade(c)
	upgrading = true
	upgrade_target = tech_tier + 1
	upgrade_progress = 0.0
	return true


## UI / network entry point: start now if affordable, otherwise save up (toggle) and start automatically.
func request_upgrade() -> bool:
	if tech_tier >= max_tier or upgrading:
		return false
	if can_upgrade():
		return start_upgrade()
	upgrade_pending = not upgrade_pending
	_update_input_cap()
	return false


## Stockpile cap: 40 normally; large enough for the queued unit / pending upgrade when those cost more.
func _update_input_cap() -> void:
	var need := 0.0
	var next_id := current if current != "" else (queue[0] if not queue.is_empty() else "")
	if next_id != "":
		for v in cost_of(next_id).values():
			need = maxf(need, v)
	if upgrade_pending and tech_tier < max_tier:
		var c := next_upgrade_cost()
		need = maxf(need, maxf(c.metal, c.alloy))
	input_cap = maxf(BASE_INPUT_CAP, ceilf(need * 1.25))


## Immediate upgrade to exactly the next tier (tier N -> N+1, in place). Pays metal + alloy from the
## input stockpile unless `free` (host tools / tests). Returns false if the tier is not next, the factory
## is maxed / mid-upgrade, or the cost is unaffordable.
func upgrade_to_tier(next_tier: int, free := false) -> bool:
	if upgrading or tech_tier >= max_tier or next_tier != tech_tier + 1:
		return false
	var c := next_upgrade_cost()
	if not free:
		if not _upgrade_inputs_ok(c):
			return false
		_pay_upgrade(c)
	_complete_upgrade(next_tier)
	return true


func _complete_upgrade(new_tier: int) -> void:
	tech_tier = new_tier
	upgrading = false
	upgrade_target = 0
	upgrade_progress = 0.0
	var ratio := hp / max_hp if max_hp > 0.0 else 1.0
	base_max_hp = BASE_FACTORY_HP * (1.0 + 0.25 * (tech_tier - 1))
	max_hp = base_max_hp * (1.0 + get_bonus("fortification"))
	hp = max_hp * ratio
	if is_inside_tree():
		update_tier_visuals()
	tier_upgraded.emit(tech_tier, self)


## Default unit for auto-build (logistics depots build the player faction's carrier).
func default_unit(logistics_mode := FactionTypes.LogisticsMode.TRUCK_ROUTE) -> String:
	if factory_role == FactoryRole.LOGISTICS_DEPOT:
		if is_rail_station() or logistics_mode == FactionTypes.LogisticsMode.RAIL_TRACK:
			return ""       # Ironclad stations grow bays instead of building trains
		for k in CARRIER_MODE:
			if CARRIER_MODE[k] == logistics_mode:
				return k
	return ROLE_UNITS[factory_role][0]


static func unit_class_of(unit_id: String) -> String:
	if UNIT_CLASS.has(unit_id):
		return UNIT_CLASS[unit_id]
	var d := FactionDatabase.find_unit(unit_id)
	if d.is_empty():
		return ""
	match int(d.factory_role):
		FactoryRole.BARRACKS: return "InfantryBattalion"
		FactoryRole.VEHICLE_FACTORY: return "SpiderBot" if d.can_climb_mountains else "TankUnit"
		FactoryRole.AIRFIELD: return "AirUnit"
		FactoryRole.SHIPYARD: return "NavalUnit"
	return "LogisticsCarrier"


## Queue a unit. Faction-roster ids (e.g. "ha_veh3_aegis_barrier_walker") need can_produce_unit(); the
## legacy prototype ids ("tank", "infantry", ...) keep their role check. Units above tech_tier are rejected.
func queue_unit(unit_id: String) -> bool:
	if FactionDatabase.find_unit(unit_id).is_empty():
		if UNIT_COSTS.has(unit_id) and can_produce(unit_id):
			queue.append(unit_id)
			return true
		return false
	if not can_produce_unit(unit_id):
		return false
	queue.append(unit_id)
	return true


## Cost in stockpile items after adjacency discounts (mass cost reduced by adjacent Mass Storages).
func cost_of(unit_id: String) -> Dictionary:
	var base := {}
	if UNIT_COSTS.has(unit_id):
		base = UNIT_COSTS[unit_id]
	else:
		var d := FactionDatabase.find_unit(unit_id)
		base[ResourceTypes.Kind.REFINED_METAL] = float(d.cost_metal) / COST_PER_ITEM
		if d.cost_alloy > 0.0:
			base[ResourceTypes.Kind.ALLOY_COMPONENTS] = float(d.cost_alloy) / COST_PER_ITEM
	var out := {}
	for k in base:
		var v: float = base[k]
		if k == ResourceTypes.Kind.REFINED_METAL:
			v *= 1.0 - get_bonus("mass_cost_reduction")
		out[k] = v
	return out


func build_time_of(unit_id: String) -> float:
	if BUILD_TIME.has(unit_id):
		return BUILD_TIME[unit_id]
	var d := FactionDatabase.find_unit(unit_id)
	return clampf(3.0 + 0.55 * sqrt(float(d.cost_metal) + float(d.cost_alloy)), 4.0, 90.0)


func _has_inputs(cost: Dictionary) -> bool:
	for k in cost:
		if input.get(k, 0.0) < cost[k]:
			return false
	return true


func energy_demand() -> float:
	if upgrading:
		var c: Dictionary = UPGRADE_COSTS[upgrade_target]
		return c.energy / c.time
	return ENERGY_PER_SEC * (1.0 - get_bonus("energy_cost_reduction")) if current != "" else 0.0


func sim_tick(dt: float) -> void:
	_update_input_cap()
	if upgrade_pending and not upgrading and can_upgrade():
		start_upgrade()
	if upgrading:
		var c: Dictionary = UPGRADE_COSTS[upgrade_target]
		upgrade_progress += dt * energy_sat
		if upgrade_progress >= c.time:
			_complete_upgrade(upgrade_target)
		return
	if is_rail_station() and active_trains.size() != train_bays:
		sync_trains()
	if current == "" and queue.is_empty() and auto_build and max_auto_queue > 0 and default_unit() != "":
		queue_unit(default_unit())
	if current == "" and not queue.is_empty():
		current = queue.pop_front()
		progress = 0.0
	if current == "":
		is_stalled = false
		stall_reason = ""
		return
	_produce(dt)


## Base build power of a production facility (metal/s equivalent); assisting constructors add theirs.
const FACTORY_BUILD_POWER := 10.0
## Assisted production costs more: the assisted share of the work consumes +30% materials.
const ASSIST_COST_PREMIUM := 1.3
var consumed_total := 0.0
var last_consumption_rate := 0.0


func active_assistants() -> Array:
	builders = builders.filter(func(c): return is_instance_valid(c) and c.is_alive() and c.assist_target == self and c.in_build_range)
	return builders


func assist_power() -> float:
	var p := 0.0
	for c in active_assistants():
		p += c.build_rate
	return p


## Production speed multiplier (adjacency x constructor assist).
func production_speed() -> float:
	return (1.0 + get_bonus("production_speed")) * (1.0 + assist_power() / FACTORY_BUILD_POWER)


## Rate-based production: materials are drawn continuously while the unit is built (from the
## factory's internal storage, then assisting constructors' storage). Empty storage or no grid power
## stalls production immediately; it resumes as soon as resources / power return.
func _produce(dt: float) -> void:
	last_consumption_rate = 0.0
	if energy_sat < 0.05:
		is_stalled = true
		stall_reason = "NO POWER"
		return
	var bt := build_time_of(current)
	var cost := cost_of(current)
	var ap := assist_power()
	var assist_mult := 1.0 + ap / FACTORY_BUILD_POWER
	var speed := (1.0 + get_bonus("production_speed")) * assist_mult * energy_sat
	var frac := minf(dt * speed / bt, 1.0 - progress / bt)
	var premium := 1.0 + ((assist_mult - 1.0) / assist_mult) * (ASSIST_COST_PREMIUM - 1.0)
	var helpers := active_assistants()
	for k in cost:
		var per: float = float(cost[k]) * premium
		if per <= 0.0:
			continue
		var have := internal_amount(k)
		for c in helpers:
			have += c.internal_amount(k)
		if have + 1e-6 < per * frac:
			frac = minf(frac, have / per)
			if frac <= 1e-6:
				is_stalled = true
				stall_reason = "LOW ALLOY" if k == ResourceTypes.Kind.ALLOY_COMPONENTS else "LOW METAL"
				return
	var used := 0.0
	for k in cost:
		var need: float = float(cost[k]) * premium * frac
		used += need
		var from_self := minf(internal_amount(k), need)
		input[k] = internal_amount(k) - from_self
		need -= from_self
		for c in helpers:
			if need <= 0.0:
				break
			need -= c.draw_internal(k, need)
	consumed_total += used
	last_consumption_rate = used / maxf(dt, 1e-5)
	is_stalled = false
	stall_reason = ""
	progress += frac * bt
	if progress >= bt - 1e-4:
		var done := current
		current = ""
		progress = 0.0
		units_built += 1
		built_log.append(done)
		unit_built.emit(done, self)


func demand_kinds() -> Array:
	if is_under_construction:
		return super.demand_kinds()
	return accepts


func is_actively_working() -> bool:
	return is_under_construction or current != "" or not queue.is_empty()


func _ready() -> void:
	match factory_role:
		FactoryRole.BARRACKS: art = BuildingArt.barracks(self)
		FactoryRole.AIRFIELD: art = BuildingArt.airfield(self)
		FactoryRole.SHIPYARD: art = BuildingArt.shipyard(self)
		FactoryRole.LOGISTICS_DEPOT: art = BuildingArt.logistics_depot(self)
		_: art = BuildingArt.vehicle_factory(self)
	update_tier_visuals()


## Light one amber chevron per tech tier (1..5) on the facade.
func update_tier_visuals() -> void:
	if art.has("chevrons"):
		BuildingArt.set_chevrons(art.chevrons, tech_tier)


func lit_tier_chevrons() -> int:
	var n := 0
	for pair in art.get("chevrons", []):
		if pair[0].material_override == BuildingArt.mat("tier_on"):
			n += 1
	return n


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Role: %s  Tier %d / %d  (%d units available, %d locked)" % [ROLE_NAMES[factory_role], tech_tier, max_tier,
			get_available_units().size(), get_locked_units().size()])
	if upgrading:
		l.append("Upgrading to Tier %d: %.0f%%" % [upgrade_target, 100.0 * upgrade_progress / UPGRADE_COSTS[upgrade_target].time])
	if is_stalled:
		l.append("STALLED: %s" % stall_reason)
	if is_rail_station():
		l.append("Train Bays: %d / %d (1 train/bay)   Train Cars: %d / %d   cargo %.0f/train" % [train_bays, max_train_bays,
				train_cars, max_train_cars, train_capacity()])
	l.append("Assisting constructors: %d  (x%.2f speed, %.1f mat/s)" % [active_assistants().size(), production_speed(), last_consumption_rate])
	l.append("Queue: %d  Building: %s (%.0f%%)  Built: %d" % [queue.size(), current if current != "" else "idle",
			100.0 * progress / build_time_of(current) if current != "" else 0.0, units_built])
	return l
