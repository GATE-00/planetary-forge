extends Node3D
## Planetary Forge prototype: builds the planet, populates the showcase base and wires
## simulation, networking, camera, input and HUD together.

const B := BuildingBase.BuildingType
const BASE_DIR := Vector3(0.0, 0.35, 1.0)

var planet: Planet
var manager: ResourceManager
var adjacency: AdjacencySystem
var camera: OrbitalCamera
var network: NetworkManager
var browser: ServerBrowser
var hud: Hud
var swarm: DroneSwarm
var structures: Node3D
var units_root: Node3D
var base_dir: Vector3
var entities: Dictionary = {}          ## net_id -> Node
var _next_id := 1
var selected: Node = null
var placing_type := -1                 ## BuildingType being placed, or -1
var placing_role := -1                 ## FactoryRole when placing a production building
var link_mode := false
var link_source: BuildingBase = null
var showcase := {}                     ## name -> Node (infantry, tank, titan, factory ...)
var mobile_units: Array[UnitBase] = []
var _marker: MeshInstance3D
var placing_unit := ""                 ## "tank" / "infantry" / "titan" while placing a unit
var strategic_mode := false
var overlay: StrategicOverlay
var crt_rect: ColorRect
var weather: WeatherSystem
## Player faction (drives which metal logistics system new routes use; selectable in the HUD).
var player_faction: int = FactionTypes.FactionId.TERRAN_VANGUARD
@export var planet_seed := 1337
@export var planet_preset: int = PlanetGenerator.Preset.TEMPERATE


func _ready() -> void:
	_build_environment()
	planet = Planet.new()
	planet.name = "Planet"
	planet.planet_seed = planet_seed
	planet.preset = planet_preset
	# Deterministic: host and clients derive the same start site + terraforming from the seed.
	base_dir = planet.find_start_site(BASE_DIR.normalized())
	planet.add_start_site(base_dir)
	add_child(planet)
	manager = ResourceManager.new()
	manager.name = "ResourceManager"
	add_child(manager)
	adjacency = AdjacencySystem.new(planet)
	adjacency.name = "Adjacency"
	add_child(adjacency)
	structures = Node3D.new()
	structures.name = "Structures"
	add_child(structures)
	units_root = Node3D.new()
	units_root.name = "Units"
	add_child(units_root)
	browser = ServerBrowser.new()
	browser.name = "ServerBrowser"
	add_child(browser)
	network = NetworkManager.new()
	network.name = "NetworkManager"
	network.browser = browser
	network.planet_radius = planet.radius
	network.planet_seed = planet.planet_seed
	network.planet_preset = planet.preset
	add_child(network)
	network.command_applied.connect(_on_command_applied)
	camera = OrbitalCamera.new()
	camera.name = "Camera"
	add_child(camera)
	camera.current = true
	camera.setup(planet, base_dir, 150.0)
	populate_world()
	swarm = DroneSwarm.new()
	swarm.name = "DroneSwarm"
	add_child(swarm)
	swarm.setup(planet, manager.scheduler, 1024, base_dir)
	weather = WeatherSystem.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(planet, camera)
	_build_strategic_layers()
	camera.strategic_mode_changed.connect(_on_strategic_changed)
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self)


func _build_environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/starfield_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.5, 0.65)   # cool fill against the warm sun
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Restrained bloom: only genuinely hot emissive cores bleed; accents stay crisp and readable.
	env.glow_enabled = true
	env.glow_intensity = GLOW_INTENSITY
	env.glow_strength = 0.8
	env.glow_bloom = GLOW_BLOOM
	env.glow_hdr_threshold = GLOW_HDR_THRESHOLD
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	world_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Warm golden-hour sun.
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffc98a")
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 350.0
	add_child(sun)
	sun.look_at_from_position(Planet.SUN_DIRECTION.normalized() * 400.0, Vector3.ZERO)


