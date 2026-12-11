class_name LogisticsNetwork
extends Node
## Dispatcher for physical logistics units. Every tick it gathers delivery requests and assigns
## idle units, strictly serving URGENT requests first:
##   URGENT  an actively producing / under-construction building (or working constructor) whose
##           internal fill ratio for a required resource is below 25% (sorted lowest fill, oldest wait)
##   NORMAL  any consumer below 75% (top-up), plus smelters/fabricators below 75% input
##   HAUL    producer output -> storage: extractor ore -> smelter/storage, smelter metal and
##           fabricator alloy -> Refined Metal Storage Depot
## Material chain: Extractor (ore) -> Smelter (refined metal) -> Storage Depot -> construction sites,
## factories, fabricators and constructors (alloy: Fabricator -> Storage/Factories).

const K := ResourceTypes.Kind
const P := BuildingBase.Priority

var manager: Node
var planet: Planet
var units: Array = []                  ## LogisticsUnit
var consumers_extra: Array = []        ## non-building consumers (constructor bots)
var _first_seen := {}                  ## "id:kind" -> time the request was first posted
var _time := 0.0
var last_requests: Array = []
var dispatch_log: Array = []           ## [{dest, kind, priority}] in dispatch order (tests / HUD)


func setup(m: Node, p: Planet) -> void:
	manager = m
	planet = p
	m.logistics = self


func add_unit(u: LogisticsUnit) -> void:
	if not units.has(u):
		units.append(u)


func units_of(home: BuildingBase) -> Array:
	return units.filter(func(u): return is_instance_valid(u) and u.home == home)


func _valid(n) -> bool:
	return n != null and is_instance_valid(n) and n.is_alive()


func _incoming(dest: Node, kind: int) -> float:
	var s := 0.0
	for u in units:
		if is_instance_valid(u) and not u.job.is_empty() and u.job.dest == dest and u.job.kind == kind:
			s += u.job.amount
	return s


func _consumers() -> Array:
	var out: Array = []
	for b in manager.buildings:
		if _valid(b) and (b.is_under_construction or b is FactoryBuilding or b is ProcessorBuilding or b is ComponentFabricator):
			out.append(b)
	for c in consumers_extra:
		if _valid(c):
			out.append(c)
	return out


## All current delivery requests, sorted by dispatch priority.
func gather_requests() -> Array:
	var reqs: Array = []
	for c in _consumers():
		var kinds: Array = c.demand_kinds()
		if c is ProcessorBuilding and not c.is_under_construction:
			kinds = [K.RAW_METAL_ORE]
		elif c is ComponentFabricator and not c.is_under_construction:
			kinds = [K.REFINED_METAL]
		for k in kinds:
			var cap: float = c.internal_capacity_of(k) if c.has_method("internal_capacity_of") else 0.0
			if c is ProcessorBuilding or c is ComponentFabricator:
				if not c.is_under_construction:
					cap = c.input_cap
			if cap <= 0.0:
				continue
			var have: float = c.internal_amount(k)
			var fill: float = (have + _incoming(c, k)) / cap
			var raw_fill: float = have / cap
			var pri := -1
			if c.is_actively_working() and raw_fill < BuildingBase.URGENT_FILL and fill < BuildingBase.URGENT_FILL + 0.5:
				pri = P.URGENT
			elif fill < BuildingBase.TOPUP_FILL:
				pri = P.NORMAL
			if pri < 0:
				continue
			var key := "%d:%d" % [c.get_instance_id(), k]
			if not _first_seen.has(key):
				_first_seen[key] = _time
			reqs.append({"dest": c, "kind": k, "amount": cap * 0.95 - have - _incoming(c, k), "priority": pri,
					"fill": raw_fill, "since": _first_seen[key]})
	# haul jobs: producer output to storage
	for b in manager.buildings:
		if not _valid(b) or b.is_under_construction:
			continue
		var hk := -1
		if b is ProcessorBuilding: hk = K.REFINED_METAL
		elif b is ComponentFabricator: hk = K.ALLOY_COMPONENTS
		elif b is MassExtractor and b.neighbors_of_type(BuildingBase.BuildingType.MASS_STORAGE).is_empty(): hk = K.RAW_METAL_ORE
		if hk < 0:
			continue
		var avail: float = b.output.get(hk, 0.0) - _outgoing(b, hk)
		if avail >= 4.0:
			var store := _nearest_storage(b.position, true)
			if store != null:
				reqs.append({"dest": store, "kind": hk, "amount": avail, "priority": P.HAUL, "fill": 0.5,
						"since": _time, "source": b})
	reqs.sort_custom(func(a, b):
		if a.priority != b.priority:
			return a.priority < b.priority
		if not is_equal_approx(a.fill, b.fill):
			return a.fill < b.fill
		return a.since < b.since)
	last_requests = reqs
	return reqs


func _outgoing(src: Node, kind: int) -> float:
	var s := 0.0
	for u in units:
		if is_instance_valid(u) and not u.job.is_empty() and u.job.get("source") == src and u.job.kind == kind and u.state <= LogisticsUnit.State.LOADING:
			s += u.job.amount
	return s


func _nearest_storage(from: Vector3, need_room: bool) -> BuildingBase:
	var best: BuildingBase = null
	var bd := INF
	for b in manager.buildings:
		if b is MassStorage and _valid(b) and not b.is_under_construction and (not need_room or b.stored_total() < MassStorage.CAPACITY - 5.0):
			var d := planet.great_circle_distance(from, b.position)
			if d < bd:
				bd = d
				best = b
	return best


