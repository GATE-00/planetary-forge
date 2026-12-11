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
		["rts_combat", 3, 0.0, "_setup_combat"], ["buildings_closeup", 3, 0.0, "_setup_buildings"], ["industry_closeup", 3, 0.0, "_setup_industry"]]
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