const GLOW_INTENSITY := 0.22
const GLOW_BLOOM := 0.04
const GLOW_HDR_THRESHOLD := 1.35
var world_env: Environment


func P(east: float, north: float, origin := Vector3.ZERO) -> Vector3:
	return planet.point_from_offset(base_dir if origin == Vector3.ZERO else origin, east, north)


# ---- Strategic CRT zoom mode ------------------------------------------------------------

func _build_strategic_layers() -> void:
	var ol := CanvasLayer.new()
	ol.name = "StrategicLayer"
	ol.layer = 2
	add_child(ol)
	overlay = StrategicOverlay.new()
	overlay.name = "StrategicOverlay"
	ol.add_child(overlay)
	overlay.setup(self)
	var cl := CanvasLayer.new()
	cl.name = "CrtLayer"
	cl.layer = 5
	add_child(cl)
	crt_rect = ColorRect.new()
	crt_rect.name = "CrtRect"
	cl.add_child(crt_rect)
	crt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/crt_strategic.gdshader")
	crt_rect.material = mat
	crt_rect.visible = false


func _on_strategic_changed(on: bool) -> void:
	strategic_mode = on
	for u in get_tree().get_nodes_in_group("units"):
		if u is UnitBase:
			u.set_strategic(on)
	for l in manager.links:
		if is_instance_valid(l):
			l.visible = not on
	for n in manager.resource_nodes:
		if is_instance_valid(n):
			n.visible = not on
	adjacency.visible = not on
	if swarm != null:
		swarm.visible = not on
	planet.set_strategic(on)     # forests + atmosphere culled
	if weather != null:
		weather.set_strategic(on)
	overlay.visible = on
	crt_rect.visible = on


func _apply_strategic(n: Node) -> void:
	if not strategic_mode:
		return
	if n is UnitBase:
		n.set_strategic(true)
	elif n is Node3D:
		n.visible = false


# ---- world population --------------------------------------------------------------

## Layout scale: the base is laid out on a compact grid so it reads as a dense cluster on the 42 km² planet.
const LAYOUT := 0.5