## Best source holding `kind`: Storage Depots first, then producers (smelter / fabricator / extractor).
func find_source(kind: int, near: Vector3, exclude: Node = null) -> BuildingBase:
	var best: BuildingBase = null
	var best_score := INF
	for b in manager.buildings:
		if not _valid(b) or b == exclude or b.is_under_construction:
			continue
		var ok := false
		var bias := 0.0
		if b is MassStorage:
			ok = true
		elif kind == K.REFINED_METAL and (b is ProcessorBuilding or b is ComponentFabricator):
			ok = true
			bias = 400.0
		elif kind == K.ALLOY_COMPONENTS and b is ComponentFabricator:
			ok = true
			bias = 200.0
		elif kind == K.RAW_METAL_ORE and b is MassExtractor:
			ok = true
			bias = 100.0
		if not ok:
			continue
		var avail: float = b.output.get(kind, 0.0) - b.output_reserve.get(kind, 0.0) - _outgoing(b, kind)
		if avail < 1.0:
			continue
		var score := planet.great_circle_distance(near, b.position) + bias
		if score < best_score:
			best_score = score
			best = b
	return best


func idle_units() -> Array:
	return units.filter(func(u): return is_instance_valid(u) and u.is_alive() and u.state == LogisticsUnit.State.IDLE)


## Assign idle units to requests in strict priority order. Returns the number of jobs dispatched.
func dispatch() -> int:
	var idle := idle_units()
	if idle.is_empty():
		return 0
	var n := 0
	for r in gather_requests():
		if idle.is_empty():
			break
		if r.amount < 1.0:
			continue
		var src: BuildingBase = r.get("source", null)
		if src == null:
			src = find_source(r.kind, r.dest.position, r.dest)
		if src == null:
			continue
		var best: LogisticsUnit = null
		var bd := INF
		for u in idle:
			if not u.accepts_kind(r.kind):
				continue      # METAL_SUPPLY carriers never take alloy jobs
			var d := planet.great_circle_distance(u.position, src.position)
			if d < bd:
				bd = d
				best = u
		if best == null:
			continue
		idle.erase(best)
		best._route_target = null
		best.job = {"source": src, "dest": r.dest, "kind": r.kind, "amount": minf(r.amount, best.capacity), "priority": r.priority}
		best.state = LogisticsUnit.State.TO_PICKUP
		dispatch_log.append({"dest": r.dest, "kind": r.kind, "priority": r.priority})
		n += 1
	return n


func step(dt: float) -> void:
	_time += dt
	units = units.filter(func(u): return is_instance_valid(u) and u.is_alive())
	consumers_extra = consumers_extra.filter(func(c): return is_instance_valid(c) and c.is_alive())
	dispatch()
	for u in units:
		_tick_unit(u, dt)


func _abort(u: LogisticsUnit) -> void:
	u.job = {}
	u.move_target = null
	if u.is_loaded():
		var st := _nearest_storage(u.position, true)
		if st != null:
			u.job = {"source": null, "dest": st, "kind": u.cargo_kind, "amount": u.cargo, "priority": P.HAUL}
			u.state = LogisticsUnit.State.TO_DROPOFF
			return
		u.cargo = 0.0
	u.state = LogisticsUnit.State.IDLE


func _tick_unit(u: LogisticsUnit, dt: float) -> void:
	var S := LogisticsUnit.State
	match u.state:
		S.IDLE:
			u.move_target = null
			if u.home != null and is_instance_valid(u.home) and planet.great_circle_distance(u.position, u.home.position) > u.reach_of(u.home) + 4.0:
				u.go_to(u.home, dt)
		S.TO_PICKUP:
			var src = u.job.get("source")
			if not _valid(src) or not _valid(u.job.dest):
				_abort(u)
				return
			if u.near(src) or u.go_to(src, dt):
				u.arrived_at(src)
				u.state = S.LOADING
				u.timer = LogisticsUnit.LOAD_TIME
		S.LOADING:
			u.timer -= dt
			if u.timer <= 0.0:
				var src2 = u.job.get("source")
				if not _valid(src2):
					_abort(u)
					return
				var got: float = src2.take_output(u.job.kind, minf(u.job.amount, u.capacity))
				if got <= 0.0:
					_abort(u)
					return
				u.cargo = got
				u.cargo_kind = u.job.kind
				u.job.amount = got
				u.state = S.TO_DROPOFF
		S.TO_DROPOFF:
			var dest = u.job.get("dest")
			if not _valid(dest):
				_abort(u)
				return
			if u.near(dest) or u.go_to(dest, dt):
				u.arrived_at(dest)
				u.state = S.UNLOADING
				u.timer = LogisticsUnit.UNLOAD_TIME
		S.UNLOADING:
			u.timer -= dt
			if u.timer <= 0.0:
				var d2 = u.job.get("dest")
				var given := 0.0
				if _valid(d2):
					if d2 is MassStorage or ((d2 is ProcessorBuilding or d2 is ComponentFabricator) and not d2.is_under_construction):
						given = d2.accept(u.cargo_kind, u.cargo)
					else:
						given = d2.receive_cargo(u.cargo_kind, u.cargo)
				u.cargo -= given
				u.delivered_total += given
				u.trips += 1
				u.job = {}
				if u.is_loaded():
					_abort(u)
				else:
					u.cargo = 0.0
					u.cargo_kind = -1
					u.state = S.IDLE
