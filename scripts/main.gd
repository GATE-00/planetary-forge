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
var selected: Node = null              ## primary selection (HUD card / factory panel)
var selection: Array = []              ## every selected unit / structure
var projectiles: ProjectileManager
var range_overlay: RangeOverlay
var order_visuals: OrderVisuals
var selection_overlay: SelectionOverlay
## Armed order waiting for a left-click: "" / "attack_move" / "patrol".
var order_mode := ""
var dragging := false
var _lmb_down := false
var _drag_start := Vector2.ZERO
var _drag_now := Vector2.ZERO
var _pending_double := false
var _rmb_down_pos := Vector2.ZERO
var last_order_cmd: Dictionary = {}
const DRAG_THRESHOLD := 8.0
const PICK_MIN_PX := 16.0
var placing_type := -1                 ## BuildingType being placed, or -1
var placing_role := -1                 ## FactoryRole when placing a production building
var rail_mode := false
var rail_source: BuildingBase = null
var showcase := {}                     ## name -> Node (infantry, tank, titan, factory ...)
var mobile_units: Array[UnitBase] = []
var placing_unit := ""                 ## "tank" / "infantry" / "titan" while placing a unit
var strategic_mode := false
var overlay: StrategicOverlay
var crt_rect: ColorRect
var weather: WeatherSystem
## Player faction (drives which metal logistics system new routes use; selectable in the HUD).
var player_faction: int = FactionTypes.FactionId.TERRAN_VANGUARD
var logistics: LogisticsNetwork
## Truck-built roads (2.5x speed, road pathing) and Ironclad ore-funded rail tracks.
var roads: RoadNetwork
var rails: RailNetwork
var ghost: Node3D
var commander: CommanderUnit
@export var planet_seed := 1337
@export var planet_preset: int = PlanetGenerator.Preset.TEMPERATE


# ---- app lifecycle (Start Menu -> Loading -> match) -----------------------------------------------------

## How `_ready` boots: AUTO = Start Menu when this scene is the project's main scene (F5) and `--skip-menu`
## is not given, otherwise straight into a match (headless tests, screenshot tools, `--skip-menu`).
enum BootMode { AUTO, MENU, MATCH }
var boot_mode: int = BootMode.AUTO
var flow: GameFlow
var settings: GameSettings
var world_ready := false               ## true once a full match world exists (and until it is torn down)
var crt_rect_material: ShaderMaterial
var backdrop_planet: Planet            ## Start Menu backdrop (planet + orbiting camera), only while no match exists
var backdrop_camera: Camera3D
var _world_nodes: Array[Node] = []     ## everything build_world() created, freed by teardown_world()
var _backdrop_time := 0.0
const BACKDROP_DISTANCE := 5800.0


func _ready() -> void:
	_build_environment()
	settings = GameSettings.new(GameSettings.default_path)
	settings.load_from_disk()
	settings.changed.connect(apply_settings)
	# Persistent app services (survive match restarts): server browser + networking + HUD + flow.
	browser = ServerBrowser.new()
	browser.name = "ServerBrowser"
	add_child(browser)
	network = NetworkManager.new()
	network.name = "NetworkManager"
	network.browser = browser
	add_child(network)
	network.command_applied.connect(_on_command_applied)
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self)
	flow = GameFlow.new()
	flow.name = "GameFlow"
	add_child(flow)
	flow.setup(self)
	var menu := boot_mode == BootMode.MENU
	if boot_mode == BootMode.AUTO:
		var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
		menu = get_tree().current_scene == self and not ("--skip-menu" in args)
	if menu:
		flow.config = flow._normalize({"seed": planet_seed, "preset": planet_preset, "faction": player_faction})
		flow.boot_to_menu()
	else:
		flow.skip_to_match({"seed": planet_seed, "preset": planet_preset, "faction": player_faction})


## Build a complete match world synchronously (used by tests / `--skip-menu`; the Loading Screen runs
## the very same five steps with real frames in between).
func build_world(cfg: Dictionary = {}) -> void:
	world_begin(cfg)
	world_terrain()
	world_systems()
	world_populate()
	world_finish()


## Step 1: drop any previous world / backdrop and create the (not yet generated) planet.
func world_begin(cfg: Dictionary = {}) -> void:
	teardown_world()
	teardown_backdrop()
	planet_seed = int(cfg.get("seed", planet_seed))
	planet_preset = int(cfg.get("preset", planet_preset))
	player_faction = clampi(int(cfg.get("faction", player_faction)), 0, FactionDatabase.faction_count() - 1)
	planet = Planet.new()
	planet.name = "Planet"
	planet.planet_seed = planet_seed
	planet.preset = planet_preset
	# Deterministic: host and clients derive the same start site + terraforming from the seed.
	base_dir = planet.find_start_site(BASE_DIR.normalized())
	planet.add_start_site(base_dir)


## Step 2: generate terrain, biomes and forests (the Planet builds its mesh when it enters the tree).
func world_terrain() -> void:
	add_child(planet)
	_world_nodes.append(planet)
	network.planet_radius = planet.radius
	network.planet_seed = planet.planet_seed
	network.planet_preset = planet.preset