func populate_world() -> void:
	# ---- Terran haul-truck metal chain: deposits -> T2 extractor + storage ring -> trucks ->
	#      smelter -> trucks -> component fabricator -> trucks -> land factory ----
	var ex_pos := P(-40, 0)
	for off in [Vector2(0, 0), Vector2(-6, 7), Vector2(6, -8)]:
		_add_node(ResourceNode.NodeKind.METAL_DEPOSIT, P(off.x, off.y, ex_pos), 1.5 if off == Vector2.ZERO else 1.0)
	_add_node(ResourceNode.NodeKind.ENERGY_VENT, P(-20, -7), 1.5)
	var extractor := create_building(B.MASS_EXTRACTOR, ex_pos) as MassExtractor
	extractor.set_extractor_tier(2)
	var stores: Array[BuildingBase] = []
	for off in [Vector2(4.25, 0), Vector2(-4.25, 0), Vector2(0, 4.25), Vector2(0, -4.25)]:
		stores.append(create_building(B.MASS_STORAGE, P(off.x, off.y, ex_pos)))
	create_building(B.POWER_GENERATOR, P(5.0, -5.0, ex_pos))
	var smelter := create_building(B.PROCESSOR, P(-20, 0))
	for z in [-7.0, 7.0]:
		create_building(B.POWER_GENERATOR, P(-20, z))
	var fabricator := create_building(B.FABRICATOR, P(-20, 18))
	create_building(B.POWER_GENERATOR, P(-27.5, 18))
	var factory := create_building(B.FACTORY, P(-2, 10), FactoryBuilding.FactoryRole.VEHICLE_FACTORY) as FactoryBuilding
	factory.auto_build = true
	create_building(B.POWER_GENERATOR, P(-2, 0))
	var mid_store := create_building(B.MASS_STORAGE, P(-8, -9))
	var T := FactionTypes.LogisticsMode
	for st in stores:
		create_link(st, smelter, ResourceTypes.Kind.RAW_METAL_ORE, T.TRUCK_ROUTE)
	create_link(smelter, fabricator, ResourceTypes.Kind.REFINED_METAL, T.TRUCK_ROUTE)
	create_link(fabricator, factory, -1, T.TRUCK_ROUTE)
	create_link(mid_store, smelter, ResourceTypes.Kind.RAW_METAL_ORE, T.TRUCK_ROUTE)
	stores[0].accept(ResourceTypes.Kind.RAW_METAL_ORE, 60.0)   # chain starts moving immediately
	showcase["extractor"] = extractor
	showcase["factory"] = factory
	showcase["smelter"] = smelter
	showcase["fabricator"] = fabricator

	# ---- Ironclad rail track + freight trains from a T3 deep-core extractor ----
	var rail_pos := P(55, -50)
	_add_node(ResourceNode.NodeKind.METAL_DEPOSIT, rail_pos, 2.0)
	var deep := create_building(B.MASS_EXTRACTOR, rail_pos) as MassExtractor
	deep.set_extractor_tier(3)
	var rail_store := create_building(B.MASS_STORAGE, P(-4.25, 0, rail_pos))
	create_building(B.POWER_GENERATOR, P(0, 5.5, rail_pos))
	showcase["rail"] = create_link(rail_store, mid_store, ResourceTypes.Kind.RAW_METAL_ORE, T.RAIL_TRACK)

	# ---- Helios all-in-one Monolith with amplifying power generators + direct hand-off ----
	var mono_pos := P(-34, 44)
	_add_node(ResourceNode.NodeKind.METAL_DEPOSIT, mono_pos, 1.5)
	var mono := create_building(B.MONOLITH, mono_pos)
	for off in [Vector2(-8, 0), Vector2(8, 0), Vector2(0, 8)]:
		create_building(B.POWER_GENERATOR, P(off.x, off.y, mono_pos))
	create_building(B.MASS_STORAGE, P(0, -6.5, mono_pos))
	showcase["monolith"] = mono

	# ---- Zephyr cargo airships: over the mountain ridge and out to an offshore deposit ----
	var far_pos := _find_buildable(30.0, 235.0, 330.0)
	if far_pos != Vector3.ZERO:
		_add_node(ResourceNode.NodeKind.METAL_DEPOSIT, far_pos, 1.2)
		var far_ex := create_building(B.MASS_EXTRACTOR, far_pos)
		if far_ex != null:
			showcase["airship_ridge"] = create_link(far_ex, mid_store, ResourceTypes.Kind.RAW_METAL_ORE, T.AIRSHIP_ROUTE)
	var sea_pos := P(18, -212)
	_add_node(ResourceNode.NodeKind.OFFSHORE_METAL_DEPOSIT, sea_pos, 1.5)
	var off_ex := create_building(B.MASS_EXTRACTOR, sea_pos) as MassExtractor
	if off_ex != null:
		off_ex.set_extractor_tier(2)
		showcase["offshore"] = off_ex
		showcase["airship_sea"] = create_link(off_ex, mid_store, ResourceTypes.Kind.RAW_METAL_ORE, T.AIRSHIP_ROUTE)

	# --- dedicated production: barracks, airfield, truck depot and a coastal shipyard ---
	showcase["barracks"] = create_building(B.FACTORY, P(-4, 36), FactoryBuilding.FactoryRole.BARRACKS)
	showcase["airfield"] = create_building(B.FACTORY, P(-60, 22), FactoryBuilding.FactoryRole.AIRFIELD)
	var depot := create_building(B.FACTORY, P(-60, -14), FactoryBuilding.FactoryRole.LOGISTICS_DEPOT) as FactoryBuilding
	if depot != null:
		depot.auto_build = true
		showcase["depot"] = depot
	showcase["shipyard"] = create_building(B.FACTORY, _coast_point(P(-10, -60)), FactoryBuilding.FactoryRole.SHIPYARD)

	# --- fortified defensive line (east of base), packed tight ---
	for z in [-24, -18, -12, -6, 0, 6, 12, 18, 24]:
		create_building(B.WALL, P(24, z * 0.5))
	for z in [-8, 0, 8]:
		create_building(B.POINT_DEFENSE, P(19.5, z))
	create_building(B.SHIELD_GENERATOR, P(15.5, 0))
	for z in [-5, 5]:
		create_building(B.POWER_GENERATOR, P(15.5, z))

	# --- scale showcase ---
	var titan := spawn_titan(P(10, 62))
	var inf := spawn_infantry(P(4, 26), 0)
	var tank := spawn_tank(P(12, 24), 0)
	spawn_tank(P(17, 27), 0)
	spawn_tank(P(22, 23), 0)
	showcase["infantry"] = inf
	showcase["tank"] = tank
	showcase["titan"] = titan

	# --- Zephyr spider-bot squad perched on the impassable mountain ridge + VTOL wing ---
	var spiders: Array = []
	for off in [Vector2(-16, 181), Vector2(-4, 183), Vector2(8, 184), Vector2(20, 185), Vector2(2, 176)]:
		spiders.append(spawn_spider(P(off.x, off.y)))
	showcase["spider"] = spiders[1]
	showcase["spiders"] = spiders
	showcase["air"] = spawn_air(P(-30, 150))
	spawn_air(P(-12, 140))
	# --- naval patrol in the southern sea ---
	showcase["naval"] = spawn_naval(P(-30, -205))
	spawn_naval(P(50, -230))
	adjacency.recalculate()


