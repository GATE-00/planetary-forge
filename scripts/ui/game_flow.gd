class_name GameFlow
extends Node
## Top-level application state machine: START_MENU -> LOADING -> IN_GAME <-> PAUSED (-> LOADING -> ...).
##
## Owns the Start Menu, Pause Menu, Settings panel and Loading Screen, performs every transition
## (new match, restart, return to menu, planet regeneration) through the Loading Screen and routes `Esc`.
## PROCESS_MODE_ALWAYS so it keeps working while `get_tree().paused` (single-player pause).
##
## Test / tooling API:  `skip_to_match(config)`  - synchronous, no menu, no loading screen
##                      `start_match(config)`    - the real Loading Screen sequence (awaitable)
##                      `Main.boot_mode` / `--skip-menu` select how the scene boots.

signal state_changed(new_state: int, old_state: int)

enum State { START_MENU, LOADING, IN_GAME, PAUSED }
const STATE_NAMES := ["START_MENU", "LOADING", "IN_GAME", "PAUSED"]
const DEFAULT_CONFIG := {"faction": 0, "preset": 0, "seed": 1337}

var main: Node
var state: int = State.START_MENU
var config: Dictionary = DEFAULT_CONFIG.duplicate()   ## faction / preset / seed of the current (or next) match
var start_menu: StartMenu
var pause_menu: PauseMenu
var settings_panel: SettingsPanel
var loading: LoadingScreen
var busy := false                                     ## a loading transition is running
var state_log: Array[int] = []                        ## every state entered, in order (tests)


func setup(m: Node) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	loading = LoadingScreen.new()
	loading.name = "LoadingScreen"
	# headless runs (tests, servers) and --skip-menu skip fades, dwell time and frame waits
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	loading.fast = DisplayServer.get_name() == "headless" or "--skip-menu" in args
	main.add_child(loading)
	settings_panel = SettingsPanel.new()
	main.add_child(settings_panel)
	settings_panel.setup(main.settings)
	pause_menu = PauseMenu.new()
	main.add_child(pause_menu)
	pause_menu.resume_requested.connect(resume)
	pause_menu.restart_requested.connect(restart_match)
	pause_menu.settings_requested.connect(settings_panel.open)
	pause_menu.menu_requested.connect(return_to_menu)
	pause_menu.quit_requested.connect(quit_game)
	start_menu = StartMenu.new()
	main.add_child(start_menu)
	start_menu.setup(main, main.hud)
	start_menu.launch_requested.connect(start_match)
	start_menu.settings_requested.connect(settings_panel.open)
	start_menu.quit_requested.connect(quit_game)
	main.network.session_started.connect(_on_session_started)


func state_name() -> String:
	return STATE_NAMES[state]


func _set_state(s: int) -> void:
	if s == state and not state_log.is_empty():
		return
	var old := state
	state = s
	state_log.append(s)
	if main.camera != null and is_instance_valid(main.camera):
		main.camera.enable_input = s == State.IN_GAME
	state_changed.emit(s, old)


# ---- entering states ------------------------------------------------------------------------------------

## Normal launch: live orbiting planet backdrop + Start Menu, HUD hidden, no simulation.
func boot_to_menu() -> void:
	main.build_backdrop(int(config.seed), int(config.preset))
	main.hud.set_gameplay_visible(false)
	start_menu.open_menu()
	start_menu.seed_edit.text = str(int(config.seed))
	start_menu.select_faction(int(config.faction))
	start_menu.select_preset(int(config.preset))
	_set_state(State.START_MENU)


## Synchronous direct launch (no menu, no loading screen): headless tests, screenshot tools, `--skip-menu`.
func skip_to_match(cfg: Dictionary = {}) -> void:
	config = _normalize(cfg)
	main.build_world(config)
	start_menu.close_menu()
	_set_state(State.IN_GAME)


func _normalize(cfg: Dictionary) -> Dictionary:
	var out := config.duplicate()
	for k in ["faction", "preset", "seed"]:
		if cfg.has(k):
			out[k] = int(cfg[k])
	out.faction = clampi(int(out.faction), 0, FactionDatabase.faction_count() - 1)
	out.preset = clampi(int(out.preset), 0, PlanetGenerator.PRESET_NAMES.size() - 1)
	return out


## Start Menu / multiplayer -> new match through the Loading Screen.
func start_match(cfg: Dictionary = {}) -> void:
	if busy or state == State.LOADING:
		return
	config = _normalize(cfg)
	await _run_match_load("DEPLOYING NEW MATCH")


## Rebuild the current match (same faction / climate / seed) through the Loading Screen.
func restart_match() -> void:
	if busy or (state != State.IN_GAME and state != State.PAUSED):
		return
	await _run_match_load("RESTARTING MATCH")