## Step 3: simulation systems, camera, projectiles, drone swarm and weather.
func world_systems() -> void:
	manager = _own(ResourceManager.new(), "ResourceManager")
	adjacency = AdjacencySystem.new(planet)
	_own(adjacency, "Adjacency")
	structures = _own(Node3D.new(), "Structures")
	units_root = _own(Node3D.new(), "Units")
	camera = _own(OrbitalCamera.new(), "Camera")
	camera.current = true
	camera.setup(planet, base_dir, 150.0)
	camera.enable_input = flow == null or flow.state == GameFlow.State.IN_GAME
	projectiles = _own(ProjectileManager.new(), "Projectiles")
	projectiles.setup(planet, manager)
	camera.input_blocked = is_typing
	swarm = _own(DroneSwarm.new(), "DroneSwarm")
	swarm.setup(planet, manager.scheduler, 1024, base_dir)
	weather = _own(WeatherSystem.new(), "Weather")
	weather.setup(planet, camera)
	logistics = _own(LogisticsNetwork.new(), "Logistics")
	logistics.setup(manager, planet)
	roads = _own(RoadNetwork.new(), "Roads")
	roads.setup(planet, manager)
	rails = _own(RailNetwork.new(), "Rails")
	rails.setup(planet, manager)
	ghost = _own(PlacementGhost.new(), "PlacementGhost")
	ghost.setup(self)


## Step 4: faction economy grid, base, units, range rings and order lines.
func world_populate() -> void:
	populate_world()
	range_overlay = _own(RangeOverlay.new(), "RangeOverlay")
	range_overlay.setup(self)
	order_visuals = _own(OrderVisuals.new(), "OrderVisuals")
	order_visuals.setup(self)


## Step 5: strategic CRT layers, selection overlay, settings, then the match is live.
func world_finish() -> void:
	_build_strategic_layers()
	camera.strategic_mode_changed.connect(_on_strategic_changed)
	var sl := CanvasLayer.new()
	sl.layer = 9
	_own(sl, "SelectionLayer")
	selection_overlay = SelectionOverlay.new()
	selection_overlay.name = "SelectionOverlay"
	sl.add_child(selection_overlay)
	selection_overlay.setup(self)
	world_ready = true
	apply_settings()
	hud.on_world_built()


func _own(n: Node, node_name: String) -> Node:
	n.name = node_name
	add_child(n)
	_world_nodes.append(n)
	return n


## Free the whole match world and reset every piece of match state (nodes, selection, orders, ids).
func teardown_world() -> void:
	var had := world_ready or not _world_nodes.is_empty()
	world_ready = false
	Engine.time_scale = 1.0
	cancel_tools()
	selected = null
	selection = []
	dragging = false
	_lmb_down = false
	_pending_double = false
	order_mode = ""
	strategic_mode = false
	last_order_cmd = {}
	entities = {}
	_next_id = 1
	mobile_units.clear()
	showcase = {}
	logistics = null
	roads = null
	rails = null
	ghost = null
	commander = null
	var fast: bool = flow == null or flow.loading == null or flow.loading.fast
	for n in _world_nodes:
		if is_instance_valid(n):
			remove_child(n)
			if fast:
				n.free()
			else:
				n.queue_free()
	_world_nodes.clear()
	planet = null
	manager = null
	adjacency = null
	camera = null
	projectiles = null
	range_overlay = null
	order_visuals = null
	selection_overlay = null
	swarm = null
	weather = null
	structures = null
	units_root = null
	overlay = null
	crt_rect = null
	crt_rect_material = null
	if had and hud != null:
		hud.on_world_torn_down()


# ---- Start Menu backdrop ------------------------------------------------------------------------------

## Live orbiting planet shown behind the Start Menu (no simulation, no HUD).
func build_backdrop(seed_value: int, preset: int) -> void:
	teardown_backdrop()
	backdrop_planet = Planet.new()
	backdrop_planet.name = "BackdropPlanet"
	backdrop_planet.planet_seed = seed_value
	backdrop_planet.preset = preset
	add_child(backdrop_planet)
	backdrop_camera = Camera3D.new()
	backdrop_camera.name = "BackdropCamera"
	backdrop_camera.fov = 45.0
	backdrop_camera.near = 50.0
	backdrop_camera.far = 40000.0
	add_child(backdrop_camera)
	backdrop_camera.current = true
	_backdrop_time = 0.7
	_update_backdrop(0.0)


func teardown_backdrop() -> void:
	var fast: bool = flow == null or flow.loading == null or flow.loading.fast
	for n in [backdrop_camera, backdrop_planet]:
		if n != null and is_instance_valid(n):
			remove_child(n)
			if fast:
				n.free()
			else:
				n.queue_free()
	backdrop_camera = null
	backdrop_planet = null


