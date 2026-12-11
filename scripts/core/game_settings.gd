class_name GameSettings
extends RefCounted
## Player settings persisted to a ConfigFile (`user://settings.cfg`). `Main` applies them to the live
## camera / CRT shader / glow immediately whenever `changed` fires, and again after every world rebuild.

signal changed

const DEFAULT_PATH := "user://settings.cfg"
const PAN_MIN := 0.25
const PAN_MAX := 3.0
const ZOOM_MIN := 0.4
const ZOOM_MAX := 2.5

## Path new instances default to (tests / tools point this at a scratch file so they never touch the real one).
static var default_path := DEFAULT_PATH

var path := DEFAULT_PATH
var pan_speed := 1.0          ## multiplier on WASD pan speed
var zoom_sensitivity := 1.0   ## multiplier on mouse-wheel zoom steps
var crt_scanlines := true     ## Strategic CRT mode scanlines
var bloom := true             ## environment glow / bloom


func _init(p := DEFAULT_PATH) -> void:
	path = p


func reset_defaults() -> void:
	pan_speed = 1.0
	zoom_sensitivity = 1.0
	crt_scanlines = true
	bloom = true
	changed.emit()


## Set one value by key, clamp it and notify listeners (does not write the file; call `save()`).
func set_value(key: String, value: Variant) -> void:
	match key:
		"pan_speed": pan_speed = clampf(float(value), PAN_MIN, PAN_MAX)
		"zoom_sensitivity": zoom_sensitivity = clampf(float(value), ZOOM_MIN, ZOOM_MAX)
		"crt_scanlines": crt_scanlines = bool(value)
		"bloom": bloom = bool(value)
		_: return
	changed.emit()


func save() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("camera", "pan_speed", pan_speed)
	cfg.set_value("camera", "zoom_sensitivity", zoom_sensitivity)
	cfg.set_value("display", "crt_scanlines", crt_scanlines)
	cfg.set_value("display", "bloom", bloom)
	return cfg.save(path)


## Load from disk (missing file / keys keep defaults). Returns true if a file was read.
func load_from_disk() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	pan_speed = clampf(float(cfg.get_value("camera", "pan_speed", pan_speed)), PAN_MIN, PAN_MAX)
	zoom_sensitivity = clampf(float(cfg.get_value("camera", "zoom_sensitivity", zoom_sensitivity)), ZOOM_MIN, ZOOM_MAX)
	crt_scanlines = bool(cfg.get_value("display", "crt_scanlines", crt_scanlines))
	bloom = bool(cfg.get_value("display", "bloom", bloom))
	changed.emit()
	return true
