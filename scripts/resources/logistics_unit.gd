class_name LogisticsUnit
extends UnitBase
## Dedicated physical logistics unit (Command & Conquer style), owned by and assigned to a home
## Logistics Depot. Runs a closed-loop state machine driven by LogisticsNetwork:
##   IDLE -> TO_PICKUP -> LOADING -> TO_DROPOFF -> UNLOADING -> IDLE
## Faction carriers: Terran Haul Truck (drives), Zephyr Cargo Airship (flies over mountains/sea),
## Ironclad Freight Train (station-owned, 1 per bay, runs on laid RailNetwork track), Helios Hover Supply Skiff.
## Haul Trucks pave a road behind themselves (paid in grid energy) wherever the ground is unpaved and,
## like every ground unit, drive 2.5x faster on roads and follow road-prioritized waypoints.
## LogisticsSpecialty.METAL_SUPPLY carriers only take RAW ORE and REFINED METAL jobs (never alloy).

enum State { IDLE, TO_PICKUP, LOADING, TO_DROPOFF, UNLOADING }
const STATE_NAMES := ["IDLE", "TO_PICKUP", "LOADING", "TO_DROPOFF", "UNLOADING"]
enum Carrier { HAUL_TRUCK, CARGO_AIRSHIP, FREIGHT_TRAIN, HOVER_SKIFF }
const CARRIER_NAMES := ["Haul Truck", "Cargo Airship", "Freight Train", "Hover Supply Skiff"]
## capacity (items/trip), speed (m/s), altitude (m), length (m)
const CARRIER_STATS := [
	{"capacity": 20.0, "speed": 14.0, "alt": 0.0, "size": 5.0},
	{"capacity": 12.0, "speed": 18.0, "alt": 18.0, "size": 8.0},
	{"capacity": 45.0, "speed": 11.0, "alt": 0.0, "size": 10.0},
	{"capacity": 16.0, "speed": 16.0, "alt": 1.6, "size": 4.5},
]
enum LogisticsSpecialty { GENERAL, METAL_SUPPLY }
const SPECIALTY_NAMES := ["GENERAL", "METAL SUPPLY"]
## Bay-train cargo per freight car (capacity = BASE_CAR_CAPACITY * train_cars).
const BASE_CAR_CAPACITY := 15.0
const CAR_SPACING := 4.4
const LOAD_TIME := 0.8
const UNLOAD_TIME := 0.6

var carrier: int = Carrier.HAUL_TRUCK
var home: BuildingBase = null
var state: int = State.IDLE
var job: Dictionary = {}               ## {source, dest, kind, amount, priority}
var cargo_kind := -1
var cargo := 0.0
var capacity := 20.0
var timer := 0.0
var delivered_total := 0.0
var trips := 0
var crate: MeshInstance3D
var specialty: int = LogisticsSpecialty.GENERAL
## Bay trains: number of articulated freight cars behind the locomotive + their trailing nodes.
var train_cars := 1
var car_nodes: Array = []
var _trail: Array[Vector3] = []
## Rail routing state: building the train last stopped at, current track waypoints, status flag.
var rail_at: BuildingBase = null
var rail_status := ""
var _route: Array[Vector3] = []
var _route_target: Node3D = null
## Road laying (Haul Trucks).
var _last_road := -1
var roads_laid := 0


static func carrier_for_faction(fid: int) -> int:
	match fid:
		FactionTypes.FactionId.ZEPHYR_COLLECTIVE: return Carrier.CARGO_AIRSHIP
		FactionTypes.FactionId.IRONCLAD_SYNDICATE: return Carrier.FREIGHT_TRAIN
		FactionTypes.FactionId.HELIOS_ASCENDANCY: return Carrier.HOVER_SKIFF
	return Carrier.HAUL_TRUCK


func setup_carrier(c: int) -> void:
	carrier = c
	var st: Dictionary = CARRIER_STATS[c]
	display_name = CARRIER_NAMES[c]
	capacity = st.capacity
	move_speed = st.speed
	cruise_altitude = st.alt
	scale_meters = st.size
	domain = UnitDomain.AIR if st.alt > 0.0 else UnitDomain.LAND
	if c == Carrier.FREIGHT_TRAIN:
		capacity = BASE_CAR_CAPACITY * train_cars