## Slow cinematic orbit: azimuth sweeps around the planet while the elevation drifts; the planet sits
## right of centre so the menu column on the left never hides it.
func _update_backdrop(delta: float) -> void:
	if backdrop_camera == null or not is_instance_valid(backdrop_camera):
		return
	_backdrop_time += delta
	var az := _backdrop_time * 0.05 + 0.35
	var el := 0.32 + 0.12 * sin(_backdrop_time * 0.07)
	var pos := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az)) * BACKDROP_DISTANCE
	var dir := (-pos).normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var target := -right * 1750.0
	backdrop_camera.look_at_from_position(pos, target, Vector3.UP)


## Apply the persisted player settings to whatever exists right now (camera, CRT shader, bloom).
func apply_settings() -> void:
	if settings == null:
		return
	if camera != null and is_instance_valid(camera):
		camera.pan_speed_scale = settings.pan_speed
		camera.zoom_sensitivity = settings.zoom_sensitivity
	if crt_rect_material != null:
		crt_rect_material.set_shader_parameter("scanline_strength", CRT_SCANLINES if settings.crt_scanlines else 0.0)
		crt_rect_material.set_shader_parameter("scanline_density", 1.0)
	if world_env != null:
		world_env.glow_enabled = settings.bloom


const CRT_SCANLINES := 0.22


func has_active_tool() -> bool:
	return order_mode != "" or placing_type >= 0 or placing_unit != "" or rail_mode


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
	ol.layer = 2
	_own(ol, "StrategicLayer")
	overlay = StrategicOverlay.new()
	overlay.name = "StrategicOverlay"
	ol.add_child(overlay)
	overlay.setup(self)
	var cl := CanvasLayer.new()
	cl.layer = 5
	_own(cl, "CrtLayer")
	crt_rect = ColorRect.new()
	crt_rect.name = "CrtRect"
	cl.add_child(crt_rect)
	crt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/crt_strategic.gdshader")
	crt_rect.material = mat
	crt_rect_material = mat
	crt_rect.visible = false


func _on_strategic_changed(on: bool) -> void:
	strategic_mode = on
	for u in get_tree().get_nodes_in_group("units"):
		if u is UnitBase:
			u.set_strategic(on)
	if roads != null:
		roads.visible = not on
	if rails != null:
		rails.visible = not on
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
	if projectiles != null:
		projectiles.visible = not on
	if range_overlay != null:
		range_overlay.rebuild()
	if order_visuals != null:
		order_visuals.rebuild()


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
	# no stream routes: every transfer below is carried by the physical logistics units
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
	rail_store.accept(ResourceTypes.Kind.RAW_METAL_ORE, 120.0)   # raw ore pays for the starter track
	showcase["rail_store"] = rail_store
	var station := create_building(B.FACTORY, P(30, -36), FactoryBuilding.FactoryRole.LOGISTICS_DEPOT) as FactoryBuilding
	if station != null:
		station.faction_id = FactionTypes.FactionId.IRONCLAD_SYNDICATE
		station.display_name = "Ironclad Logistics Station"
		station.train_spawned.connect(_on_train_spawned)
		showcase["rail_station"] = station
		rails.lay_track(rail_store, station)
		rails.lay_track(station, mid_store)
		station.sync_trains()
		station.upgrade_train_cars(true)
		station.upgrade_train_cars(true)     # showcase: 1 locomotive + 3 freight cars per bay train
		station.upgrade_train_bays(true)
	if rails.tracks.is_empty():
		rails.lay_track(rail_store, mid_store)
	showcase["rail"] = rails.tracks[0] if not rails.tracks.is_empty() else null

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
			showcase["airship_ridge"] = far_ex
	var sea_pos := P(18, -212)
	_add_node(ResourceNode.NodeKind.OFFSHORE_METAL_DEPOSIT, sea_pos, 1.5)
	var off_ex := create_building(B.MASS_EXTRACTOR, sea_pos) as MassExtractor
	if off_ex != null:
		off_ex.set_extractor_tier(2)
		showcase["offshore"] = off_ex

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
	var titan := spawn_titan(P(70, 85))     # parked well away from the base: it is a T5 showcase, not the main bot
	var inf := spawn_infantry(P(4, 26), 0)
	var tank := spawn_tank(P(12, 24), 0)
	spawn_tank(P(17, 27), 0)
	spawn_tank(P(22, 23), 0)
	showcase["infantry"] = inf
	showcase["tank"] = tank
	showcase["titan"] = titan       # 60 m T5 Experimental showcase - NOT the player's main bot

	# --- the player's Commander (1.5x tank = 6.75 m) + an Engineer at the starting base ---
	commander = spawn_commander(P(6, 16))
	showcase["commander"] = commander
	showcase["engineer"] = spawn_engineer(P(0, 20))
	# --- dedicated physical logistics units assigned to the depot / storage hub ---
	var home: BuildingBase = depot if depot != null else mid_store
	var carrier := LogisticsUnit.carrier_for_faction(player_faction)
	var carriers: Array = []
	if depot != null and depot.is_rail_station():
		# Ironclad: the home Logistics Station owns its bay trains (1 per bay) - never built as units
		depot.train_spawned.connect(_on_train_spawned)
		depot.sync_trains()
		for i in 3:
			depot.upgrade_train_bays(true)
		carriers = depot.active_trains.duplicate()
		for st in [rail_store, mid_store]:
			if not rails.has_track(depot, st):
				rails.lay_track(depot, st)
	else:
		for i in 4:   # 2 GENERAL + 2 dedicated METAL SUPPLY carriers
			var sp := LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY if i >= 2 else LogisticsUnit.LogisticsSpecialty.GENERAL
			carriers.append(spawn_logistics_unit(home, carrier, P(-56 + i * 3.0, -8), sp))
	showcase["logistics_units"] = carriers
	# storage depot starts stocked with refined metal / alloy so the first deliveries can roll
	mid_store.accept(ResourceTypes.Kind.REFINED_METAL, 160.0)
	mid_store.accept(ResourceTypes.Kind.ALLOY_COMPONENTS, 40.0)
	showcase["storage"] = mid_store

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
	b.projectiles = projectiles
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


