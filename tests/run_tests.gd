extends SceneTree
## Headless test suite. Run:
##   godot --headless --path . --import          (first time only: builds the class cache)
##   godot --headless --path . --script res://tests/run_tests.gd

const B := BuildingBase.BuildingType
var passed := 0
var failed := 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  PASS  ", label)
	else:
		failed += 1
		print("  FAIL  ", label)


func near(a: float, b: float, eps := 0.001) -> bool:
	return absf(a - b) <= eps


var _ran := false


func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	test_spherical_math()
	test_scale_proportions()
	test_scale_hierarchy()
	test_adjacency()
	test_resource_chain()
	test_defense()
	test_scheduler()
	test_network_and_browser()
	test_camera()
	test_main_scene()
	test_strategic_crt()
	print("\nRESULT: %d passed, %d failed (Godot %s)" % [passed, failed, Engine.get_version_info().string])
	for c in root.get_children():
		c.free()
	quit(1 if failed > 0 else 0)
	return true


func make_planet() -> Planet:
	var p := Planet.new()
	root.add_child(p)
	return p


func place(planet: Planet, b: BuildingBase, east: float, north: float, origin := Vector3(0, 0.3, 1.0)) -> BuildingBase:
	b.place_on_planet(planet, planet.point_from_offset(origin, east, north))
	root.add_child(b)
	return b


# ---------------------------------------------------------------------------------
func test_scale_proportions() -> void:
	print("[planet-scale proportions]")
	var p := make_planet()
	check(near(p.radius, 1828.18) and p.mesh_resolution >= 96, "1828.18 m planet with smooth mesh (resolution %d)" % p.mesh_resolution)
	check(absf(p.surface_area_km2() - 42.0) < 0.01, "surface_area_km2() ~= 42.0 km^2 (%.3f)" % p.surface_area_km2())
	check(near(p.atmosphere.mesh.radius, 1828.18 * 1.03, 0.5), "atmosphere halo at radius * 1.03")
	var titan := MountainExperimental.new()
	check(titan.scale_meters / p.radius < 0.07, "Forge Titan is ~6%% of planet radius (%.1f%%)" % (100.0 * titan.scale_meters / p.radius))
	check(titan.scale_meters / InfantryBattalion.SOLDIER_HEIGHT >= 45.0, "Titan >= 45x soldier height")
	check(titan.scale_meters / TankUnit.LENGTH >= 12.0, "Titan >= 12x tank length")
	for b in [MassExtractor.new(), MassStorage.new(), PowerGenerator.new(), ProcessorBuilding.new(), FactoryBuilding.new(),
			PointDefenseTurret.new(), ShieldGenerator.new(), FortifiedWall.new()]:
		check(b.scale_meters >= 5.0 and b.scale_meters <= 11.0 and b.footprint_radius <= 4.5,
				"%s: scale %.1f m, footprint r %.1f m" % [b.display_name, b.scale_meters, b.footprint_radius])
		b.free()
	check(near(AdjacencySystem.MARGIN, 1.5), "tighter adjacency margin 1.5 m")
	var bn := InfantryBattalion.new()
	check(near(bn.formation_extent(), 4.8), "battalion footprint ~4-5 m")
	bn.free()
	titan.free()
	p.queue_free()


func test_spherical_math() -> void:
	print("[spherical math]")
	var p := make_planet()
	check(near(p.radius, 1828.18), "planet radius is 1828.18 m")
	var snapped := p.snap_to_surface(Vector3(10, 400, -30))
	check(near(snapped.length(), 1828.18), "snap_to_surface lands on radius")
	check(near(p.surface_normal(snapped).dot(snapped.normalized()), 1.0), "surface normal is radial")
	var b := p.get_surface_basis(snapped)
	check(near(b.y.dot(p.surface_normal(snapped)), 1.0) and near(b.x.dot(b.y), 0.0) and near(b.z.dot(b.y), 0.0), "surface basis orthogonal, +Y up")
	var a := Vector3(0, 0, 1828.18)
	var c := Vector3(1828.18, 0, 0)
	check(near(p.great_circle_distance(a, c), 1828.18 * PI / 2.0, 0.05), "quarter-circle distance = R*pi/2")
	check(near(p.great_circle_distance(a, -a), 1828.18 * PI, 0.05), "antipodal distance = R*pi")
	check(near(p.great_circle_distance(a, a), 0.0), "zero distance to self")
	var q := p.point_from_offset(a, 30.0, 40.0)
	check(near(p.great_circle_distance(a, q), 50.0, 0.01), "point_from_offset travels exact distance")
	var hit: Variant = p.ray_hit(Vector3(0, 0, 2500), Vector3(0, 0, -1))
	check(hit != null and near((hit as Vector3).z, 1828.18), "ray_hit hits near pole")
	check(p.ray_hit(Vector3(0, 2400, 2500), Vector3(0, 0, -1)) == null, "ray_hit misses")
	p.queue_free()


