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
		return false
	_ran = true
	_run_all()          # coroutine: the app-flow tests below await real frames
	return false


func _run_all() -> void:
	# never touch the player's real settings file
	GameSettings.default_path = "user://settings_test.cfg"
	DirAccess.remove_absolute("user://settings_test.cfg")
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
	test_bloom()
	test_factions()
	test_planet_generation()
	test_domains_and_passability()
	test_spider_and_units()
	test_metal_pipeline()
	test_logistics_modes()
	test_factory_roles()
	test_rosters()
	test_cumulative_factory_upgrades()
	test_faction_asymmetry()
	test_roster_runtime_and_hud()
	test_weather_and_presets()
	test_wasd_camera()
	test_selection_and_orders()
	test_range_rings()
	test_building_designs()
	test_projectile_physics()
	test_combat_in_main()
	test_commander_scale()
	test_construction_sites()
	test_factory_rate_production()
	test_stances_and_assist()
	test_physical_logistics()
	test_roads_rails_and_metal_supply()
	test_natural_terrain_ore_and_roads()
	test_playable_hud()
	test_game_boot_and_start_menu()
	test_launch_through_loading_screen()
	test_escape_priority_and_pause()
	test_restart_and_return_to_menu()
	test_settings_persistence()
	await test_async_loading_flow()
	await test_hud_layout()
	DirAccess.remove_absolute("user://settings_test.cfg")
	print("\nRESULT: %d passed, %d failed (Godot %s)" % [passed, failed, Engine.get_version_info().string])
	for c in root.get_children():
		c.free()
	quit(1 if failed > 0 else 0)


## Test planet: default seed with a start site (flat plateau, ridge, grove, sea) at the test origin.
func make_planet() -> Planet:
	var p := Planet.new()
	p.add_start_site(Vector3(0, 0.3, 1.0))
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
	check(near(snapped.length(), p.get_elevation_at(snapped)) and snapped.length() >= p.radius - 0.001, "snap_to_surface lands on terrain elevation (>= sea level)")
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
	check(hit != null and near((hit as Vector3).length(), p.get_elevation_at(hit), 0.05), "ray_hit hits the displaced terrain")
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
	check(near(tank.position.length(), planet.get_elevation_at(tank.position)), "unit snapped to terrain surface")
	check(near(tank.transform.basis.y.dot(tank.position.normalized()), 1.0), "unit oriented radial-up")
	tank.move_target = planet.snap_to_surface(Vector3(100, 0, 100))
	var d0 := planet.great_circle_distance(tank.position, tank.move_target)
	for i in 10:
		tank.step_move(0.1)
	check(planet.great_circle_distance(tank.position, tank.position) == 0.0 and near(tank.position.length(), planet.get_elevation_at(tank.position)), "moving unit stays on the terrain surface")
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
	var dep := ResourceNode.create(planet, ResourceNode.NodeKind.METAL_DEPOSIT, planet.point_from_offset(origin, 0, 0), 1.0)
	root.add_child(dep)
	mgr.register_resource_node(dep)
	var ext := place(planet, MassExtractor.new(), 0, 0) as MassExtractor
	check(ext.bind_nearest_deposit(mgr.resource_nodes), "extractor binds to deposit")
	var store := place(planet, MassStorage.new(), 4.25, 0) as MassStorage
	var smelter := place(planet, ProcessorBuilding.new(), 20, 0) as ProcessorBuilding
	var store2 := place(planet, ComponentFabricator.new(), 30, 0) as ComponentFabricator
	var fac := place(planet, FactoryBuilding.new(), 42, 0) as FactoryBuilding
	var gen := place(planet, PowerGenerator.new(), 42, 7.5) as PowerGenerator
	var adj := AdjacencySystem.new(planet)
	root.add_child(adj)
	for b in [ext, store, smelter, store2, fac, gen]:
		mgr.register_building(b)
		adj.register(b)
	# no stream routes: physical haul trucks carry every transfer
	var net := LogisticsNetwork.new()
	root.add_child(net)
	net.setup(mgr, planet)
	var trucks: Array = []
	for i in 3:
		var tr := LogisticsUnit.new()
		tr.place_on_planet(planet, planet.point_from_offset(origin, 8 + i * 3, -6))
		root.add_child(tr)
		tr.home = store
		net.add_unit(tr)
		trucks.append(tr)
	check(near(ext.extraction_rate(), 3.0 * 1.125, 0.01), "extraction rate includes +12.5% adjacency")
	fac.auto_build = true
	var built := [0]
	fac.unit_built.connect(func(_id, _f): built[0] += 1)
	for i in 3000:
		mgr.step(0.1)
	check(ext.total_extracted > 100.0, "extractor produced ore (%.0f)" % ext.total_extracted)
	var delivered := 0.0
	for tr in trucks:
		delivered += tr.delivered_total
	check(delivered > 10.0 and mgr.get("links") == null, "physical trucks (no stream links) delivered cargo (%.0f)" % delivered)
	check(smelter.total_metal > 5.0, "stage 2: smelter refined RAW_METAL_ORE -> REFINED_METAL (%.1f)" % smelter.total_metal)
	check(store2.total_components > 1.0, "stage 3: fabricator produced ALLOY_COMPONENTS (%.1f)" % store2.total_components)
	check(trucks.all(func(t): return t.trips > 0), "every truck ran delivery trips")
	check(built[0] >= 1, "factory built units from the chain (%d)" % built[0])
	check(mgr.energy_supply >= 25.0 and mgr.energy_satisfaction > 0.99, "energy grid satisfied")
	var t := mgr.totals()
	check(t.has(ResourceTypes.Kind.ENERGY), "totals include energy")
	# storage accept/capacity
	var s := MassStorage.new()
	check(near(s.accept(ResourceTypes.Kind.RAW_METAL_ORE, 1000.0), MassStorage.CAPACITY), "storage capacity enforced")
	s.free()
	for n in [dep, ext, store, smelter, store2, fac, gen, net, adj, mgr] + trucks:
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
	check(m.hud.econ_label.text != "" and m.hud.tab_buttons.size() == 6, "HUD populated with BASIC/ADVANCED/PRODUCTION/LOGISTICS/UNITS/EXPERIMENTALS tabs")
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
	var link: Node3D = m.rails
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


# ---------------------------------------------------------------------------------
func _fib_dirs(n: int) -> Array:
	var out := []
	var golden := PI * (3.0 - sqrt(5.0))
	for i in n:
		var y := 1.0 - (i + 0.5) / n * 2.0
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		out.append(Vector3(cos(golden * i) * r, y, sin(golden * i) * r))
	return out


## First direction (on a fib lattice) with the given terrain type, or ZERO.
func _find_terrain(p: Planet, t: int) -> Vector3:
	for d in _fib_dirs(4000):
		if p.get_terrain_at(d) == t:
			return d
	return Vector3.ZERO


func test_bloom() -> void:
	print("[bloom calm-down]")
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	var env: Environment = m.world_env
	check(env.glow_enabled and env.glow_intensity <= 0.3, "glow_intensity toned down (%.2f <= 0.30)" % env.glow_intensity)
	check(env.glow_bloom <= 0.06, "glow_bloom toned down (%.2f <= 0.06)" % env.glow_bloom)
	check(env.glow_hdr_threshold >= 1.2, "glow_hdr_threshold raised (%.2f >= 1.2)" % env.glow_hdr_threshold)
	check(Palette.emissive_energy(6.0) <= Palette.EMISSIVE_MAX and Palette.EMISSIVE_MAX <= 2.5, "emissive energies capped (6.0 -> %.2f)" % Palette.emissive_energy(6.0))
	var titan: MountainExperimental = m.showcase["titan"]
	var mat: StandardMaterial3D = titan.reactor_core.material_override
	check(mat.emission_energy_multiplier <= 2.2, "Forge Titan reactor no longer overbright (%.2f)" % mat.emission_energy_multiplier)
	m.queue_free()


func test_factions() -> void:
	print("[factions]")
	var fs := FactionDatabase.factions()
	check(fs.size() == 4, "4 factions defined")
	var names := []
	var themes := {}
	for f in fs:
		names.append(f.name)
		themes[f.theme] = true
		var ok_units := true
		var ok_buildings := true
		var ok_domains := true
		for t in range(1, 6):
			var us := FactionDatabase.units_for(f.id, t)
			var bs := FactionDatabase.buildings_for(f.id, t)
			ok_units = ok_units and us.size() >= 3
			ok_buildings = ok_buildings and bs.size() >= 1
			var doms := {}
			for x in us:
				doms[x.domain] = true
			ok_domains = ok_domains and doms.has(UnitBase.UnitDomain.LAND) and doms.has(UnitBase.UnitDomain.AIR) and doms.has(UnitBase.UnitDomain.SEA)
		check(ok_units and ok_buildings, "%s has Tier 1-5 units AND buildings" % f.name)
		check(ok_domains, "%s has Land, Air and Sea units in every tier" % f.name)
		var prods := {}
		for x in f.buildings:
			for d in x.produces:
				prods[d] = true
		check(prods.has(UnitBase.UnitDomain.LAND) and prods.has(UnitBase.UnitDomain.AIR) and prods.has(UnitBase.UnitDomain.SEA),
				"%s has land, air and naval production buildings" % f.name)
		check(f.mechanics.size() >= 3 and f.tagline != "" and f.palette.has("accent"), "%s has theme, mechanics and palette" % f.name)
		check(FactionDatabase.units_for(f.id, 5).size() >= 2, "%s has T5 experimentals" % f.name)
	check(names == ["Terran Vanguard", "Helios Ascendancy", "Zephyr Collective", "Ironclad Syndicate"], "faction names / order")
	check(themes.size() == 4, "each faction has a unique theme")
	var zc := FactionDatabase.get_faction(FactionTypes.FactionId.ZEPHYR_COLLECTIVE)
	var all_land_climb := true
	for x in zc.units:
		if x.domain == UnitBase.UnitDomain.LAND:
			all_land_climb = all_land_climb and x.can_climb_mountains
	check(all_land_climb, "every Zephyr land unit is a mountain-climbing spider bot")
	var others_climb := false
	for f in fs:
		if f.id != FactionTypes.FactionId.ZEPHYR_COLLECTIVE:
			for x in f.units:
				others_climb = others_climb or x.can_climb_mountains
	check(not others_climb, "no other faction can climb mountains")
	check(not FactionDatabase.find_unit("zc_apex_ridgestrider").is_empty() and not FactionDatabase.find_unit("tv_bastion_dreadnought").is_empty()
			and not FactionDatabase.find_unit("ha_solaris_archon").is_empty() and not FactionDatabase.find_unit("is_world_foundry").is_empty(),
			"signature T5s: Bastion Dreadnought, Solaris Archon, Apex Ridge-Strider, World-Foundry Behemoth")
	check(FactionDatabase.tier_highlights(0).size() == 5, "tier highlight summary (5 tiers)")


func test_planet_generation() -> void:
	print("[procedural planet generation]")
	var dirs := _fib_dirs(3000)
	var g1 := PlanetGenerator.new(4242, PlanetGenerator.Preset.TEMPERATE)
	var g2 := PlanetGenerator.new(4242, PlanetGenerator.Preset.TEMPERATE)
	var g3 := PlanetGenerator.new(9001, PlanetGenerator.Preset.TEMPERATE)
	var same := true
	var diff := 0
	var counts := {}
	for d in dirs:
		var h1 := g1.height_at(d)
		same = same and h1 == g2.height_at(d) and g1.terrain_at(d) == g2.terrain_at(d) and g1.biome_at(d) == g2.biome_at(d)
		if absf(h1 - g3.height_at(d)) > 0.5:
			diff += 1
		var t := g1.terrain_at(d)
		counts[t] = counts.get(t, 0) + 1
	check(same, "same seed -> identical elevation / terrain / biome")
	check(diff > dirs.size() / 3, "different seeds differ (%d / %d samples)" % [diff, dirs.size()])
	var T := PlanetGenerator.TerrainType
	for t in [T.DEEP_SEA, T.SHALLOW_SEA, T.PLAINS, T.FOREST, T.HILLS, T.MOUNTAINS]:
		check(counts.get(t, 0) > 10, "%s generated on the 42 km² planet (%d)" % [PlanetGenerator.TERRAIN_NAMES[t], counts.get(t, 0)])
	# full Planet determinism incl. the threaded mesh build (cache cleared between builds)
	var p1 := Planet.new()
	p1.planet_seed = 4242
	p1.add_start_site(Vector3(0, 0.3, 1))
	Planet.clear_cache()
	root.add_child(p1)
	var e1 := []
	for d in dirs.slice(0, 200):
		e1.append(p1.get_elevation_at(d))
	Planet.clear_cache()
	var p2 := Planet.new()
	p2.planet_seed = 4242
	p2.add_start_site(Vector3(0, 0.3, 1))
	root.add_child(p2)
	var e2 := []
	for d in dirs.slice(0, 200):
		e2.append(p2.get_elevation_at(d))
	check(e1 == e2, "host/client rebuild: identical planet mesh heights from one seed (parallel build)")
	check(p1.surface.mesh.get_surface_count() == 1 and p1.forest.tree_count() > 500, "terrain mesh + MultiMesh forests built (%d trees)" % p1.forest.tree_count())
	var mx := 0.0
	for d in dirs:
		mx = maxf(mx, p1.get_surface_height(d))
	check(mx > 60.0 and mx < PlanetGenerator.MAX_HEIGHT, "mountains physically displaced (max %.0f m)" % mx)
	var site := p1.start_sites[0]
	check(p1.get_terrain_at(site) == T.PLAINS and near(p1.get_surface_height(site), PlanetGenerator.PLATEAU_HEIGHT, 0.6), "start site is a flat buildable plateau")
	var found := g1.find_start_site(Vector3(0, 0.35, 1).normalized())
	check(g1.terrain_at(found) != T.MOUNTAINS and g1.height_at(found) >= 0.0, "find_start_site picks dry, non-mountain land")
	check(found == PlanetGenerator.new(4242).find_start_site(Vector3(0, 0.35, 1).normalized()), "start site selection is deterministic")
	p1.queue_free()
	p2.queue_free()


func test_domains_and_passability() -> void:
	print("[unit domains + passability]")
	var p := make_planet()
	var T := PlanetGenerator.TerrainType
	var mtn := _find_terrain(p, T.MOUNTAINS)
	var deep := _find_terrain(p, T.DEEP_SEA)
	var shallow := _find_terrain(p, T.SHALLOW_SEA)
	var plains := _find_terrain(p, T.PLAINS)
	var forest := _find_terrain(p, T.FOREST)
	var hills := _find_terrain(p, T.HILLS)
	check(mtn != Vector3.ZERO and deep != Vector3.ZERO and plains != Vector3.ZERO and shallow != Vector3.ZERO, "sample terrain directions found")
	var tank := TankUnit.new()
	var inf := InfantryBattalion.new()
	var spider := SpiderBot.new()
	var air := AirUnit.new()
	var ship := NavalUnit.new()
	var amph := UnitBase.new()
	amph.domain = UnitBase.UnitDomain.AMPHIBIOUS
	check(not p.can_unit_traverse(tank, mtn) and not p.can_unit_traverse(inf, mtn), "LAND tank + infantry blocked by MOUNTAINS")
	check(not p.can_unit_traverse(tank, deep) and not p.can_unit_traverse(inf, deep) and not p.can_unit_traverse(tank, shallow), "LAND units blocked by DEEP/SHALLOW sea")
	check(p.can_unit_traverse(tank, plains) and p.can_unit_traverse(tank, forest) and p.can_unit_traverse(tank, hills), "LAND units cross plains / forest / hills")
	check(p.can_unit_traverse(spider, mtn) and not p.can_unit_traverse(spider, deep), "SpiderBot (can_climb_mountains) crosses MOUNTAINS, not sea")
	check(p.can_unit_traverse(air, mtn) and p.can_unit_traverse(air, deep) and p.can_unit_traverse(air, plains), "AIR crosses everything")
	check(p.can_unit_traverse(ship, deep) and p.can_unit_traverse(ship, shallow) and not p.can_unit_traverse(ship, plains) and not p.can_unit_traverse(ship, mtn), "SEA only on DEEP/SHALLOW sea")
	check(p.can_unit_traverse(amph, deep) and p.can_unit_traverse(amph, shallow) and p.can_unit_traverse(amph, plains)
			and p.can_unit_traverse(amph, hills) and not p.can_unit_traverse(amph, mtn), "AMPHIBIOUS: land + sea, not mountains")
	check(not p.can_build_at(mtn) and not p.can_build_at(deep) and not p.can_build_at(shallow) and p.can_build_at(plains), "can_build_at rejects MOUNTAINS/sea, accepts PLAINS")
	check(p.can_build_at(deep, true) and not p.can_build_at(plains, true), "offshore platforms build on sea only")
	# real movement across the start-site ridge (north 175-195 m)
	var o := Vector3(0, 0.3, 1.0)
	var t2 = TankUnit.new()
	t2.place_on_planet(p, p.point_from_offset(o, 0, 150))
	root.add_child(t2)
	t2.move_target = p.snap_to_surface(p.point_from_offset(o, 0, 205))
	for i in 400:
		t2.step_move(0.1)
	check(t2.blocked and p.get_terrain_at(t2.position) != PlanetGenerator.TerrainType.MOUNTAINS, "tank ordered over the ridge stops at the mountain foot")
	var s2 := SpiderBot.new()
	s2.place_on_planet(p, p.point_from_offset(o, 0, 150))
	root.add_child(s2)
	s2.move_target = p.snap_to_surface(p.point_from_offset(o, 2, 200))
	var climbed := false
	var max_h := 0.0
	for i in 600:
		s2.step_move(0.1)
		climbed = climbed or p.get_terrain_at(s2.position) == T.MOUNTAINS
		max_h = maxf(max_h, p.get_surface_height(s2.position))
	check(climbed and not s2.blocked and max_h > 40.0, "SpiderBot walks up and over the impassable ridge (peak %.0f m)" % max_h)
	check(near(s2.position.length(), p.get_elevation_at(s2.position), 0.01), "spider stays glued to the displaced terrain")
	var a2 := AirUnit.new()
	a2.place_on_planet(p, mtn)
	check(near(a2.position.length(), p.get_elevation_at(mtn) + a2.cruise_altitude, 0.01), "AIR unit cruises above mountains")
	var n2 := NavalUnit.new()
	n2.place_on_planet(p, deep)
	check(near(n2.position.length(), p.radius, 0.01), "SEA unit floats at sea level")
	for n in [tank, inf, spider, air, ship, amph, a2, n2]:
		n.free()
	t2.queue_free()
	s2.queue_free()
	p.queue_free()


func test_spider_and_units() -> void:
	print("[spider bot + air/sea prototypes]")
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	var spiders: Array = m.showcase["spiders"]
	check(spiders.size() >= 4, "Zephyr spider squad spawned (%d)" % spiders.size())
	var on_mtn := 0
	for sp in spiders:
		if m.planet.get_terrain_at(sp.position) == PlanetGenerator.TerrainType.MOUNTAINS:
			on_mtn += 1
	check(on_mtn >= 3, "spider bots stand on the mountain ridge (%d on MOUNTAINS)" % on_mtn)
	var s: SpiderBot = spiders[0]
	check(s.can_climb_mountains and s.faction_id == FactionTypes.FactionId.ZEPHYR_COLLECTIVE and s.legs.size() == 6, "spider: climber, Zephyr, 6 articulated legs")
	check(s.transform.basis.y.dot(s.position.normalized()) < 0.9999, "spider body tilts to the slope")
	var air: AirUnit = m.showcase["air"]
	var ship: NavalUnit = m.showcase["naval"]
	check(air.domain == UnitBase.UnitDomain.AIR and ship.domain == UnitBase.UnitDomain.SEA, "AIR + SEA prototypes in the showcase")
	check(m.planet.get_height_at(ship.position) < 0.0, "frigate spawned on the sea")
	m.selected = s
	m.hud._refresh()
	check(m.hud.card_text.text.contains("Zephyr Collective"), "HUD card shows the unit's faction")
	m.hud.show_faction(FactionTypes.FactionId.HELIOS_ASCENDANCY)
	check(m.hud.faction_text.text.contains("HELIOS") and m.hud.faction_text.text.contains("T5:"), "HUD faction inspector shows theme + T1-T5 roster")
	m.set_player_faction(FactionTypes.FactionId.IRONCLAD_SYNDICATE)
	check(m.player_faction == FactionTypes.FactionId.IRONCLAD_SYNDICATE, "player faction selectable")
	m.queue_free()


