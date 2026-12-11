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
var link_mode := false
var link_source: BuildingBase = null
var showcase := {}                     ## name -> Node (infantry, tank, titan, factory ...)
var mobile_units: Array[UnitBase] = []
var _marker: MeshInstance3D


func _ready() -> void:
	base_dir = BASE_DIR.normalized()
	_build_environment()
	planet = Planet.new()
	planet.name = "Planet"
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
	add_child(network)
	network.command_applied.connect(_on_command_applied)
	camera = OrbitalCamera.new()
	camera.name = "Camera"
	add_child(camera)
	camera.current = true
	camera.setup(planet, base_dir, 160.0)
	populate_world()
	swarm = DroneSwarm.new()
	swarm.name = "DroneSwarm"
	add_child(swarm)
	swarm.setup(planet, manager.scheduler, 1024, base_dir)
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	add_child(sun)


func P(east: float, north: float, origin := Vector3.ZERO) -> Vector3:
	return planet.point_from_offset(base_dir if origin == Vector3.ZERO else origin, east, north)


# ---- world population --------------------------------------------------------------

func populate_world() -> void:
	# --- automated resource cluster ---
	var ex_pos := P(-60, 0)
	for off in [Vector2(0, 0), Vector2(-12, 14), Vector2(12, -16)]:
		var n := ResourceNode.create(planet, ResourceNode.NodeKind.MASS_DEPOSIT, P(off.x, off.y, ex_pos), 1.5 if off == Vector2.ZERO else 1.0)
		units_root.add_child(n)
		manager.register_resource_node(n)
	var vent := ResourceNode.create(planet, ResourceNode.NodeKind.ENERGY_VENT, P(-12, -14), 1.5)
	units_root.add_child(vent)
	manager.register_resource_node(vent)

	var extractor := create_building(B.MASS_EXTRACTOR, ex_pos)
	var stores: Array[BuildingBase] = []
	for off in [Vector2(8.5, 0), Vector2(-8.5, 0), Vector2(0, 8.5), Vector2(0, -8.5)]:
		stores.append(create_building(B.MASS_STORAGE, P(off.x, off.y, ex_pos)))
	var smelter := create_building(B.PROCESSOR, P(-35, 0))
	var mid_store := create_building(B.MASS_STORAGE, P(-24, 0))
	var factory := create_building(B.FACTORY, P(-12, 0)) as FactoryBuilding
	factory.auto_build = true
	for p in [Vector2(-35, 12), Vector2(-35, -12), Vector2(-12, 14), Vector2(-12, -14)]:
		create_building(B.POWER_GENERATOR, P(p.x, p.y))
	for s in stores:
		create_link(s, smelter, ResourceTypes.Kind.RAW_ORE)
	create_link(smelter, mid_store, -1)
	create_link(mid_store, factory, -1)
	# seed a little ore so the chain visibly starts moving immediately
	stores[0].accept(ResourceTypes.Kind.RAW_ORE, 60.0)
	showcase["extractor"] = extractor
	showcase["factory"] = factory
	showcase["smelter"] = smelter

	# --- fortified defensive line (east of base) ---
	for z in [-36, -24, -12, 0, 12, 24, 36]:
		create_building(B.WALL, P(46, z))
	for z in [-16, 0, 16]:
		create_building(B.POINT_DEFENSE, P(38, z))
	create_building(B.SHIELD_GENERATOR, P(30, 0))
	for z in [-10, 10]:
		create_building(B.POWER_GENERATOR, P(30, z))

	# --- scale showcase ---
	var inf := spawn_infantry(P(-10, 40), 0)
	var tank := spawn_tank(P(6, 40), 0)
	spawn_tank(P(14, 46), 0)
	spawn_tank(P(22, 40), 0)
	var titan := spawn_titan(P(20, 105))
	showcase["infantry"] = inf
	showcase["tank"] = tank
	showcase["titan"] = titan
	adjacency.recalculate()


func _assign_id(n: Node) -> int:
	var id := _next_id
	_next_id += 1
	entities[id] = n
	n.set_meta("net_id", id)
	return id


func create_building(t: int, pos: Vector3) -> BuildingBase:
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
		_: return null
	b.place_on_planet(planet, pos)
	structures.add_child(b)
	manager.register_building(b)
	if b is MassExtractor:
		b.bind_nearest_deposit(manager.resource_nodes)
	if b is PowerGenerator:
		b.bind_nearest_vent(manager.resource_nodes)
	if b is FactoryBuilding:
		b.unit_built.connect(_on_unit_built)
	adjacency.register(b)
	_assign_id(b)
	return b


func create_link(a: BuildingBase, b: BuildingBase, kind := -1) -> LogisticsLink:
	var l := LogisticsLink.create(planet, a, b, kind)
	structures.add_child(l)
	manager.register_link(l)
	_assign_id(l)
	return l


func _register_unit(u: UnitBase) -> void:
	units_root.add_child(u)
	manager.register_unit(u)
	u.died.connect(_on_unit_died)
	mobile_units.append(u)
	_assign_id(u)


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


func spawn_titan(pos: Vector3) -> MountainExperimental:
	var u := MountainExperimental.new()
	u.place_on_planet(planet, pos)
	_register_unit(u)
	return u


func spawn_skirmish_targets() -> void:
	for i in 6:
		var t := spawn_tank(P(95 + (i % 3) * 8, -24 + i * 9), 1)
		t.move_target = planet.snap_to_surface(P(40, -12 + i * 5))
		t.move_speed = 9.0


func _on_unit_built(_unit_id: String, factory: FactoryBuilding) -> void:
	var t := spawn_tank(planet.point_from_offset(factory.position, 14.0, -18.0 + randf() * 8.0), 0)
	t.display_name = "Factory Tank"


# ---- commands (host-authoritative) --------------------------------------------------

func request_command(cmd: Dictionary) -> void:
	network.send_command(cmd)


func _on_command_applied(cmd: Dictionary, _sender: int) -> void:
	match cmd.get("type", ""):
		"build":
			create_building(int(cmd.building), cmd.pos)
		"link":
			var a: Node = entities.get(int(cmd.from_id))
			var b: Node = entities.get(int(cmd.to_id))
			if a is BuildingBase and b is BuildingBase:
				create_link(a, b, int(cmd.get("kind", -1)))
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
		_marker.visible = true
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
		if u is TankUnit:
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
			KEY_ESCAPE: cancel_tools()
			KEY_DELETE: delete_selected()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_left_click(event.position, event.ctrl_pressed)


func focus_preset(n: int) -> void:
	var dir := base_dir
	var zoom := 160.0
	match n:
		1: dir = showcase["infantry"].position.normalized(); zoom = 14.0
		2: dir = showcase["tank"].position.normalized(); zoom = 26.0
		3: dir = P(-30, 0).normalized(); zoom = 130.0
		4: dir = showcase["titan"].position.normalized(); zoom = 280.0
		5: dir = base_dir; zoom = OrbitalCamera.MAX_ZOOM
	camera.focus_on(dir, zoom)


func cancel_tools() -> void:
	placing_type = -1
	link_mode = false
	link_source = null


func begin_placing(t: int) -> void:
	cancel_tools()
	placing_type = t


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
	if placing_type >= 0:
		var hit: Variant = ground_point(screen)
		if hit != null:
			request_command({"type": "build", "building": placing_type, "pos": hit})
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
