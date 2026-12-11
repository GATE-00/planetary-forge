class_name ResourceNode
extends Node3D
## A metal deposit (land or offshore/seabed) or an energy vent embedded in the planet surface.
## Offshore deposits sit on the sea surface and can only be tapped by offshore extractor
## platforms, so naval/coastal expansion matters.

enum NodeKind { METAL_DEPOSIT, ENERGY_VENT, OFFSHORE_METAL_DEPOSIT }

var node_kind: NodeKind = NodeKind.METAL_DEPOSIT
var richness := 1.0
var claimed_by: Node = null
var planet: Planet


static func create(p: Planet, kind: NodeKind, pos: Vector3, rich := 1.0) -> ResourceNode:
	var n := ResourceNode.new()
	n.node_kind = kind
	n.richness = rich
	n.planet = p
	n.position = p.snap_to_surface(pos)
	n.transform.basis = p.get_surface_basis(n.position)
	return n


func is_metal() -> bool:
	return node_kind == NodeKind.METAL_DEPOSIT or node_kind == NodeKind.OFFSHORE_METAL_DEPOSIT


func is_offshore() -> bool:
	return node_kind == NodeKind.OFFSHORE_METAL_DEPOSIT


func _ready() -> void:
	var mi_color := Color(1.0, 0.45, 0.1)
	if node_kind == NodeKind.METAL_DEPOSIT:
		mi_color = Color(0.2, 0.75, 0.8)
	elif node_kind == NodeKind.OFFSHORE_METAL_DEPOSIT:
		mi_color = Color(0.25, 0.55, 1.0)
	var root_scale := Node3D.new()
	root_scale.scale = Vector3.ONE * 0.5
	add_child(root_scale)
	for i in 5:
		var m := CylinderMesh.new()
		m.top_radius = 0.0
		m.bottom_radius = 1.0 + 0.2 * i
		m.height = 3.0 + i * 0.7
		m.radial_segments = 6
		m.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = m
		var mat := UnitBase.make_material(mi_color, 1.5)
		mi.material_override = mat
		var a := i * TAU / 5.0
		mi.position = Vector3(cos(a) * 2.0, m.height * 0.5, sin(a) * 2.0)
		root_scale.add_child(mi)


func kind_label() -> String:
	return ["Metal Deposit", "Energy Vent", "Offshore Metal Deposit"][node_kind]