func set_specialty(sp: int) -> void:
	specialty = sp
	var base: String = CARRIER_NAMES[carrier]
	if sp == LogisticsSpecialty.METAL_SUPPLY:
		base = {Carrier.HAUL_TRUCK: "Metal Supply Truck", Carrier.CARGO_AIRSHIP: "Metal Supply Airship",
				Carrier.FREIGHT_TRAIN: "Metal Supply Bay Train", Carrier.HOVER_SKIFF: "Metal Supply Skiff"}[carrier]
	display_name = base


func specialty_name() -> String:
	return SPECIALTY_NAMES[specialty]


## METAL_SUPPLY carriers only haul raw ore and refined metal.
func accepts_kind(kind: int) -> bool:
	if specialty == LogisticsSpecialty.METAL_SUPPLY:
		return kind == ResourceTypes.Kind.RAW_METAL_ORE or kind == ResourceTypes.Kind.REFINED_METAL
	return true


## Bay trains: cargo scales linearly with the number of freight cars; the mesh grows a car per car.
func set_train_cars(n: int) -> void:
	train_cars = maxi(1, n)
	if carrier == Carrier.FREIGHT_TRAIN:
		capacity = BASE_CAR_CAPACITY * train_cars
		if is_inside_tree():
			_rebuild_cars()


func is_road_builder() -> bool:
	return carrier == Carrier.HAUL_TRUCK


func _init() -> void:
	tier = ScaleTier.VEHICLE
	max_hp = 300.0
	armor = 8.0
	sensor_range = 20.0
	setup_carrier(Carrier.HAUL_TRUCK)
	reset_stats()


## Logistics units drive themselves (not player-commandable).
func is_commandable() -> bool:
	return false


func surface_offset() -> float:
	return cruise_altitude


func is_loaded() -> bool:
	return cargo > 0.001


## Direct great-circle travel (airships/skiffs ignore terrain; trucks/trains follow the surface).
## Ground carriers get the 2.5x road bonus; trucks pave unpaved ground as they go.
func travel_to(p: Vector3, dt: float) -> bool:
	move_target = p
	var old := position
	var step := move_speed * (road_speed_multiplier() if carrier != Carrier.FREIGHT_TRAIN else 1.0) * dt
	var next := SimScheduler.steer_point(position, p, step, planet.radius)
	position = planet.snap_to_surface(next, surface_offset())
	var d := position - old
	if d.length_squared() > 1e-8:
		var local := planet.get_surface_basis(position).inverse() * d
		heading = atan2(-local.x, -local.z)
	orient_up()
	velocity = d / maxf(dt, 1e-4)
	if is_road_builder():
		lay_road_tick()
	if carrier == Carrier.FREIGHT_TRAIN and d.length_squared() > 1e-8:
		_trail.push_front(position)
		if _trail.size() > 400:
			_trail.resize(400)
	return planet.great_circle_distance(position, p) < 0.5


## Haul Truck road paving: on unpaved ground lay a segment every SPACING m (paid in grid energy).
## No energy -> no segment (the chain breaks; the truck keeps driving off-road).
func lay_road_tick() -> void:
	var rn := planet.road_network if planet != null else null
	if rn == null:
		return
	if rn.is_on_road(position):
		var nn: int = rn.nearest_node(position, RoadNetwork.SPACING)
		if nn >= 0:
			if _last_road >= 0 and _last_road != nn and _last_road < rn.node_count() \
					and planet.great_circle_distance(rn.nodes[_last_road], rn.nodes[nn]) <= RoadNetwork.JOIN_DIST:
				rn.connect_nodes(_last_road, nn)
			_last_road = nn
		return
	if _last_road >= 0 and _last_road < rn.node_count() and planet.great_circle_distance(position, rn.nodes[_last_road]) < RoadNetwork.SPACING:
		return
	var id: int = rn.try_lay(position, _last_road)
	if id >= 0:
		_last_road = id
		roads_laid += 1


## Move toward a building: trains along laid rail, trucks via road-prioritized waypoints, aircraft direct.
func go_to(n: Node3D, dt: float) -> bool:
	if carrier == Carrier.FREIGHT_TRAIN:
		return _rail_go(n, dt)
	if is_ground_unit() and planet.road_network != null and planet.road_network.node_count() > 0:
		if _route_target != n:
			_route = planet.road_network.compute_path(position, n.position)
			_route_target = n
		while _route.size() > 1 and planet.great_circle_distance(position, _route[0]) < 1.0:
			_route.pop_front()
		var wp: Vector3 = _route[0] if _route.size() > 1 else n.position
		var arrived := travel_to(wp, dt)
		if _route.size() <= 1:
			return arrived
		return false
	return travel_to(n.position, dt)