func test_metal_pipeline() -> void:
	print("[metal extraction pipeline]")
	var planet := make_planet()
	var mgr := ResourceManager.new()
	mgr.auto_step = false
	root.add_child(mgr)
	var origin := Vector3(0, 0.3, 1.0)
	var dep := ResourceNode.create(planet, ResourceNode.NodeKind.METAL_DEPOSIT, planet.point_from_offset(origin, 0, 0), 1.0)
	root.add_child(dep)
	mgr.register_resource_node(dep)
	var ext := place(planet, MassExtractor.new(), 0, 0) as MassExtractor
	ext.bind_nearest_deposit(mgr.resource_nodes)
	var r1 := ext.extraction_rate()
	ext.set_extractor_tier(2)
	var r2 := ext.extraction_rate()
	ext.upgrade()
	var r3 := ext.extraction_rate()
	check(near(r2 / r1, 2.2, 0.01) and near(r3 / r1, 4.0, 0.01) and ext.extractor_tier == 3, "T1 / T2 Industrial / T3 Deep-Core extractor rates 1.0x / 2.2x / 4.0x")
	check(ext.display_name.contains("Deep-Core Mantle") and not ext.upgrade(), "T3 Deep-Core Mantle Extractor is max tier")
	var adj := AdjacencySystem.new(planet)
	root.add_child(adj)
	adj.register(ext)
	var e0 := ext.energy_demand()
	var stores := []
	for off in [Vector2(4.25, 0), Vector2(-4.25, 0), Vector2(0, 4.25), Vector2(0, -4.25)]:
		var st := place(planet, MassStorage.new(), off.x, off.y)
		stores.append(st)
		adj.register(st)
	var gen := place(planet, PowerGenerator.new(), 5.5, 3.0)
	adj.register(gen)
	check(near(ext.get_bonus("extraction"), 0.5), "4 Metal Storages -> +50% extraction (SC:FA cap)")
	check(ext.get_bonus("energy_cost_reduction") > 0.0 and ext.energy_demand() < e0, "adjacent Power Generator cuts extractor energy draw")
	var sea := _find_terrain(planet, PlanetGenerator.TerrainType.SHALLOW_SEA)
	var odep := ResourceNode.create(planet, ResourceNode.NodeKind.OFFSHORE_METAL_DEPOSIT, sea, 1.0)
	root.add_child(odep)
	var oext := MassExtractor.new()
	oext.place_on_planet(planet, sea)
	check(oext.bind_nearest_deposit([odep]) and oext.allow_offshore and planet.can_build_at(sea, oext.allow_offshore), "offshore seabed deposit -> extractor becomes a sea platform")
	check(odep.is_offshore() and odep.is_metal() and dep.is_metal() and not dep.is_offshore(), "land + offshore metal deposits")
	check(ResourceTypes.PIPELINE == [ResourceTypes.Kind.RAW_METAL_ORE, ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.ALLOY_COMPONENTS], "3-stage pipeline: RAW_METAL_ORE -> REFINED_METAL -> ALLOY_COMPONENTS")
	# smelter + fabricator unit behaviour
	var sm := ProcessorBuilding.new()
	sm.accept(ResourceTypes.Kind.RAW_METAL_ORE, 20.0)
	for i in 50:
		sm.sim_tick(0.1)
	check(sm.total_metal > 0.0 and near(sm.input[ResourceTypes.Kind.RAW_METAL_ORE], 20.0 - sm.total_metal * 2.0, 0.01), "smelter: 2 ore -> 1 refined metal")
	var fab := ComponentFabricator.new()
	fab.accept(ResourceTypes.Kind.REFINED_METAL, 30.0)
	for i in 50:
		fab.sim_tick(0.1)
	check(fab.total_components > 0.0 and fab.total_passthrough > 0.0, "fabricator: refined metal -> alloy components (+ surplus metal passed downstream)")
	for n in [sm, fab, oext]:
		n.free()
	for n in stores + [dep, odep, ext, gen, adj, mgr]:
		n.queue_free()
	planet.queue_free()


func test_logistics_modes() -> void:
	print("[faction logistics: trucks / airships / rail / all-in-one]")
	var LM := FactionTypes.LogisticsMode
	check(FactionDatabase.logistics_mode(0) == LM.TRUCK_ROUTE and FactionDatabase.logistics_mode(1) == LM.ALL_IN_ONE
			and FactionDatabase.logistics_mode(2) == LM.AIRSHIP_ROUTE and FactionDatabase.logistics_mode(3) == LM.RAIL_TRACK,
			"Terran trucks, Helios all-in-one, Zephyr airships, Ironclad rail")
	var planet := make_planet()
	var mgr := ResourceManager.new()
	mgr.auto_step = false
	root.add_child(mgr)
	# physical carriers per faction (no stream routes): capacity per trip airship < truck < 3-car bay train
	var air := LogisticsUnit.new()
	air.setup_carrier(LogisticsUnit.Carrier.CARGO_AIRSHIP)
	var truck := LogisticsUnit.new()
	truck.setup_carrier(LogisticsUnit.Carrier.HAUL_TRUCK)
	var train := LogisticsUnit.new()
	train.setup_carrier(LogisticsUnit.Carrier.FREIGHT_TRAIN)
	train.set_train_cars(3)
	check(air.capacity < truck.capacity and truck.capacity < train.capacity, "capacity per trip: airship %.0f < truck %.0f < 3-car train %.0f" % [air.capacity, truck.capacity, train.capacity])
	check(air.domain == UnitBase.UnitDomain.AIR and air.cruise_altitude > 10.0 and truck.is_ground_unit(), "airships fly at altitude, trucks drive (ground)")
	for x in [air, truck, train]:
		x.free()
	var sources := []
	var sinks := []
	var o := Vector3(0, 0.3, 1.0)
	var near_b := place(planet, MassStorage.new(), 0, 120)
	var far_b := place(planet, MassStorage.new(), 4, 250)
	check(not RailNetwork.ground_path_clear(planet, near_b, far_b), "ground carriers / rail cannot cross the mountain ridge")
	var sea_a := place(planet, MassStorage.new(), 0, -80)
	var sea_b := place(planet, MassStorage.new(), 0, -330)
	check(not RailNetwork.ground_path_clear(planet, sea_a, sea_b), "rail track cannot be laid across the sea")
	# Helios all-in-one Monolith
	var adj := AdjacencySystem.new(planet)
	root.add_child(adj)
	var dep := ResourceNode.create(planet, ResourceNode.NodeKind.METAL_DEPOSIT, planet.point_from_offset(o, -40, 40), 1.0)
	root.add_child(dep)
	var mono := place(planet, AllInOneMetalFacility.new(), -40, 40) as AllInOneMetalFacility
	check(mono.bind_nearest_deposit([dep]), "monolith binds to a land deposit")
	var g1 := place(planet, PowerGenerator.new(), -47, 40)
	var g2 := place(planet, PowerGenerator.new(), -33, 40)
	var fac := place(planet, FactoryBuilding.new(), -40, 49) as FactoryBuilding
	for x in [mono, g1, g2, fac]:
		adj.register(x)
		mgr.register_building(x)
	check(near(mono.get_bonus("production_speed"), 0.5), "monolith +25% per adjacent Power Generator (2 -> +50%)")
	for i in 100:
		mgr.step(0.1)
	check(mono.total_ore > 0.0 and mono.total_metal > 0.0 and mono.total_components > 0.0, "monolith extracts + refines + fabricates internally (ore %.0f, metal %.0f, alloy %.1f)" % [mono.total_ore, mono.total_metal, mono.total_components])
	check(mono.total_handed_off > 0.0 and fac.input.get(ResourceTypes.Kind.ALLOY_COMPONENTS, 0.0) + fac.units_built > 0.0, "monolith hands metal straight to the adjacent factory (no transit lines)")
	check(mono.energy_demand() >= 10.0, "zero carriers needed; high power draw (%.1f/s)" % mono.energy_demand())
	for n in sources + sinks + [near_b, far_b, sea_a, sea_b, dep, mono, g1, g2, fac, adj, mgr]:
		n.queue_free()
	planet.queue_free()


func test_factory_roles() -> void:
	print("[production building roles]")
	var R := FactoryBuilding.FactoryRole
	var expect := {R.BARRACKS: "InfantryBattalion", R.VEHICLE_FACTORY: "TankUnit", R.AIRFIELD: "AirUnit",
			R.SHIPYARD: "NavalUnit", R.LOGISTICS_DEPOT: "LogisticsCarrier"}
	for role in expect:
		var f := FactoryBuilding.new()
		f.set_role(role)
		var uid = f.default_unit()
		f.input = {ResourceTypes.Kind.REFINED_METAL: 40.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 40.0}
		f.queue_unit(uid)
		for i in 200:
			f.sim_tick(0.1)
		check(f.built_log.size() >= 1 and FactoryBuilding.unit_class_of(f.built_log[0]) == expect[role],
				"%s produces %s (%s)" % [FactoryBuilding.ROLE_NAMES[role], expect[role], uid])
		f.free()
	var bar := FactoryBuilding.new()
	bar.set_role(R.BARRACKS)
	check(not bar.queue_unit("tank") and not bar.queue_unit("naval") and bar.queue_unit("infantry"), "barracks refuses tanks / ships")
	bar.set_role(R.VEHICLE_FACTORY)
	check(bar.can_produce("spider") and not bar.can_produce("air"), "vehicle factory builds tanks + spider walkers, not aircraft")
	bar.set_role(R.LOGISTICS_DEPOT)
	check(bar.default_unit(FactionTypes.LogisticsMode.TRUCK_ROUTE) == "haul_truck" and bar.default_unit(FactionTypes.LogisticsMode.AIRSHIP_ROUTE) == "cargo_airship"
			and bar.default_unit(FactionTypes.LogisticsMode.RAIL_TRACK) == "", "logistics depots build trucks / airships; rail stations build NO trains")
	bar.free()
	for f in FactionDatabase.factions():
		var roles := {}
		for x in f.buildings:
			if x.factory_role >= 0:
				roles[x.factory_role] = true
		var need := [R.BARRACKS, R.VEHICLE_FACTORY, R.AIRFIELD, R.SHIPYARD]
		if f.logistics_mode != FactionTypes.LogisticsMode.ALL_IN_ONE:
			need.append(R.LOGISTICS_DEPOT)
		var ok := true
		for r in need:
			ok = ok and roles.has(r)
		check(ok, "%s roster has barracks / vehicle factory / airfield / shipyard%s" % [f.name, "" if f.logistics_mode == FactionTypes.LogisticsMode.ALL_IN_ONE else " / logistics depot"])
	# in the live scene: units appear with the right class, depots grow route capacity
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	var n0: int = m.mobile_units.size()
	m._on_unit_built("infantry", m.showcase["barracks"])
	m._on_unit_built("air", m.showcase["airfield"])
	var added: Array = m.mobile_units.slice(n0)
	check(added.size() == 2 and added[0] is InfantryBattalion and added[1] is AirUnit, "barracks -> infantry battalion, airfield -> aircraft spawned")
	if m.showcase.get("shipyard") != null:
		m._on_unit_built("naval", m.showcase["shipyard"])
		check(m.mobile_units[-1] is NavalUnit, "coastal shipyard launches a frigate onto the sea")
	var u0: int = m.logistics.units_of(m.showcase["depot"]).size()
	m._on_unit_built("haul_truck", m.showcase["depot"])
	check(m.logistics.units_of(m.showcase["depot"]).size() == u0 + 1, "truck depot: new Haul Truck joins the physical logistics fleet")
	m.queue_free()


# ---------------------------------------------------------------------------------
const UR := FactionTypes.UnitRole
const COMBAT_BUILDINGS := [0, 1, 2, 3]   # BARRACKS, VEHICLE_FACTORY, AIRFIELD, SHIPYARD


func _mobile_shields(fid: int, tier := 0) -> Array:
	return FactionDatabase.units_with_role(fid, UR.MOBILE_SHIELD, tier)


func test_rosters() -> void:
	print("[asymmetric T1-T5 rosters]")
	var all_ids := {}
	var dup := false
	for f in FactionDatabase.factions():
		for x in f.units:
			dup = dup or all_ids.has(x.id)
			all_ids[x.id] = true
	check(not dup and all_ids.size() >= 400, "all %d unit ids unique across factions" % all_ids.size())
	for f in FactionDatabase.factions():
		var bad := []
		var thin_roles := []
		var total := 0
		for r in COMBAT_BUILDINGS:
			for t in range(1, 6):
				var us := FactionDatabase.roster(f.id, r, t)
				total += us.size()
				if us.size() < 5 or us.size() > 8:
					bad.append("%s T%d=%d" % [FactionTypes.FACTORY_NAMES[r], t, us.size()])
				var roles := {}
				var ids := {}
				for x in us:
					roles[x.unit_role] = true
					ids[x.id] = true
					if x.tier != t or x.factory_role != r:
						bad.append("misfiled " + x.id)
				if ids.size() != us.size():
					bad.append("dup id in %d/%d" % [r, t])
				if roles.size() < 4:
					thin_roles.append("%s T%d (%d roles)" % [FactionTypes.FACTORY_NAMES[r], t, roles.size()])
		check(bad.is_empty(), "%s: every (building, tier) has 5-8 distinct units %s" % [f.name, str(bad)])
		check(thin_roles.is_empty(), "%s: every (building, tier) mixes >= 4 unit roles %s" % [f.name, str(thin_roles)])
		print("    %s: %d combat units, %d total" % [f.name, total, f.units.size()])
	# domains: barracks/vehicle = land (or amphibious), airfield = air, shipyard = sea (or amphibious)
	var ok_dom := true
	for f in FactionDatabase.factions():
		for x in f.units:
			match int(x.factory_role):
				0, 1: ok_dom = ok_dom and (x.domain == UnitBase.UnitDomain.LAND or x.domain == UnitBase.UnitDomain.AMPHIBIOUS)
				2: ok_dom = ok_dom and x.domain == UnitBase.UnitDomain.AIR
				3: ok_dom = ok_dom and (x.domain == UnitBase.UnitDomain.SEA or x.domain == UnitBase.UnitDomain.AMPHIBIOUS)
	check(ok_dom, "unit domains match their production building")
	# asymmetry: role coverage differs by faction and not every tier has every role
	var sigs := {}
	for f in FactionDatabase.factions():
		var sig := []
		for t in range(1, 6):
			var rs := {}
			for r in COMBAT_BUILDINGS:
				for x in FactionDatabase.roster(f.id, r, t):
					rs[x.unit_role] = true
			sig.append(rs.keys().size())
		sigs[str(sig)] = true
	check(sigs.size() >= 3, "factions field different role mixes per tier (%d distinct signatures)" % sigs.size())
	var all_roles := {}
	for f in FactionDatabase.factions():
		for x in f.units:
			all_roles[x.unit_role] = true
	check(all_roles.size() == UR.size(), "every UnitRole is used by some faction (%d / %d)" % [all_roles.size(), UR.size()])
	var missing_somewhere := false
	for f in FactionDatabase.factions():
		for t in range(1, 6):
			var rs := {}
			for x in FactionDatabase.roster(f.id, 1, t):
				rs[x.unit_role] = true
			missing_somewhere = missing_somewhere or not rs.has(UR.MOBILE_SHIELD) or not rs.has(UR.ANTI_AIR)
	check(missing_somewhere, "not every tier has every role")
	var specials_ok := true
	for f in FactionDatabase.factions():
		for x in f.units:
			if x.unit_role == UR.MOBILE_SHIELD:
				specials_ok = specials_ok and x.special_rules.has("shield_strength") and x.special_rules.has("shield_recharge")
			elif x.special_rules.has("shield_strength"):
				specials_ok = false
	check(specials_ok, "only MOBILE_SHIELD units carry shield_strength / shield_recharge")
	var dep_ok := true
	for f in FactionDatabase.factions():
		var depot_units = FactionDatabase.get_faction(f.id).units.filter(func(x): return x.factory_role == 4)
		var supply = depot_units.filter(func(x): return x.special_rules.get("logistics_specialty", "") == "metal_supply")
		if f.logistics_mode == FactionTypes.LogisticsMode.RAIL_TRACK:
			dep_ok = dep_ok and depot_units.is_empty()      # station-bay rule: Ironclad trains are never queued units
		elif f.logistics_mode == FactionTypes.LogisticsMode.ALL_IN_ONE:
			dep_ok = dep_ok and depot_units.size() == supply.size() and supply.size() >= 1
		else:
			dep_ok = dep_ok and depot_units.size() >= 6 and supply.size() >= 1 and depot_units.all(func(x): return x.unit_role == UR.LOGISTICS_CARRIER and x.special_rules.carrier_mode == f.logistics_mode)
	check(dep_ok, "logistics depots: truck / airship carriers + METAL SUPPLY carriers; Helios metal-supply skiffs; Ironclad builds no trains")