func _register_unit(u: UnitBase) -> void:
	u.projectiles = projectiles
	units_root.add_child(u)
	manager.register_unit(u)
	u.died.connect(_on_unit_died)
	mobile_units.append(u)
	if u is ConstructorUnit and logistics != null:
		logistics.consumers_extra.append(u)
	_assign_id(u)
	_apply_strategic(u)


func _on_unit_died(unit: UnitBase) -> void:
	if is_instance_valid(unit):
		mobile_units.erase(unit)
		selection.erase(unit)
		if selected == unit:
			selected = null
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


func spawn_commander(pos: Vector3) -> CommanderUnit:
	var u := CommanderUnit.new()
	u.faction_id = player_faction
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_engineer(pos: Vector3) -> ConstructorUnit:
	var u := ConstructorUnit.new()
	u.faction_id = player_faction
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


## Physical logistics unit owned by `home` (driven by the LogisticsNetwork, not by player orders).
func spawn_logistics_unit(home: BuildingBase, carrier: int, pos: Vector3, specialty := 0) -> LogisticsUnit:
	var u := LogisticsUnit.new()
	u.setup_carrier(carrier)
	u.set_specialty(specialty)
	u.home = home
	u.faction_id = player_faction
	u.place_on_planet(planet, pos)
	u.projectiles = projectiles
	units_root.add_child(u)
	manager.register_unit(u)
	_assign_id(u)
	_apply_strategic(u)
	logistics.add_unit(u)
	return u


## A station-owned Ironclad bay train was spawned: register it like any other world unit.
func _on_train_spawned(t: LogisticsUnit, station: FactoryBuilding) -> void:
	t.projectiles = projectiles
	if t.planet == null:
		t.place_on_planet(planet, planet.point_from_offset(station.position, -8.0, 2.0))
	units_root.add_child(t)
	manager.register_unit(t)
	_assign_id(t)
	_apply_strategic(t)


func spawn_skirmish_targets() -> void:
	for i in 6:
		var t := spawn_tank(P(50 + (i % 3) * 4, -12 + i * 4.5), 1)
		t.move_target = planet.snap_to_surface(P(21, -6 + i * 2.5))
		t.move_speed = 9.0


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
			if FactoryBuilding.CARRIER_MODE.has(unit_id) and unit_id != "freight_train":
				spawn_logistics_unit(factory, [LogisticsUnit.Carrier.HAUL_TRUCK, LogisticsUnit.Carrier.CARGO_AIRSHIP,
						LogisticsUnit.Carrier.FREIGHT_TRAIN][FactoryBuilding.CARRIER_MODE[unit_id]], at)


## A faction-roster unit finished: spawn the matching unit class and configure it from its definition.
## Logistics carriers raise their route capacity instead of spawning a mobile unit.
func _on_roster_unit_built(def: Dictionary, factory: FactoryBuilding, at: Vector3) -> UnitBase:
	if def.unit_role == FactionTypes.UnitRole.LOGISTICS_CARRIER:
		if FactoryBuilding.is_train_def(def):
			return null       # Ironclad trains come from station bays only
		var sp := LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY if def.special_rules.get("logistics_specialty", "") == "metal_supply" else LogisticsUnit.LogisticsSpecialty.GENERAL
		var lu := spawn_logistics_unit(factory, LogisticsUnit.carrier_for_faction(int(def.faction_id)), at, sp)
		lu.capacity = maxf(lu.capacity, float(def.special_rules.get("carrier_capacity", 0.0)) * 4.0)
		return lu
		return null
	var u: UnitBase = null
	if def.unit_role == FactionTypes.UnitRole.ENGINEER and int(def.factory_role) != FactoryBuilding.FactoryRole.SHIPYARD \
			and int(def.factory_role) != FactoryBuilding.FactoryRole.AIRFIELD:
		u = ConstructorUnit.new()
	else:
		u = _unit_for_role(def, factory)
		if u == null:
			return null
	if u is NavalUnit:
		at = _nearest_water(factory.position, 60.0)
	var proto_scale := u.scale_meters
	u.apply_unit_def(def)
	u.faction_id = def.faction_id
	u.visual_scale = clampf(def.scale_m / maxf(proto_scale, 0.1), 0.3, 60.0) * u.visual_scale
	u.place_on_planet(planet, at)
	_register_unit(u)
	return u