func _rail_go(n: Node3D, dt: float) -> bool:
	var rn := planet.rail_network if planet != null else null
	if _route_target != n:
		_route_target = n
		_route.clear()
		var start: BuildingBase = rail_at if rail_at != null and is_instance_valid(rail_at) else null
		if rn != null and start == null:
			start = rn.nearest_rail_building(position)
		if rn != null and start != null and n is BuildingBase and rn.connected(start, n):
			_route = rn.path_points(start, n)
			rail_status = "ON RAIL"
			# skip track points already behind us
			while _route.size() > 1 and planet.great_circle_distance(position, _route[0]) < 1.5:
				_route.pop_front()
			if not _route.is_empty() and planet.great_circle_distance(position, _route[0]) > 12.0:
				_route.push_front(start.position)
		else:
			rail_status = "NO RAIL LINK"
	if _route.is_empty():
		var ok := travel_to(n.position, dt)
		if ok and n is BuildingBase:
			rail_at = n
		return ok
	while _route.size() > 0 and planet.great_circle_distance(position, _route[0]) < 0.8:
		_route.pop_front()
	if _route.is_empty():
		if n is BuildingBase:
			rail_at = n
		return true
	travel_to(_route[0], dt)
	return false


func arrived_at(n: Node3D) -> void:
	_route_target = null
	_route.clear()
	if n is BuildingBase:
		rail_at = n


func reach_of(n: Node3D) -> float:
	return (n.footprint_radius if n is BuildingBase else n.scale_meters * 0.5) + 2.0


func near(n: Node3D) -> bool:
	return planet.great_circle_distance(position, n.position) <= reach_of(n)


func _process(_d: float) -> void:
	_update_cars()
	if crate != null:
		crate.visible = is_loaded()
		if is_loaded():
			(crate.material_override as StandardMaterial3D).emission = ResourceTypes.kind_color(cargo_kind)


func _ready() -> void:
	if has_custom_model():
		return
	var body := make_armor_material(Color("5b6046") if carrier == Carrier.HAUL_TRUCK else Palette.GUNMETAL, 0.4, 1.3)
	var dark := make_armor_material(Palette.OBSIDIAN, 0.45, 1.6)
	match carrier:
		Carrier.HAUL_TRUCK:
			add_custom(MeshBuilder.beveled_box(Vector3(2.2, 0.6, 5.0), 0.1), Vector3(0, 0.7, 0), dark)
			add_custom(MeshBuilder.beveled_box(Vector3(2.1, 1.4, 1.4), 0.12), Vector3(0, 1.6, -1.7), body)
			add_custom(MeshBuilder.beveled_box(Vector3(2.2, 0.3, 3.2), 0.06), Vector3(0, 1.1, 0.8), body)
			for sx in [-1.0, 1.0]:
				for z in [-1.7, 0.2, 1.6]:
					var w := add_cylinder(0.45, 0.45, 0.35, Vector3(sx * 1.15, 0.45, z), Palette.OBSIDIAN)
					w.rotation.z = PI / 2.0
		Carrier.CARGO_AIRSHIP:
			var env := add_sphere(1.6, Vector3(0, 2.2, 0), Color("8a8f98"))
			env.scale = Vector3(1.0, 0.8, 2.4)
			add_custom(MeshBuilder.beveled_box(Vector3(1.4, 0.8, 2.6), 0.1), Vector3(0, 0.6, 0), body)
			for sx in [-1.0, 1.0]:
				add_box(Vector3(0.1, 1.2, 1.0), Vector3(sx * 0.9, 2.3, 3.4), Palette.GUNMETAL)
		Carrier.FREIGHT_TRAIN:
			# locomotive only: the freight cars are separate articulated nodes trailing on the track
			add_custom(MeshBuilder.beveled_box(Vector3(2.4, 2.0, 3.6), 0.12), Vector3(0, 1.3, -0.4), body)
			add_custom(MeshBuilder.beveled_box(Vector3(2.0, 0.9, 1.2), 0.08), Vector3(0, 2.6, 0.4), dark)
			add_box(Vector3(2.6, 0.3, 4.4), Vector3(0, 0.25, 0), Palette.GUNMETAL)
			add_box(Vector3(1.8, 0.16, 0.08), Vector3(0, 1.9, -2.24), Palette.AMBER, null, 3.0)
			_rebuild_cars()
		Carrier.HOVER_SKIFF:
			add_custom(MeshBuilder.tapered_box(Vector2(2.4, 4.2), Vector2(1.6, 3.0), 0.7), Vector3(0, 0.4, 0), body)
			add_box(Vector3(2.0, 0.08, 3.6), Vector3(0, 0.02, 0), Palette.CYAN, null, 3.0)
	crate = add_box(Vector3(1.3, 0.9, 1.3), Vector3(0, 1.7 if carrier != Carrier.CARGO_AIRSHIP else -0.2, 0.9), Palette.AMBER, null, 2.5)
	crate.visible = false