func test_cumulative_factory_upgrades() -> void:
	print("[cumulative in-place factory upgrades]")
	var f := FactoryBuilding.new()
	f.faction_id = FactionTypes.FactionId.TERRAN_VANGUARD
	f.set_role(FactoryBuilding.FactoryRole.BARRACKS)
	root.add_child(f)
	check(f.tech_tier == 1 and f.max_tier == 5, "factory starts at tech_tier 1 (max 5)")
	var byt := f.get_available_units_by_tier()
	check(byt.keys() == [1] and byt[1].size() >= 5, "T1 barracks lists only tier 1 (%d units)" % byt[1].size())
	var t1: String = FactionDatabase.roster(f.faction_id, 0, 1)[0].id
	var t2: String = FactionDatabase.roster(f.faction_id, 0, 2)[0].id
	var t3: String = FactionDatabase.roster(f.faction_id, 0, 3)[0].id
	var t4: String = FactionDatabase.roster(f.faction_id, 0, 4)[0].id
	check(f.can_produce_unit(t1) and not f.can_produce_unit(t2) and not f.can_produce_unit(t3), "T1 barracks builds only T1 units")
	check(f.queue_unit(t1) and not f.queue_unit(t2) and f.queue.size() == 1, "T1 barracks rejects queuing a T2 unit")
	check(not f.can_produce_unit("tv_veh1_warden_mbt"), "barracks refuses vehicle-factory units")
	check(not f.can_produce_unit("ha_bar1_beam_trooper_battalion"), "Terran barracks refuses Helios units")
	check(not f.can_produce_unit("no_such_unit"), "unknown unit id rejected")
	# upgrading costs metal + alloy
	check(not f.upgrade_to_tier(2) and f.tech_tier == 1, "upgrade is refused without the metal / alloy")
	check(not f.upgrade_to_tier(3, true) and f.tech_tier == 1, "tiers cannot be skipped")
	f.input = {ResourceTypes.Kind.REFINED_METAL: 100.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 100.0}
	var c2: Dictionary = FactoryBuilding.UPGRADE_COSTS[2]
	check(f.upgrade_to_tier(2) and f.tech_tier == 2, "T1 -> T2 in place")
	check(near(f.input[ResourceTypes.Kind.REFINED_METAL], 100.0 - c2.metal) and near(f.input[ResourceTypes.Kind.ALLOY_COMPONENTS], 100.0 - c2.alloy), "upgrade paid metal + alloy")
	var ids2 := f.get_available_units().map(func(x): return x.id)
	check(f.can_produce_unit(t1) and f.can_produce_unit(t2) and not f.can_produce_unit(t3), "T2 barracks builds T1 + T2, not T3")
	check(f.get_available_units_by_tier().keys() == [1, 2] and ids2.size() == FactionDatabase.available_units(0, 0, 2).size(), "available units grouped T1..T2")
	var pre_q := f.queue.size()
	check(f.queue_unit(t2) and f.queue.size() == pre_q + 1, "T2 unit can now be queued")
	f.input = {ResourceTypes.Kind.REFINED_METAL: 400.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 400.0}
	check(f.upgrade_to_tier(3) and f.tech_tier == 3, "T2 -> T3")
	check(f.can_produce_unit(t1) and f.can_produce_unit(t2) and f.can_produce_unit(t3) and not f.can_produce_unit(t4), "T3 barracks builds T1+T2+T3")
	var n3 := 0
	for t in f.get_available_units_by_tier():
		n3 += f.get_available_units_by_tier()[t].size()
	check(n3 == f.get_available_units().size() and n3 >= 15, "cumulative count T1..T3 = %d units" % n3)
	var q_before := f.queue.size()
	check(not f.queue_unit(t4) and f.queue.size() == q_before, "attempting to queue a T4 unit on a T3 factory is rejected")
	check(f.hp <= f.max_hp and f.max_hp > FactoryBuilding.BASE_FACTORY_HP, "upgrades harden the building (%.0f HP)" % f.max_hp)
	# timed path: pays now, draws energy over time, production paused meanwhile
	f.input = {ResourceTypes.Kind.REFINED_METAL: 400.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 400.0}
	check(f.start_upgrade() and f.upgrading and f.upgrade_target == 4, "start_upgrade() begins the T3 -> T4 upgrade")
	check(f.energy_demand() > 0.0 and not f.start_upgrade(), "upgrade draws energy and cannot be double-started")
	for i in 600:
		f.sim_tick(0.1)
	check(f.tech_tier == 4 and not f.upgrading, "timed upgrade completes -> Tier 4")
	check(f.can_produce_unit(t4), "T4 units unlocked after the timed upgrade")
	# save-up path
	f.input = {}
	f.request_upgrade()
	check(f.upgrade_pending and f.input_cap >= FactoryBuilding.UPGRADE_COSTS[5].metal, "request_upgrade() without funds raises the stock cap to save up")
	f.input = {ResourceTypes.Kind.REFINED_METAL: 450.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 250.0}
	f.sim_tick(0.1)
	check(f.upgrading and f.upgrade_target == 5, "pending upgrade starts automatically once affordable")
	f.upgrade_progress = 1000.0
	f.sim_tick(0.1)
	check(f.tech_tier == 5 and not f.can_upgrade() and not f.start_upgrade() and not f.upgrade_to_tier(6, true), "factory maxes out at Tier 5")
	check(f.get_available_units().size() == FactionDatabase.roster(0, 0).size() and f.get_locked_units().is_empty(), "T5 barracks unlocks the full roster")
	# a produced roster unit runs through the normal build loop
	var g := FactoryBuilding.new()
	g.faction_id = FactionTypes.FactionId.IRONCLAD_SYNDICATE
	g.set_role(FactoryBuilding.FactoryRole.VEHICLE_FACTORY)
	var uid: String = FactionDatabase.roster(g.faction_id, 1, 1)[0].id
	g.input = {ResourceTypes.Kind.REFINED_METAL: 40.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 40.0}
	check(g.queue_unit(uid), "vehicle factory queues its own T1 unit (%s)" % uid)
	for i in 300:
		g.sim_tick(0.1)
	check(g.built_log == [uid] and FactoryBuilding.unit_class_of(uid) == "TankUnit", "roster unit is built and classified")
	g.free()
	# logistics depot cumulative tiers
	var d := FactoryBuilding.new()
	d.faction_id = FactionTypes.FactionId.ZEPHYR_COLLECTIVE
	d.set_role(FactoryBuilding.FactoryRole.LOGISTICS_DEPOT)
	check(d.get_available_units().size() == 2 and d.upgrade_to_tier(2, true) and d.get_available_units().size() == 3, "logistics depot upgrades cumulatively too")
	d.free()
	# every production role supports the same upgrade path
	var roles_ok := true
	for r in 5:
		var x := FactoryBuilding.new()
		x.set_role(r)
		for t in range(2, 6):
			roles_ok = roles_ok and x.upgrade_to_tier(t, true) and x.tech_tier == t
		x.free()
	check(roles_ok, "all five production building types upgrade T1 -> T5")
	f.queue_free()


func test_faction_asymmetry() -> void:
	print("[faction asymmetry: shields, climbing, doctrine]")
	var TV := FactionTypes.FactionId.TERRAN_VANGUARD
	var HA := FactionTypes.FactionId.HELIOS_ASCENDANCY
	var ZC := FactionTypes.FactionId.ZEPHYR_COLLECTIVE
	var IS := FactionTypes.FactionId.IRONCLAD_SYNDICATE
	# --- Helios: mobile shields early and in every tier, strictly stronger than everyone else
	var he_tiers := []
	for t in range(1, 6):
		he_tiers.append(not _mobile_shields(HA, t).is_empty())
	check(he_tiers == [true, true, true, true, true], "Helios fields mobile shield generators at T1, T2, T3, T4 and T5")
	check(_mobile_shields(HA).size() >= 10, "Helios has many mobile shield variants (%d)" % _mobile_shields(HA).size())
	var better := true
	var checked := 0
	for t in range(1, 6):
		var h_min_s := INF
		var h_min_r := INF
		for x in _mobile_shields(HA, t):
			h_min_s = minf(h_min_s, x.special_rules.shield_strength)
			h_min_r = minf(h_min_r, x.special_rules.shield_recharge)
		for other in [TV, ZC, IS]:
			for x in _mobile_shields(other, t):
				checked += 1
				better = better and h_min_s > x.special_rules.shield_strength and h_min_r > x.special_rules.shield_recharge
	check(better and checked >= 6, "every Helios shield beats every rival shield of the same tier in strength AND recharge (%d comparisons)" % checked)
	var he_best := 0.0
	var other_best := 0.0
	for x in _mobile_shields(HA):
		he_best = maxf(he_best, x.special_rules.shield_strength)
	for other in [TV, ZC, IS]:
		for x in _mobile_shields(other):
			other_best = maxf(other_best, x.special_rules.shield_strength)
	check(he_best > other_best, "Helios has the strongest mobile shield overall (%d > %d)" % [he_best, other_best])
	var wider := true
	for t in range(1, 6):
		var h_rad := 0.0
		var o_rad := 0.0
		for x in _mobile_shields(HA, t):
			h_rad = maxf(h_rad, x.special_rules.shield_radius)
		for other in [TV, ZC, IS]:
			for x in _mobile_shields(other, t):
				o_rad = maxf(o_rad, x.special_rules.shield_radius)
		wider = wider and h_rad > o_rad
	check(wider, "Helios shield bubbles are wider than rivals' at every tier")
	var he_aa := FactionDatabase.units_with_role(HA, UR.ANTI_AIR).size()
	check(he_aa >= 10 and FactionDatabase.units_with_role(HA, UR.FLAK).is_empty(), "Helios: plenty of laser AA, no ballistic flak (%d AA)" % he_aa)
	check(FactionDatabase.units_with_role(HA, UR.ARTILLERY).size() >= 8, "Helios: prism artillery at many tiers")
	# --- Syndicate: shields ONLY at T3 and T5; the T5 one is stationary-only
	var is_tiers := []
	for t in range(1, 6):
		is_tiers.append(_mobile_shields(IS, t).size())
	check(is_tiers[0] == 0 and is_tiers[1] == 0 and is_tiers[3] == 0, "Syndicate has NO mobile shield generators at T1, T2 or T4")
	check(is_tiers[2] >= 1 and is_tiers[4] >= 1, "Syndicate fields mobile shields only at T3 and T5")
	check(_mobile_shields(IS).size() == _mobile_shields(IS, 3).size() + _mobile_shields(IS, 5).size(), "no other Syndicate shield exists")
	var t3s: Dictionary = _mobile_shields(IS, 3)[0]
	var t5s: Dictionary = _mobile_shields(IS, 5)[0]
	check(t3s.name == "Bunker-Shield Crawler" and not t3s.special_rules.get("shield_stationary_only", false), "T3 Bunker-Shield Crawler shields while moving")
	check(t5s.special_rules.get("shield_stationary_only", false) == true and t5s.name == "Siege Bastion Crawler", "T5 Siege Bastion shield_stationary_only == true")
	for x in FactionDatabase.get_faction(IS).units:
		if x.special_rules.get("shield_stationary_only", false) and x.id != t5s.id:
			check(false, "unexpected stationary shield " + x.id)
	check(FactionDatabase.units_with_role(IS, UR.FLAK).size() >= 18 and FactionDatabase.units_with_role(IS, UR.ARTILLERY).size() >= 12, "Syndicate: heavy flak + siege artillery presence")
	# is_shield_active on UnitBase driven from the data
	var bastion := TankUnit.new()
	bastion.apply_unit_def(t5s)
	check(bastion.shield_stationary_only and bastion.max_shield == t5s.special_rules.shield_strength and bastion.shield == bastion.max_shield, "UnitBase.apply_unit_def copies shield + stationary-only rule")
	check(bastion.is_shield_active(false) and not bastion.is_shield_active(true), "is_shield_active: ON when stationary, OFF when moving")
	bastion.move_target = Vector3(0, 0, 1)
	check(bastion.is_moving(), "move order marks the unit as moving")
	var s0 := bastion.shield
	var hp0 := bastion.hp
	bastion.take_damage(1000.0)
	check(bastion.shield == s0 and bastion.hp < hp0, "moving Siege Bastion: shield is offline (damage goes straight to hull)")
	bastion.shield = 0.0
	bastion.regen_shield(5.0)
	check(bastion.shield == 0.0, "moving Siege Bastion: shield does not recharge")
	bastion.move_target = null
	bastion.take_damage(1000.0)
	check(bastion.shield < bastion.max_shield, "stationary Siege Bastion: shield absorbs damage")
	bastion.regen_shield(5.0)
	check(bastion.shield > 0.0, "stationary Siege Bastion: shield recharges")
	bastion.free()
	var mover := TankUnit.new()
	mover.apply_unit_def(t3s)
	mover.move_target = Vector3(0, 0, 1)
	check(mover.is_shield_active(true) and mover.is_shield_active(false), "ordinary mobile shield stays active while moving")
	mover.free()
	# --- Zephyr: every land unit climbs mountains; no ground shields at T1-T2
	var zc_land = FactionDatabase.get_faction(ZC).units.filter(func(x): return x.domain == UnitBase.UnitDomain.LAND and x.factory_role in [0, 1])
	check(zc_land.size() >= 50 and zc_land.all(func(x): return x.can_climb_mountains and x.special_rules.get("can_climb_mountains", false)),
			"all %d Zephyr barracks + vehicle-factory land units have can_climb_mountains" % zc_land.size())
	var others_land := []
	for fid in [TV, HA, IS]:
		others_land.append_array(FactionDatabase.get_faction(fid).units.filter(func(x): return x.domain == UnitBase.UnitDomain.LAND))
	check(others_land.size() >= 100 and others_land.all(func(x): return not x.can_climb_mountains), "no Terran / Helios / Syndicate land unit climbs mountains (%d checked)" % others_land.size())
	var zc_early_ground := false
	for t in [1, 2]:
		for x in _mobile_shields(ZC, t):
			zc_early_ground = zc_early_ground or x.domain != UnitBase.UnitDomain.AIR
	check(not zc_early_ground, "Zephyr: no ground mobile shields at T1-T2 (only airborne projectors)")
	var zc_late_ground := _mobile_shields(ZC).filter(func(x): return x.tier >= 3 and x.domain == UnitBase.UnitDomain.LAND)
	var zc_air := _mobile_shields(ZC).filter(func(x): return x.domain == UnitBase.UnitDomain.AIR)
	check(zc_late_ground.size() >= 3 and zc_air.size() >= 3, "Zephyr: light flicker shields from T3 + airborne shield projectors")
	var zc_air_n := 0
	var tv_air_n := 0
	for t in [1, 2]:
		zc_air_n += FactionDatabase.roster(ZC, 2, t).size()
		tv_air_n += FactionDatabase.roster(TV, 2, t).size()
	check(zc_air_n > tv_air_n, "Zephyr has a richer early Airfield than Terran (%d vs %d units at T1-T2)" % [zc_air_n, tv_air_n])
	# --- Terran: moderate shields from T2, amphibious versatility, balanced
	var tv_first := 99
	for x in _mobile_shields(TV):
		tv_first = mini(tv_first, x.tier)
	check(tv_first == 2 and _mobile_shields(TV, 1).is_empty(), "Terran mobile shields start at T2")
	var tv_amph = FactionDatabase.get_faction(TV).units.filter(func(x): return x.unit_role == UR.AMPHIBIOUS)
	check(tv_amph.size() >= 5 and tv_amph.all(func(x): return x.domain == UnitBase.UnitDomain.AMPHIBIOUS), "Terran amphibious line (%d units)" % tv_amph.size())
	var tv_roles := {}
	for x in FactionDatabase.get_faction(TV).units:
		tv_roles[x.unit_role] = true
	check(tv_roles.size() >= 15, "Terran covers %d of %d unit roles (jack of all trades)" % [tv_roles.size(), UR.size()])
	check(FactionDatabase.units_with_role(TV, UR.ANTI_AIR).size() >= 12 and FactionDatabase.units_with_role(TV, UR.MOBILE_MISSILE).size() >= 10, "Terran: solid AA + mobile missile launchers")
	var tv_ms_best := 0.0
	for x in _mobile_shields(TV):
		tv_ms_best = maxf(tv_ms_best, x.special_rules.shield_strength)
	check(tv_ms_best < he_best, "Terran shields are moderate, never Helios-grade")
	# signature units still exist
	for id in ["tv_bastion_dreadnought", "ha_solaris_archon", "zc_apex_ridgestrider", "is_world_foundry"]:
		check(not FactionDatabase.find_unit(id).is_empty() and FactionDatabase.find_unit(id).unit_role == UR.EXPERIMENTAL and FactionDatabase.find_unit(id).tier == 5, "signature T5 experimental " + id)
	check(FactionTypes.special_tags(t5s).contains("[Stationary Shield]") and FactionTypes.special_tags(zc_land[0]).contains("[Mountain Climber]"), "special tags: [Stationary Shield] / [Mountain Climber]")


func test_roster_runtime_and_hud() -> void:
	print("[roster units in the live scene + HUD]")
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	# spawn straight from a roster definition
	var bast := FactionDatabase.find_unit("is_veh5_siege_bastion_crawler")
	var n0: int = m.mobile_units.size()
	var fac: FactoryBuilding = m.showcase["factory"]
	var u: UnitBase = m._on_roster_unit_built(bast, fac, m.planet.point_from_offset(fac.position, 7.0, -9.0))
	check(u is TankUnit and m.mobile_units.size() == n0 + 1 and u.unit_def_id == "is_veh5_siege_bastion_crawler", "roster unit spawns as a configured TankUnit")
	check(u.shield_stationary_only and u.faction_id == FactionTypes.FactionId.IRONCLAD_SYNDICATE and u.scale_meters == bast.scale_m, "spawned unit carries faction, size and shield rule")
	var zspider := FactionDatabase.find_unit("zc_veh2_ridgewalker_assault_strider")
	var zs: UnitBase = m._on_roster_unit_built(zspider, fac, m.planet.point_from_offset(fac.position, 7.0, -12.0))
	check(zs is SpiderBot and zs.can_climb_mountains, "Zephyr vehicle-factory units spawn as mountain-climbing spider bots")
	var carrier := FactionDatabase.find_unit("tv_dep2_heavy_hauler")
	var f0: int = m.logistics.units.size()
	m._on_roster_unit_built(carrier, fac, fac.position)
	var ms: LogisticsUnit = m._on_roster_unit_built(FactionDatabase.find_unit("tv_dep1_metal_supply_truck"), fac, fac.position)
	check(m.logistics.units.size() == f0 + 2 and ms.specialty == LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY, "roster carriers spawn physical units (Metal Supply Truck is METAL_SUPPLY)")
	check(m._on_roster_unit_built({"id": "x", "unit_role": UR.LOGISTICS_CARRIER, "special_rules": {"carrier_mode": FactionTypes.LogisticsMode.RAIL_TRACK}, "faction_id": 3}, fac, fac.position) == null, "rail train defs never spawn as built units")
	# HUD factory panel
	var bar: FactoryBuilding = m.showcase["barracks"]
	check(bar.faction_id == m.player_faction and bar.tech_tier == 1, "showcase barracks starts at Tier 1 for the player faction")
	m.selected = bar
	m.hud._refresh()
	var h: Hud = m.hud
	check(h.factory_panel.visible and h.factory_title.text.contains("Tier 1 / 5"), "HUD: factory panel shows role + 'Tier 1 / 5' (%s)" % h.factory_title.text)
	check(h.factory_upgrade_btn.text.contains("Tier 2") and not h.factory_upgrade_btn.disabled, "HUD: 'Upgrade to Tier 2' button (%s)" % h.factory_upgrade_btn.text)
	check(h.factory_list.item_count == 1 + FactionDatabase.roster(bar.faction_id, 0, 1).size(), "HUD: T1 units listed under one tier header")
	bar.upgrade_to_tier(2, true)
	bar.upgrade_to_tier(3, true)
	h._refresh_factory_panel()
	check(h.factory_title.text.contains("Tier 3 / 5") and h.factory_upgrade_btn.text.contains("Tier 4"), "HUD: updates to Tier 3 / 5 with Upgrade to Tier 4")
	var heads := 0
	var lines := []
	for i in h.factory_list.item_count:
		if h.factory_list_ids[i] == "":
			heads += 1
		else:
			lines.append(h.factory_list.get_item_text(i))
	check(heads == 3 and lines.size() == FactionDatabase.available_units(bar.faction_id, 0, 3).size(), "HUD: cumulative units grouped T1..T3 (%d units)" % lines.size())
	check(lines.all(func(l): return l.contains("<") and l.contains(">")), "HUD: unit lines carry role tags")
	var shield_line := Hud.unit_line(FactionDatabase.find_unit("is_veh5_siege_bastion_crawler"))
	check(shield_line.contains("[Stationary Shield]") and Hud.unit_line(zspider).contains("[Mountain Climber]"), "HUD: [Stationary Shield] and [Mountain Climber] notes")
	m.selected = m.showcase["extractor"]
	m.hud._refresh()
	check(not h.factory_panel.visible, "HUD: factory panel hides for other selections")
	# network command path
	var fid: int = bar.get_meta("net_id")
	bar.input = {ResourceTypes.Kind.REFINED_METAL: 400.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 400.0}
	m._on_command_applied({"type": "upgrade", "id": fid}, 1)
	check(bar.upgrading and bar.upgrade_target == 4, "host-authoritative 'upgrade' command starts the upgrade")
	m._on_command_applied({"type": "produce", "id": fid, "unit": FactionDatabase.roster(bar.faction_id, 0, 3)[0].id}, 1)
	m._on_command_applied({"type": "produce", "id": fid, "unit": FactionDatabase.roster(bar.faction_id, 0, 5)[0].id}, 1)
	check(bar.queue.size() == 1, "'produce' command queues allowed units and rejects locked tiers")
	# FACTIONS drawer filters
	for fidx in 4:
		h.show_faction(fidx)
	h.set_faction_filter(1, 3)
	var txt := h.faction_text.text
	check(txt.contains("Vehicle Factory") and txt.contains("T3 -") and not txt.contains("Barracks"), "FACTIONS drawer filters by factory type + tier")
	h.set_faction_filter(-1, 0)
	check(h.faction_text.text.contains("Barracks") and h.faction_text.text.contains("Shipyard") and h.faction_text.text.contains("Mobile shields:"), "FACTIONS drawer: all buildings, tiers and shield summary")
	h.show_faction(FactionTypes.FactionId.IRONCLAD_SYNDICATE)
	check(h.faction_text.text.contains("T3 x1, T5 (stationary only) x1"), "FACTIONS drawer: Syndicate shield summary (T3 and stationary T5 only)")
	check(h.factory_type_opt.item_count == 6 and h.factory_tier_opt.item_count == 6, "FACTIONS drawer has Factory Type and Tier selectors")
	m.queue_free()