func _unit_for_role(def: Dictionary, factory: FactoryBuilding) -> UnitBase:
	var u: UnitBase = null
	match int(def.factory_role):
		FactoryBuilding.FactoryRole.BARRACKS: u = InfantryBattalion.new()
		FactoryBuilding.FactoryRole.VEHICLE_FACTORY: u = SpiderBot.new() if def.can_climb_mountains else TankUnit.new()
		FactoryBuilding.FactoryRole.AIRFIELD: u = AirUnit.new()
		FactoryBuilding.FactoryRole.SHIPYARD:
			if _nearest_water(factory.position, 60.0) == Vector3.ZERO:
				return null
			u = NavalUnit.new()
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
	if not world_ready and cmd.get("type", "") != "faction":
		return
	match cmd.get("type", ""):
		"build":
			var site := create_building(int(cmd.building), cmd.pos, int(cmd.get("role", -1)))
			if site != null and bool(cmd.get("site", false)):
				site.begin_construction()
				var builders: Array = []
				for id in cmd.get("constructor_ids", []):
					var c: Node = entities.get(int(id))
					if c is ConstructorUnit and c.is_alive():
						builders.append(c)
				if builders.is_empty():
					var nc := nearest_idle_constructor(site.position)
					if nc != null:
						builders.append(nc)
				for c in builders:
					c.issue_order(UnitBase.Order.ASSIST, null, site, bool(cmd.get("queue", false)))
		"stance":
			for id in cmd.get("unit_ids", []):
				var su: Node = entities.get(int(id))
				if su is UnitBase and is_instance_valid(su):
					su.set_stance(int(cmd.stance))
		"rail":
			var a: Node = entities.get(int(cmd.from_id))
			var b: Node = entities.get(int(cmd.to_id))
			if a is BuildingBase and b is BuildingBase:
				rails.lay_track(a, b)
		"train_bay", "train_car":
			var st: Node = entities.get(int(cmd.id))
			if st is FactoryBuilding:
				if cmd.type == "train_bay":
					st.upgrade_train_bays()
				else:
					st.upgrade_train_cars()
		"planet":
			flow.regenerate_planet(int(cmd.seed), int(cmd.preset))
		"faction":
			player_faction = clampi(int(cmd.faction), 0, FactionDatabase.faction_count() - 1)
		"order":
			var u: Node = entities.get(int(cmd.unit_id))
			if u is UnitBase:
				u.issue_order(UnitBase.Order.MOVE, cmd.target)
		"unit_order":
			_apply_unit_order(cmd)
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

func _process(delta: float) -> void:
	if not world_ready:
		_update_backdrop(delta)
		return
	if planet != null:
		planet.set_placement_grid(placing_type >= 0 or rail_mode)
	var friendly_units := manager.hostiles_of(1)
	var hostile_units := manager.hostiles_of(0)
	for u in mobile_units.duplicate():
		if not is_instance_valid(u):
			mobile_units.erase(u)
			continue
		u.order_tick(delta, hostile_units if u.team == 0 else friendly_units)
	if not selection.is_empty():
		selection = selection.filter(func(n): return is_instance_valid(n) and n.is_alive())


# ---- input ------------------------------------------------------------------------

## True while a LineEdit / TextEdit has keyboard focus (hotkeys + WASD must not fire while typing).
func is_typing() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var f := vp.gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _unhandled_input(event: InputEvent) -> void:
	if not world_ready or (flow != null and flow.state != GameFlow.State.IN_GAME):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if is_typing():
			return
		match event.keycode:
			KEY_1: focus_preset(1)
			KEY_2: focus_preset(2)
			KEY_3: focus_preset(3)
			KEY_4: focus_preset(4)
			KEY_5: focus_preset(5)
			KEY_6: focus_preset(6)
			KEY_DELETE: delete_selected()
			KEY_A:
				if has_commandable_selection():
					arm_order("attack_move")
					camera.suppress_key(KEY_A)      # A arms Attack-Move instead of panning left
			KEY_P:
				if has_commandable_selection():
					arm_order("patrol")
			KEY_X: stop_selected()
			KEY_G:
				if has_commandable_selection():
					arm_order("assist")
			KEY_T: cycle_stance()
			KEY_F1: range_overlay.toggle("attack")
			KEY_F2: range_overlay.toggle("sensor")
			KEY_F3: range_overlay.toggle("shield")
			KEY_F4: range_overlay.toggle("all")
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_lmb_down = true
				dragging = false
				_drag_start = mb.position
				_drag_now = mb.position
				_pending_double = mb.double_click
			elif _lmb_down:
				_lmb_down = false
				if dragging:
					dragging = false
					box_select(drag_rect(), mb.shift_pressed)
				elif _pending_double:
					select_same_type(pick_entity(mb.position), mb.shift_pressed)
				else:
					_on_left_click(mb.position, mb.ctrl_pressed, mb.shift_pressed)
				_pending_double = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_rmb_down_pos = mb.position
			elif mb.position.distance_to(_rmb_down_pos) < DRAG_THRESHOLD:
				_on_right_click(mb.position, mb.shift_pressed)
	elif event is InputEventMouseMotion and _lmb_down:
		_drag_now = event.position
		if not dragging and _drag_now.distance_to(_drag_start) > DRAG_THRESHOLD \
				and placing_type < 0 and placing_unit == "" and not rail_mode and order_mode == "":
			dragging = true