## Walk south from `from` to the last buildable land point before the sea (coastal plot).
func _coast_point(from: Vector3) -> Vector3:
	var last := from
	for i in 60:
		var p := planet.point_from_offset(from, 0.0, -i * 4.0)
		if not planet.can_build_at(p):
			return planet.point_from_offset(last, 0.0, 6.0)
		last = p
	return from


func _add_node(kind: int, pos: Vector3, rich := 1.0) -> ResourceNode:
	var n := ResourceNode.create(planet, kind, pos, rich)
	units_root.add_child(n)
	manager.register_resource_node(n)
	return n


## First buildable point going north at `east` (deterministic scan), or ZERO.
func _find_buildable(east: float, north_from: float, north_to: float) -> Vector3:
	var n := north_from
	while n <= north_to:
		for e in [east, east - 25.0, east + 25.0]:
			var p := P(e, n)
			if planet.can_build_at(p) and planet.get_terrain_at(p) != PlanetGenerator.TerrainType.HILLS:
				return p
		n += 8.0
	return Vector3.ZERO


func _assign_id(n: Node) -> int:
	var id := _next_id
	_next_id += 1
	entities[id] = n
	n.set_meta("net_id", id)
	return id


func create_building(t: int, pos: Vector3, role := -1) -> BuildingBase:
	var b: BuildingBase
	match t:
		B.MASS_EXTRACTOR: b = MassExtractor.new()
		B.MASS_STORAGE: b = MassStorage.new()
		B.POWER_GENERATOR: b = PowerGenerator.new()
		B.PROCESSOR: b = ProcessorBuilding.new()
		B.FACTORY: b = FactoryBuilding.new()
		B.POINT_DEFENSE: b = PointDefenseTurret.new()
		B.SHIELD_GENERATOR: b = ShieldGenerator.new()
		B.WALL: b = FortifiedWall.new()
		B.FABRICATOR: b = ComponentFabricator.new()
		B.MONOLITH: b = AllInOneMetalFacility.new()
		_: return null
	b.planet = planet
	b.position = planet.snap_to_surface(pos)
	# Extractors bind first so an offshore deposit turns them into a sea platform.
	if b is MassExtractor:
		b.bind_nearest_deposit(manager.resource_nodes)
	if b is AllInOneMetalFacility:
		b.bind_nearest_deposit(manager.resource_nodes)
	if b is FactoryBuilding:
		b.faction_id = player_faction
		if role >= 0:
			b.set_role(role)
	var shipyard_blocked: bool = b is FactoryBuilding and b.factory_role == FactoryBuilding.FactoryRole.SHIPYARD \
			and _nearest_water(b.position, 30.0) == Vector3.ZERO
	if shipyard_blocked or not planet.can_build_at(b.position, b.allow_offshore):
		if b is MassExtractor and b.deposit != null:
			b.deposit.claimed_by = null
		b.free()
		return null
	b.place_on_planet(planet, pos)
	structures.add_child(b)
	manager.register_building(b)
	if b is PowerGenerator:
		b.bind_nearest_vent(manager.resource_nodes)
	if b is FactoryBuilding:
		b.unit_built.connect(_on_unit_built)
	adjacency.register(b)
	_assign_id(b)
	_apply_strategic(b)
	return b