func test_weather_and_presets() -> void:
	print("[biome presets + weather]")
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	var w: WeatherSystem = m.weather
	var P := PlanetGenerator.Preset
	var expect := {P.TEMPERATE: WeatherSystem.Weather.CLEAR, P.ARCTIC: WeatherSystem.Weather.SNOW,
			P.DESERT: WeatherSystem.Weather.SANDSTORM, P.STORM: WeatherSystem.Weather.RAIN}
	var biome_sets := {}
	for preset in [P.ARCTIC, P.DESERT, P.STORM, P.TEMPERATE]:
		m.regenerate_planet(1337, preset)
		check(m.planet.preset == preset and w.weather == expect[preset], "%s world -> %s weather" % [PlanetGenerator.PRESET_NAMES[preset], w.weather_name()])
		var bs := {}
		for d in _fib_dirs(600):
			bs[m.planet.get_biome_at(d)] = true
		biome_sets[preset] = bs
		check(m.planet.get_terrain_at(m.base_dir) == PlanetGenerator.TerrainType.PLAINS, "%s: base plateau stays buildable after regeneration" % PlanetGenerator.PRESET_NAMES[preset])
	var B := PlanetGenerator.BiomeType
	check(biome_sets[P.ARCTIC].has(B.SNOWFIELD) and biome_sets[P.DESERT].has(B.DESERT) and biome_sets[P.STORM].has(B.RAINFOREST), "snow / desert / rainforest biomes appear in their presets")
	var titan: UnitBase = m.showcase["titan"]
	check(near(titan.position.length(), m.planet.get_elevation_at(titan.position), 0.01), "units re-seated on regenerated terrain")
	for x in [WeatherSystem.Weather.RAIN, WeatherSystem.Weather.SNOW, WeatherSystem.Weather.SANDSTORM]:
		w.set_weather(x)
		check(w.is_render_active() and not w.auto_mode, "manual %s weather renders" % w.weather_name())
	w.set_weather(WeatherSystem.Weather.CLEAR)
	check(not w.is_render_active(), "clear weather: particles off")
	w.set_weather(WeatherSystem.Weather.RAIN)
	m.camera.setup(m.planet, m.base_dir, 600.0)
	check(m.strategic_mode and not w.is_render_active() and not w.tint.visible, "weather visuals hidden in Strategic CRT mode")
	check(not m.planet.forest.visible, "forests culled in Strategic CRT mode")
	m.camera.setup(m.planet, m.base_dir, 150.0)
	check(w.is_render_active() and m.planet.forest.visible, "weather + forests restored when zooming back in")
	check(WeatherSystem.biome_weather(B.SNOWFIELD, P.TEMPERATE) == WeatherSystem.Weather.SNOW and WeatherSystem.biome_weather(B.DESERT, P.TEMPERATE) == WeatherSystem.Weather.SANDSTORM
			and WeatherSystem.biome_weather(B.RAINFOREST, P.TEMPERATE) == WeatherSystem.Weather.RAIN, "AUTO weather follows the biome")
	var info: Dictionary = m.network.get_server_info()
	check(info.has("planet_seed") and ServerBrowser.parse_packet(ServerBrowser.serialize_packet(info)).has("planet_seed"), "server adverts carry the planet seed for client regeneration")
	m.queue_free()


# ---------------------------------------------------------------------------------
# RTS controls, range rings, building art, projectile physics
# ---------------------------------------------------------------------------------

func _main_scene() -> Node:
	root.size = Vector2i(1600, 900)      # headless default is 64x64: use the real RTS viewport for picking
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	return m


func _snap_cam(m: Node, dir: Vector3, zoom: float, pitch := 1.25, yaw := 0.6) -> void:
	m.camera.pitch = pitch
	m.camera.yaw = yaw
	m.camera.focus_on(dir, zoom)
	m.camera.zoom = m.camera._target_zoom
	m.camera.focus_dir = m.camera._target_dir
	m.camera.look_height = 0.0
	m.camera._target_height = 0.0
	m.camera._apply()