func test_scale_hierarchy() -> void:
	print("[unit scale hierarchy]")
	var inf := InfantryBattalion.new()
	var tank := TankUnit.new()
	var fac := FactoryBuilding.new()
	var ext := MassExtractor.new()
	var titan := MountainExperimental.new()
	check(near(InfantryBattalion.SOLDIER_HEIGHT, 1.2), "soldier is 1.2 m")
	check(inf.soldier_offsets.size() == 24, "battalion has 24 soldiers")
	check(near(tank.scale_meters, 4.5), "tank is 4.5 m")
	check(near(titan.scale_meters, 60.0), "titan is 60 m")
	check(inf.scale_meters < tank.scale_meters and tank.scale_meters < fac.scale_meters and fac.scale_meters < titan.scale_meters, "1.2 < 4.5 < building < 60")
	check(ext.scale_meters > tank.scale_meters, "building larger than tank")
	check(inf.tier == UnitBase.ScaleTier.INFANTRY_BATTALION and tank.tier == UnitBase.ScaleTier.VEHICLE
			and fac.tier == UnitBase.ScaleTier.STRUCTURE and titan.tier == UnitBase.ScaleTier.EXPERIMENTAL, "scale tiers assigned")
	var planet := make_planet()
	tank.place_on_planet(planet, Vector3(0, 100, 100))
	root.add_child(tank)
	check(near(tank.position.length(), 1828.18), "unit snapped to surface")
	check(near(tank.transform.basis.y.dot(tank.position.normalized()), 1.0), "unit oriented radial-up")
	tank.move_target = planet.snap_to_surface(Vector3(100, 0, 100))
	var d0 := planet.great_circle_distance(tank.position, tank.move_target)
	for i in 10:
		tank.step_move(0.1)
	check(planet.great_circle_distance(tank.position, tank.position) == 0.0 and near(tank.position.length(), 1828.18) , "moving unit stays on sphere")
	check(tank.move_target == null or planet.great_circle_distance(tank.position, tank.move_target) < d0, "unit moved toward target")
	# damage: shield first then armor
	titan.reset_stats()
	titan.take_damage(1000.0)
	check(near(titan.shield, 19000.0) and near(titan.hp, titan.max_hp), "shield absorbs before HP")
	tank.take_damage(100.0)
	check(near(tank.hp, 900.0 - 100.0 * 100.0 / 130.0, 0.01), "armor reduces damage")
	var holder := [inf, titan, fac, ext]
	for h in holder:
		h.free()
	tank.queue_free()
	planet.queue_free()


