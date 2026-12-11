extends SceneTree
## Dev tool: render the main scene with a real GL context (e.g. under xvfb) and save PNGs.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- /tmp/shots
## Shots: orbit, base, infantry, titan.

var _frame := 0
var _main: Node
var _shots := [["orbit", 5], ["base", 3], ["infantry", 1], ["tank", 2], ["titan", 4]]
var _idx := 0
var _out := "/tmp/shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1600, 900)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _snap_camera() -> void:
	_main.focus_preset(_shots[_idx][1])
	_main.camera.zoom = _main.camera._target_zoom
	_main.camera.focus_dir = _main.camera._target_dir
	_main.camera.look_height = _main.camera._target_height


func _process(_d: float) -> bool:
	_frame += 1
	if _frame == 2:
		_snap_camera()
	if _frame % 40 == 0:
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [_out, _shots[_idx][0]])
		_idx += 1
		if _idx >= _shots.size():
			return true
		_snap_camera()
	return false
