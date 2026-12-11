extends SceneTree
## Dev tool: render the main scene with a real GL context (e.g. under xvfb) and save PNGs.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- /tmp/shots
## Shots: base, forge_titan, strategic_crt (+ infantry, tank).
## Optional args after the output dir: shot names to render (e.g. `-- /tmp/shots rts_combat buildings_closeup`).
## Custom shots (4th field) call a setup method first: RTS combat with range rings + projectiles in flight,
## and close-ups of the upgraded procedural buildings.

var _frame := 0
var _main: Node
# [file name, camera preset]
# [file name, camera preset, optional explicit zoom override]
var _shots := [["base", 3, 0.0], ["forge_titan", 4, 0.0], ["strategic_crt", 5, 760.0], ["terrain_biomes", 6, 0.0], ["orbit", 5, 0.0], ["infantry", 1, 0.0], ["tank", 2, 0.0],
		["rts_combat", 3, 0.0, "_setup_combat"], ["buildings_closeup", 3, 0.0, "_setup_buildings"], ["industry_closeup", 3, 0.0, "_setup_industry"],
		["construction_wireframe", 3, 0.0, "_setup_construction"], ["playable_hud", 3, 0.0, "_setup_playable_hud"], ["roads_and_trains", 3, 0.0, "_setup_roads_and_trains"],
		["terrain_roads_closeup", 3, 0.0, "_setup_terrain_roads_closeup"]]
var _idx := 0
var _out := "/tmp/shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		var only := args.slice(1)
		_shots = _shots.filter(func(sh): return sh[0] in only)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1600, 900)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _snap_camera() -> void:
	_main.focus_preset(_shots[_idx][1])
	if float(_shots[_idx][2]) > 0.0:
		_main.camera.focus_on(_main.camera._target_dir, float(_shots[_idx][2]))
	if _shots[_idx].size() > 3:
		call(_shots[_idx][3])
	_main.camera.zoom = _main.camera._target_zoom
	_main.camera.focus_dir = _main.camera._target_dir
	_main.camera.look_height = _main.camera._target_height


func _process(_d: float) -> bool:
	_frame += 1
	if _frame == 2:
		_snap_camera()
	if _frame % 40 == 0 and _shots[_idx].size() > 3 and _shots[_idx][3] == "_setup_combat" \
			and _main.projectiles.active.size() < 3 and _wait < 160:
		_wait += 1
		_frame -= 1          # hold until shells / missiles are caught mid-flight
		return false
	if _frame % 40 == 0:
		_wait = 0
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [_out, _shots[_idx][0]])
		print("shot %s: %d projectiles in flight, %d fx, %d fired" % [_shots[_idx][0], _main.projectiles.active.size(),
				_main.projectiles.active_fx_count(), _main.projectiles.stats.fired])
		_idx += 1
		if _idx >= _shots.size():
			return true
		_snap_camera()
	return false


var _combat_ready := false
var _wait := 0


## Raiders attack the eastern defense line; tanks attack-move to meet them; attack + shield rings on.
func _setup_combat() -> void:
	if not _combat_ready:
		_combat_ready = true
		_main.spawn_skirmish_targets()
		var sel: Array = []
		for u in _main.mobile_units:
			if u is TankUnit and u.team == 0:
				sel.append(u)
		for b in _main.manager.buildings:
			if b is PointDefenseTurret or b is ShieldGenerator:
				sel.append(b)
		_main.set_selection(sel)
		_main.issue_order(UnitBase.Order.ATTACK_MOVE, _main.P(34, 6))
		_main.range_overlay.set_toggle("attack", true)
		_main.range_overlay.set_toggle("shield", true)
		# advance the battle, then slow time so shells / missiles are caught mid-flight
		for i in 18:
			_main.manager.step(0.1)
			_main._process(0.1)
			_main.projectiles.step(0.1)
		Engine.time_scale = 0.012
	_main.camera.pitch = 0.6
	_main.camera.yaw = -2.1
	_main.camera.focus_on(_main.P(36, 0).normalized(), 62.0)


func _setup_buildings() -> void:
	Engine.time_scale = 1.0
	_main.set_selection([])
	_main.range_overlay.set_toggle("attack", false)
	_main.range_overlay.set_toggle("shield", false)
	var f: Node3D = _main.showcase["factory"]
	_main.camera.pitch = 0.5
	_main.camera.yaw = 0.9
	_main.camera.focus_on(f.position.normalized(), 28.0, 2.0)


func _setup_industry() -> void:
	var s: Node3D = _main.showcase["smelter"]
	_main.camera.pitch = 0.55
	_main.camera.yaw = -0.6
	_main.camera.focus_on(s.position.normalized(), 30.0, 2.0)


var _site: BuildingBase
var _site2: BuildingBase