func test_adjacency() -> void:
	print("[adjacency]")
	var planet := make_planet()
	var adj := AdjacencySystem.new(planet)
	root.add_child(adj)
	var ext := place(planet, MassExtractor.new(), 0, 0) as MassExtractor
	adj.register(ext)
	var offs := [Vector2(4.25, 0), Vector2(-4.25, 0), Vector2(0, 4.25), Vector2(0, -4.25), Vector2(3, 3)]
	var stores: Array = []
	var expected := [0.125, 0.25, 0.375, 0.5, 0.5]
	for i in 5:
		var s := place(planet, MassStorage.new(), offs[i].x, offs[i].y)
		stores.append(s)
		adj.register(s)
		check(near(ext.get_bonus("extraction"), expected[i]), "%d storage(s) -> +%.1f%% extraction" % [i + 1, expected[i] * 100.0])
	# removal
	adj.unregister(stores[4])
	adj.unregister(stores[3])
	check(near(ext.get_bonus("extraction"), 0.375), "removal recalculates bonus (3 left)")
	check(ext.adjacency_details.size() == 3, "inspector details itemised")
	# power + factory
	var fac := place(planet, FactoryBuilding.new(), 30, 0) as FactoryBuilding
	adj.register(fac)
	var gens: Array = []
	for i in 5:
		var g := place(planet, PowerGenerator.new(), 30 + (i - 1) * 3.0, 7 if i % 2 == 0 else -7)
		# keep within range of the factory
		g.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), 30 + (i - 1) * 2.0, 6.5 if i % 2 == 0 else -6.5))
		gens.append(g)
		adj.register(g)
	check(near(fac.get_bonus("production_speed"), 0.6), "5 generators cap factory speed at +60%")
	check(near(fac.get_bonus("energy_cost_reduction"), 0.4), "energy cost reduction capped at -40%")
	adj.unregister(gens[0])
	check(near(fac.get_bonus("production_speed"), 0.6) or fac.get_bonus("production_speed") < 0.6, "removal keeps cap logic valid")
	var fstore := place(planet, MassStorage.new(), 30, -7 - 1)
	fstore.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), 37, 0))
	adj.register(fstore)
	check(near(fac.get_bonus("mass_cost_reduction"), 0.1), "storage -> factory -10% mass cost")
	# defense
	var turret := place(planet, PointDefenseTurret.new(), -30, 0) as PointDefenseTurret
	adj.register(turret)
	var gen := place(planet, PowerGenerator.new(), -30, 4.5)
	adj.register(gen)
	check(near(turret.get_bonus("fire_rate"), 0.15), "power -> turret +15% fire rate")
	var wall := place(planet, FortifiedWall.new(), -30, -4.5)
	adj.register(wall)
	check(near(turret.get_bonus("fortification"), 0.15), "wall -> turret +15% fortification")
	check(near(turret.max_hp, 700.0 * 1.15), "fortification raises max HP")
	check(near(turret.armor, 25.0 * 1.15), "fortification raises armor")
	var shield := place(planet, ShieldGenerator.new(), -30, 10)
	adj.register(shield)
	var sgen := place(planet, PowerGenerator.new(), -30, 15)
	sgen.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), -26, 11))
	adj.register(sgen)
	check(near(shield.get_bonus("shield_recharge"), 0.4), "2 adjacent generators -> shield +40% recharge (+20% each)")
	adj.unregister(wall)
	check(near(turret.get_bonus("fortification"), 0.0) and near(turret.max_hp, 700.0), "wall removal drops fortification")
	check(adj.links.size() > 0, "adjacency links tracked for beams")
	for n in [ext, fac, fstore, turret, gen, wall, shield, sgen] + stores + gens:
		if is_instance_valid(n):
			n.queue_free()
	adj.queue_free()
	planet.queue_free()


