extends SceneTree
## Dev tool: render the Start Menu, Loading Screen and Pause Menu with a real GL context (e.g. under xvfb).
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://tools/screenshot_ui.gd -- docs/screenshots
## Writes start_menu.png (1600x900, Skirmish setup open over the orbiting planet), loading_screen.png (mid-progress)
## pause_menu.png (1280x720, Pause Menu over an active match), hud_720p.png (the 1280x720 HUD layout with the
## EXPERIMENTALS tab open) and settings.png (Settings & Controls modal).

var _out := "docs/screenshots"
var _main: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, file])
	print("saved %s/%s.png (%dx%d)" % [_out, file, img.get_width(), img.get_height()])


func _run() -> void:
	GameSettings.default_path = "user://settings_screenshots.cfg"
	root.size = Vector2i(1600, 900)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.boot_mode = 1          # Main.BootMode.MENU
	root.add_child(_main)
	await _frames(4)
	# let the camera orbit a little so the shot is not the very first frame
	_main._backdrop_time = 26.0
	await _frames(30)
	var menu: StartMenu = _main.flow.start_menu
	menu.select_faction(FactionTypes.FactionId.HELIOS_ASCENDANCY)
	menu.select_preset(PlanetGenerator.Preset.TEMPERATE)
	menu.seed_edit.text = "1337"
	menu.show_panel("skirmish")
	await _frames(12)
	_save("start_menu")
	# ---- loading screen, frozen mid-progress on stage 3 ----
	var loading: LoadingScreen = _main.flow.loading
	loading.fast = false
	loading.show_preview("DEPLOYING NEW MATCH", LoadingScreen.MATCH_STAGES, 2, 0.52)
	loading.tip_index = 0
	loading._show_tip()
	loading.progress = 0.52
	loading._refresh_readout()
	await _frames(20)
	loading.progress = 0.52
	loading._tip_alpha = 1.0
	await process_frame
	_save("loading_screen")
	loading.active = false
	loading.visible = false
	# ---- pause menu over an active match at 1280x720 ----
	loading.fast = true
	root.size = Vector2i(1280, 720)
	_main.flow.start_match({"faction": 0, "preset": 0, "seed": 1337})
	await _frames(4)
	_main.focus_preset(3)
	_main.camera.zoom = _main.camera._target_zoom
	_main.camera.focus_dir = _main.camera._target_dir
	await _frames(40)
	_main.hud._select_tab("EXPERIMENTALS")
	await _frames(6)
	_save("hud_720p")           # cleaned-up 1280x720 layout: card | build bar | command panel side by side
	_main.flow.pause()
	await _frames(6)
	_save("pause_menu")
	_main.flow.settings_panel.open()
	await _frames(6)
	_save("settings")
	paused = false
	_main.free()
	quit()