## 1 locomotive + train_cars articulated freight cars (top-level nodes placed along the trail).
func _rebuild_cars() -> void:
	for c in car_nodes:
		if is_instance_valid(c):
			c.queue_free()
	car_nodes.clear()
	for i in train_cars:
		var car := Node3D.new()
		car.name = "FreightCar%d" % (i + 1)
		car.top_level = true
		add_child(car)
		var mat := make_armor_material(Palette.OBSIDIAN if i % 2 == 0 else Color("4a4436"), 0.45, 1.5)
		var hull := MeshInstance3D.new()
		hull.mesh = MeshBuilder.beveled_box(Vector3(2.2, 1.6, 3.8), 0.1)
		hull.material_override = mat
		hull.position = Vector3(0, 1.1, 0)
		car.add_child(hull)
		var bed := MeshInstance3D.new()
		bed.mesh = MeshBuilder.beveled_box(Vector3(2.5, 0.28, 4.1), 0.04)
		bed.material_override = make_armor_material(Palette.GUNMETAL, 0.4, 1.4)
		bed.position = Vector3(0, 0.25, 0)
		car.add_child(bed)
		var stripe := MeshInstance3D.new()
		stripe.mesh = MeshBuilder.beveled_box(Vector3(2.26, 0.1, 3.0), 0.02)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Palette.AMBER if specialty == LogisticsSpecialty.GENERAL else Palette.CYAN
		sm.emission_enabled = true
		sm.emission = sm.albedo_color
		sm.emission_energy_multiplier = 2.0
		stripe.material_override = sm
		stripe.position = Vector3(0, 1.6, 0)
		car.add_child(stripe)
		car_nodes.append(car)
	_update_cars()


## Place car i at distance (i+1)*CAR_SPACING behind the locomotive along its travelled trail.
func trailing_point(dist: float) -> Vector3:
	var prev := position
	var acc := 0.0
	for p in _trail:
		var seg := prev.distance_to(p)
		if acc + seg >= dist and seg > 1e-5:
			return prev.lerp(p, (dist - acc) / seg)
		acc += seg
		prev = p
	# not enough trail yet: extend straight behind the heading
	var back := transform.basis.z.normalized() if transform.basis.z.length_squared() > 0.0 else Vector3.BACK
	return prev + back * (dist - acc)


func _update_cars() -> void:
	if car_nodes.is_empty() or planet == null:
		return
	var parent_xf: Transform3D = get_parent().global_transform if get_parent() is Node3D and is_inside_tree() else Transform3D.IDENTITY
	for i in car_nodes.size():
		var c: Node3D = car_nodes[i]
		var p := planet.snap_to_surface(trailing_point((i + 1) * CAR_SPACING))
		var ahead := planet.snap_to_surface(trailing_point(i * CAR_SPACING + 0.6)) if i > 0 else position
		var up := p.normalized()
		var fwd := ahead - p
		fwd = fwd - up * fwd.dot(up)
		if fwd.length_squared() < 1e-6:
			fwd = -transform.basis.z
		fwd = fwd.normalized()
		var right := fwd.cross(up).normalized()
		c.global_transform = parent_xf * Transform3D(Basis(right, up, -fwd), p)
		c.visible = visible


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Role: [%s]%s" % [specialty_name(), "  (ore + refined metal only)" if specialty == LogisticsSpecialty.METAL_SUPPLY else ""])
	if carrier == Carrier.FREIGHT_TRAIN:
		l.append("Bay train: 1 locomotive + %d cars  cargo %.0f  %s" % [train_cars, capacity, rail_status])
	l.append("Logistics: %s  cargo %s %.0f/%.0f  home %s" % [STATE_NAMES[state],
			ResourceTypes.SHORT[cargo_kind] if cargo_kind >= 0 else "-", cargo, capacity,
			home.display_name if home != null and is_instance_valid(home) else "-"])
	l.append("Trips %d  delivered %.0f" % [trips, delivered_total])
	return l