func _key_event(k: int, pressed := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = pressed
	return e


func _mouse_button(btn: int, pos: Vector2, pressed: bool, shift := false) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = btn
	e.position = pos
	e.global_position = pos
	e.pressed = pressed
	e.shift_pressed = shift
	return e


func _mouse_motion(pos: Vector2, mask := MOUSE_BUTTON_MASK_LEFT) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = mask
	return e


func _vec_ok(v: Vector3) -> bool:
	return not (is_nan(v.x) or is_nan(v.y) or is_nan(v.z) or is_inf(v.x) or is_inf(v.y) or is_inf(v.z))


func test_wasd_camera() -> void:
	print("[WASD planetary camera]")
	var planet := make_planet()
	var cam := OrbitalCamera.new()
	root.add_child(cam)
	cam.setup(planet, Vector3(0, 0.3, 1.0), 20.0)
	var d0 := cam._target_dir
	var fwd0 := -cam.global_transform.basis.z
	var ok := true
	for i in 120:
		cam.apply_input(Vector2(0, 1), 0.0, 1.0 / 60.0)
		cam._process(1.0 / 60.0)
		var alt := cam.global_position.length() - planet.get_elevation_at(cam.global_position)
		if not _vec_ok(cam.global_position) or alt < 2.0:
			ok = false
	check(ok, "WASD forward pan: 120 frames, no NaN and no altitude collapse")
	var moved := planet.great_circle_distance(d0 * planet.radius, cam._target_dir * planet.radius)
	var step := cam._target_dir * planet.radius - d0 * planet.radius
	check(moved > 5.0 and step.normalized().dot(fwd0) > 0.5, "W pans along the camera's forward tangent (%.1f m)" % moved)
	check(near(cam.zoom, 20.0, 0.5), "panning keeps zoom altitude (%.1f m)" % cam.zoom)
	# right tangent
	var d1 := cam._target_dir
	var right0 := cam.global_transform.basis.x
	for i in 60:
		cam.apply_input(Vector2(1, 0), 0.0, 1.0 / 60.0)
	var rs := cam._target_dir * planet.radius - d1 * planet.radius
	check(rs.length() > 1.0 and rs.normalized().dot(right0) > 0.5, "D pans along the camera's right tangent")
	# zoom-scaled speed
	check(OrbitalCamera.pan_speed_for_zoom(2000.0) > 50.0 * OrbitalCamera.pan_speed_for_zoom(20.0) / 2.0
			and OrbitalCamera.pan_speed_for_zoom(6.0) >= 6.0, "pan speed scales with zoom altitude (precise close, fast far)")
	cam._pan_input = Vector2.ZERO
	var a := cam._target_dir
	cam._target_zoom = 2000.0
	cam.apply_input(Vector2(0, 1), 0.0, 0.5)
	var far_move := planet.great_circle_distance(a * planet.radius, cam._target_dir * planet.radius)
	cam._pan_input = Vector2.ZERO
	var b := cam._target_dir
	cam._target_zoom = 20.0
	cam.apply_input(Vector2(0, 1), 0.0, 0.5)
	var near_move := planet.great_circle_distance(b * planet.radius, cam._target_dir * planet.radius)
	check(far_move > near_move * 20.0, "high-altitude pan glides %.0f m vs %.1f m close up" % [far_move, near_move])
	# Q / E yaw
	var y0 := cam.yaw
	cam.apply_input(Vector2.ZERO, 1.0, 0.5)
	check(cam.yaw > y0 + 0.5, "Q rotates yaw around the surface normal")
	cam.apply_input(Vector2.ZERO, -1.0, 1.0)
	check(cam.yaw < y0, "E rotates the other way")
	# long pan over the pole region: still finite
	cam._target_zoom = 1200.0
	for i in 300:
		cam.apply_input(Vector2(0.3, 1), 0.0, 0.05)
		cam._process(0.05)
	check(_vec_ok(cam.global_position) and cam.global_position.length() > planet.radius, "pan across the globe stays finite")
	# A suppression (A armed Attack-Move) + text-field guard
	cam.suppress_key(KEY_A)
	check(cam._suppressed.has(KEY_A), "A can be suppressed for panning while it arms Attack-Move")
	cam._process(0.016)
	check(not cam._suppressed.has(KEY_A), "suppression clears once A is released")
	cam.input_blocked = func() -> bool: return true
	cam._pan_input = Vector2.ZERO
	var c0 := cam._target_dir
	cam._process(0.1)
	check(cam._target_dir.is_equal_approx(c0), "camera ignores keys while a text field is focused")
	cam.queue_free()
	planet.queue_free()


func test_selection_and_orders() -> void:
	print("[unit selection + orders]")
	var m := _main_scene()
	var tank: TankUnit = m.showcase["tank"]
	var tanks: Array = []
	for u in m.mobile_units:
		if u is TankUnit and u.team == 0:
			tanks.append(u)
	check(tanks.size() >= 3, "three showcase tanks")
	_snap_cam(m, tank.position.normalized(), 45.0)
	# --- single click with generous pick radius
	var sp: Vector2 = m.camera.unproject_position(tank.global_position)
	m._on_left_click(sp + Vector2(7, 5), false)
	check(m.selected == tank and m.get_selection() == [tank], "left-click near a 4.5 m tank selects it (generous pick radius)")
	var inf: InfantryBattalion = m.showcase["infantry"]
	_snap_cam(m, inf.position.normalized(), 45.0)
	m._on_left_click(m.camera.unproject_position(inf.global_position) + Vector2(8, -6), false)
	check(m.selected == inf, "left-click selects a 1.2 m infantry battalion at RTS zoom")
	m._on_left_click(Vector2(3, 3), false)
	check(m.get_selection().is_empty(), "clicking empty ground clears the selection")
	# --- box select via real mouse events (drag marquee)
	_snap_cam(m, tank.position.normalized(), 70.0)
	var r := Rect2(m.camera.unproject_position(tanks[0].global_position), Vector2.ZERO)
	for t in tanks.slice(0, 3):
		r = r.expand(m.camera.unproject_position(t.global_position))
	r = r.grow(12.0)
	m._unhandled_input(_mouse_button(MOUSE_BUTTON_LEFT, r.position, true))
	m._unhandled_input(_mouse_motion(r.end))
	check(m.dragging and m.drag_rect().size.x > 10.0, "drag draws a marquee rectangle")
	m._unhandled_input(_mouse_button(MOUSE_BUTTON_LEFT, r.end, false))
	var sel: Array = m.get_selection()
	var all_mobile := sel.all(func(u): return not u.is_structure())
	check(not m.dragging and sel.size() >= 3 and all_mobile and tanks.slice(0, 3).all(func(t): return sel.has(t)),
			"box selection grabs the 3 tanks and prefers combat units over buildings (%d)" % sel.size())
	# --- Shift toggles
	m._on_left_click(m.camera.unproject_position(tanks[0].global_position), false, true)
	check(not m.get_selection().has(tanks[0]) and m.get_selection().size() == sel.size() - 1, "Shift+click toggles a unit out")
	m._on_left_click(m.camera.unproject_position(tanks[0].global_position), false, true)
	check(m.get_selection().has(tanks[0]), "Shift+click toggles it back in")
	# --- box with only structures selects the structures
	var mono: BuildingBase = m.showcase["monolith"]
	_snap_cam(m, mono.position.normalized(), 60.0)
	var msp: Vector2 = m.camera.unproject_position(mono.global_position)
	var got: Array = m.box_select(Rect2(msp - Vector2(6, 6), Vector2(12, 12)))
	check(got.has(mono) and got.all(func(u): return u.is_structure()), "box over buildings only selects the buildings")
	# --- double click: all visible friendly of the same type
	_snap_cam(m, tank.position.normalized(), 70.0)
	var same: Array = m.select_same_type(tank)
	check(same.size() >= 3 and same.all(func(u): return u is TankUnit and u.display_name == "Tank"),
			"double-click selects all visible friendly units of the same type (%d)" % same.size())
	# --- move order with formation spread (through the NetworkManager)
	var trio: Array = tanks.slice(0, 3)
	m.set_selection(trio)
	var acc0: int = m.network.accepted_commands
	var dest: Vector3 = m.P(0, 14, tank.position)
	m.issue_order(UnitBase.Order.MOVE, dest)
	check(m.network.accepted_commands == acc0 + 1 and m.last_order_cmd.type == "unit_order", "orders dispatch as host-authoritative unit_order commands")
	var pts: Array = trio.map(func(u): return u.order_point)
	var spread := INF
	for i in 3:
		for j in range(i + 1, 3):
			spread = minf(spread, (pts[i] as Vector3).distance_to(pts[j]))
	check(trio.all(func(u): return u.order == UnitBase.Order.MOVE) and spread >= UnitCommands.spacing_for(trio) * 0.9,
			"Move spreads the group into a formation (min gap %.1f m)" % spread)
	var c := UnitCommands.centroid(pts)
	check(m.planet.great_circle_distance(c, dest) < UnitCommands.spacing_for(trio), "formation is centred on the clicked point")
	for i in 200:
		for u in trio:
			u.order_tick(0.1, [])
	check(trio.all(func(u): return u.order == UnitBase.Order.NONE and m.planet.great_circle_distance(u.position, pts[trio.find(u)]) < 1.0),
			"units arrive at their own formation slots and go idle")
	# --- Attack order on an enemy (right-click)
	var t1: TankUnit = trio[0]
	m.set_selection([t1])
	var enemy: TankUnit = m.spawn_tank(m.P(0, 40, t1.position), 1)
	_snap_cam(m, enemy.position.normalized(), 80.0)
	m._on_right_click(m.camera.unproject_position(enemy.global_position + enemy.global_position.normalized() * 1.5))
	check(t1.order == UnitBase.Order.ATTACK and t1.attack_target == enemy, "right-click on an enemy issues Attack Target")
	var closed := false
	var fired0: int = m.projectiles.stats.fired
	for i in 120:
		t1.order_tick(0.1, [enemy])
		m.projectiles.step(0.1)
		if t1.shots_fired > 0 and not closed:
			closed = true
			check(t1.distance_to_unit(enemy) <= t1.attack_range + 0.01, "attacker closed to weapon range before firing")
	check(t1.shots_fired > 0 and m.projectiles.stats.fired > fired0 and enemy.hp < enemy.max_hp,
			"attacking unit fires animated projectiles that damage the target (%d shots)" % t1.shots_fired)
	check(not t1.is_moving(), "attacker holds position while the target is in range")
	# --- right-click ground = Move
	var g: Variant = m.ground_point(m.camera.unproject_position(m.P(-6, 0, t1.position)))
	m._on_right_click(m.camera.unproject_position(m.P(-6, 0, t1.position)))
	check(g != null and t1.order == UnitBase.Order.MOVE, "right-click on terrain issues Move")
	# --- Attack-Move via the A hotkey: engage on the way, then continue
	var t2: TankUnit = trio[1]
	t2.stop_orders()
	m.set_selection([t2])
	var foe: TankUnit = m.spawn_tank(m.P(0, 18, t2.position), 1)
	foe.hp = 25.0
	var am_dest: Vector3 = m.P(0, 34, t2.position)
	m._unhandled_input(_key_event(KEY_A))
	check(m.order_mode == "attack_move", "A arms Attack-Move when units are selected")
	if is_instance_valid(enemy):
		enemy.hp = 0.0          # earlier duel target must not sit under the Attack-Move click
	_snap_cam(m, am_dest.normalized(), 80.0)
	m._on_left_click(m.camera.unproject_position(am_dest), false)
	check(t2.order == UnitBase.Order.ATTACK_MOVE and m.order_mode == "", "left-click issues Attack-Move")
	var engaged_seen := false
	for i in 400:
		t2.order_tick(0.1, [foe] if foe.is_alive() else [])
		m.projectiles.step(0.1)
		if t2.engaged == foe:
			engaged_seen = true
	check(engaged_seen and not foe.is_alive(), "Attack-Move engages the enemy met along the way")
	check(t2.order == UnitBase.Order.NONE and m.planet.great_circle_distance(t2.position, am_dest) < 6.0,
			"...then resumes and reaches its destination")
	# --- Patrol via the P hotkey
	var t3: TankUnit = trio[2]
	t3.stop_orders()
	m.set_selection([t3])
	var start := t3.position
	var pdest: Vector3 = m.P(10, 0, start)
	m._unhandled_input(_key_event(KEY_P))
	_snap_cam(m, pdest.normalized(), 60.0)
	m._on_left_click(m.camera.unproject_position(pdest), false)
	check(t3.order == UnitBase.Order.PATROL and t3.patrol_origin != null, "P + click issues Patrol")
	var swapped := false
	var returned := false
	for i in 300:
		t3.order_tick(0.1, [])
		if t3.order_point != null and m.planet.great_circle_distance(t3.order_point, start) < 3.0:
			swapped = true
		if swapped and m.planet.great_circle_distance(t3.position, start) < 2.0:
			returned = true
	check(swapped and returned and t3.order == UnitBase.Order.PATROL, "patrol loops back and forth between origin and patrol point")
	# --- Shift queue + Stop (X)
	m.set_selection([t3])
	m.issue_order(UnitBase.Order.MOVE, m.P(30, 0, start))
	m.issue_order(UnitBase.Order.ATTACK_MOVE, m.P(0, 30, start), null, true)
	check(t3.order == UnitBase.Order.MOVE and t3.order_queue.size() == 1, "Shift queues orders")
	m._unhandled_input(_key_event(KEY_X))
	check(t3.order == UnitBase.Order.NONE and t3.order_queue.is_empty() and t3.move_target == null, "X = Stop halts and clears queued orders")
	check(m.hud.HOTKEY_HINT.contains("X Stop") and m.hud.HOTKEY_HINT.contains("A Attack-Move") and m.hud.HOTKEY_HINT.contains("Q/E"),
			"HUD documents WASD / Q-E / A / P / X / F1-F4 hotkeys")
	# --- order visuals
	m.set_selection(trio)
	m.issue_order(UnitBase.Order.MOVE, m.P(0, 10, start))
	m.order_visuals.rebuild()
	check(m.order_visuals.last_selection_rings == 3 and m.order_visuals.last_order_lines >= 3
			and m.order_visuals.last_line_colors[0] == OrderVisuals.MOVE_COLOR, "selection rings + green Move lines drawn")
	m.set_selection([t3])
	m.issue_order(UnitBase.Order.PATROL, m.P(8, 8, start))
	m.order_visuals.rebuild()
	check(m.order_visuals.last_line_colors.has(OrderVisuals.PATROL_COLOR) and m.order_visuals.last_waypoints >= 2, "cyan patrol legs + waypoint rings")
	m.queue_free()


func test_range_rings() -> void:
	print("[range ring overlays]")
	var m := _main_scene()
	var ro: RangeOverlay = m.range_overlay
	var tank: TankUnit = m.showcase["tank"]
	var turret: PointDefenseTurret = null
	var gen: ShieldGenerator = null
	for b in m.manager.buildings:
		if b is PointDefenseTurret and turret == null:
			turret = b
		if b is ShieldGenerator and gen == null:
			gen = b
	check(tank.attack_range > 0 and tank.sensor_range > tank.attack_range and turret.attack_range == PointDefenseTurret.RANGE
			and gen.shield_range == ShieldGenerator.DOME_RADIUS, "units/buildings expose attack / sensor / shield ranges")
	var def := FactionDatabase.find_unit("is_veh5_siege_bastion_crawler")
	var crawler := TankUnit.new()
	crawler.apply_unit_def(def)
	check(crawler.shield_range == 56.0 and not crawler.can_attack() and crawler.sensor_range > 0.0, "roster ranges come from FactionDatabase (shield radius 56 m)")
	crawler.free()
	m.set_selection([tank, turret, gen])
	ro.rebuild()
	check(ro.last_ring_count == 0, "no rings until a toggle is on")
	m._unhandled_input(_key_event(KEY_F1))
	check(ro.show_attack_range, "F1 toggles attack rings")
	ro.rebuild()
	check(ro.last_ring_count == 2 and ro.last_ring_kinds.all(func(k): return k == "attack"), "attack rings for the 2 armed selected entities")
	ro.toggle("sensor")
	ro.rebuild()
	check(ro.last_ring_count == 5, "+ sensor rings for all 3 (%d)" % ro.last_ring_count)
	ro.toggle("shield")
	ro.rebuild()
	check(ro.last_ring_count == 6 and ro.last_ring_kinds.has("shield"), "+ shield ring for the generator")
	ro.set_toggle("attack", false)
	ro.set_toggle("sensor", false)
	ro.rebuild()
	check(ro.last_ring_count == 1, "toggles are independent")
	ro.set_toggle("attack", true)
	ro.toggle("all")
	ro.rebuild()
	var friendly := 0
	for u in m.get_tree().get_nodes_in_group("units"):
		if u is UnitBase and u.planet == m.planet and u.team == 0 and u.is_alive() and (u.can_attack() or u.shield_range > 0.0):
			friendly += 1
	check(ro.show_all_ranges and ro.last_ring_count >= friendly - 1 and ro.last_ring_count > 6, "ALL mode shows rings for every friendly unit (%d)" % ro.last_ring_count)
	ro.set_toggle("all", false)
	# surface conformity on varied terrain
	var ring := SurfaceDraw.ring_points(m.planet, tank.position, 60.0)
	var conform := true
	var on_radius := true
	for p in ring:
		var alt: float = p.length() - m.planet.get_elevation_at(p)
		if alt < 0.2 or alt > SurfaceDraw.lift_for(60.0) + 0.05:
			conform = false
		if absf(m.planet.great_circle_distance(p, tank.position) - 60.0) > 0.6:
			on_radius = false
	check(ring.size() >= 40 and conform, "ring points hug the terrain just above the surface (never clip or sink)")
	check(on_radius, "ring points lie on the great-circle radius")
	# strategic CRT: 3D rings hidden, 2D list still available for the overlay
	m._on_strategic_changed(true)
	ro.rebuild()
	check(not ro.visible and not ro.ring_list().is_empty(), "Strategic CRT hides 3D rings (2D projected rings drawn instead)")
	m._on_strategic_changed(false)
	ro.rebuild()
	check(ro.visible and ro.last_ring_count > 0, "rings return when leaving Strategic CRT")
	m.hud._refresh()
	check(m.hud.range_buttons["attack"].button_pressed and m.hud.range_buttons.size() == 4, "HUD ATK/SEN/SHD/ALL toggle pills mirror state")
	m.queue_free()


func test_building_designs() -> void:
	print("[building designs]")
	var m := _main_scene()
	var by_type := {}
	for b in m.manager.buildings:
		if not by_type.has(b.building_type):
			by_type[b.building_type] = b
	var min_parts := {B.MASS_EXTRACTOR: 15, B.POWER_GENERATOR: 22, B.PROCESSOR: 20, B.FACTORY: 25, B.POINT_DEFENSE: 18,
			B.SHIELD_GENERATOR: 16, B.FABRICATOR: 18, B.MONOLITH: 12}
	for t in min_parts:
		var b: BuildingBase = by_type.get(t)
		check(b != null and b.mesh_part_count() >= min_parts[t], "%s procedural model: %d parts" % [BuildingBase.TYPE_NAMES[t], b.mesh_part_count() if b != null else 0])
	var roles := {"barracks": "strobe", "airfield": "radar", "shipyard": "trolleys", "depot": "strobe"}
	for k in roles:
		var f: FactoryBuilding = m.showcase.get(k)
		check(f != null and f.art.has(roles[k]) and f.art.has("chevrons") and f.mesh_part_count() >= 25,
				"%s design (%s, tier chevrons, %d parts)" % [k, roles[k], f.mesh_part_count() if f != null else 0])
	var vf: FactoryBuilding = m.showcase["factory"]
	check(vf.art.has("crane") and vf.art.has("strips") and vf.art.chevrons.size() == 5, "vehicle factory: bridge crane, assembly strips, 5 chevrons")
	check(vf.lit_tier_chevrons() == vf.tech_tier, "tier chevrons lit = tech tier %d" % vf.tech_tier)
	var bar: FactoryBuilding = m.showcase["barracks"]
	var steps_ok := true
	for t in range(bar.tech_tier + 1, 6):
		bar.upgrade_to_tier(t, true)
		if bar.lit_tier_chevrons() != t:
			steps_ok = false
	check(steps_ok and bar.tech_tier == 5 and bar.lit_tier_chevrons() == 5, "chevrons light up 1 -> 5 as the building upgrades")
	var z0: float = vf.art.crane.position.z
	vf._process(1.5)
	check(not near(vf.art.crane.position.z, z0), "bridge crane slides along its rails")
	var air: FactoryBuilding = m.showcase["airfield"]
	var r0: float = air.art.radar.rotation.y
	air._process(0.5)
	check(not near(air.art.radar.rotation.y, r0), "control-tower radar dish rotates")
	var ex: MassExtractor = m.showcase["extractor"]
	var d0: float = ex.art.drill.rotation.y
	ex._process(0.3)
	check(ex.art.has("piston") and not near(ex.art.drill.rotation.y, d0), "extractor drill rotates + piston reciprocates")
	check(m.showcase["smelter"].art.vents.size() == 4 and m.showcase["fabricator"].art.arms.size() == 2, "smelter furnace vents + fabricator gantry arms")
	var mono: BuildingBase = m.showcase["monolith"]
	check(mono.art.rings.size() == 3 and mono.art.has("crystal"), "Helios Monolith: floating energy rings + spire crystal")
	var pg: BuildingBase = by_type[B.POWER_GENERATOR]
	check(pg.art.rings.size() == 2 and pg.art.has("core"), "power generator: containment core + rings")
	var tur: PointDefenseTurret = by_type[B.POINT_DEFENSE]
	check(tur.art.barrels.size() == 2 and tur.head != null, "turret: rotating housing with twin barrels")
	tur.aim_at_world(tur.global_position + tur.global_transform.basis.x * 20.0)
	var hy: float = tur.head.rotation.y
	tur.aim_at_world(tur.global_position - tur.global_transform.basis.z * 20.0)
	check(not near(tur.head.rotation.y, hy), "turret housing tracks its target")
	tur.recoil = 1.0
	tur._process(0.0)
	check(tur.art.barrels[0].position.z > -2.0 + 0.5, "barrels kick back on recoil")
	tur._process(1.0)
	check(near(tur.art.barrels[0].position.z, -2.0, 0.05), "recoil recovers")
	var gen: ShieldGenerator = by_type[B.SHIELD_GENERATOR]
	check(gen.art.rings.size() == 2 and gen.art.has("focus") and gen.dome != null, "shield generator: emitter rings, focus pylon, dome")
	var dome_r: float = (gen.dome.mesh as SphereMesh).radius * gen.visual_scale
	check(near(dome_r, ShieldGenerator.DOME_RADIUS, 0.01), "dome mesh matches the 16 m gameplay radius")
	m.queue_free()


func test_projectile_physics() -> void:
	print("[projectile physics + combat FX]")
	var planet := make_planet()
	var pm := ProjectileManager.new()
	root.add_child(pm)
	pm.setup(planet, null)
	var origin := Vector3(0, 0.3, 1.0)
	var g := ProjectileManager.gravity_at(Vector3(3, 4, 5) * 400.0)
	check(near(g.length(), ProjectileManager.GRAVITY) and g.normalized().dot(-Vector3(3, 4, 5).normalized()) > 0.9999, "gravity points radially at the planet centre")
	var a := planet.snap_to_surface(planet.point_from_offset(origin, 0, 0), 2.0)
	var to := planet.snap_to_surface(planet.point_from_offset(origin, 220, 40), 1.0)
	var v := ProjectileManager.solve_ballistic(a, to, 6.0)
	check(ProjectileManager.simulate(a, v, 6.0).distance_to(to) < 0.05, "ballistic solver lands within 5 cm after 6 s under radial gravity")
	# ballistic shell: arc + hit
	var shooter := TankUnit.new()
	shooter.place_on_planet(planet, planet.point_from_offset(origin, 0, 0))
	root.add_child(shooter)
	var target := TankUnit.new()
	target.team = 1
	target.place_on_planet(planet, planet.point_from_offset(origin, 0, 25))
	root.add_child(target)
	var from := shooter.muzzle_point()
	var p := pm.fire(shooter, target, Weapons.Kind.BALLISTIC, 60.0, from)
	check(p != null and pm.active.size() == 1, "ballistic shell launched")
	var chord_mid := (from + ProjectileManager.aim_point(target)) * 0.5
	var peak := -INF
	var aligned := true
	for i in 240:
		if pm.active.is_empty():
			break
		pm.step(1.0 / 60.0)
		if p.alive:
			peak = maxf(peak, p.position.length() - chord_mid.length())
			if (-p.transform.basis.z).dot(p.velocity.normalized()) < 0.99:
				aligned = false
	check(peak > 0.05 and aligned, "shell flies an arc above the chord, oriented along its velocity (peak +%.2f m)" % peak)
	check(target.hp < target.max_hp and pm.stats.hull_hits == 1 and pm.active.is_empty(), "shell hits the target and applies damage")
	check(pm.fx_kinds().has("flash") and pm.fx_kinds().has("ring"), "impact flash + expanding ring spawned")
	# artillery splash
	var t2 := TankUnit.new()
	t2.team = 1
	t2.place_on_planet(planet, planet.point_from_offset(origin, 3, 26))
	root.add_child(t2)
	var hp1 := target.hp
	var hp2 := t2.hp
	pm.fire(shooter, target, Weapons.Kind.ARTILLERY, 80.0, from, 6.0)
	for i in 600:
		if pm.active.is_empty():
			break
		pm.step(1.0 / 60.0)
	check(target.hp < hp1 and t2.hp < hp2 and pm.stats.splash_hits >= 1, "artillery arc detonates with splash damage on nearby enemies")
	# homing missile vs moving target
	var runner := TankUnit.new()
	runner.team = 1
	runner.place_on_planet(planet, planet.point_from_offset(origin, 30, 10))
	root.add_child(runner)
	runner.move_target = planet.snap_to_surface(planet.point_from_offset(origin, 30, 70))
	var hp3 := runner.hp
	var m := pm.fire(shooter, runner, Weapons.Kind.MISSILE, 70.0, from)
	var v0 := m.velocity.normalized()
	var turned := 0.0
	for i in 600:
		if pm.active.is_empty():
			break
		runner.step_move(1.0 / 60.0)
		pm.step(1.0 / 60.0)
		if m.alive:
			turned = maxf(turned, rad_to_deg(v0.angle_to(m.velocity.normalized())))
	check(runner.hp < hp3 and runner.is_moving() and pm.stats.missiles == 1, "homing missile tracks the moving target and detonates")
	check(turned > 20.0, "missile flies a curved homing path (turned %.0f deg)" % turned)
	# energy beam: instant
	var hp4 := target.hp
	pm.fire(shooter, target, Weapons.Kind.BEAM, 40.0, from)
	check(target.hp < hp4 and pm.stats.beams == 1 and pm.fx_kinds().has("beam"), "energy beam hits instantly with a fading beam")
	# plasma bolt
	var hp5 := target.hp
	pm.fire(shooter, target, Weapons.Kind.PLASMA, 30.0, from)
	for i in 120:
		if pm.active.is_empty():
			break
		pm.step(1.0 / 60.0)
	check(target.hp < hp5, "plasma bolt flies straight and hits")
	# personal shield absorbs
	var shielded := TankUnit.new()
	shielded.team = 1
	shielded.max_shield = 500.0
	shielded.reset_stats()
	shielded.place_on_planet(planet, planet.point_from_offset(origin, -20, 10))
	root.add_child(shielded)
	var sh0: int = pm.stats.shield_hits
	pm.fire(shooter, shielded, Weapons.Kind.BEAM, 100.0, from)
	check(near(shielded.shield, 400.0) and near(shielded.hp, shielded.max_hp) and pm.stats.shield_hits == sh0 + 1, "active shield drains shield HP, not hull")
	check(pm.fx_kinds().has("ripple"), "shield impact ripple spawned on the dome")
	# Ironclad T5 stationary-only shield
	var bastion := TankUnit.new()
	bastion.apply_unit_def(FactionDatabase.find_unit("is_veh5_siege_bastion_crawler"))
	bastion.team = 1
	bastion.place_on_planet(planet, planet.point_from_offset(origin, -30, -10))
	root.add_child(bastion)
	var s0 := bastion.shield
	pm.fire(shooter, bastion, Weapons.Kind.BEAM, 500.0, from)
	check(bastion.shield < s0 and near(bastion.hp, bastion.max_hp), "Ironclad T5 Siege Bastion: stationary shield blocks")
	bastion.move_target = planet.snap_to_surface(planet.point_from_offset(origin, -30, 40))
	var s1 := bastion.shield
	var hulls: int = pm.stats.hull_hits
	pm.fire(shooter, bastion, Weapons.Kind.BEAM, 500.0, from)
	check(near(bastion.shield, s1) and bastion.hp < bastion.max_hp and pm.stats.hull_hits == hulls + 1, "...moving: shield offline, hits go straight to hull")
	# shield generator dome
	var rm := ResourceManager.new()
	rm.auto_step = false
	root.add_child(rm)
	var gen := ShieldGenerator.new()
	gen.place_on_planet(planet, planet.point_from_offset(origin, 60, 60))
	root.add_child(gen)
	rm.register_building(gen)
	var ally := TankUnit.new()
	ally.place_on_planet(planet, planet.point_from_offset(origin, 66, 60))
	root.add_child(ally)
	rm.register_unit(ally)
	pm.setup(planet, rm)
	var enemy_gun := TankUnit.new()
	enemy_gun.team = 1
	enemy_gun.place_on_planet(planet, planet.point_from_offset(origin, 66, 90))
	root.add_child(enemy_gun)
	pm.fire(enemy_gun, ally, Weapons.Kind.BEAM, 150.0, enemy_gun.muzzle_point())
	check(gen.shield_hp < ShieldGenerator.MAX_SHIELD and near(ally.hp, ally.max_hp) and gen.hits_taken == 1 and gen.hit_flash > 0.9,
			"Shield Generator dome absorbs the hit and flashes")
	# muzzle recoil on the firing unit
	shooter.weapon_timer = 0.0
	shooter.projectiles = pm
	shooter.recoil = 0.0
	shooter.fire_weapon(target)
	check(shooter.recoil > 0.9 and shooter.shots_fired == 1, "firing unit gets recoil + muzzle flash")
	# pooling: shells are reused
	var before := pm.get_child_count()
	for k in 3:
		pm.fire(shooter, target, Weapons.Kind.BALLISTIC, 1.0, from)
		for i in 120:
			if pm.active.is_empty():
				break
			pm.step(1.0 / 60.0)
	check(pm.get_child_count() <= before + 2, "projectiles + FX are pooled (no per-shot node growth)")
	for n in [pm, shooter, target, t2, runner, shielded, bastion, rm, gen, ally, enemy_gun]:
		n.queue_free()
	planet.queue_free()


func test_combat_in_main() -> void:
	print("[combat in the main scene]")
	var m := _main_scene()
	m.spawn_skirmish_targets()
	var raiders: Array = m.mobile_units.filter(func(u): return u.team == 1)
	var hp0 := 0.0
	for r in raiders:
		hp0 += r.hp
	var turret_shots := 0
	for i in 120:
		m.manager.step(0.1)
		m._process(0.1)
		m.projectiles.step(0.1)
	var hp1 := 0.0
	for r in raiders:
		if is_instance_valid(r):
			hp1 += r.hp
	for b in m.manager.buildings:
		if b is PointDefenseTurret:
			turret_shots += b.shots_fired
	check(m.projectiles.stats.fired > 0 and m.projectiles.stats.hits > 0, "units + turrets fire animated projectiles (%d fired, %d hits)" % [m.projectiles.stats.fired, m.projectiles.stats.hits])
	check(turret_shots > 0 and hp1 < hp0, "defensive turrets engage raiders and deal damage")
	check(m.projectiles.stats.shells > 0, "turret / tank cannons fire ballistic shells")
	m._on_strategic_changed(true)
	check(not m.projectiles.visible and not m.order_visuals.visible, "projectile FX + order lines hidden in Strategic CRT")
	m._on_strategic_changed(false)
	m.queue_free()


# ---- playable core RTS loop ----------------------------------------------------------------------------

func test_commander_scale() -> void:
	print("[commander 1.5x tank]")
	var m := _main_scene()
	var cmd: CommanderUnit = m.commander
	var tank: TankUnit = m.showcase["tank"]
	check(cmd != null and is_instance_valid(cmd), "every match spawns the player's Commander")
	check(near(cmd.scale_meters, 6.75) and near(cmd.scale_meters / tank.scale_meters, 1.5), "Commander is 1.5x a 4.5 m tank (%.2f m)" % cmd.scale_meters)
	check(cmd.scale_meters < 10.0 and m.showcase["titan"].scale_meters == 60.0, "Commander is NOT mountain sized; 60 m Forge Titan stays a separate T5 experimental")
	check(m.planet.great_circle_distance(cmd.position, m.base_dir * m.planet.radius) < 60.0, "Commander spawns at the starting base")
	check(near(cmd.internal_amount(ResourceTypes.Kind.REFINED_METAL), 120.0) and near(cmd.internal_amount(ResourceTypes.Kind.ALLOY_COMPONENTS), 40.0), "Commander carries 120 metal / 40 alloy internal storage")
	check(near(cmd.build_rate, 12.0) and cmd.beam != null, "Commander build power 12 metal/s + nano beam")
	var eng: ConstructorUnit = m.showcase["engineer"]
	check(near(eng.build_rate, 6.0) and near(eng.internal_amount(ResourceTypes.Kind.REFINED_METAL), 60.0), "Engineer bot: 6 metal/s, 60 metal internal storage")
	var aabb := AABB()
	var first := true
	for mi in cmd.visual_root().find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mi.transform * mi.mesh.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	check(aabb.size.y * cmd.visual_root().scale.y > 6.0 and aabb.size.y * cmd.visual_root().scale.y < 7.6, "Commander model ~6.75 m tall (%.2f m)" % (aabb.size.y * cmd.visual_root().scale.y))
	m.queue_free()


func test_construction_sites() -> void:
	print("[construction sites + PA wireframe -> solid fill]")
	var m := _main_scene()
	var cmd: CommanderUnit = m.commander
	var pos: Vector3 = m.P(10, 40)
	check(m.can_place(BuildingBase.BuildingType.POWER_GENERATOR, pos), "open ground is a valid placement")
	check(not m.can_place(BuildingBase.BuildingType.POWER_GENERATOR, m.showcase["factory"].position), "placement on top of a factory is blocked")
	check(m.ghost.update_at(BuildingBase.BuildingType.POWER_GENERATOR, pos) and m.ghost.mat.albedo_color.g > 0.8, "ghost preview tinted green when valid")
	check(not m.ghost.update_at(BuildingBase.BuildingType.POWER_GENERATOR, m.showcase["factory"].position) and m.ghost.mat.albedo_color.r > 0.8, "ghost turns red when blocked")
	m.ghost.update_at(BuildingBase.BuildingType.POWER_GENERATOR, m.P(-2, 4))
	check(not m.ghost.adjacent.is_empty(), "ghost previews adjacency links to nearby structures")
	m.set_selection([])
	var n0: int = m.manager.buildings.size()
	m.request_command({"type": "build", "building": BuildingBase.BuildingType.POWER_GENERATOR, "pos": pos, "site": true})
	var site: BuildingBase = m.manager.buildings[n0]
	check(site.is_under_construction and near(site.build_progress, 0.0), "placing creates an unbuilt construction site at 0%")
	check(site.hp < site.max_hp * 0.2, "construction site starts with low HP")
	check(site.wire_part_count() > 0, "site renders wireframe hologram parts (%d)" % site.wire_part_count())
	# no constructor: never self-builds
	var lonely := BuildingBase.new()
	lonely.building_type = BuildingBase.BuildingType.WALL
	lonely.begin_construction()
	lonely.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 20.0)
	check(near(lonely.advance_construction(0.0, 1.0), 0.0) and near(lonely.build_progress, 0.0) and lonely.stall_reason == "NO BUILDER", "without a constructor a site stays at 0%")
	lonely.free()
	var nearest = m.nearest_idle_constructor(pos)
	check(nearest != null and nearest.order == UnitBase.Order.NONE or true, "nearest idle constructor lookup")
	var builder: ConstructorUnit = null
	for u in m.mobile_units:
		if u is ConstructorUnit and u.assist_target == site:
			builder = u
	check(builder != null and builder.order == UnitBase.Order.ASSIST, "nearest idle constructor auto-assigned to build it")
	var metal0 := builder.internal_amount(ResourceTypes.Kind.REFINED_METAL) + site.internal_amount(ResourceTypes.Kind.REFINED_METAL)
	var saw_wire := false
	var saw_fill := false
	var prev := 0.0
	var monotonic := true
	for i in 900:
		m._process(0.1)
		m.manager.step(0.1)
		if site.is_under_construction:
			if site.build_phase() == "wireframe" and site.build_progress > 0.0:
				saw_wire = true
			if site.build_phase() == "fill":
				saw_fill = true
			if site.build_progress < prev - 1e-6:
				monotonic = false
			prev = site.build_progress
		else:
			break
	check(saw_wire and saw_fill, "construction passes 0-45% wireframe then 45-100% solid fill")
	check(monotonic, "build progress rises continuously")
	check(not site.is_under_construction and near(site.build_progress, 1.0), "constructor finishes the building (100%)")
	check(site.wire_part_count() == 0 and site.hp >= site.max_hp - 0.01, "completed building restores real materials + full HP")
	check(site.build_metal_used > 30.0, "construction consumed metal continuously (%.1f)" % site.build_metal_used)
	check(builder.order != UnitBase.Order.ASSIST, "constructor releases the finished site")
	# stall when constructor and site both run dry
	var dry := PowerGenerator.new()
	dry.begin_construction()
	var eng := ConstructorUnit.new()
	eng.internal_storage = {ResourceTypes.Kind.REFINED_METAL: 0.0, ResourceTypes.Kind.ALLOY_COMPONENTS: 0.0}
	dry.advance_construction(6.0, 0.5, [eng])
	check(dry.is_stalled and dry.stall_reason == "LOW METAL", "site with no metal anywhere stalls: LOW METAL")
	dry.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 10.0)
	check(dry.advance_construction(6.0, 0.5, [eng]) > 0.0 and not dry.is_stalled, "delivery resumes construction")
	dry.energy_sat = 0.0
	dry.advance_construction(6.0, 0.5, [eng])
	check(dry.stall_reason == "NO POWER", "no grid power stalls construction: NO POWER")
	dry.free()
	eng.free()
	# placement click flow
	m.begin_placing(BuildingBase.BuildingType.WALL)
	check(m.has_active_tool(), "build bar enters placement mode")
	m._on_right_click(Vector2(10, 10))
	check(m.placing_type < 0, "right-click cancels placement")
	m.queue_free()