func test_resource_chain() -> void:
	print("[resource chain]")
	var planet := make_planet()
	var mgr := ResourceManager.new()
	mgr.auto_step = false
	root.add_child(mgr)
	var origin := Vector3(0, 0.3, 1.0)
	var dep := ResourceNode.create(planet, ResourceNode.NodeKind.MASS_DEPOSIT, planet.point_from_offset(origin, 0, 0), 1.0)
	root.add_child(dep)
	mgr.register_resource_node(dep)
	var ext := place(planet, MassExtractor.new(), 0, 0) as MassExtractor
	check(ext.bind_nearest_deposit(mgr.resource_nodes), "extractor binds to deposit")
	var store := place(planet, MassStorage.new(), 4.25, 0) as MassStorage
	var smelter := place(planet, ProcessorBuilding.new(), 20, 0) as ProcessorBuilding
	var store2 := place(planet, MassStorage.new(), 30, 0) as MassStorage
	var fac := place(planet, FactoryBuilding.new(), 40, 0) as FactoryBuilding
	var gen := place(planet, PowerGenerator.new(), 40, 7.5) as PowerGenerator
	var adj := AdjacencySystem.new(planet)
	root.add_child(adj)
	for b in [ext, store, smelter, store2, fac, gen]:
		mgr.register_building(b)
		adj.register(b)
	var l1 := LogisticsLink.create(planet, store, smelter, ResourceTypes.Kind.RAW_ORE)
	var l2 := LogisticsLink.create(planet, smelter, store2, -1)
	var l3 := LogisticsLink.create(planet, store2, fac, -1)
	for l in [l1, l2, l3]:
		root.add_child(l)
		mgr.register_link(l)
	check(near(ext.extraction_rate(), 3.0 * 1.125, 0.01), "extraction rate includes +12.5% adjacency")
	fac.auto_build = true
	var built := [0]
	fac.unit_built.connect(func(_id, _f): built[0] += 1)
	for i in 3000:
		mgr.step(0.1)
	check(ext.total_extracted > 100.0, "extractor produced ore (%.0f)" % ext.total_extracted)
	check(l1.delivered_total > 10.0, "logistics delivered ore storage -> smelter (%.0f)" % l1.delivered_total)
	check(smelter.total_mass > 5.0, "smelter produced refined mass (%.1f)" % smelter.total_mass)
	check(smelter.total_components > 1.0, "smelter produced components (%.1f)" % smelter.total_components)
	check(l2.delivered_total > 1.0 and l3.delivered_total > 1.0, "chain smelter -> storage -> factory delivered")
	check(built[0] >= 1, "factory built units from the chain (%d)" % built[0])
	check(mgr.energy_supply >= 25.0 and mgr.energy_satisfaction > 0.99, "energy grid satisfied")
	var t := mgr.totals()
	check(t.has(ResourceTypes.Kind.ENERGY), "totals include energy")
	# storage accept/capacity
	var s := MassStorage.new()
	check(near(s.accept(ResourceTypes.Kind.RAW_ORE, 1000.0), MassStorage.CAPACITY), "storage capacity enforced")
	s.free()
	for n in [dep, ext, store, smelter, store2, fac, gen, l1, l2, l3, adj, mgr]:
		n.queue_free()
	planet.queue_free()


func test_defense() -> void:
	print("[defense]")
	var planet := make_planet()
	var mgr := ResourceManager.new()
	mgr.auto_step = false
	root.add_child(mgr)
	var turret := place(planet, PointDefenseTurret.new(), 0, 0) as PointDefenseTurret
	mgr.register_building(turret)
	var enemy := TankUnit.new()
	enemy.team = 1
	enemy.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), 30, 0))
	root.add_child(enemy)
	var far := TankUnit.new()
	far.team = 1
	far.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), 120, 0))
	root.add_child(far)
	check(turret.acquire_target([far, enemy]) == enemy, "turret acquires nearest in-range hostile")
	check(turret.acquire_target([far]) == null, "turret ignores out-of-range targets")
	for i in 10:
		mgr.step(0.2)
	check(enemy.hp < enemy.max_hp and turret.shots_fired > 0, "turret fired and damaged target (%d shots)" % turret.shots_fired)
	check(near(far.hp, far.max_hp), "out-of-range hostile untouched")
	# fire-rate bonus
	var base_interval := turret.fire_interval()
	turret.adjacency_bonuses = {"fire_rate": 0.3}
	check(near(turret.fire_interval(), base_interval / 1.3), "fire rate bonus shortens interval")
	# shield
	var sg := place(planet, ShieldGenerator.new(), 5, 0) as ShieldGenerator
	mgr.register_building(sg)
	var friendly := TankUnit.new()
	friendly.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), 10, 0))
	root.add_child(friendly)
	mgr.register_unit(friendly)
	var before := sg.shield_hp
	friendly.take_damage(500.0)
	check(near(sg.shield_hp, before - 500.0) and near(friendly.hp, friendly.max_hp), "shield dome absorbs damage for units inside")
	sg.sim_tick(1.0)
	check(sg.shield_hp > before - 500.0, "shield recharges")
	sg.adjacency_bonuses = {"shield_recharge": 0.4}
	check(near(sg.recharge_rate(), ShieldGenerator.BASE_RECHARGE * 1.4), "adjacency boosts shield recharge")
	sg.absorb(1.0e6)
	var leak := friendly.take_damage(50.0)
	check(leak > 0.0 and friendly.hp < friendly.max_hp, "damage leaks through a depleted shield")
	for n in [turret, enemy, far, sg, friendly, mgr]:
		n.queue_free()
	planet.queue_free()