## Create a metal logistics route. `mode` defaults to the player faction's system (trucks, airships
## or rail). Helios (ALL_IN_ONE) has no routes. Returns null when the route is impossible
## (e.g. trucks/rail across mountains or sea).
func create_link(a: BuildingBase, b: BuildingBase, kind := -1, mode := -1) -> LogisticsLink:
	if a == null or b == null:
		return null
	if mode < 0:
		mode = FactionDatabase.logistics_mode(player_faction)
	if mode == FactionTypes.LogisticsMode.ALL_IN_ONE or not LogisticsLink.is_route_valid(planet, a, b, mode):
		return null
	var l := LogisticsLink.create(planet, a, b, kind, mode)
	structures.add_child(l)
	manager.register_link(l)
	_assign_id(l)
	_apply_strategic(l)
	return l


func _register_unit(u: UnitBase) -> void:
	units_root.add_child(u)
	manager.register_unit(u)
	u.died.connect(_on_unit_died)
	mobile_units.append(u)
	_assign_id(u)
	_apply_strategic(u)


func _on_unit_died(unit: UnitBase) -> void:
	if is_instance_valid(unit):
		mobile_units.erase(unit)
		unit.queue_free()


func spawn_infantry(pos: Vector3, team := 0) -> InfantryBattalion:
	var u := InfantryBattalion.new()
	u.team = team
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_tank(pos: Vector3, team := 0) -> TankUnit:
	var u := TankUnit.new()
	u.team = team
	if team != 0:
		u.display_name = "Raider Tank"
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_spider(pos: Vector3, team := 0) -> SpiderBot:
	var u := SpiderBot.new()
	u.team = team
	u.heading = randf_range(-0.4, 0.4) if team != 0 else 0.3
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_air(pos: Vector3, team := 0) -> AirUnit:
	var u := AirUnit.new()
	u.team = team
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_naval(pos: Vector3, team := 0) -> NavalUnit:
	var u := NavalUnit.new()
	u.team = team
	u.heading = 1.2
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_titan(pos: Vector3) -> MountainExperimental:
	var u := MountainExperimental.new()
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_skirmish_targets() -> void:
	for i in 6:
		var t := spawn_tank(P(50 + (i % 3) * 4, -12 + i * 4.5), 1)
		t.move_target = planet.snap_to_surface(P(21, -6 + i * 2.5))
		t.move_speed = 9.0


## Count of logistics carriers built per LogisticsMode (each adds route capacity).
var logistics_fleet := {}