## 6.75 m Commander beside a 4.5 m tank, nano-beaming a factory mid wireframe -> solid fill, an Engineer
## raising a second structure in the wireframe phase and a loaded haul truck delivering metal.
func _setup_construction() -> void:
	Engine.time_scale = 1.0
	_main.range_overlay.set_toggle("attack", false)
	_main.range_overlay.set_toggle("shield", false)
	if _site == null:
		var cmd: CommanderUnit = _main.commander
		var at: Vector3 = _main.P(16, 44)
		_main.request_command({"type": "build", "building": BuildingBase.BuildingType.FACTORY, "pos": at, "role": 0, "site": true,
				"constructor_ids": [int(cmd.get_meta("net_id"))]})
		_site = _main.manager.buildings[_main.manager.buildings.size() - 1]
		_site.build_progress = 0.6
		cmd.position = _main.planet.snap_to_surface(_main.P(11, -6, at))
		cmd.heading = PI * 0.5
		cmd.orient_up()
		cmd.order_tick(0.05, [])
		var tank: TankUnit = _main.showcase["tank"]
		tank.stop_orders()
		tank.position = _main.planet.snap_to_surface(_main.P(17, -9, at))
		tank.orient_up()
		tank.guard_anchor = tank.position
		var eng: ConstructorUnit = _main.showcase["engineer"]
		var at2: Vector3 = _main.P(-2, 52)
		_main.request_command({"type": "build", "building": BuildingBase.BuildingType.POWER_GENERATOR, "pos": at2, "site": true,
				"constructor_ids": [int(eng.get_meta("net_id"))]})
		_site2 = _main.manager.buildings[_main.manager.buildings.size() - 1]
		_site2.build_progress = 0.3
		eng.position = _main.planet.snap_to_surface(_main.P(-4, -5, at2))
		eng.order_tick(0.05, [])
		var truck: LogisticsUnit = _main.showcase["logistics_units"][0]
		_main.logistics.units.erase(truck)
		truck.cargo = 18.0
		truck.cargo_kind = ResourceTypes.Kind.REFINED_METAL
		truck.position = _main.planet.snap_to_surface(_main.P(4, -14, at))
		truck.heading = -0.6
		truck.orient_up()
		Engine.time_scale = 0.02
	_main.camera.pitch = 0.5
	_main.camera.yaw = 0.35
	_main.camera.focus_on(_main.P(24, 38).normalized(), 30.0)


## Command panel with stances + ASSIST, and a selected producing factory showing internal storage bars,
## the URGENT badge and assisting constructors.
func _setup_playable_hud() -> void:
	Engine.time_scale = 1.0
	var bar: FactoryBuilding = _main.showcase["barracks"]
	bar.input[ResourceTypes.Kind.REFINED_METAL] = 6.0
	bar.input[ResourceTypes.Kind.ALLOY_COMPONENTS] = 3.0
	bar.queue_unit("infantry")
	var cmd: CommanderUnit = _main.commander
	cmd.position = _main.planet.snap_to_surface(_main.P(-4, 6, bar.position))
	cmd.issue_order(UnitBase.Order.ASSIST, null, bar)
	cmd.order_tick(0.05, [])
	_main.set_selection([bar, cmd])
	_main.selected = bar
	Engine.time_scale = 0.02
	_main.camera.pitch = 0.75
	_main.camera.yaw = 0.6
	_main.camera.focus_on(bar.position.normalized(), 70.0)


## Truck-laid roads with units driving on them + the Ironclad Logistics Station's multi-car bay trains on rail.
func _setup_roads_and_trains() -> void:
	var m := _main
	m.manager.energy_stored = m.manager.ENERGY_BANK_CAP
	m.roads.lay_road(m.P(-56, -10), m.P(-8, -12))
	m.roads.lay_road(m.P(-8, -12), m.P(22, -30))
	for i in 240:
		m.manager.step(0.1)          # haul trucks pave + deliver, bay trains roll along the track
		for lu in m.logistics.units:
			if is_instance_valid(lu):
				lu._update_cars()
	m.roads.rebuild_mesh()
	for i in 3:
		var t: TankUnit = m.spawn_tank(m.P(-6 + i * 7.0, -14 - i * 4.0), 0)
		t.issue_order(UnitBase.Order.MOVE, m.P(24, -31))
		for k in 30:
			t.order_tick(0.1, [])
	var st: FactoryBuilding = m.showcase["rail_station"]
	var tr: Node3D = st.active_trains[0] if not st.active_trains.is_empty() else st
	var mid: Vector3 = (tr.position.normalized() * 2.0 + st.position.normalized()).normalized()
	m.camera.focus_on((mid + m.P(-8, -12).normalized() * 0.5).normalized(), 62.0, 2.0)
	m.camera.pitch = 0.62


## Low, close view of a bend + fork in the road beside ore outcrops: shows terrain detail, ore veins, road shoulders.
func _setup_terrain_roads_closeup() -> void:
	var m := _main
	m.roads.lay_road(m.P(-40, -12), m.P(-12, -14))
	m.roads.lay_road(m.P(-12, -14), m.P(8, -28))
	m.roads.lay_road(m.P(-12, -14), m.P(-4, 4))
	m.roads.lay_road(m.P(8, -28), m.P(36, -30))
	m.roads.rebuild_mesh()
	var dep: ResourceNode = m.manager.resource_nodes[0]
	m.roads.lay_road(dep.position + dep.basis.x * 9.0 + dep.basis.z * 6.0, m.P(-12, -14))
	m.roads.rebuild_mesh()
	var c: Vector3 = (m.P(-12, -14).normalized() * 0.35 + dep.position.normalized() * 0.65).normalized()
	m.camera.focus_on(c, 30.0, 1.0)
	m.camera.pitch = 0.5