func _run_match_load(title: String) -> void:
	busy = true
	_set_state(State.LOADING)
	pause_menu.hide_menu()
	settings_panel.close()
	await loading.begin(title, LoadingScreen.MATCH_STAGES)
	main.get_tree().paused = false
	start_menu.close_menu()
	main.hud.set_gameplay_visible(false)
	await loading.stage(0)
	main.world_begin(config)
	await loading.stage(1)
	main.world_terrain()
	await loading.stage(2)
	main.world_systems()
	await loading.stage(3)
	main.world_populate()
	await loading.stage(4)
	main.world_finish()
	await _frame()
	await loading.finish()
	busy = false
	_set_state(State.IN_GAME)


## In-game / paused -> Start Menu (world torn down, backdrop rebuilt), through the Loading Screen.
func return_to_menu() -> void:
	if busy or (state != State.IN_GAME and state != State.PAUSED):
		return
	busy = true
	_set_state(State.LOADING)
	pause_menu.hide_menu()
	settings_panel.close()
	await loading.begin("RETURNING TO START MENU", LoadingScreen.MENU_STAGES)
	main.get_tree().paused = false
	await loading.stage(0)
	main.settings.save()
	await loading.stage(1)
	if main.network.active:
		main.network.disconnect_session()
	main.teardown_world()
	await loading.stage(2)
	await _frame()
	Planet.clear_cache()
	await loading.stage(3)
	main.build_backdrop(int(config.seed), int(config.preset))
	main.hud.set_gameplay_visible(false)
	start_menu.open_menu()
	await _frame()
	await loading.finish()
	busy = false
	_set_state(State.START_MENU)


## Host-authoritative "planet" command: regenerate terrain for a new seed / climate, behind the Loading Screen.
func regenerate_planet(new_seed: int, new_preset: int) -> void:
	config.seed = new_seed
	config.preset = new_preset
	if loading.fast or state != State.IN_GAME or busy:
		main.regenerate_planet(new_seed, new_preset)
		return
	busy = true
	var prev := state
	_set_state(State.LOADING)
	await loading.begin("REGENERATING PLANET", LoadingScreen.PLANET_STAGES)
	await loading.stage(0)
	main.regen_begin(new_seed, new_preset)
	await loading.stage(1)
	main.regen_terrain()
	await loading.stage(2)
	main.regen_environment()
	await loading.stage(3)
	main.regen_reseat()
	await loading.finish()
	busy = false
	_set_state(prev)


func _frame() -> void:
	if not loading.fast:
		await main.get_tree().process_frame


func quit_game() -> void:
	main.get_tree().quit()


# ---- pause ----------------------------------------------------------------------------------------------

func pause() -> void:
	if state != State.IN_GAME or busy:
		return
	var mp: bool = main.network.active
	_set_state(State.PAUSED)
	if not mp:
		main.get_tree().paused = true
	pause_menu.show_menu(match_summary(), mp)


func resume() -> void:
	if state != State.PAUSED:
		return
	settings_panel.close()
	pause_menu.hide_menu()
	main.get_tree().paused = false
	_set_state(State.IN_GAME)


func toggle_pause() -> void:
	if state == State.IN_GAME:
		pause()
	elif state == State.PAUSED:
		resume()


func match_summary() -> String:
	return "%s  ·  %s  ·  SEED %d" % [str(FactionDatabase.get_faction(int(config.faction)).name).to_upper(),
			str(PlanetGenerator.PRESET_NAMES[int(config.preset)]).to_upper(), int(config.seed)]


# ---- Esc ----------------------------------------------------------------------------------------------------

## Close any open HUD drawer (Factions / Multiplayer). Returns true if one was open.
func close_open_drawer() -> bool:
	var closed := false
	for p in [main.hud.faction_panel, main.hud.mp_panel]:
		if p.visible:
			p.visible = false
			closed = true
	return closed


## Smart Esc. Returns what it did: "cancel_tool", "close_drawer", "pause", "resume", "close_settings",
## "close_panel" or "" (nothing to do).
func handle_escape() -> String:
	match state:
		State.IN_GAME:
			if main.has_active_tool():
				main.cancel_tools()
				return "cancel_tool"
			if close_open_drawer():
				return "close_drawer"
			pause()
			return "pause"
		State.PAUSED:
			if settings_panel.is_open():
				settings_panel.close()
				return "close_settings"
			resume()
			return "resume"
		State.START_MENU:
			if settings_panel.is_open():
				settings_panel.close()
				return "close_settings"
			if start_menu.close_panels():
				return "close_panel"
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if handle_escape() != "":
			get_viewport().set_input_as_handled()


func _on_session_started(_is_host: bool) -> void:
	# Hosting / joining from the Start Menu launches a match; from inside a match it changes nothing.
	if state == State.START_MENU and not busy:
		start_match(start_menu.config())
