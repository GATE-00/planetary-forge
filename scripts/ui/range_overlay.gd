class_name RangeOverlay
extends Node3D
## Toggleable surface-conforming range rings:
##   attack  (F1, red/amber, solid)     sensor (F2, cyan/teal, dashed)     shield (F3, electric blue, solid)
## `show_all_ranges` (F4) switches from SELECTED units/buildings to ALL friendly ones.
## Hidden in Strategic CRT mode; StrategicOverlay draws the 2D-projected equivalents instead.

signal toggles_changed

const ATTACK_COLOR := Color(1.0, 0.45, 0.22, 0.85)
const SENSOR_COLOR := Color(0.25, 0.92, 0.85, 0.6)
const SHIELD_COLOR := Color(0.32, 0.62, 1.0, 0.85)
const KINDS := ["attack", "sensor", "shield"]

var show_attack_range := false
var show_sensor_range := false
var show_shield_range := false
var show_all_ranges := false
var main: Node
var planet: Planet
var mesh_instance: MeshInstance3D
var last_ring_count := 0
var last_ring_kinds: Array = []
var _cache := {}     ## "instance_id|kind" -> {pos, radius, pts}


func setup(m: Node) -> void:
	main = m
	planet = m.planet
	mesh_instance = SurfaceDraw.make_instance(self)


func is_enabled(kind: String) -> bool:
	match kind:
		"attack": return show_attack_range
		"sensor": return show_sensor_range
		"shield": return show_shield_range
		"all": return show_all_ranges
	return false


func set_toggle(kind: String, on: bool) -> void:
	match kind:
		"attack": show_attack_range = on
		"sensor": show_sensor_range = on
		"shield": show_shield_range = on
		"all": show_all_ranges = on
	toggles_changed.emit()
	rebuild()


func toggle(kind: String) -> bool:
	set_toggle(kind, not is_enabled(kind))
	return is_enabled(kind)


func any_enabled() -> bool:
	return show_attack_range or show_sensor_range or show_shield_range


static func radius_of(u: UnitBase, kind: String) -> float:
	match kind:
		"attack": return u.attack_range if u.can_attack() else 0.0
		"sensor": return u.sensor_range
		"shield": return u.shield_range
	return 0.0


static func color_of(kind: String) -> Color:
	match kind:
		"attack": return ATTACK_COLOR
		"sensor": return SENSOR_COLOR
	return SHIELD_COLOR


## Units whose rings are shown: every friendly unit/structure in ALL mode, else the selection.
func targets() -> Array:
	var out: Array = []
	if main == null:
		return out
	if show_all_ranges:
		for u in main.get_tree().get_nodes_in_group("units"):
			if u is UnitBase and u.planet == planet and u.team == 0 and u.is_alive():
				out.append(u)
	else:
		for u in main.get_selection():
			if u.is_alive():
				out.append(u)
	return out


## Cached surface-conforming ring (rebuilt only when the unit moves or its radius changes).
func ring_for(u: UnitBase, kind: String) -> PackedVector3Array:
	var r := radius_of(u, kind)
	var key := "%d|%s" % [u.get_instance_id(), kind]
	var c: Dictionary = _cache.get(key, {})
	if not c.is_empty() and c.radius == r and (c.pos as Vector3).distance_to(u.position) < 0.4:
		return c.pts
	var pts := SurfaceDraw.ring_points(planet, u.position, r)
	_cache[key] = {"pos": u.position, "radius": r, "pts": pts}
	return pts


## [[points, color, dashed], ...] for every visible ring (shared by 3D and the 2D strategic overlay).
func ring_list() -> Array:
	var out: Array = []
	if not any_enabled():
		return out
	for u in targets():
		for kind in KINDS:
			if is_enabled(kind) and radius_of(u, kind) > 0.0:
				out.append([ring_for(u, kind), color_of(kind), kind == "sensor", kind, radius_of(u, kind)])
	return out


func rebuild() -> void:
	if mesh_instance == null:
		return
	var im := mesh_instance.mesh as ImmediateMesh
	im.clear_surfaces()
	last_ring_count = 0
	last_ring_kinds.clear()
	var strategic: bool = main != null and main.strategic_mode
	visible = not strategic
	if strategic:
		return
	var rings := ring_list().filter(func(r): return (r[0] as PackedVector3Array).size() >= 3)
	if rings.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		var pts: PackedVector3Array = r[0]
		var w := clampf(float(r[4]) * 0.012, 0.18, 2.0)
		SurfaceDraw.ribbon(im, pts, w, r[1], true, r[2])
		last_ring_count += 1
		last_ring_kinds.append(r[3])
	im.surface_end()


func _process(_d: float) -> void:
	if main != null:
		rebuild()