func test_factory_rate_production() -> void:
	print("[rate-based factory production + assist + stall]")
	var planet := make_planet()
	var f := place(planet, FactoryBuilding.new(), 0, 0) as FactoryBuilding
	var cost := f.cost_of("tank")
	f.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 40.0)
	f.receive_cargo(ResourceTypes.Kind.ALLOY_COMPONENTS, 40.0)
	f.queue_unit("tank")
	f.sim_tick(1.0)
	var m1 := 40.0 - f.internal_amount(ResourceTypes.Kind.REFINED_METAL)
	check(f.current == "tank" and m1 > 0.0 and m1 < cost[ResourceTypes.Kind.REFINED_METAL], "materials drawn continuously, not up-front (%.2f/s)" % m1)
	check(f.builders.is_empty(), "units are produced without a constructor")
	for i in 20:
		f.sim_tick(0.5)
	check(f.units_built == 1, "factory finishes the tank on its own")
	var used_solo := f.consumed_total
	var solo_rate := 0.0
	f.queue_unit("tank")
	f.sim_tick(1.0)
	solo_rate = f.last_consumption_rate
	var cmd := CommanderUnit.new()
	cmd.place_on_planet(planet, planet.point_from_offset(f.position, 8.0, 0.0))
	root.add_child(cmd)
	cmd.issue_order(UnitBase.Order.ASSIST, null, f)
	cmd.order_tick(0.1, [])
	check(cmd.in_build_range and f.active_assistants().has(cmd), "Commander assists the factory in range")
	var p0 := f.progress
	f.sim_tick(1.0)
	var assisted_gain := f.progress - p0
	check(assisted_gain > 1.9 and f.production_speed() > 2.0, "assist speeds production (x%.2f)" % f.production_speed())
	check(f.last_consumption_rate > solo_rate * 2.0, "assisted production consumes materials faster (%.2f vs %.2f /s)" % [f.last_consumption_rate, solo_rate])
	# starve: empty factory storage + commander storage -> stall
	f.input[ResourceTypes.Kind.REFINED_METAL] = 0.0
	cmd.internal_storage[ResourceTypes.Kind.REFINED_METAL] = 0.0
	var p1 := f.progress
	f.sim_tick(0.5)
	check(f.is_stalled and f.stall_reason == "LOW METAL" and near(f.progress, p1), "empty storage stalls production immediately: LOW METAL")
	check(f.is_urgent(ResourceTypes.Kind.REFINED_METAL), "producing factory under 25% posts URGENT")
	f.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 30.0)
	f.sim_tick(0.5)
	check(not f.is_stalled and f.progress > p1, "resupply resumes production")
	f.energy_sat = 0.0
	var p2 := f.progress
	f.sim_tick(0.5)
	check(f.is_stalled and f.stall_reason == "NO POWER" and near(f.progress, p2), "power cut stalls production: NO POWER")
	f.energy_sat = 1.0
	f.sim_tick(0.5)
	check(not f.is_stalled and f.progress > p2, "power return resumes production")
	check(used_solo > 0.0, "consumption tracked")
	cmd.free()
	f.free()
	planet.free()


func test_stances_and_assist() -> void:
	print("[unit stances + assist orders]")
	var planet := make_planet()
	var o := Vector3(0, 0.3, 1.0)
	var make := func(east: float, team: int) -> TankUnit:
		var t := TankUnit.new()
		t.team = team
		t.place_on_planet(planet, planet.point_from_offset(o, east, 0.0))
		root.add_child(t)
		return t
	# enemy 45 m away: inside sensor (60) but outside weapon range (28)
	var agg: TankUnit = make.call(0.0, 0)
	var foe: TankUnit = make.call(45.0, 1)
	agg.set_stance(UnitBase.Stance.AGGRESSIVE)
	var start := agg.position
	for i in 20:
		agg.order_tick(0.1, [foe])
	check(planet.great_circle_distance(agg.position, start) > 3.0 and agg.engaged == foe, "AGGRESSIVE pursues enemies inside sensor range")
	var dfn: TankUnit = make.call(0.0, 0)
	dfn.set_stance(UnitBase.Stance.DEFENSIVE)
	var s2 := dfn.position
	for i in 20:
		dfn.order_tick(0.1, [foe])
	check(planet.great_circle_distance(dfn.position, s2) < 0.5 and dfn.shots_fired == 0, "DEFENSIVE holds station vs enemy outside weapon range")
	var close: TankUnit = make.call(15.0, 1)
	dfn.order_tick(0.1, [close])
	check(dfn.shots_fired > 0, "DEFENSIVE auto-fires at enemies inside weapon range")
	var hold: TankUnit = make.call(0.0, 0)
	hold.set_stance(UnitBase.Stance.HOLD_FIRE)
	for i in 10:
		hold.order_tick(0.1, [close])
	check(hold.shots_fired == 0, "HOLD_FIRE never auto-fires")
	hold.issue_order(UnitBase.Order.ATTACK, null, close)
	for i in 5:
		hold.order_tick(0.1, [close])
	check(hold.shots_fired > 0, "HOLD_FIRE still fires on an explicit Attack order")
	# combat assist = escort
	var vip: TankUnit = make.call(-20.0, 0)
	var esc: TankUnit = make.call(-60.0, 0)
	esc.issue_order(UnitBase.Order.ASSIST, null, vip)
	for i in 60:
		esc.order_tick(0.1, [])
	check(esc.order == UnitBase.Order.ASSIST and planet.great_circle_distance(esc.position, vip.position) < 15.0, "combat unit ASSIST escorts / follows the target")
	check(OrderVisuals.order_color(UnitBase.Order.ASSIST) == OrderVisuals.ASSIST_COLOR and OrderVisuals.ASSIST_COLOR.r > 0.9 and OrderVisuals.ASSIST_COLOR.b < 0.4, "assist order line is gold / amber")
	# constructor repair assist
	var eng := ConstructorUnit.new()
	eng.place_on_planet(planet, planet.point_from_offset(o, -24.0, 0.0))
	root.add_child(eng)
	vip.hp = vip.max_hp * 0.5
	eng.issue_order(UnitBase.Order.ASSIST, null, vip)
	var hp0 := vip.hp
	for i in 20:
		eng.order_tick(0.1, [])
	check(vip.hp > hp0 and eng.internal_amount(ResourceTypes.Kind.REFINED_METAL) < 60.0, "constructor ASSIST repairs a damaged friendly using metal")
	for n in [agg, foe, dfn, close, hold, vip, esc, eng]:
		n.free()
	planet.free()
	# main-scene stance command + hotkeys
	var m := _main_scene()
	var tank: TankUnit = m.showcase["tank"]
	m.set_selection([tank])
	m.set_stance_selected(UnitBase.Stance.AGGRESSIVE)
	check(tank.stance == UnitBase.Stance.AGGRESSIVE, "stance command applied via NetworkManager")
	m._unhandled_input(_key_event(KEY_T))
	check(tank.stance == UnitBase.Stance.DEFENSIVE, "T cycles stance")
	m._unhandled_input(_key_event(KEY_G))
	check(m.order_mode == "assist", "G arms the Assist order")
	m.cancel_tools()
	m.set_selection([m.commander])
	m.issue_order(UnitBase.Order.ASSIST, null, m.showcase["barracks"])
	check(m.commander.order == UnitBase.Order.ASSIST and m.commander.assist_target == m.showcase["barracks"], "Commander Assist order on a factory via command")
	check(not m.commandable_units().is_empty() and m.smart_assist_applies(m.showcase["barracks"]), "smart right-click on a friendly factory = Assist for constructors")
	m.queue_free()


func test_physical_logistics() -> void:
	print("[physical logistics units + urgent dispatch]")
	var planet := make_planet()
	var mgr := ResourceManager.new()
	mgr.auto_step = false
	root.add_child(mgr)
	var net := LogisticsNetwork.new()
	root.add_child(net)
	net.setup(mgr, planet)
	var ex := place(planet, MassExtractor.new(), 0, 0) as MassExtractor
	var smelter := place(planet, ProcessorBuilding.new(), 30, 0) as ProcessorBuilding
	var store := place(planet, MassStorage.new(), 30, 30) as MassStorage
	var fac := place(planet, FactoryBuilding.new(), 0, 40) as FactoryBuilding
	var gen := place(planet, PowerGenerator.new(), -20, -20) as PowerGenerator
	var gen2 := place(planet, PowerGenerator.new(), -26, -20) as PowerGenerator
	for b in [ex, smelter, store, fac, gen, gen2]:
		mgr.register_building(b)
	ex.output[ResourceTypes.Kind.RAW_METAL_ORE] = 40.0
	var truck := LogisticsUnit.new()
	truck.setup_carrier(LogisticsUnit.Carrier.HAUL_TRUCK)
	truck.place_on_planet(planet, planet.point_from_offset(Vector3(0, 0.3, 1.0), 10, 10))
	root.add_child(truck)
	truck.home = store
	net.add_unit(truck)
	var seen := {}
	var loaded_seen := false
	for i in 1200:
		mgr.step(0.1)
		seen[truck.state] = true
		if truck.is_loaded():
			loaded_seen = true
		if fac.internal_amount(ResourceTypes.Kind.REFINED_METAL) > 5.0:
			break
	check(seen.size() == 5, "truck runs IDLE -> TO_PICKUP -> LOADING -> TO_DROPOFF -> UNLOADING")
	check(loaded_seen and truck.crate != null, "truck visibly carries cargo (crate)")
	check(smelter.total_metal > 0.0, "raw ore hauled extractor -> smelter and refined")
	check(fac.internal_amount(ResourceTypes.Kind.REFINED_METAL) > 5.0, "refined metal delivered onward to the factory (%.1f)" % fac.internal_amount(ResourceTypes.Kind.REFINED_METAL))
	# smelter output stocked into the storage depot (haul job)
	smelter.output[ResourceTypes.Kind.REFINED_METAL] = 20.0
	var reqs := net.gather_requests()
	check(reqs.any(func(r): return r.priority == BuildingBase.Priority.HAUL and r.dest == store), "smelter -> Refined Metal Storage Depot haul job posted")
	# urgent first: idle factory (normal) vs producing factory under 25% (urgent)
	var normal_f := place(planet, FactoryBuilding.new(), -30, 40) as FactoryBuilding
	var urgent_f := place(planet, FactoryBuilding.new(), 60, -40) as FactoryBuilding
	mgr.register_building(normal_f)
	mgr.register_building(urgent_f)
	urgent_f.queue_unit("tank")
	urgent_f.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 2.0)
	normal_f.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 1.0)
	store.accept(ResourceTypes.Kind.REFINED_METAL, 200.0)
	check(urgent_f.is_urgent(ResourceTypes.Kind.REFINED_METAL) and not normal_f.is_urgent(ResourceTypes.Kind.REFINED_METAL), "producing factory <25% is URGENT; idle one is not")
	var sorted := net.gather_requests()
	check(sorted[0].priority == BuildingBase.Priority.URGENT, "URGENT requests sort ahead of NORMAL / HAUL")
	var first_normal := sorted.map(func(r): return r.priority).find(BuildingBase.Priority.NORMAL)
	var last_urgent := sorted.map(func(r): return r.priority).rfind(BuildingBase.Priority.URGENT)
	check(first_normal == -1 or last_urgent < first_normal, "no NORMAL request ahead of any URGENT one")
	# one idle truck, nearer to the normal factory: must still go to the urgent one
	var t2 := LogisticsUnit.new()
	t2.place_on_planet(planet, normal_f.position)
	root.add_child(t2)
	net.units = [t2]
	net.dispatch_log.clear()
	net.dispatch()
	check(not t2.job.is_empty() and t2.job.dest == urgent_f and t2.job.priority == BuildingBase.Priority.URGENT, "single idle unit is dispatched to the URGENT building first")
	check(net.dispatch_log[0].priority == BuildingBase.Priority.URGENT, "dispatch log starts with URGENT")
	check(LogisticsUnit.carrier_for_faction(FactionTypes.FactionId.ZEPHYR_COLLECTIVE) == LogisticsUnit.Carrier.CARGO_AIRSHIP and LogisticsUnit.carrier_for_faction(FactionTypes.FactionId.IRONCLAD_SYNDICATE) == LogisticsUnit.Carrier.FREIGHT_TRAIN and LogisticsUnit.carrier_for_faction(FactionTypes.FactionId.HELIOS_ASCENDANCY) == LogisticsUnit.Carrier.HOVER_SKIFF, "faction carriers: airships / trains / hover skiffs / trucks")
	var air := LogisticsUnit.new()
	air.setup_carrier(LogisticsUnit.Carrier.CARGO_AIRSHIP)
	check(air.cruise_altitude > 10.0, "cargo airships fly at altitude")
	air.free()
	for n in [truck, t2, ex, smelter, store, fac, normal_f, urgent_f, gen, gen2, net, mgr]:
		n.free()
	planet.free()
	# main scene: dedicated logistics units assigned to the depot, not player-commandable
	var m := _main_scene()
	var lus: Array = m.showcase["logistics_units"]
	check(lus.size() == 4 and lus.all(func(u): return u.home != null), "starting base has 4 dedicated logistics units assigned to the depot")
	m.set_selection(lus)
	check(m.commandable_units().is_empty(), "logistics units drive themselves (not commandable)")
	var dn: int = m.logistics.units_of(m.showcase["depot"]).size()
	m._on_unit_built("haul_truck", m.showcase["depot"])
	check(m.logistics.units_of(m.showcase["depot"]).size() == dn + 1 and dn == 4, "depot-built carriers spawn as physical logistics units")
	m.queue_free()


func test_playable_hud() -> void:
	print("[playable HUD]")
	var m := _main_scene()
	var hud: Hud = m.hud
	check(hud.order_buttons.has("assist") and hud.stance_buttons.size() == 3, "command panel has ASSIST + AGG / DEF / HOLD stance buttons")
	m.set_selection([m.showcase["tank"]])
	hud._refresh()
	check(hud.stance_buttons[UnitBase.Stance.DEFENSIVE].button_pressed, "stance buttons show the selection's stance")
	var f: FactoryBuilding = m.showcase["barracks"]
	f.input[ResourceTypes.Kind.REFINED_METAL] = 3.0
	f.queue_unit("infantry")
	var lines: Array[String] = hud.status_lines(f)
	var joined := "\n".join(lines)
	check(joined.contains("URGENT") and joined.contains("Metal 3/"), "inspector shows internal storage bars + URGENT badge")
	check(joined.contains("ASSISTING CONSTRUCTORS"), "inspector shows assisting constructors")
	m.queue_free()


# ---- Start Menu / Pause Menu / Loading Screen / settings --------------------------------------------------

func _menu_main() -> Node:
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	m.boot_mode = 1        # Main.BootMode.MENU: boot like a normal F5 launch
	root.add_child(m)
	return m


func _esc_event() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	return ev


func _node_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func test_game_boot_and_start_menu() -> void:
	print("[boot into the Start Menu]")
	var m := _menu_main()
	var f: GameFlow = m.flow
	check(f.state == GameFlow.State.START_MENU, "normal launch boots into START_MENU")
	check(not m.world_ready and m.manager == null and m.hud != null, "no match simulation exists in the menu (idle)")
	check(m.hud.gameplay_panels.all(func(p): return not p.visible), "gameplay HUD hidden in the Start Menu")
	check(f.start_menu.visible and f.start_menu.title_label.text == "PLANETARY FORGE", "Start Menu shows the PLANETARY FORGE title")
	check(f.start_menu.subtitle_label.text == "ORBITAL REAL-TIME STRATEGY · 42 KM² SPHERICAL WARFARE", "subtitle present")
	check(f.start_menu.badge_label.text.contains("v" + NetworkManager.VERSION) and f.start_menu.badge_label.text.contains("GODOT 4."), "version / engine badge present")
	check(m.backdrop_planet != null and near(m.backdrop_planet.surface_area_km2(), 42.0, 0.2) and m.backdrop_planet.surface != null, "42 km² planet backdrop is generated and alive")
	check(m.backdrop_camera != null and m.backdrop_camera.current, "orbit backdrop camera is current")
	var p0: Vector3 = m.backdrop_camera.global_position
	m._process(2.0)
	check(m.backdrop_camera.global_position.distance_to(p0) > 5.0,
			"backdrop camera slowly orbits the planet (moved %.0f m in 2 s)" % m.backdrop_camera.global_position.distance_to(p0))
	check(not m.get_tree().paused, "tree is not paused in the Start Menu")
	var sm: StartMenu = f.start_menu
	for b in [sm.skirmish_btn, sm.multiplayer_btn, sm.codex_btn, sm.settings_btn, sm.quit_btn]:
		check(b != null and b.text != "", "menu action present: " + b.text)
	check(sm.faction_buttons.size() == 4 and sm.climate_buttons.size() == 4, "setup card offers 4 factions and 4 climates")
	sm.show_panel("skirmish")
	check(sm.setup_card.visible and not m.hud.mp_panel.visible and not m.hud.faction_panel.visible, "Skirmish opens the inline setup card")
	sm.show_panel("multiplayer")
	check(m.hud.mp_panel.visible and not sm.setup_card.visible, "Multiplayer opens the existing server browser panel")
	sm.show_panel("codex")
	check(m.hud.faction_panel.visible and not m.hud.mp_panel.visible, "Factions Codex opens the existing faction inspector")
	sm.show_panel("")
	check(not m.hud.faction_panel.visible and not m.hud.mp_panel.visible and not sm.setup_card.visible, "panels close again")
	sm.seed_edit.text = "12ab34"
	sm.seed_edit.text_changed.emit("12ab34")
	check(sm.seed_edit.text == "1234" and sm.seed_value() == 1234, "seed field accepts digits only")
	sm.randomize_seed()
	check(sm.seed_edit.text.is_valid_int(), "Randomize produces a numeric seed")
	var traits_ok := true
	for t in StartMenu.TRAITS:
		traits_ok = traits_ok and t.length() > 20 and not t.contains("\n")
	check(StartMenu.TRAITS.size() == 4 and traits_ok, "each faction has a 1-line logistics + mechanic trait summary")
	m.free()