func _on_unit_built(unit_id: String, factory: FactoryBuilding) -> void:
	var at := planet.point_from_offset(factory.position, 7.0, -9.0 + randf() * 4.0)
	var def := FactionDatabase.find_unit(unit_id)
	if not def.is_empty():
		_on_roster_unit_built(def, factory, at)
		return
	match unit_id:
		"tank":
			var t := spawn_tank(at, 0)
			t.display_name = "Factory Tank"
		"infantry": spawn_infantry(at, 0)
		"spider": spawn_spider(at, 0)
		"air": spawn_air(at, 0)
		"naval":
			var sea := _nearest_water(factory.position, 60.0)
			if sea != Vector3.ZERO:
				spawn_naval(sea, 0)
		_:
			if FactoryBuilding.CARRIER_MODE.has(unit_id):
				var mode: int = FactoryBuilding.CARRIER_MODE[unit_id]
				logistics_fleet[mode] = int(logistics_fleet.get(mode, 0)) + 1
				for l in manager.links:
					if is_instance_valid(l) and l.mode == mode:
						l.apply_fleet(logistics_fleet[mode])


## A faction-roster unit finished: spawn the matching unit class and configure it from its definition.
## Logistics carriers raise their route capacity instead of spawning a mobile unit.
func _on_roster_unit_built(def: Dictionary, factory: FactoryBuilding, at: Vector3) -> UnitBase:
	if def.unit_role == FactionTypes.UnitRole.LOGISTICS_CARRIER:
		var mode: int = def.special_rules.carrier_mode
		logistics_fleet[mode] = int(logistics_fleet.get(mode, 0)) + 1
		for l in manager.links:
			if is_instance_valid(l) and l.mode == mode:
				l.apply_fleet(logistics_fleet[mode])
		return null
	var u: UnitBase = null
	match int(def.factory_role):
		FactoryBuilding.FactoryRole.BARRACKS: u = InfantryBattalion.new()
		FactoryBuilding.FactoryRole.VEHICLE_FACTORY: u = SpiderBot.new() if def.can_climb_mountains else TankUnit.new()
		FactoryBuilding.FactoryRole.AIRFIELD: u = AirUnit.new()
		FactoryBuilding.FactoryRole.SHIPYARD:
			at = _nearest_water(factory.position, 60.0)
			if at == Vector3.ZERO:
				return null
			u = NavalUnit.new()
	if u == null:
		return null
	var proto_scale := u.scale_meters
	u.apply_unit_def(def)
	u.faction_id = def.faction_id
	u.visual_scale = clampf(def.scale_m / maxf(proto_scale, 0.1), 0.3, 60.0) * u.visual_scale
	u.place_on_planet(planet, at)
	_register_unit(u)
	return u


func _nearest_water(from: Vector3, max_r: float) -> Vector3:
	var r := 10.0
	while r <= max_r:
		for k in 12:
			var a := k * TAU / 12.0
			var p := planet.point_from_offset(from, cos(a) * r, sin(a) * r)
			if planet.get_height_at(p) < 0.0:
				return p
		r += 6.0
	return Vector3.ZERO


# ---- commands (host-authoritative) --------------------------------------------------

func request_command(cmd: Dictionary) -> void:
	network.send_command(cmd)