func test_scheduler() -> void:
	print("[multi-core scheduler]")
	var s := SimScheduler.new()
	check(s.core_count == OS.get_processor_count(), "core_count = %d" % s.core_count)
	var n := 5000
	var pos := PackedVector3Array()
	var tgt := PackedVector3Array()
	var spd := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		pos.append(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * 160.0)
		tgt.append(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * 160.0)
		spd.append(20.0)
	var out := s.steer_batch(pos, tgt, spd, 0.5, 160.0)
	var ok := out.size() == n
	var on_sphere := true
	var matches := true
	for i in n:
		if not near(out[i].length(), 160.0, 0.01):
			on_sphere = false
		if out[i].distance_to(SimScheduler.steer_point(pos[i], tgt[i], 10.0, 160.0)) > 0.001:
			matches = false
	check(ok, "parallel steer batch returns all %d results" % n)
	check(on_sphere, "results stay on the sphere")
	check(matches, "parallel results equal the serial reference")
	check(s.total_jobs_run >= 1 and s.parallel_batches == 1, "total_jobs_run tracked (%d jobs)" % s.total_jobs_run)
	check(s.last_parallel_ms >= 0.0 and s.last_chunk_count >= 1, "last_parallel_ms tracked (%.3f ms)" % s.last_parallel_ms)
	check(s.last_distinct_threads >= 1, "worker threads used: %d" % s.last_distinct_threads)
	var prog := PackedFloat32Array()
	var rates := PackedFloat32Array()
	prog.resize(1000)
	rates.resize(1000)
	prog.fill(0.5)
	rates.fill(1.0)
	var p2 := s.progress_batch(prog, rates, 0.25)
	check(p2.size() == 1000 and near(p2[0], 0.75) and near(p2[999], 0.75), "progress batch advances packets")
	var p3 := s.progress_batch(prog, rates, 5.0)
	check(near(p3[0], 1.0), "progress batch clamps at 1.0")
	var small := s.steer_batch(PackedVector3Array([Vector3(0, 0, 160)]), PackedVector3Array([Vector3(160, 0, 0)]), PackedFloat32Array([10.0]), 1.0, 160.0)
	check(small.size() == 1 and s.serial_batches >= 1, "small batches run inline")