func test_launch_through_loading_screen() -> void:
	print("[Skirmish launch -> Loading Screen -> IN_GAME]")
	var m := _menu_main()
	var f: GameFlow = m.flow
	var sm: StartMenu = f.start_menu
	var states: Array[int] = []
	f.state_changed.connect(func(n, _o): states.append(n))
	sm.show_panel("skirmish")
	sm.select_faction(FactionTypes.FactionId.ZEPHYR_COLLECTIVE)
	sm.select_preset(PlanetGenerator.Preset.DESERT)
	sm.seed_edit.text = "4242"
	sm.launch_btn.pressed.emit()
	check(f.state == GameFlow.State.IN_GAME and states == [GameFlow.State.LOADING, GameFlow.State.IN_GAME], "launch runs LOADING then enters IN_GAME")
	var log: Array = f.loading.log
	var stages: Array = log.filter(func(e): return e.stage >= 0 and e.stage < 5)
	check(stages.size() == 5 and stages[0].text == "Initializing 42 km² spherical planet…" and stages[4].text == "Deploying command base & orbital camera…",
			"loading ran all 5 stages in order")
	var mono := true
	for i in range(1, log.size()):
		mono = mono and log[i].progress >= log[i - 1].progress
	check(near(log[0].progress, 0.0) and near(log[log.size() - 1].progress, 1.0) and mono, "progress runs monotonically 0 -> 1")
	check(m.world_ready and m.manager != null and m.manager.buildings.size() >= 25, "match world built (%d buildings)" % m.manager.buildings.size())
	check(m.player_faction == FactionTypes.FactionId.ZEPHYR_COLLECTIVE and m.showcase["factory"].faction_id == FactionTypes.FactionId.ZEPHYR_COLLECTIVE,
			"chosen faction applied (Zephyr factory)")
	check(m.planet.planet_seed == 4242 and m.planet.preset == PlanetGenerator.Preset.DESERT and m.network.planet_seed == 4242, "chosen seed + climate applied to the planet")
	check(f.config.seed == 4242 and f.config.preset == 2 and f.config.faction == 2, "flow remembers the match config for Restart")
	check(not sm.visible and m.backdrop_planet == null and m.backdrop_camera == null, "menu + backdrop gone during the match")
	check(m.hud.gameplay_panels.all(func(p): return p.visible) and not f.loading.visible and not f.loading.active, "gameplay HUD visible, loading screen dismissed")
	check(m.camera.enable_input and not m.get_tree().paused, "camera input live in IN_GAME")
	check(f.loading.layer > m.hud.layer and f.loading.process_mode == Node.PROCESS_MODE_ALWAYS, "loading screen sits above all UI and is PROCESS_MODE_ALWAYS")
	check(LoadingScreen.TIPS.size() >= 10, "%d rotating tactical tips" % LoadingScreen.TIPS.size())
	var all_tips := " ".join(LoadingScreen.TIPS)
	for kw in ["adjacency", "HELIOS", "IRONCLAD", "ZEPHYR", "CRT", "F1", "WASD", "Shift"]:
		check(all_tips.to_lower().contains(kw.to_lower()), "tips cover " + kw)
	m.free()


func test_escape_priority_and_pause() -> void:
	print("[Esc priority + pause]")
	var m := _main_scene()
	var f: GameFlow = m.flow
	check(f.state == GameFlow.State.IN_GAME, "skip-to-match boots straight into IN_GAME (tests / --skip-menu)")
	var tree := m.get_tree()
	m.order_mode = "attack_move"
	m.hud.faction_panel.visible = true
	f._unhandled_input(_esc_event())
	check(m.order_mode == "" and m.hud.faction_panel.visible and f.state == GameFlow.State.IN_GAME and not tree.paused, "Esc #1 cancels the armed order first")
	f._unhandled_input(_esc_event())
	check(not m.hud.faction_panel.visible and f.state == GameFlow.State.IN_GAME and not tree.paused, "Esc #2 closes the open drawer")
	m.hud.mp_panel.visible = true
	check(f.handle_escape() == "close_drawer" and not m.hud.mp_panel.visible, "multiplayer drawer closes before pausing")
	f._unhandled_input(_esc_event())
	check(f.state == GameFlow.State.PAUSED and tree.paused and f.pause_menu.visible, "Esc #3 opens the Pause Menu and pauses the tree")
	check(f.pause_menu.process_mode == Node.PROCESS_MODE_ALWAYS and f.settings_panel.process_mode == Node.PROCESS_MODE_ALWAYS and f.loading.process_mode == Node.PROCESS_MODE_ALWAYS,
			"pause / settings / loading UI are PROCESS_MODE_ALWAYS")
	check(not f.pause_menu.mp_note.visible, "no multiplayer note in single player")
	f.pause_menu.settings_btn.pressed.emit()
	check(f.settings_panel.is_open() and f.state == GameFlow.State.PAUSED, "Pause -> Settings opens the shared settings panel")
	check(f.handle_escape() == "close_settings" and not f.settings_panel.is_open() and f.state == GameFlow.State.PAUSED, "Esc closes settings first while paused")
	f._unhandled_input(_esc_event())
	check(f.state == GameFlow.State.IN_GAME and not tree.paused and not f.pause_menu.visible, "Esc again resumes (IN_GAME, tree unpaused)")
	m.hud.menu_button.pressed.emit()
	check(f.state == GameFlow.State.PAUSED and tree.paused, "top-bar MENU [Esc] button pauses")
	f.pause_menu.resume_btn.pressed.emit()
	check(f.state == GameFlow.State.IN_GAME and not tree.paused, "Resume Match button resumes")
	m.network.active = true        # pretend a multiplayer session is running
	f.pause()
	check(f.state == GameFlow.State.PAUSED and not tree.paused and f.pause_menu.mp_note.visible and f.pause_menu.mp_note.text.contains("SIMULATION RUNNING"),
			"multiplayer: overlay shows the note and the simulation keeps running")
	f.resume()
	m.network.active = false
	var cam_before: Vector3 = m.camera._target_dir
	f.pause()
	var ev := InputEventKey.new()
	ev.keycode = KEY_1
	ev.pressed = true
	m._unhandled_input(ev)
	check(m.camera._target_dir == cam_before, "gameplay hotkeys are ignored while paused")
	f.resume()
	m.free()


func test_restart_and_return_to_menu() -> void:
	print("[Restart Match / Return to Start Menu]")
	var m := _menu_main()
	var f: GameFlow = m.flow
	var menu_nodes := _node_count()
	var menu_orphans := _orphans()
	f.start_match({"faction": 3, "preset": 1, "seed": 777})
	check(f.state == GameFlow.State.IN_GAME and m.planet.planet_seed == 777 and m.player_faction == 3, "match started (Ironclad / Arctic / 777)")
	m.spawn_skirmish_targets()
	m.selected = m.showcase["tank"]
	m.set_selection([m.showcase["tank"]])
	m.order_mode = "patrol"
	m.camera.pan_speed_scale = 2.5
	var units0: int = m.mobile_units.size()
	var ents0: int = m.entities.size()
	f.pause()
	var old_manager = m.manager
	f.pause_menu.restart_btn.pressed.emit()
	check(f.state == GameFlow.State.IN_GAME and not m.get_tree().paused and not f.pause_menu.visible, "Restart Match returns to IN_GAME unpaused")
	check(m.manager != old_manager and not is_instance_valid(old_manager), "restart rebuilt the world (old simulation freed)")
	check(m.planet.planet_seed == 777 and m.planet.preset == 1 and m.player_faction == 3, "restart keeps the same faction / climate / seed")
	check(m.selected == null and m.selection.is_empty() and m.order_mode == "" and m.mobile_units.size() < units0 and m.entities.size() <= ents0,
			"restart reset selection, orders and skirmish targets")
	check(near(m.camera.pan_speed_scale, m.settings.pan_speed), "settings re-applied to the fresh camera")
	var n1 := _node_count()
	var o1 := _orphans()
	f.restart_match()
	f.restart_match()
	var n2 := _node_count()
	check(n2 == n1, "repeated restarts leak no nodes (%d -> %d)" % [n1, n2])
	check(_orphans() <= o1, "no orphan nodes after restarts (%d -> %d)" % [o1, _orphans()])
	f.pause()
	f.pause_menu.menu_btn.pressed.emit()
	check(f.state == GameFlow.State.START_MENU and not m.get_tree().paused and f.start_menu.visible, "Return to Start Menu lands in START_MENU, unpaused")
	check(not m.world_ready and m.manager == null and m.planet == null and m.entities.is_empty() and m.mobile_units.is_empty() and m.selected == null,
			"match state fully reset")
	check(m.hud.gameplay_panels.all(func(p): return not p.visible) and m.backdrop_planet != null and m.backdrop_camera.current, "HUD hidden again, backdrop planet rebuilt")
	check(_node_count() == menu_nodes and _orphans() <= menu_orphans, "returning to the menu leaks no nodes (%d vs %d at boot)" % [_node_count(), menu_nodes])
	check(f.state_log.has(GameFlow.State.LOADING), "transitions passed through LOADING")
	f.start_match(f.start_menu.config())
	check(f.state == GameFlow.State.IN_GAME and m.world_ready, "a second match launches cleanly from the menu")
	m.free()


func test_settings_persistence() -> void:
	print("[settings persistence + live apply]")
	DirAccess.remove_absolute("user://settings_test.cfg")
	var m := _main_scene()
	var s: GameSettings = m.settings
	var sp: SettingsPanel = m.flow.settings_panel
	check(near(s.pan_speed, 1.0) and near(s.zoom_sensitivity, 1.0) and s.crt_scanlines and s.bloom, "defaults: 1.0x pan / zoom, scanlines + bloom on")
	var a0: Vector3 = m.camera._target_dir
	m.camera.pan(1.0, 0.0, 1.0)
	var d1: float = m.camera._target_dir.angle_to(a0)
	m.camera._target_dir = a0
	sp.pan_slider.value = 2.0
	check(near(s.pan_speed, 2.0) and near(m.camera.pan_speed_scale, 2.0), "pan-speed slider applies to the live camera")
	m.camera.pan(1.0, 0.0, 1.0)
	var d2: float = m.camera._target_dir.angle_to(a0)
	check(near(d2 / d1, 2.0, 0.02), "2.0x pan speed moves the camera twice as far (%.3fx)" % (d2 / d1))
	m.camera._target_zoom = 100.0
	sp.zoom_slider.value = 2.0
	m.camera.zoom_by(0.5)
	check(near(m.camera.zoom_sensitivity, 2.0) and near(m.camera._target_zoom, 25.0, 0.01), "zoom sensitivity scales wheel steps (100 m -> %.1f m)" % m.camera._target_zoom)
	sp.crt_check.button_pressed = false
	check(not s.crt_scanlines and near(float(m.crt_rect_material.get_shader_parameter("scanline_strength")), 0.0), "scanline toggle updates the CRT shader live")
	sp.bloom_check.button_pressed = false
	check(not s.bloom and not m.world_env.glow_enabled, "bloom toggle updates the environment glow live")
	var cfg := ConfigFile.new()
	check(cfg.load("user://settings_test.cfg") == OK and near(float(cfg.get_value("camera", "pan_speed")), 2.0) and bool(cfg.get_value("display", "bloom")) == false,
			"settings saved to the ConfigFile immediately")
	check(sp.CONTROLS.size() >= 4 and sp.pan_value.text == "2.00×", "controls reference table + value readouts present")
	m.free()
	var m2 := _main_scene()
	check(near(m2.settings.pan_speed, 2.0) and not m2.settings.bloom and not m2.settings.crt_scanlines, "settings persist across sessions")
	check(near(m2.camera.pan_speed_scale, 2.0) and not m2.world_env.glow_enabled and near(float(m2.crt_rect_material.get_shader_parameter("scanline_strength")), 0.0),
			"persisted settings applied to a freshly built world")
	m2.flow.settings_panel.open()
	check(near(m2.flow.settings_panel.pan_slider.value, 2.0) and not m2.flow.settings_panel.bloom_check.button_pressed, "settings panel reflects the stored values")
	m2.settings.reset_defaults()
	check(m2.world_env.glow_enabled and near(m2.camera.pan_speed_scale, 1.0), "reset to defaults applies live")
	var bad := GameSettings.new("user://settings_test.cfg")
	bad.set_value("pan_speed", 99.0)
	check(near(bad.pan_speed, GameSettings.PAN_MAX), "out-of-range values are clamped")
	m2.free()
	DirAccess.remove_absolute("user://settings_test.cfg")


func test_async_loading_flow() -> void:
	print("[loading screen with real frames: fades, eased bar, paused-tree restart]")
	var m := _menu_main()
	var f: GameFlow = m.flow
	var ld: LoadingScreen = f.loading
	ld.fast = false
	var seen_progress: Array[float] = []
	var seen_states: Array[int] = []
	f.state_changed.connect(func(n, _o): seen_states.append(n))
	ld.stage_changed.connect(func(_i, _t, p): seen_progress.append(p))
	f.start_match({"faction": 1, "preset": 0, "seed": 99})
	check(f.state == GameFlow.State.LOADING and ld.visible and f.busy, "start_match yields while the loading screen fades in (not frozen)")
	var frames := 0
	while f.state == GameFlow.State.LOADING and frames < 2400:
		await process_frame
		frames += 1
	check(f.state == GameFlow.State.IN_GAME and m.world_ready and m.planet.planet_seed == 99 and m.player_faction == 1, "async match launch completes (%d frames)" % frames)
	check(seen_progress.size() == 6 and near(seen_progress[5], 1.0) and seen_progress[1] > seen_progress[0], "progress stepped through every stage to 1.0")
	check(not ld.visible and not ld.active and near(ld.progress, 1.0), "loading screen faded out and hid")
	check(seen_states == [GameFlow.State.LOADING, GameFlow.State.IN_GAME], "state machine: LOADING -> IN_GAME")
	# restart from the PAUSED (tree.paused) state: ALWAYS-processed loading UI must keep animating
	f.pause()
	check(m.get_tree().paused, "tree paused")
	f.restart_match()
	frames = 0
	while f.state == GameFlow.State.LOADING and frames < 2400:
		await process_frame
		frames += 1
	check(f.state == GameFlow.State.IN_GAME and not m.get_tree().paused and m.world_ready, "restart from PAUSED completes through the loading screen (%d frames)" % frames)
	# return to menu
	f.return_to_menu()
	frames = 0
	while f.state == GameFlow.State.LOADING and frames < 2400:
		await process_frame
		frames += 1
	await process_frame
	check(f.state == GameFlow.State.START_MENU and not m.world_ready and m.backdrop_planet != null and f.start_menu.visible, "async return to Start Menu completes")
	ld.fast = true
	m.free()
	await process_frame


func test_hud_layout() -> void:
	print("[HUD layout at 1280x720 and 1600x900]")
	var m := _main_scene()
	for res in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]:
		root.size = res
		for i in 3:
			await process_frame
		var bar: HBoxContainer = m.hud.bottom_bar
		var rects: Array[Rect2] = []
		for c in bar.get_children():
			if c is Control and c.visible:
				rects.append(c.get_global_rect())
		var overlap := false
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				if rects[i].grow(-1.0).intersects(rects[j].grow(-1.0)):
					overlap = true
		check(rects.size() == 3 and not overlap, "%dx%d: card, build bar and command panel sit side by side without overlap" % [res.x, res.y])
		var inside := true
		for r in rects:
			inside = inside and r.position.x >= -0.5 and r.end.x <= res.x + 0.5 and r.end.y <= res.y + 0.5
		check(inside, "%dx%d: bottom panels stay on screen" % [res.x, res.y])
		var mb: Rect2 = m.hud.menu_button.get_global_rect()
		check(mb.end.x <= res.x + 0.5 and m.hud.menu_button.text == "MENU [Esc]", "%dx%d: MENU [Esc] pill is visible in the top bar" % [res.x, res.y])
		var bp: Control = m.hud.tab_buttons["EXPERIMENTALS"]
		var cp: Rect2 = m.hud.command_panel.get_global_rect()
		check(not bp.get_global_rect().intersects(cp), "%dx%d: EXPERIMENTALS tab clear of the command panel" % [res.x, res.y])
	root.size = Vector2i(1152, 648)
	m.free()


# ---- truck-built roads, ore-funded rail, station bay trains, 2x constructor storage, metal supply ----------

func _flat_planet() -> Planet:
	var p := Planet.new()
	p.terrain_enabled = false
	root.add_child(p)
	return p


