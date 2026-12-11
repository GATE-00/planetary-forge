class_name OrbitalCamera
extends Camera3D
## Spherical orbit camera. RMB drag = orbit, WASD = pan over the surface,
## mouse wheel = zoom (6 m infantry-level .. 4800 m full-planet view), 1-5 = focus presets.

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
	_target_zoom = clampf(_target_zoom * factor, MIN_ZOOM, MAX_ZOOM)


func pan(right: float, forward: float, dt: float) -> void:
	if planet == null or (right == 0.0 and forward == 0.0):
		return
	var b := planet.get_surface_basis(_target_dir)
	var fwd := b * Vector3(-sin(yaw), 0, -cos(yaw))
	var rgt := fwd.cross(b.y)
	var disp := (fwd * forward + rgt * right)
	var speed := clampf(_target_zoom * 0.9, 8.0, 1200.0)
	var dist := speed * dt
	var axis := _target_dir.cross(disp.normalized())
	if axis.length_squared() > 1e-10:
		_target_dir = _target_dir.rotated(axis.normalized(), dist / planet.radius).normalized()


func _process(delta: float) -> void:
	if planet == null:
		return
	if enable_input:
		var f := 0.0
		var r := 0.0
		if Input.is_key_pressed(KEY_W): f += 1.0
		if Input.is_key_pressed(KEY_S): f -= 1.0
		if Input.is_key_pressed(KEY_D): r += 1.0
		if Input.is_key_pressed(KEY_A): r -= 1.0
		pan(r, f, delta)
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