func _on_command_applied(cmd: Dictionary, _sender: int) -> void:
	match cmd.get("type", ""):
		"build":
			create_building(int(cmd.building), cmd.pos, int(cmd.get("role", -1)))
		"link":
			var a: Node = entities.get(int(cmd.from_id))
			var b: Node = entities.get(int(cmd.to_id))
			if a is BuildingBase and b is BuildingBase:
				create_link(a, b, int(cmd.get("kind", -1)), int(cmd.get("mode", -1)))
		"planet":
			regenerate_planet(int(cmd.seed), int(cmd.preset))
		"faction":
			player_faction = clampi(int(cmd.faction), 0, FactionDatabase.faction_count() - 1)
		"order":
			var u: Node = entities.get(int(cmd.unit_id))
			if u is UnitBase:
				u.move_target = planet.snap_to_surface(cmd.target)
		"remove":
			var e: Node = entities.get(int(cmd.id))
			if e is BuildingBase and is_instance_valid(e):
				e.take_damage(1.0e9, true)
		"skirmish":
			spawn_skirmish_targets()
		"upgrade":
			var f: Node = entities.get(int(cmd.id))
			if f is FactoryBuilding:
				f.request_upgrade()
		"produce":
			var fb: Node = entities.get(int(cmd.id))
			if fb is FactoryBuilding:
				fb.queue_unit(str(cmd.unit))
		"spawn":
			match str(cmd.get("unit", "")):
				"tank": spawn_tank(cmd.pos, 0)
				"infantry": spawn_infantry(cmd.pos, 0)
				"titan": spawn_titan(cmd.pos)
				"spider": spawn_spider(cmd.pos, 0)
				"air": spawn_air(cmd.pos, 0)
				"naval":
					if planet.get_height_at(cmd.pos) < 0.0:
						spawn_naval(cmd.pos, 0)


# ---- per-frame ---------------------------------------------------------------------

func _update_marker() -> void:
	if _marker == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.9
		t.outer_radius = 1.0
		_marker = MeshInstance3D.new()
		_marker.mesh = t
		_marker.material_override = UnitBase.make_material(Color(0.3, 1.0, 0.5), 2.0)
		add_child(_marker)
	if selected != null and is_instance_valid(selected) and selected is UnitBase:
		var r := maxf(selected.scale_meters * 0.6, 2.5)
		if selected is BuildingBase:
			r = maxf(r, selected.footprint_radius + 1.0)
		if selected is MountainExperimental:
			r = 60.0
		if selected is NavalUnit:
			r = 20.0
		_marker.visible = not strategic_mode
		_marker.global_transform = Transform3D(selected.global_transform.basis.orthonormalized().scaled(Vector3(r, r, r)), selected.global_position + selected.global_transform.basis.y * 0.3)
	else:
		_marker.visible = false


func _process(delta: float) -> void:
	_update_marker()
	var friendly_units := manager.hostiles_of(1)
	var hostile_units := manager.hostiles_of(0)
	for u in mobile_units.duplicate():
		if not is_instance_valid(u):
			mobile_units.erase(u)
			continue
		u.step_move(delta)
		if u is TankUnit or u is SpiderBot:
			var foes := hostile_units if u.team == 0 else friendly_units
			u.auto_combat(delta, foes)


# ---- input ------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: focus_preset(1)
			KEY_2: focus_preset(2)
			KEY_3: focus_preset(3)
			KEY_4: focus_preset(4)
			KEY_5: focus_preset(5)
			KEY_6: focus_preset(6)
			KEY_ESCAPE: cancel_tools()
			KEY_DELETE: delete_selected()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_left_click(event.position, event.ctrl_pressed)


func focus_preset(n: int) -> void:
	var dir := base_dir
	var zoom := 150.0
	var height := 0.0
	var pitch := 0.7
	var yaw := 0.6
	match n:
		1: dir = showcase["infantry"].position.normalized(); zoom = 8.0; pitch = 0.45
		2: dir = showcase["tank"].position.normalized(); zoom = 15.0; pitch = 0.5
		3: dir = P(-2, 4).normalized(); zoom = 90.0; pitch = 0.8
		4:
			# dramatic low-angle three-quarter hero shot of the Forge Titan
			dir = showcase["titan"].position.normalized()
			zoom = 105.0
			height = 26.0
			pitch = 0.13
			yaw = 2.55
		5: dir = base_dir; zoom = OrbitalCamera.MAX_ZOOM
		6:
			# terrain showcase: looking north from the coast over the base to the spider ridge
			dir = P(-10, 70).normalized()
			zoom = 300.0
			pitch = 0.42
			yaw = 0.25
			height = 25.0
	camera.pitch = pitch
	camera.yaw = yaw
	camera.focus_on(dir, zoom, height)