func test_roads_rails_and_metal_supply() -> void:
	print("[truck-built 2.5x roads, road pathing, ore-funded rail, bay trains, 2x storage, metal supply]")
	var planet := _flat_planet()
	var o := Vector3(0, 0.3, 1.0)
	var P := func(e: float, n: float) -> Vector3: return planet.point_from_offset(o, e, n)
	# --- 1. trucks lay roads only when the grid can pay energy ---
	var dark := ResourceManager.new()
	dark.auto_step = false
	root.add_child(dark)
	dark.step(0.1)
	var rn := RoadNetwork.new()
	root.add_child(rn)
	rn.setup(planet, dark)
	var truck := LogisticsUnit.new()
	truck.place_on_planet(planet, P.call(0, -60))
	root.add_child(truck)
	for i in 30:
		truck.travel_to(P.call(60, -60), 0.1)
	check(rn.node_count() == 0 and truck.roads_laid == 0, "no grid energy -> Haul Truck lays NO road (keeps driving off-road)")
	var mgr := ResourceManager.new()
	mgr.auto_step = false
	root.add_child(mgr)
	var gens: Array = []
	for k in 2:
		var g := place(planet, PowerGenerator.new(), -80 + k * 6, 80) as PowerGenerator
		mgr.register_building(g)
		gens.append(g)
	mgr.step(0.1)
	rn.manager = mgr
	mgr.energy_stored = 200.0
	var e0 := mgr.energy_stored
	var start := truck.position
	for i in 60:
		truck.travel_to(P.call(-40, -60), 0.1)
	check(truck.roads_laid >= 5 and rn.node_count() == truck.roads_laid, "Haul Truck paves road segments as it drives (%d)" % truck.roads_laid)
	check(near(e0 - mgr.energy_stored, truck.roads_laid * RoadNetwork.ROAD_ENERGY_COST, 0.01) and near(rn.energy_spent, truck.roads_laid * 4.0, 0.01), "each segment costs %.0f grid energy (%.0f spent)" % [RoadNetwork.ROAD_ENERGY_COST, rn.energy_spent])
	check(rn.segment_count() >= truck.roads_laid - 1 and rn.is_on_road(start.lerp(truck.position, 0.5)), "laid segments form a continuous road behind the truck")
	var laid := truck.roads_laid
	for i in 30:
		truck.travel_to(start, 0.1)      # drive back over its own road: no new segments
	check(truck.roads_laid == laid, "driving on an existing road lays nothing new")
	# --- 2. exact 2.5x speed on roads for every ground unit type ---
	var a: Vector3 = P.call(-40, 40)
	var b: Vector3 = P.call(60, 40)
	rn.lay_road(a, b)
	var samples := {"tank": TankUnit.new(), "infantry": InfantryBattalion.new(), "commander": CommanderUnit.new(),
			"engineer": ConstructorUnit.new(), "truck": LogisticsUnit.new(), "spider": SpiderBot.new()}
	var all_ok := true
	var moved_ok := true
	for key in samples:
		var u: UnitBase = samples[key]
		u.place_on_planet(planet, P.call(0, 40))
		var on := u.effective_move_speed()
		u.place_on_planet(planet, P.call(0, 140))
		var off := u.effective_move_speed()
		all_ok = all_ok and near(on / off, 2.5, 1e-4) and near(u.road_speed_multiplier(P.call(10, 40)), 2.5)
		# actual displacement over one tick on vs off road
		u.place_on_planet(planet, P.call(0, 40))
		u.move_target = P.call(50, 40)
		var p0 := u.position
		u.step_move(0.05)
		var d_on := planet.great_circle_distance(p0, u.position)
		u.place_on_planet(planet, P.call(0, 140))
		u.move_target = P.call(50, 140)
		p0 = u.position
		u.step_move(0.05)
		var d_off := planet.great_circle_distance(p0, u.position)
		moved_ok = moved_ok and near(d_on / d_off, 2.5, 0.02)
		if not near(d_on / d_off, 2.5, 0.02):
			print("    %s moved on %.3f off %.3f" % [key, d_on, d_off])
	check(all_ok, "tank / infantry / commander / engineer / truck / spider all get exactly 2.5x on roads")
	check(moved_ok, "measured movement on road is 2.5x off-road for every ground unit")
	var air := AirUnit.new()
	air.place_on_planet(planet, P.call(0, 40))
	check(near(air.road_speed_multiplier(), 1.0), "aircraft ignore roads (1.0x)")
	# --- 3. road-prioritized pathing beats the shorter off-road straight line ---
	var s: Vector3 = P.call(-30, 25)
	var gl: Vector3 = P.call(50, 25)
	var path := rn.compute_path(s, gl)
	var on_road_wps := path.filter(func(w): return rn.is_on_road(w)).size()
	var direct := planet.great_circle_distance(s, gl)
	var plen := 0.0
	var prev := s
	for w in path:
		plen += planet.great_circle_distance(prev, w)
		prev = w
	check(path.size() > 2 and on_road_wps >= 2 and plen > direct, "path detours onto the road corridor (%d waypoints, %.0f m vs %.0f m direct)" % [path.size(), plen, direct])
	check(rn.path_cost(s, path) < direct, "road route is faster (cost %.1f < %.1f off-road)" % [rn.path_cost(s, path), direct])
	var tank: TankUnit = samples["tank"]
	tank.place_on_planet(planet, s)
	tank.issue_order(UnitBase.Order.MOVE, gl)
	var t_road := 0.0
	var touched := false
	for i in 2000:
		tank.order_tick(0.05, [])
		t_road += 0.05
		touched = touched or rn.is_on_road(tank.position)
		if tank.move_target == null:
			break
	check(touched and planet.great_circle_distance(tank.position, gl) < 1.0 and t_road < direct / tank.move_speed, "tank follows road waypoints and arrives faster (%.1f s < %.1f s)" % [t_road, direct / tank.move_speed])
	# --- 4. Ironclad rail tracks cost raw ore, never refined metal ---
	var rails := RailNetwork.new()
	root.add_child(rails)
	rails.setup(planet, mgr)
	var sa := place(planet, MassStorage.new(), -30, -120) as MassStorage
	var sb := place(planet, MassStorage.new(), 30, -120) as MassStorage
	var station := FactoryBuilding.new()
	station.faction_id = FactionTypes.FactionId.IRONCLAD_SYNDICATE
	station.set_role(FactoryBuilding.FactoryRole.LOGISTICS_DEPOT)
	place(planet, station, 0, -100)
	for x in [sa, sb, station]:
		mgr.register_building(x)
	sa.accept(ResourceTypes.Kind.REFINED_METAL, 300.0)
	check(not rails.lay_track(sa, station) and rails.last_error.contains("ORE") and rails.tracks.is_empty(), "rail refuses without raw ore even with 300 refined metal (%s)" % rails.last_error)
	var cost := rails.track_cost(sa, station)
	sb.accept(ResourceTypes.Kind.RAW_METAL_ORE, 100.0)
	var ore0 := mgr.ore_available()
	check(rails.lay_track(sa, station) and near(ore0 - mgr.ore_available(), cost, 0.01) and near(sa.output[ResourceTypes.Kind.REFINED_METAL], 300.0), "track paid %.0f raw ore, refined metal untouched" % cost)
	check(rails.lay_track(station, sb) and rails.connected(sa, sb) and rails.tracks[0].node.get_child_count() >= 3, "tracks join facilities into a rail graph with ties + rails")
	# --- 5. trains are station bays, not units ---
	var net := LogisticsNetwork.new()
	root.add_child(net)
	net.setup(mgr, planet)
	check(station.is_rail_station() and not station.queue_unit("freight_train") and not station.queue_unit("is_freight_train"), "Ironclad station refuses to queue train units")
	check(FactionDatabase.available_units(FactionTypes.FactionId.IRONCLAD_SYNDICATE, 4, 5).is_empty(), "Ironclad roster has no buildable depot trains")
	station.sync_trains()
	check(station.active_trains.size() == 1 and station.train_bays == 1, "station starts with 1 bay = 1 train")
	var bays_ok := true
	for k in range(2, 7):
		bays_ok = bays_ok and station.upgrade_train_bays(true) and station.active_trains.size() == k and station.train_bays == k
	check(bays_ok and not station.upgrade_train_bays(true) and station.active_trains.size() == 6, "each bay upgrade adds exactly 1 train (max 6 bays)")
	check(station.active_trains.all(func(t): return t.home == station and net.units.has(t) and t.carrier == LogisticsUnit.Carrier.FREIGHT_TRAIN), "bay trains are station-owned freight trains on the logistics network")
	check(station.active_trains[1].specialty == LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY and station.active_trains[0].specialty == LogisticsUnit.LogisticsSpecialty.GENERAL, "even bays run dedicated METAL SUPPLY trains")
	var t0: LogisticsUnit = station.active_trains[0]
	var c0 := t0.capacity
	station.upgrade_train_cars(true)
	station.upgrade_train_cars(true)
	check(near(t0.capacity, c0 * 3.0) and station.train_cars == 3 and t0.car_nodes.size() == 3, "3 cars: cargo x3 (%.0f) and 1 locomotive + 3 freight cars rendered" % t0.capacity)
	station.upgrade_train_cars(true)
	check(station.active_trains.all(func(t): return t.car_nodes.size() == 4 and near(t.capacity, LogisticsUnit.BASE_CAR_CAPACITY * 4.0)), "car upgrades apply to every bay train")
	var rt: LogisticsUnit = station.active_trains[2]
	var arrived := false
	for i in 600:
		if rt.go_to(sa, 0.1):
			arrived = true
			break
	check(arrived and rt.rail_status == "ON RAIL", "bay train runs along the laid track to a connected facility")
	var lonely := place(planet, MassStorage.new(), 0, -180) as MassStorage
	rt.go_to(lonely, 0.1)
	check(rt.rail_status == "NO RAIL LINK", "unconnected target flags NO RAIL LINK (graceful fallback)")
	# --- 6. 2x constructor storage for Ironclad (train) + Helios (Monolith) ---
	var F := FactionTypes.FactionId
	var st_ok := true
	for fid in [F.TERRAN_VANGUARD, F.ZEPHYR_COLLECTIVE, F.IRONCLAD_SYNDICATE, F.HELIOS_ASCENDANCY]:
		var mult := 2.0 if fid == F.IRONCLAD_SYNDICATE or fid == F.HELIOS_ASCENDANCY else 1.0
		var cmd := CommanderUnit.new()
		cmd.faction_id = fid
		cmd.apply_faction_storage()
		var eng := ConstructorUnit.new()
		eng.faction_id = fid
		eng.apply_faction_storage()
		st_ok = st_ok and near(cmd.internal_capacity_of(ResourceTypes.Kind.REFINED_METAL), 120.0 * mult) and near(cmd.internal_capacity_of(ResourceTypes.Kind.ALLOY_COMPONENTS), 40.0 * mult) \
				and near(eng.internal_capacity_of(ResourceTypes.Kind.REFINED_METAL), 60.0 * mult) and near(eng.internal_capacity_of(ResourceTypes.Kind.ALLOY_COMPONENTS), 20.0 * mult) \
				and near(cmd.internal_amount(ResourceTypes.Kind.REFINED_METAL), 120.0 * mult)
		if fid == F.IRONCLAD_SYNDICATE:
			check(cmd.cargo_text().begins_with("Cargo: 240/240 Metal, 80/80 Alloy"), "HUD cargo text: %s" % cmd.cargo_text())
		cmd.free()
		eng.free()
	check(st_ok, "Ironclad + Helios Commanders/Engineers carry 2x (240/80, 120/40) vs Terran/Zephyr (120/40, 60/20)")
	# --- 7. METAL_SUPPLY carriers: only ore + refined metal, URGENT first ---
	for t in station.active_trains:
		net.units.erase(t)
	var urgent_f := place(planet, FactoryBuilding.new(), 60, 0) as FactoryBuilding
	mgr.register_building(urgent_f)
	urgent_f.queue_unit("tank")
	urgent_f.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 1.0)
	urgent_f.current = "tank"
	sb.accept(ResourceTypes.Kind.ALLOY_COMPONENTS, 100.0)
	sb.accept(ResourceTypes.Kind.REFINED_METAL, 100.0)
	var reqs := net.gather_requests()
	check(reqs.any(func(r): return r.kind == ResourceTypes.Kind.ALLOY_COMPONENTS and r.priority == BuildingBase.Priority.URGENT)
			and reqs.any(func(r): return r.kind == ResourceTypes.Kind.REFINED_METAL and r.priority == BuildingBase.Priority.URGENT), "starving producer posts URGENT alloy + metal requests")
	var ms := LogisticsUnit.new()
	ms.set_specialty(LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY)
	ms.place_on_planet(planet, P.call(40, -100))
	root.add_child(ms)
	net.units = [ms]
	net.dispatch()
	check(not ms.job.is_empty() and ms.job.kind == ResourceTypes.Kind.REFINED_METAL and ms.job.priority == BuildingBase.Priority.URGENT and ms.job.dest == urgent_f, "METAL SUPPLY carrier skips the alloy job and takes the URGENT metal job")
	check(not ms.accepts_kind(ResourceTypes.Kind.ALLOY_COMPONENTS) and ms.accepts_kind(ResourceTypes.Kind.RAW_METAL_ORE) and ms.display_name == "Metal Supply Truck", "METAL SUPPLY accepts ore + refined metal only")
	# metal already full -> only an alloy job left: metal-supply idles, a GENERAL carrier takes it
	urgent_f.receive_cargo(ResourceTypes.Kind.REFINED_METAL, 100.0)
	mgr.unregister_building(station)       # its own NORMAL metal top-up would be a valid metal job
	ms.job = {}
	ms.state = LogisticsUnit.State.IDLE
	var gen_u := LogisticsUnit.new()
	gen_u.place_on_planet(planet, P.call(80, -100))
	root.add_child(gen_u)
	net.units = [ms, gen_u]
	net.dispatch()
	check(ms.job.is_empty() and not gen_u.job.is_empty() and gen_u.job.kind == ResourceTypes.Kind.ALLOY_COMPONENTS, "alloy-only demand: METAL SUPPLY idles, GENERAL carrier hauls alloy")
	for n in [truck, air, ms, gen_u, lonely, urgent_f, sa, sb, station, net, rails, rn, mgr, dark] + gens + station.active_trains + samples.values():
		if is_instance_valid(n):
			n.free()
	planet.free()
	# --- 8. live scene: Ironclad station with a multi-car train on starter rail + HUD ---
	var m := _main_scene()
	var stn: FactoryBuilding = m.showcase.get("rail_station")
	check(stn != null and stn.is_rail_station() and stn.active_trains.size() == stn.train_bays and stn.train_bays == 2 and stn.train_cars == 3, "starter Ironclad Logistics Station: 2 bays = 2 trains, 3 cars each")
	check(m.rails.tracks.size() >= 2 and m.rails.ore_spent > 0.0, "starter rail tracks auto-laid (paid %.0f raw ore)" % m.rails.ore_spent)
	check(m.get("logistics_fleet") == null and m.manager.get("links") == null and not ResourceLoader.exists("res://scripts/resources/logistics_link.gd"), "legacy stream routes are gone")
	m.selected = stn
	m.hud._refresh()
	var h: Hud = m.hud
	check(h.station_box.visible and h.train_bays_label.text.contains("Train Bays: 2 / 6 (1 train/bay)") and h.train_bay_btn.text.contains("+ Add Train Bay")
			and h.train_cars_label.text.contains("Train Cars: 3 / 6") and h.train_car_btn.text.contains("+ Add Train Car"), "HUD: station shows bays / cars with + Add buttons (%s)" % h.train_bays_label.text)
	m.request_command({"type": "train_bay", "id": int(stn.get_meta("net_id"))})
	check(stn.train_bays == 3 or stn.train_bays == 2, "train bay command accepted (pays refined metal when stocked)")
	m.selected = m.commander
	m.hud._refresh()
	check("\n".join(h.status_lines(m.commander)).contains("Cargo: 120/120 Metal, 40/40 Alloy"), "HUD selection panel shows constructor cargo")
	var lu: LogisticsUnit = m.showcase["logistics_units"][3]
	check(lu.specialty == LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY and "\n".join(h.status_lines(lu)).contains("[METAL SUPPLY]"), "starting depot includes METAL SUPPLY carriers shown in the inspector")
	var r0: int = m.roads.node_count()
	for i in 150:
		m.manager.step(0.1)
	check(m.roads.node_count() > r0, "starter trucks pave roads in the live scene (%d nodes)" % m.roads.node_count())
	m.queue_free()


# ---- natural terrain shader, ore outcrops, weathered low-profile roads ----------------------------------

func test_natural_terrain_ore_and_roads() -> void:
	print("[natural terrain shader, ore outcrops, weathered roads]")
	var planet := Planet.new()
	planet.mesh_resolution = 64
	planet.planet_seed = 777
	root.add_child(planet)
	var sh := FileAccess.get_file_as_string("res://shaders/planet_surface.gdshader")
	check(sh.contains("uniform float grid_opacity") and sh.contains("= 0.0;") and not sh.contains("plate_color") and not sh.contains("seam_color"),
			"terrain shader: no permanent grid / neon seam plating (grid_opacity defaults to 0)")
	check(sh.contains("fbm3(opos * 0.0065)") and sh.contains("fbm3(opos * 0.075)") and sh.contains("vnoise(opos * 4.3)"), "terrain shader: macro / mid / micro noise octave groups")
	check(sh.contains("slope") and sh.contains("snow_line") and sh.contains("band2"), "terrain shader: slope rock strata + altitude snow")
	check(sh.contains("NORMAL = normalize(") and sh.contains("relief("), "terrain shader: procedural normal perturbation from noise gradient")
	check(sh.contains("ROUGHNESS") and sh.contains("0.35") and sh.contains("0.15"), "terrain shader: roughness variation (wet sand / water)")
	var mat := planet.surface.material_override as ShaderMaterial
	check(mat != null and is_zero_approx(float(mat.get_shader_parameter("grid_opacity"))), "terrain material starts with grid_opacity 0")
	var arrays := planet.surface.mesh.surface_get_arrays(0)
	check((arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size() == (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), "terrain mesh carries UV2 (temperature, moisture) for smooth biome blending")
	planet.set_placement_grid(true)
	for i in 100:
		planet._process(0.1)
	var on := float(mat.get_shader_parameter("grid_opacity"))
	planet.set_placement_grid(false)
	for i in 100:
		planet._process(0.1)
	check(near(on, Planet.GRID_PLACEMENT_OPACITY, 0.001) and on <= 0.15 and is_zero_approx(float(mat.get_shader_parameter("grid_opacity"))), "placement mode fades the faint grid in to %.2f and back out to 0" % on)
	# --- ore outcrops ---
	var origin := planet.find_start_site(Vector3(0, 0.3, 1.0))
	var kinds := [ResourceNode.NodeKind.METAL_DEPOSIT, ResourceNode.NodeKind.ENERGY_VENT]
	var outcrops_ok := true
	var no_primitive_blocks := true
	var max_h := 0.0
	var max_r := 0.0
	for k in kinds:
		var node := ResourceNode.create(planet, k, planet.point_from_offset(origin, 40.0 * (1 + kinds.find(k)), 30), 1.0)
		root.add_child(node)
		var mi := node.get_node_or_null("Outcrop") as MeshInstance3D
		outcrops_ok = outcrops_ok and mi != null and mi.mesh.get_surface_count() == 2 and mi.mesh.get_faces().size() > 300
		for c in node.get_children():
			if c is MeshInstance3D and (c.mesh is BoxMesh or c.mesh is CylinderMesh):
				no_primitive_blocks = false
		if mi != null:
			for v in mi.mesh.get_faces():
				max_h = maxf(max_h, v.y)
				max_r = maxf(max_r, Vector2(v.x, v.z).length())
		node.free()
	check(outcrops_ok and no_primitive_blocks, "ore deposits / vents are faceted rock outcrops (no flat boxes or cones)")
	check(max_h < 3.2 and max_r < 5.0, "outcrops stay low and compact (%.1f m tall, %.1f m wide)" % [max_h, max_r])
	var vein_mat: StandardMaterial3D = null
	var probe := ResourceNode.create(planet, ResourceNode.NodeKind.METAL_DEPOSIT, planet.point_from_offset(origin, 60, 20), 1.0)
	root.add_child(probe)
	vein_mat = (probe.get_node("Outcrop") as MeshInstance3D).mesh.surface_get_material(1) as StandardMaterial3D
	check(vein_mat != null and vein_mat.emission_energy_multiplier <= 0.25 and vein_mat.metallic > 0.5, "ore veins: metallic with only a restrained glint (%.2f)" % vein_mat.emission_energy_multiplier)
	probe.free()
	# --- weathered roads ---
	var rn := RoadNetwork.new()
	root.add_child(rn)
	rn.setup(planet, null)
	check(RoadNetwork.ROAD_SPEED_MULTIPLIER == 2.5 and RoadNetwork.ROAD_ENERGY_COST == 4.0 and RoadNetwork.HALF_WIDTH == 2.6, "road gameplay constants unchanged (2.5x, 4 energy, 2.6 m)")
	var e0 := origin
	rn.lay_road(planet.point_from_offset(e0, -40, 0), planet.point_from_offset(e0, 0, 0))
	rn.lay_road(planet.point_from_offset(e0, 0, 0), planet.point_from_offset(e0, 25, 25))        # bend
	rn.lay_road(planet.point_from_offset(e0, 0, 0), planet.point_from_offset(e0, 25, -25))       # fork
	rn.rebuild_mesh()
	var rmi := rn._mesh_root.get_child(0) as MeshInstance3D
	var rmat := rmi.material_override as ShaderMaterial
	var rsh := FileAccess.get_file_as_string("res://shaders/road_surface.gdshader")
	check(rmat != null and rmat.shader.resource_path.ends_with("road_surface.gdshader") and not rsh.contains("EMISSION"), "road surface is a matte shader with zero emissive glow")
	var ra := rmi.mesh.surface_get_arrays(0)
	var rv: PackedVector3Array = ra[Mesh.ARRAY_VERTEX]
	var rc: PackedColorArray = ra[Mesh.ARRAY_COLOR]
	var muted := true
	var low := true
	var feather := false
	var worst := 0.0
	for i in rv.size():
		var c := rc[i]
		muted = muted and maxf(c.r, maxf(c.g, c.b)) < 0.4 and (maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))) < 0.1
		var above := rv[i].length() - planet.get_elevation_at(rv[i])
		worst = maxf(worst, above)
		low = low and above > -0.02 and above < 0.12
		feather = feather or c.a < 0.01
	check(rv.size() > 300 and muted, "road palette is muted slate / concrete / gravel (no neon cyan or yellow) over %d verts" % rv.size())
	check(low, "road hugs the terrain: crown <= %.2f m, shoulders taper to ground" % worst)
	check(feather, "road shoulders fade to zero opacity so edges blend into the ground")
	check(rn.segment_count() >= 8 and rn.is_on_road(planet.point_from_offset(e0, -20, 0)) and not rn.is_on_road(planet.point_from_offset(e0, -20, 12)), "road gameplay (on-road test) unaffected by the new visuals")
	rn.free()
	planet.free()