func drag_rect() -> Rect2:
	return Rect2(_drag_start, Vector2.ZERO).expand(_drag_now).abs()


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
	order_mode = ""
	placing_type = -1
	placing_unit = ""
	rail_mode = false
	rail_source = null


func begin_placing(t: int, role := -1) -> void:
	cancel_tools()
	placing_type = t
	placing_role = role


func begin_placing_unit(id: String) -> void:
	cancel_tools()
	placing_unit = id


func begin_rail_mode() -> void:
	cancel_tools()
	rail_mode = true


func delete_selected() -> void:
	if selected is BuildingBase and is_instance_valid(selected):
		request_command({"type": "remove", "id": selected.get_meta("net_id")})
		selection.erase(selected)
		selected = null


func ground_point(screen: Vector2) -> Variant:
	var o := camera.project_ray_origin(screen)
	var d := camera.project_ray_normal(screen)
	return planet.ray_hit(o, d)


## Screen-space pick with a generous radius (>= PICK_MIN_PX) so 1.2 m infantry and 4.5 m tanks are
## easy to click at RTS zoom. Mobile units win ties against the structures they stand next to.
func pick_entity(screen: Vector2) -> Node:
	var best: Node = null
	var best_score := INF
	var cam_pos := camera.global_position
	var right := camera.global_transform.basis.x
	for u in get_tree().get_nodes_in_group("units"):
		if not (u is UnitBase) or u.planet != planet or not u.is_inside_tree() or not u.is_alive():
			continue
		var base: Vector3 = u.global_position
		var c: Vector3 = base + base.normalized() * (u.scale_meters * 0.4)
		if camera.is_position_behind(c) or not StrategicOverlay.facing_camera(cam_pos, base):
			continue
		var sp := camera.unproject_position(c)
		var r_world: float = maxf(u.scale_meters * 0.6, 1.0)
		if u is BuildingBase:
			r_world = maxf(r_world, u.footprint_radius)
		var r_px := maxf(sp.distance_to(camera.unproject_position(c + right * r_world)), PICK_MIN_PX)
		var d := sp.distance_to(screen)
		if d > r_px:
			continue
		var score := d / r_px + (0.35 if u is BuildingBase else 0.0)
		if score < best_score:
			best_score = score
			best = u
	return best


## Screen position of a unit (null when behind the camera or over the horizon).
func screen_pos_of(u: Node3D) -> Variant:
	var base := u.global_position
	if camera.is_position_behind(base) or not StrategicOverlay.facing_camera(camera.global_position, base):
		return null
	return camera.unproject_position(base)


# ---- selection ------------------------------------------------------------------------------

## Live selection (falls back to the single `selected` node, e.g. when set directly by tests / HUD).
func get_selection() -> Array:
	var out: Array = []
	for n in selection:
		if is_instance_valid(n) and n is UnitBase and n.is_alive():
			out.append(n)
	if out.is_empty() and selected != null and is_instance_valid(selected) and selected is UnitBase:
		out.append(selected)
	return out


func set_selection(nodes: Array) -> void:
	selection = []
	for n in nodes:
		if n is UnitBase and is_instance_valid(n) and not selection.has(n):
			selection.append(n)
	selected = selection[0] if not selection.is_empty() else null


## Friendly mobile units in the selection (the ones that take orders).
func commandable_units() -> Array:
	return get_selection().filter(func(u): return u.team == 0 and not u.is_structure() and u.is_commandable())


func selected_constructors() -> Array:
	return commandable_units().filter(func(u): return u is ConstructorUnit)


## Nearest friendly constructor (Commander / Engineer) that is not busy with an Assist job.
func nearest_idle_constructor(at: Vector3) -> ConstructorUnit:
	var best: ConstructorUnit = null
	var bd := INF
	for u in mobile_units:
		if u is ConstructorUnit and is_instance_valid(u) and u.is_alive() and u.team == 0 and u.order != UnitBase.Order.ASSIST:
			var d := planet.great_circle_distance(at, u.position)
			if d < bd:
				bd = d
				best = u
	return best


## Place a construction site (blueprint) and hand it to the selected / nearest constructor.
func place_construction(t: int, pos: Vector3, role := -1, queue := false) -> void:
	var ids: Array = []
	for c in selected_constructors():
		ids.append(int(c.get_meta("net_id")))
	request_command({"type": "build", "building": t, "pos": pos, "role": role, "site": true,
			"constructor_ids": ids, "queue": queue})


func set_stance_selected(s: int) -> void:
	var ids: Array = []
	for u in commandable_units():
		ids.append(int(u.get_meta("net_id")))
	if not ids.is_empty():
		request_command({"type": "stance", "unit_ids": ids, "stance": s})