func cancel_tools() -> void:
	placing_type = -1
	placing_unit = ""
	link_mode = false
	link_source = null


func begin_placing(t: int, role := -1) -> void:
	cancel_tools()
	placing_type = t
	placing_role = role


func begin_placing_unit(id: String) -> void:
	cancel_tools()
	placing_unit = id


func begin_link_mode() -> void:
	cancel_tools()
	link_mode = true


func delete_selected() -> void:
	if selected is BuildingBase and is_instance_valid(selected):
		request_command({"type": "remove", "id": selected.get_meta("net_id")})
		selected = null


func ground_point(screen: Vector2) -> Variant:
	var o := camera.project_ray_origin(screen)
	var d := camera.project_ray_normal(screen)
	return planet.ray_hit(o, d)


func pick_entity(screen: Vector2) -> Node:
	var o := camera.project_ray_origin(screen)
	var d := camera.project_ray_normal(screen)
	var best: Node = null
	var best_t := INF
	for u in get_tree().get_nodes_in_group("units"):
		if not (u is UnitBase) or not u.is_inside_tree():
			continue
		var r := maxf(u.scale_meters * 0.5, 2.0)
		if u is BuildingBase:
			r = maxf(r, u.footprint_radius)
		var c: Vector3 = u.global_position + u.global_transform.basis.y * (u.scale_meters * 0.5)
		var oc := c - o
		var t := oc.dot(d)
		if t < 0.0:
			continue
		var miss := (oc - d * t).length()
		if miss <= r and t < best_t:
			best_t = t
			best = u
	return best


func _on_left_click(screen: Vector2, ctrl: bool) -> void:
	if placing_unit != "":
		var uhit: Variant = ground_point(screen)
		if uhit != null:
			request_command({"type": "spawn", "unit": placing_unit, "pos": uhit})
		return
	if placing_type >= 0:
		var hit: Variant = ground_point(screen)
		if hit != null:
			request_command({"type": "build", "building": placing_type, "pos": hit, "role": placing_role})
		return
	var picked := pick_entity(screen)
	if link_mode:
		if picked is BuildingBase:
			if link_source == null:
				link_source = picked
			elif picked != link_source:
				request_command({"type": "link", "from_id": link_source.get_meta("net_id"),
						"to_id": picked.get_meta("net_id"), "kind": -1})
				link_source = null
				link_mode = false
		return
	if ctrl and selected is UnitBase and not (selected is BuildingBase):
		var hit2: Variant = ground_point(screen)
		if hit2 != null:
			request_command({"type": "order", "unit_id": selected.get_meta("net_id"), "target": hit2})
		return
	selected = picked


# ---- planet seed / climate / weather -------------------------------------------------------------

## Rebuild the planet for a new seed / preset (sent as a host-authoritative "planet" command so
## every peer regenerates the identical world) and re-seat every entity on the new terrain.
func regenerate_planet(new_seed: int, new_preset: int) -> void:
	planet_seed = new_seed
	planet_preset = new_preset
	planet.regenerate(new_seed, new_preset)
	if strategic_mode:
		planet.set_strategic(true)
	for u in get_tree().get_nodes_in_group("units"):
		if u is UnitBase and u.planet == planet:
			u.position = planet.snap_to_surface(u.position, u.surface_offset())
			u.orient_up()
	for n in manager.resource_nodes:
		if is_instance_valid(n):
			n.position = planet.snap_to_surface(n.position)
	for l in manager.links:
		if is_instance_valid(l):
			l.rebuild_visuals()
	adjacency.recalculate()
	weather.auto_mode = true
	weather.apply_preset_default()


func set_player_faction(id: int) -> void:
	request_command({"type": "faction", "faction": id})


func request_planet(new_seed: int, new_preset: int) -> void:
	request_command({"type": "planet", "seed": new_seed, "preset": new_preset})
