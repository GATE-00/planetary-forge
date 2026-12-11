class_name LogisticsUnit
extends UnitBase
## Dedicated physical logistics unit (Command & Conquer style), owned by and assigned to a home
## Logistics Depot. Runs a closed-loop state machine driven by LogisticsNetwork:
##   IDLE -> TO_PICKUP -> LOADING -> TO_DROPOFF -> UNLOADING -> IDLE
## Faction carriers: Terran Haul Truck (drives), Zephyr Cargo Airship (flies over mountains/sea),
## Ironclad Freight Train (heavy, rolls on the ground), Helios Hover Supply Skiff (hovers).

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
func travel_to(p: Vector3, dt: float) -> bool:
	move_target = p
	var old := position
	var step := move_speed * dt
	var next := SimScheduler.steer_point(position, p, step, planet.radius)
	position = planet.snap_to_surface(next, surface_offset())
	var d := position - old
	if d.length_squared() > 1e-8:
		var local := planet.get_surface_basis(position).inverse() * d
		heading = atan2(-local.x, -local.z)
	orient_up()
	velocity = d / maxf(dt, 1e-4)
	return planet.great_circle_distance(position, p) < 0.5


func reach_of(n: Node3D) -> float:
	return (n.footprint_radius if n is BuildingBase else n.scale_meters * 0.5) + 2.0


func near(n: Node3D) -> bool:
	return planet.great_circle_distance(position, n.position) <= reach_of(n)


func _process(_d: float) -> void:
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
			add_custom(MeshBuilder.beveled_box(Vector3(2.4, 2.0, 3.0), 0.12), Vector3(0, 1.3, -3.4), body)
			for i in 2:
				add_custom(MeshBuilder.beveled_box(Vector3(2.2, 1.6, 2.8), 0.1), Vector3(0, 1.1, -0.2 + i * 3.1), dark)
			add_box(Vector3(2.6, 0.3, 9.6), Vector3(0, 0.25, 0), Palette.GUNMETAL)
		Carrier.HOVER_SKIFF:
			add_custom(MeshBuilder.tapered_box(Vector2(2.4, 4.2), Vector2(1.6, 3.0), 0.7), Vector3(0, 0.4, 0), body)
			add_box(Vector3(2.0, 0.08, 3.6), Vector3(0, 0.02, 0), Palette.CYAN, null, 3.0)
	crate = add_box(Vector3(1.3, 0.9, 1.3), Vector3(0, 1.7 if carrier != Carrier.CARGO_AIRSHIP else -0.2, 0.9), Palette.AMBER, null, 2.5)
	crate.visible = false


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Logistics: %s  cargo %s %.0f/%.0f  home %s" % [STATE_NAMES[state],
			ResourceTypes.SHORT[cargo_kind] if cargo_kind >= 0 else "-", cargo, capacity,
			home.display_name if home != null and is_instance_valid(home) else "-"])
	l.append("Trips %d  delivered %.0f" % [trips, delivered_total])
	return l