func cycle_stance() -> void:
	var us := commandable_units()
	if not us.is_empty():
		set_stance_selected((us[0].stance + 1) % 3)


func has_commandable_selection() -> bool:
	return not commandable_units().is_empty()


## Box selection: friendly units whose screen position falls inside `rect`. Combat units win over
## structures when both are boxed. `additive` (Shift) adds to the current selection.
func box_select(rect: Rect2, additive := false) -> Array:
	var mobiles: Array = []
	var structs: Array = []
	for u in get_tree().get_nodes_in_group("units"):
		if not (u is UnitBase) or u.planet != planet or u.team != 0 or not u.is_alive() or not u.is_inside_tree():
			continue
		var sp: Variant = screen_pos_of(u)
		if sp == null or not rect.grow(2.0).has_point(sp) or not u.is_commandable():
			continue
		(structs if u.is_structure() else mobiles).append(u)
	var picked := mobiles if not mobiles.is_empty() else structs
	if additive:
		var merged := get_selection()
		for u in picked:
			if not merged.has(u):
				merged.append(u)
		picked = merged
	set_selection(picked)
	return picked


## Double-click: every on-screen friendly unit of the same type.
func select_same_type(u: Node, additive := false) -> Array:
	if not (u is UnitBase) or u.team != 0:
		_on_left_click(_drag_start, false, additive)
		return get_selection()
	var key := UnitCommands.type_key(u)
	var vp := get_viewport().get_visible_rect()
	var out: Array = get_selection() if additive else []
	for o in get_tree().get_nodes_in_group("units"):
		if o is UnitBase and o.planet == planet and o.team == 0 and o.is_alive() and o.is_inside_tree() and UnitCommands.type_key(o) == key:
			var sp: Variant = screen_pos_of(o)
			if sp != null and vp.has_point(sp) and not out.has(o):
				out.append(o)
	if not out.has(u):
		out.push_front(u)
	set_selection(out)
	return out


## Shift + click toggles a unit in / out of the selection.
func toggle_in_selection(u: Node) -> void:
	var cur := get_selection()
	if cur.has(u):
		cur.erase(u)
	else:
		cur.append(u)
	set_selection(cur)


# ---- orders ---------------------------------------------------------------------------------

func arm_order(mode: String) -> void:
	placing_type = -1
	placing_unit = ""
	rail_mode = false
	order_mode = mode


## Send an order for the commandable selection through the (host-authoritative) NetworkManager.
func issue_order(kind: int, point: Variant = null, target: Node = null, queue := false, units: Array = []) -> void:
	var us := units if not units.is_empty() else commandable_units()
	if us.is_empty():
		return
	var ids: Array = []
	for u in us:
		if u.has_meta("net_id"):
			ids.append(int(u.get_meta("net_id")))
	ids.sort()
	var cmd := {"type": "unit_order", "order": kind, "unit_ids": ids, "queue": queue}
	if point != null:
		cmd["target"] = point
	if target != null and target.has_meta("net_id"):
		cmd["target_id"] = int(target.get_meta("net_id"))
	last_order_cmd = cmd
	request_command(cmd)


## Smart right-click on a friendly: constructors assist sites / factories / damaged friendlies;
## combat units escort friendly units.
func smart_assist_applies(t: Node) -> bool:
	if not selected_constructors().is_empty():
		return t is BuildingBase and (t.is_under_construction or t is FactoryBuilding or t.hp < t.max_hp) \
				or (t is UnitBase and t.hp < t.max_hp)
	return t is ConstructorUnit         # combat units: right-click the Commander / Engineers to guard them


## Placement validity: buildable terrain and no overlap with existing footprints.
func can_place(t: int, pos: Vector3) -> bool:
	if planet == null or not planet.can_build_at(pos, t == B.MASS_EXTRACTOR):
		return false
	var r := PlacementGhost.footprint_of(t)
	for b in manager.buildings:
		if is_instance_valid(b) and planet.great_circle_distance(pos, b.position) < r + b.footprint_radius * 0.9:
			return false
	return true


func stop_selected() -> void:
	order_mode = ""
	issue_order(UnitBase.Order.NONE)


## Host + clients: apply a unit_order deterministically (same formation slots on every peer).
func _apply_unit_order(cmd: Dictionary) -> void:
	var us: Array = []
	for id in cmd.get("unit_ids", []):
		var n: Node = entities.get(int(id))
		if n is UnitBase and is_instance_valid(n) and n.is_alive() and not n.is_structure():
			us.append(n)
	if us.is_empty():
		return
	var kind := int(cmd.get("order", UnitBase.Order.MOVE))
	var queue := bool(cmd.get("queue", false))
	match kind:
		UnitBase.Order.NONE:
			for u in us:
				u.stop_orders()
		UnitBase.Order.ASSIST:
			var at: Node = entities.get(int(cmd.get("target_id", -1)))
			if at is UnitBase and is_instance_valid(at) and at.is_alive() and at.team == 0:
				for u in us:
					if u != at:
						u.issue_order(UnitBase.Order.ASSIST, null, at, queue)
		UnitBase.Order.ATTACK:
			var t: Node = entities.get(int(cmd.get("target_id", -1)))
			if t is UnitBase and is_instance_valid(t) and t.is_alive():
				for u in us:
					u.issue_order(UnitBase.Order.ATTACK, null, t, queue)
		_:
			if not cmd.has("target"):
				return
			var slots := UnitCommands.formation_slots(planet, cmd.target, UnitCommands.centroid(us), us.size(),
					UnitCommands.spacing_for(us))
			var assigned := UnitCommands.assign_slots(us, slots)
			for u in us:
				u.issue_order(kind, assigned[u], null, queue)


