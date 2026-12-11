class_name WeatherSystem
extends Node3D
## Lightweight camera-local weather: one CPUParticles3D volume that follows the camera (rain
## streaks, snowflakes or dust), a cheap full-screen tint, and storm lightning flashes. In AUTO
## mode the state follows the biome under the camera focus (and the planet preset). Everything is
## switched off in Strategic CRT mode so no GPU/CPU time is spent on it.

enum Weather { CLEAR, RAIN, SNOW, SANDSTORM }
const WEATHER_NAMES := ["Clear", "Rain", "Snow", "Sandstorm"]
const BOX := Vector3(70, 40, 70)

var planet: Planet
var camera: Camera3D
var weather: int = Weather.CLEAR
var auto_mode := true
var strategic := false
var storm_lightning := false
var particles: CPUParticles3D
var tint: ColorRect
var flash: ColorRect
var _rng := RandomNumberGenerator.new()
var _auto_timer := 0.0
var _flash_timer := 0.0


func setup(p: Planet, cam: Camera3D) -> void:
	planet = p
	camera = cam
	_rng.seed = p.planet_seed
	particles = CPUParticles3D.new()
	particles.name = "Precipitation"
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = BOX * 0.5
	particles.direction = Vector3(0, -1, 0)
	particles.spread = 6.0
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	var cl := CanvasLayer.new()
	cl.name = "WeatherLayer"
	cl.layer = 1
	add_child(cl)
	tint = ColorRect.new()
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(tint)
	flash = ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.8, 0.88, 1.0, 0.0)
	cl.add_child(flash)
	apply_preset_default()


## Default weather for the planet preset.
static func preset_weather(preset: int) -> int:
	match preset:
		PlanetGenerator.Preset.ARCTIC: return Weather.SNOW
		PlanetGenerator.Preset.DESERT: return Weather.SANDSTORM
		PlanetGenerator.Preset.STORM: return Weather.RAIN
	return Weather.CLEAR


## Weather matched to a biome (AUTO mode).
static func biome_weather(biome: int, preset: int) -> int:
	if biome == PlanetGenerator.BiomeType.SNOWFIELD or biome == PlanetGenerator.BiomeType.TUNDRA \
			or biome == PlanetGenerator.BiomeType.FROZEN_SEA:
		return Weather.SNOW
	if biome == PlanetGenerator.BiomeType.DESERT or biome == PlanetGenerator.BiomeType.MESA:
		return Weather.SANDSTORM
	if biome == PlanetGenerator.BiomeType.RAINFOREST:
		return Weather.RAIN
	return preset_weather(preset)


func apply_preset_default() -> void:
	storm_lightning = planet.preset == PlanetGenerator.Preset.STORM
	set_weather(preset_weather(planet.preset), false)


## Force a weather state (manual = leave AUTO mode).
func set_weather(w: int, manual := true) -> void:
	if manual:
		auto_mode = false
	weather = w
	_configure()


func cycle_weather() -> int:
	set_weather((weather + 1) % WEATHER_NAMES.size())
	return weather


func weather_name() -> String:
	return WEATHER_NAMES[weather]


func set_strategic(on: bool) -> void:
	strategic = on
	_configure()


## True when particles / tint are actually costing render time.
func is_render_active() -> bool:
	return particles != null and particles.emitting and particles.visible


func _configure() -> void:
	if particles == null:
		return
	var active := weather != Weather.CLEAR and not strategic
	particles.visible = active
	particles.emitting = active
	tint.visible = active
	flash.visible = active and storm_lightning
	if not active:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	match weather:
		Weather.RAIN:
			var q := QuadMesh.new()
			q.size = Vector2(0.035, 1.6)
			particles.mesh = q
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			mat.albedo_color = Color(0.7, 0.8, 0.95, 0.45)
			particles.amount = 1800
			particles.lifetime = 1.0
			particles.initial_velocity_min = 38.0
			particles.initial_velocity_max = 46.0
			particles.gravity = Vector3.ZERO
			particles.scale_amount_min = 0.8
			particles.scale_amount_max = 1.2
			tint.color = Color(0.08, 0.11, 0.16, 0.22 if storm_lightning else 0.14)
		Weather.SNOW:
			var q2 := QuadMesh.new()
			q2.size = Vector2(0.18, 0.18)
			particles.mesh = q2
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.albedo_color = Color(0.95, 0.97, 1.0, 0.85)
			particles.amount = 1400
			particles.lifetime = 5.0
			particles.initial_velocity_min = 3.0
			particles.initial_velocity_max = 5.0
			particles.gravity = Vector3.ZERO
			particles.scale_amount_min = 0.6
			particles.scale_amount_max = 1.4
			tint.color = Color(0.85, 0.9, 1.0, 0.08)
		Weather.SANDSTORM:
			var q3 := QuadMesh.new()
			q3.size = Vector2(1.6, 1.6)
			particles.mesh = q3
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.albedo_color = Color(0.72, 0.52, 0.3, 0.16)
			particles.amount = 900
			particles.lifetime = 3.0
			particles.initial_velocity_min = 18.0
			particles.initial_velocity_max = 26.0
			particles.gravity = Vector3.ZERO
			particles.scale_amount_min = 0.6
			particles.scale_amount_max = 2.2
			tint.color = Color(0.55, 0.38, 0.2, 0.24)
	particles.mesh.surface_set_material(0, mat)
	particles.restart()


func _process(delta: float) -> void:
	if planet == null or camera == null or not camera.is_inside_tree():
		return
	if auto_mode:
		_auto_timer -= delta
		if _auto_timer <= 0.0:
			_auto_timer = 1.0
			var focus: Vector3 = camera.focus_dir if "focus_dir" in camera else camera.global_position.normalized()
			var w := biome_weather(planet.get_biome_at(focus), planet.preset)
			if w != weather:
				weather = w
				_configure()
	if not is_render_active():
		return
	# Keep the volume in front of the camera, oriented to the local planet "up".
	var cam_pos := camera.global_position
	var fwd := -camera.global_transform.basis.z
	var center := cam_pos + fwd * 30.0
	var up := center.normalized()
	var wind := Vector3.ZERO
	if weather == Weather.SANDSTORM:
		wind = planet.get_surface_basis(up).x * 1.0
	var down := (-up + wind).normalized()
	var b := planet.get_surface_basis(up)
	global_transform = Transform3D(b, center + up * BOX.y * 0.35)
	particles.direction = b.inverse() * down
	if storm_lightning and weather == Weather.RAIN:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_flash_timer = _rng.randf_range(2.5, 7.0)
			flash.color.a = 0.35
		flash.color.a = maxf(0.0, flash.color.a - delta * 1.8)
