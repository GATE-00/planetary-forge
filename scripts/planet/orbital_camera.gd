class_name OrbitalCamera
extends Camera3D
## Spherical orbit camera. RMB drag = orbit, WASD / arrow keys = smooth pan along the camera's
## local forward/right tangents (speed scales with zoom altitude), Q/E = yaw around the surface normal,
## mouse wheel = zoom (6 m infantry-level .. 4800 m full-planet view), 1-6 = focus presets.

const MIN_ZOOM := 6.0
const MAX_ZOOM := 4800.0

## Emitted when the camera crosses `strategic_zoom_threshold` (Strategic CRT mode on/off).
signal strategic_mode_changed(enabled: bool)

## Camera altitude (meters above the focus point) beyond which Strategic CRT mode engages.
@export var strategic_zoom_threshold := 450.0
## Hysteresis so the mode does not flicker right at the threshold.
const STRATEGIC_HYSTERESIS := 420.0 / 450.0
var strategic_mode := false
var planet: Planet
var focus_dir := Vector3(0, 0, 1)       ## unit vector from planet centre to focus point
var zoom := 120.0
var yaw := 0.6
var pitch := 0.7
var _target_dir := Vector3(0, 0, 1)
var _target_zoom := 120.0
var look_height := 0.0           ## raise the look-at point (to frame tall experimentals)
var _target_height := 0.0
var enable_input := true
## User settings (Settings & Controls panel): WASD pan speed and mouse-wheel zoom sensitivity multipliers.
var pan_speed_scale := 1.0
var zoom_sensitivity := 1.0
## Returns true while a text field has focus (WASD / Q / E are ignored then). Set by Main.
var input_blocked: Callable = Callable()
## Keys temporarily ignored for panning until released (e.g. A after it armed Attack-Move).
var _suppressed := {}
## Smoothed pan input (-1..1 right / forward) so panning eases in and out.
var _pan_input := Vector2.ZERO
const YAW_SPEED := 1.8           ## rad/s for Q / E
const PAN_SMOOTH := 10.0


## Ground speed (m/s) of WASD panning at a zoom altitude: precise up close, continent-gliding far out.
static func pan_speed_for_zoom(z: float) -> float:
	return clampf(z * 1.1, 6.0, 2600.0)


func suppress_key(k: int) -> void:
	_suppressed[k] = true


func _key(k: int) -> bool:
	return Input.is_key_pressed(k) and not _suppressed.has(k)


func setup(p: Planet, start_dir: Vector3, start_zoom: float) -> void:
	planet = p
	focus_dir = start_dir.normalized()
	_target_dir = focus_dir
	zoom = clampf(start_zoom, MIN_ZOOM, MAX_ZOOM)
	_target_zoom = zoom
	far = 25000.0
	near = 0.5
	fov = 60.0
	_apply()


func _check_strategic() -> void:
	var want := strategic_mode
	if not strategic_mode and zoom > strategic_zoom_threshold:
		want = true
	elif strategic_mode and zoom < strategic_zoom_threshold * STRATEGIC_HYSTERESIS:
		want = false
	if want != strategic_mode:
		strategic_mode = want
		strategic_mode_changed.emit(want)


func focus_on(dir: Vector3, new_zoom: float, height := 0.0) -> void:
	_target_height = height
	_target_dir = dir.normalized()
	_target_zoom = clampf(new_zoom, MIN_ZOOM, MAX_ZOOM)


func zoom_by(factor: float) -> void:
	_target_zoom = clampf(_target_zoom * pow(factor, zoom_sensitivity), MIN_ZOOM, MAX_ZOOM)


func pan(right: float, forward: float, dt: float) -> void:
	if planet == null or (right == 0.0 and forward == 0.0):
		return
	var b := planet.get_surface_basis(_target_dir)
	var fwd := b * Vector3(-sin(yaw), 0, -cos(yaw))
	var rgt := fwd.cross(b.y)
	var disp := (fwd * forward + rgt * right)
	var speed := pan_speed_for_zoom(_target_zoom) * pan_speed_scale * minf(1.0, Vector2(right, forward).length())
	var dist := speed * dt
	var axis := _target_dir.cross(disp.normalized())
	if axis.length_squared() > 1e-10:
		_target_dir = _target_dir.rotated(axis.normalized(), dist / planet.radius).normalized()


## Smoothed WASD / Q-E input step (x = right, y = forward). Also used directly by tests.
func apply_input(want: Vector2, yaw_in: float, delta: float) -> void:
	_pan_input = _pan_input.lerp(want.limit_length(1.0), 1.0 - exp(-PAN_SMOOTH * delta))
	if _pan_input.length_squared() < 1e-5:
		_pan_input = Vector2.ZERO
	pan(_pan_input.x, _pan_input.y, delta)
	yaw += yaw_in * YAW_SPEED * delta


func _process(delta: float) -> void:
	if planet == null:
		return
	for k in _suppressed.keys():
		if not Input.is_key_pressed(k):
			_suppressed.erase(k)
	var want := Vector2.ZERO
	var yaw_in := 0.0
	if enable_input and not (input_blocked.is_valid() and input_blocked.call()):
		if _key(KEY_W) or _key(KEY_UP): want.y += 1.0
		if _key(KEY_S) or _key(KEY_DOWN): want.y -= 1.0
		if _key(KEY_D) or _key(KEY_RIGHT): want.x += 1.0
		if _key(KEY_A) or _key(KEY_LEFT): want.x -= 1.0
		if _key(KEY_Q): yaw_in += 1.0
		if _key(KEY_E): yaw_in -= 1.0
	apply_input(want, yaw_in, delta)
	var k := 1.0 - exp(-8.0 * delta)
	focus_dir = focus_dir.slerp(_target_dir, k).normalized()
	zoom = lerpf(zoom, _target_zoom, k)
	look_height = lerpf(look_height, _target_height, k)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if not enable_input:
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		yaw -= event.relative.x * 0.005
		pitch = clampf(pitch + event.relative.y * 0.005, 0.12, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(0.88)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.14)


## Position the camera for the current focus/zoom (also usable directly in tests).
func _apply() -> void:
	_check_strategic()
	if planet == null or not is_inside_tree():
		return
	var surface_pt := focus_dir * (planet.radius + look_height)
	# At far zoom blend the look-at point toward the planet centre so the whole globe frames.
	var blend := smoothstep(1200.0, 4800.0, zoom)
	var look_pt := surface_pt.lerp(Vector3.ZERO, blend * 0.9)
	var b := planet.get_surface_basis(focus_dir)
	var off := b * Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var up_hint := b.y if blend < 0.95 else Vector3.UP
	if absf(off.normalized().dot(up_hint)) > 0.999:
		up_hint = Vector3.RIGHT
	global_position = surface_pt + off * zoom
	look_at(look_pt, up_hint)