func _on_right_click(screen: Vector2, shift := false) -> void:
	if placing_type >= 0 or placing_unit != "" or rail_mode or order_mode != "":
		cancel_tools()
		return
	if not has_commandable_selection():
		return
	var picked := pick_entity(screen)
	if picked is UnitBase and picked.team != 0:
		issue_order(UnitBase.Order.ATTACK, null, picked, shift)
		return
	if picked is UnitBase and picked.team == 0 and not get_selection().has(picked) and smart_assist_applies(picked):
		issue_order(UnitBase.Order.ASSIST, null, picked, shift)
		return
	var hit: Variant = ground_point(screen)
	if hit != null:
		issue_order(UnitBase.Order.MOVE, hit, null, shift)


func _on_left_click(screen: Vector2, ctrl: bool, shift := false) -> void:
	if placing_unit != "":
		var uhit: Variant = ground_point(screen)
		if uhit != null:
			request_command({"type": "spawn", "unit": placing_unit, "pos": uhit})
		return
	if placing_type >= 0:
		var hit: Variant = ground_point(screen)
		if hit != null:
			if can_place(placing_type, hit):
				place_construction(placing_type, hit, placing_role, shift)
				if not shift:
					cancel_tools()
		return
	var picked := pick_entity(screen)
	if rail_mode:
		if picked is BuildingBase:
			if rail_source == null:
				rail_source = picked
			elif picked != rail_source:
				request_command({"type": "rail", "from_id": rail_source.get_meta("net_id"),
						"to_id": picked.get_meta("net_id"), "kind": -1})
				rail_source = null
				rail_mode = false
		return
	if order_mode == "assist":
		if picked is UnitBase and picked.team == 0:
			issue_order(UnitBase.Order.ASSIST, null, picked, shift)
		if not shift:
			order_mode = ""
		return
	if order_mode != "":
		var kind := UnitBase.Order.ATTACK_MOVE if order_mode == "attack_move" else UnitBase.Order.PATROL
		if kind == UnitBase.Order.ATTACK_MOVE and picked is UnitBase and picked.team != 0:
			issue_order(UnitBase.Order.ATTACK, null, picked, shift)
		else:
			var ghit: Variant = ground_point(screen)
			if ghit != null:
				issue_order(kind, ghit, null, shift)
		if not shift:
			order_mode = ""
		return
	if ctrl and has_commandable_selection():
		var hit2: Variant = ground_point(screen)
		if hit2 != null:
			issue_order(UnitBase.Order.MOVE, hit2, null, shift)
		return
	if shift and picked is UnitBase and picked.team == 0:
		toggle_in_selection(picked)
		return
	set_selection([picked] if picked != null else [])


# ---- planet seed / climate / weather -------------------------------------------------------------

## Rebuild the planet for a new seed / preset (sent as a host-authoritative "planet" command so
## every peer regenerates the identical world) and re-seat every entity on the new terrain.
func regenerate_planet(new_seed: int, new_preset: int) -> void:
	regen_begin(new_seed, new_preset)
	regen_terrain()
	regen_environment()
	regen_reseat()


func regen_begin(new_seed: int, new_preset: int) -> void:
	planet_seed = new_seed
	planet_preset = new_preset
	if network != null:
		network.planet_seed = new_seed
		network.planet_preset = new_preset


func regen_terrain() -> void:
	planet.regenerate(planet_seed, planet_preset)
	if strategic_mode:
		planet.set_strategic(true)


## Resource deposits sit on the new surface and the weather follows the new climate preset.
func regen_environment() -> void:
	for n in manager.resource_nodes:
		if is_instance_valid(n):
			n.position = planet.snap_to_surface(n.position)
	weather.auto_mode = true
	weather.apply_preset_default()


## Units, logistics links and adjacency bonuses are re-seated onto the new terrain.
func regen_reseat() -> void:
	for u in get_tree().get_nodes_in_group("units"):
		if u is UnitBase and u.planet == planet:
			u.position = planet.snap_to_surface(u.position, u.surface_offset())
			u.orient_up()
	if roads != null:
		roads.reseat()
	if rails != null:
		rails.rebuild_visuals()
	adjacency.recalculate()


func set_player_faction(id: int) -> void:
	request_command({"type": "faction", "faction": id})


func request_planet(new_seed: int, new_preset: int) -> void:
	request_command({"type": "planet", "seed": new_seed, "preset": new_preset})