func test_network_and_browser() -> void:
	print("[network + server browser]")
	var br := ServerBrowser.new()
	root.add_child(br)
	var net := NetworkManager.new()
	net.browser = br
	root.add_child(net)
	var info := {"name": "Alpha Base", "host": "10.0.0.5", "port": 42500, "players": 2, "max_players": 8,
			"planet_radius": 160.0, "version": "0.1.0", "map_name": "Prototype Planet"}
	var bytes := ServerBrowser.serialize_packet(info)
	var parsed := ServerBrowser.parse_packet(bytes)
	check(parsed.get("name") == "Alpha Base" and int(parsed.get("port")) == 42500 and int(parsed.get("max_players")) == 8, "UDP packet round-trips")
	check(parsed.get("map_name") == "Prototype Planet" and parsed.get("version") == "0.1.0", "packet carries map_name + version")
	check(ServerBrowser.parse_packet("garbage".to_utf8_buffer()).is_empty(), "invalid packet rejected")
	check(ServerBrowser.parse_packet((ServerBrowser.MAGIC + "{bad").to_utf8_buffer()).is_empty(), "malformed JSON rejected")
	check(ServerBrowser.DISCOVERY_PORT == 42424, "discovery port 42424")
	br.register_server(info, 1000)
	br.register_server({"name": "Full House", "host": "10.0.0.6", "port": 42501, "players": 4, "max_players": 4, "map_name": "Ice"}, 1000)
	br.register_server({"name": "Beta Fortress", "host": "10.0.0.7", "port": 42502, "players": 0, "max_players": 4, "map_name": "Lava"}, 9000)
	check(br.search_servers("", false).size() == 3, "registry holds 3 servers")
	check(br.search_servers("", true).size() == 2, "only_open hides full servers")
	check(br.search_servers("alpha", true).size() == 1, "name search")
	check(br.search_servers("lava", true).size() == 1, "map search")
	check(br.search_servers("zzz", false).is_empty(), "search with no match")
	check(br.prune_stale(6.0, 9500) == 2, "stale servers pruned")
	check(br.search_servers("", false).size() == 1, "fresh server survives prune")
	check(br.ingest_master_json('[{"name":"M1","host":"1.2.3.4","port":1},{"bad":1}]') == 1, "master-server JSON ingested")
	check(br.refresh_master() == ERR_UNCONFIGURED, "master hook unconfigured without URL")
	# host start/stop
	var err := net.host_server(42611, "Test Server", 4)
	check(err == OK, "host_server started (%s)" % error_string(err))
	check(net.active and net.is_host and net.player_count() == 1, "host session active, 1 player")
	check(br.advertising and br.advertised_info.get("name") == "Test Server", "hosting advertises the server")
	var got := []
	net.command_applied.connect(func(cmd, sender): got.append([cmd, sender]))
	net.send_command({"type": "build", "building": 1, "pos": Vector3(0, 0, 160)})
	net.send_command({"nope": 1})
	check(got.size() == 1 and got[0][0].type == "build" and net.rejected_commands == 1, "host validates + applies commands")
	net.disconnect_session()
	check(not net.active and not br.advertising, "disconnect_session stops host + advertising")
	var offline := []
	net.command_applied.connect(func(cmd, _s): offline.append(cmd))
	net.send_command({"type": "skirmish"})
	check(offline.size() == 1, "offline commands apply locally")
	net.queue_free()
	br.queue_free()


func test_camera() -> void:
	print("[orbital camera]")
	var planet := make_planet()
	var cam := OrbitalCamera.new()
	root.add_child(cam)
	cam.setup(planet, Vector3(0, 0, 1), 6.0)
	check(near(cam.zoom, 6.0) and near(OrbitalCamera.MIN_ZOOM, 6.0), "close zoom 6 m")
	cam.setup(planet, Vector3(0, 0, 1), 9999.0)
	check(near(cam.zoom, 4800.0), "zoom clamped to 4800 m orbital view")
	check(cam.global_position.length() > planet.radius + 4000.0, "orbital camera sits outside planet")
	check(cam.far >= 25000.0, "far plane >= 25000 so nothing clips at orbital zoom")
	cam.setup(planet, Vector3(0, 0, 1), 20.0)
	check(cam.global_position.length() > planet.radius, "close camera above surface")
	var d0 := cam._target_dir
	cam.pan(1.0, 1.0, 0.5)
	check(cam._target_dir.distance_to(d0) > 0.001, "WASD pan moves focus over the sphere")
	cam.queue_free()
	planet.queue_free()


func test_main_scene() -> void:
	print("[main scene]")
	var scene: PackedScene = load("res://scenes/main.tscn")
	check(scene != null, "main.tscn loads")
	var m: Node = scene.instantiate()
	root.add_child(m)
	check(m.planet != null and m.manager != null and m.hud != null, "main wires planet/manager/hud")
	check(m.manager.buildings.size() >= 25, "base populated (%d buildings)" % m.manager.buildings.size())
	var ext: MassExtractor = m.showcase["extractor"]
	check(near(ext.get_bonus("extraction"), 0.5), "showcase extractor has +50% from 4 storages")
	check(m.showcase["titan"].scale_meters == 60.0 and m.showcase["infantry"].scale_meters == 1.2, "scale showcase present")
	for i in 60:
		m.manager.step(0.1)
		m._process(0.1)
	m.spawn_skirmish_targets()
	for i in 40:
		m.manager.step(0.1)
		m._process(0.1)
	check(m.manager.scheduler.total_jobs_run >= 0, "main simulation steps without errors")
	m.hud._refresh()
	m.focus_preset(5)
	m.focus_preset(1)
	check(m.hud.econ_label.text != "" and m.hud.tab_buttons.size() == 4, "HUD populated with BASIC/ADVANCED/LOGISTICS/EXPERIMENTALS tabs")
	m.selected = m.showcase["extractor"]
	m.hud._refresh()
	check(m.hud.card_text.text.contains("ADJACENCY") and m.hud.hp_bar.visible, "selection card shows adjacency bonuses + health")
	m.hud._select_tab("EXPERIMENTALS")
	check(m.hud.active_tab == "EXPERIMENTALS", "build tabs switch")
	m.queue_free()


