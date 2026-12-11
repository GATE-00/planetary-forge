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
var placing_unit := ""                 ## "tank" / "infantry" / "titan" while placing a unit
var strategic_mode := false
var overlay: StrategicOverlay
var crt_rect: ColorRect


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
	camera.setup(planet, base_dir, 150.0)
	populate_world()
	swarm = DroneSwarm.new()
	swarm.name = "DroneSwarm"
	add_child(swarm)
	swarm.setup(planet, manager.scheduler, 1024, base_dir)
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
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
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
	if planet.atmosphere != null:
		planet.atmosphere.visible = not on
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
	# --- automated resource cluster ---
	var ex_pos := P(-60 * LAYOUT, 0)
	for off in [Vector2(0, 0), Vector2(-12, 14), Vector2(12, -16)]:
		var n := ResourceNode.create(planet, ResourceNode.NodeKind.MASS_DEPOSIT, P(off.x * LAYOUT, off.y * LAYOUT, ex_pos), 1.5 if off == Vector2.ZERO else 1.0)
		units_root.add_child(n)
		manager.register_resource_node(n)
	var vent := ResourceNode.create(planet, ResourceNode.NodeKind.ENERGY_VENT, P(-12 * LAYOUT, -14 * LAYOUT), 1.5)
	units_root.add_child(vent)
	manager.register_resource_node(vent)

	var extractor := create_building(B.MASS_EXTRACTOR, ex_pos)
	var stores: Array[BuildingBase] = []
	for off in [Vector2(8.5, 0), Vector2(-8.5, 0), Vector2(0, 8.5), Vector2(0, -8.5)]:
		stores.append(create_building(B.MASS_STORAGE, P(off.x * LAYOUT, off.y * LAYOUT, ex_pos)))
	var smelter := create_building(B.PROCESSOR, P(-35 * LAYOUT, 0))
	var mid_store := create_building(B.MASS_STORAGE, P(-24 * LAYOUT, 0))
	var factory := create_building(B.FACTORY, P(-12 * LAYOUT, 0)) as FactoryBuilding
	factory.auto_build = true
	for p in [Vector2(-35, 12), Vector2(-35, -12), Vector2(-12, 14), Vector2(-12, -14)]:
		create_building(B.POWER_GENERATOR, P(p.x * LAYOUT, p.y * LAYOUT))
	for s in stores:
		create_link(s, smelter, ResourceTypes.Kind.RAW_ORE)
	create_link(smelter, mid_store, -1)
	create_link(mid_store, factory, -1)
	# seed a little ore so the chain visibly starts moving immediately
	stores[0].accept(ResourceTypes.Kind.RAW_ORE, 60.0)
	showcase["extractor"] = extractor
	showcase["factory"] = factory
	showcase["smelter"] = smelter

	# --- fortified defensive line (east of base), packed tight ---
	for z in [-24, -18, -12, -6, 0, 6, 12, 18, 24]:
		create_building(B.WALL, P(24, z * 0.5))
	for z in [-8, 0, 8]:
		create_building(B.POINT_DEFENSE, P(19.5, z))
	create_building(B.SHIELD_GENERATOR, P(15.5, 0))
	for z in [-5, 5]:
		create_building(B.POWER_GENERATOR, P(15.5, z))

	# --- scale showcase ---
	var titan := spawn_titan(P(10, 58))
	# scale showcase at the Titan's feet: battalion + tank squad in front of the colossus
	var inf := spawn_infantry(P(4, 24), 0)
	var tank := spawn_tank(P(12, 22), 0)
	spawn_tank(P(17, 25), 0)
	spawn_tank(P(22, 21), 0)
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
	_apply_strategic(b)
	return b


func create_link(a: BuildingBase, b: BuildingBase, kind := -1) -> LogisticsLink:
	var l := LogisticsLink.create(planet, a, b, kind)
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


func _on_unit_built(_unit_id: String, factory: FactoryBuilding) -> void:
	var t := spawn_tank(planet.point_from_offset(factory.position, 7.0, -9.0 + randf() * 4.0), 0)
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
		"spawn":
			match str(cmd.get("unit", "")):
				"tank": spawn_tank(cmd.pos, 0)
				"infantry": spawn_infantry(cmd.pos, 0)
				"titan": spawn_titan(cmd.pos)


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
	camera.pitch = pitch
	camera.yaw = yaw
	camera.focus_on(dir, zoom, height)


func cancel_tools() -> void:
	placing_type = -1
	placing_unit = ""
	link_mode = false
	link_source = null


func begin_placing(t: int) -> void:
	cancel_tools()
	placing_type = t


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
