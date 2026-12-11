class_name PlacementGhost
extends Node3D
## Live surface-conforming placement preview: translucent hologram of the building footprint,
## green when the spot is valid, red when blocked, plus adjacency conduit preview lines to nearby
## structures that would form an adjacency bond.

const VALID := Color(0.3, 1.0, 0.45, 0.35)
const BLOCKED := Color(1.0, 0.25, 0.2, 0.35)
const ADJ_RANGE := 6.0
const FOOTPRINTS := {0: 2.5, 1: 2.0, 2: 2.5, 3: 3.5, 4: 4.5, 5: 1.6, 6: 2.5, 7: 1.5, 8: 3.5, 9: 4.0}
const HEIGHTS := {0: 5.0, 1: 5.0, 2: 6.0, 3: 7.0, 4: 9.0, 5: 4.0, 6: 6.0, 7: 3.0, 8: 7.0, 9: 12.0}

var main: Node
var body: MeshInstance3D
var lines: MeshInstance3D
var mat: StandardMaterial3D
var valid := false
var at: Variant = null
var adjacent: Array = []


static func footprint_of(t: int) -> float:
	return FOOTPRINTS.get(t, 3.0)


func setup(m: Node) -> void:
	main = m
	mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	body = MeshInstance3D.new()
	body.mesh = CylinderMesh.new()
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	lines = MeshInstance3D.new()
	lines.mesh = ImmediateMesh.new()
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.vertex_color_use_as_albedo = true
	lines.material_override = lm
	add_child(lines)
	visible = false


func _process(_d: float) -> void:
	if main == null or main.placing_type < 0 or main.camera == null:
		visible = false
		return
	var hit: Variant = main.ground_point(get_viewport().get_mouse_position())
	if hit != null:
		update_at(main.placing_type, hit)


## Position the ghost for building type `t` at `pos`; returns whether placement is valid.
func update_at(t: int, pos: Vector3) -> bool:
	var p: Planet = main.planet
	at = p.snap_to_surface(pos)
	valid = main.can_place(t, at)
	var r := footprint_of(t)
	var h: float = HEIGHTS.get(t, 6.0)
	var cm := body.mesh as CylinderMesh
	cm.top_radius = r * 0.85
	cm.bottom_radius = r
	cm.height = h
	mat.albedo_color = VALID if valid else BLOCKED
	var up: Vector3 = (at as Vector3).normalized()
	body.global_transform = Transform3D(p.get_surface_basis(at), at + up * h * 0.5)
	adjacent.clear()
	for b in main.manager.buildings:
		if is_instance_valid(b) and p.great_circle_distance(at, b.position) < r + b.footprint_radius + ADJ_RANGE:
			adjacent.append(b)
	var im := lines.mesh as ImmediateMesh
	im.clear_surfaces()
	if not adjacent.is_empty():
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		for b in adjacent:
			im.surface_set_color(Color(0.3, 0.95, 1.0) if valid else Color(1, 0.4, 0.3))
			im.surface_add_vertex(at + up * 1.5)
			im.surface_set_color(Color(0.3, 0.95, 1.0) if valid else Color(1, 0.4, 0.3))
			im.surface_add_vertex(b.position + b.position.normalized() * 1.5)
		im.surface_end()
	visible = true
	return valid