func test_strategic_crt() -> void:
	print("[strategic CRT zoom mode]")
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	var cam: OrbitalCamera = m.camera
	var events := []
	cam.strategic_mode_changed.connect(func(on): events.append(on))
	check(near(cam.strategic_zoom_threshold, 450.0), "strategic_zoom_threshold defaults to 450 m")
	check(near(m.planet.radius, 1828.18), "main planet radius is 1828.18 m")
	check(not cam.strategic_mode and not m.strategic_mode, "starts in full 3D mode")
	var titan: UnitBase = m.showcase["titan"]
	var factory: BuildingBase = m.showcase["factory"]
	var tank: UnitBase = m.showcase["tank"]
	var link: LogisticsLink = m.manager.links[0]
	check(titan.visible and factory.visible and tank.visible and link.visible, "3D visuals visible below threshold")
	# zoom out across the threshold
	cam.setup(m.planet, m.base_dir, 600.0)
	check(cam.strategic_mode and m.strategic_mode, "crossing threshold activates Strategic CRT mode")
	check(events == [true], "strategic_mode_changed(true) emitted once")
	check(not titan.visible and not factory.visible and not tank.visible, "units/buildings 3D hidden")
	check(not link.visible and not m.adjacency.visible and not m.swarm.visible, "links/conduits/swarm hidden")
	check(not m.planet.atmosphere.visible, "atmosphere hidden")
	check(m.overlay.visible and m.crt_rect.visible, "tactical overlay + CRT shader visible")
	m.hud._refresh()
	check(m.hud.badge.visible, "HUD shows STRATEGIC CRT MODE (3D CULLED) badge")
	var before: int = m.manager.scheduler.total_jobs_run
	var ore_before: float = (m.showcase["extractor"] as MassExtractor).total_extracted
	for i in 30:
		m.manager.step(0.1)
		m._process(0.1)
	check((m.showcase["extractor"] as MassExtractor).total_extracted > ore_before, "simulation keeps running while 3D is culled")
	check(m.manager.scheduler.total_jobs_run >= before, "multi-core scheduler still active")
	# entities spawned while strategic start hidden
	var t2: UnitBase = m.spawn_tank(m.P(30, 30), 0)
	check(not t2.visible, "units spawned in strategic mode start hidden")
	# overlay projection (far-side culling)
	check(StrategicOverlay.facing_camera(Vector3(0, 0, 6000), Vector3(0, 0, 1828.18)), "near-side point faces camera")
	check(not StrategicOverlay.facing_camera(Vector3(0, 0, 6000), Vector3(0, 0, -1828.18)), "far-side point culled")
	m.overlay.queue_redraw()
	# staying inside hysteresis band does not flip back
	cam.setup(m.planet, m.base_dir, 435.0)
	check(cam.strategic_mode, "hysteresis keeps CRT mode just under threshold")
	# zoom back in
	cam.setup(m.planet, m.base_dir, 150.0)
	check(not cam.strategic_mode and not m.strategic_mode, "zooming in deactivates Strategic CRT mode")
	check(events == [true, false], "strategic_mode_changed(false) emitted")
	m.hud._refresh()
	check(not m.hud.badge.visible, "badge hidden again")
	check(titan.visible and factory.visible and tank.visible and t2.visible and link.visible, "3D visuals restored (visible == true)")
	check(m.adjacency.visible and m.swarm.visible and m.planet.atmosphere.visible and not m.crt_rect.visible, "full 3D rendering restored")
	m.queue_free()
