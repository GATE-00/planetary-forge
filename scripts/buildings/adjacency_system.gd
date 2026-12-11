class_name AdjacencySystem
extends Node3D
## SC:FA-style adjacency graph on a sphere. Buildings are adjacent when the great-circle
## distance between their centres <= footprint_a + footprint_b + MARGIN. Bonuses are
## recalculated on every placement/removal and visualised with glowing beams.

const MARGIN := 3.0
const B := BuildingBase.BuildingType

## [source type, [target types], bonus key, per-adjacent value, cap]
const RULES := [
	[B.MASS_STORAGE, [B.MASS_EXTRACTOR], "extraction", 0.125, 0.5],
	[B.POWER_GENERATOR, [B.FACTORY, B.PROCESSOR], "production_speed", 0.15, 0.6],
	[B.POWER_GENERATOR, [B.FACTORY, B.PROCESSOR], "energy_cost_reduction", 0.10, 0.4],
	[B.POWER_GENERATOR, [B.SHIELD_GENERATOR], "shield_recharge", 0.20, 0.6],
	[B.POWER_GENERATOR, [B.POINT_DEFENSE], "fire_rate", 0.15, 0.6],
	[B.WALL, [B.POINT_DEFENSE, B.SHIELD_GENERATOR], "fortification", 0.15, 0.6],
	[B.MASS_STORAGE, [B.FACTORY, B.PROCESSOR], "mass_cost_reduction", 0.10, 0.3],
]

var planet: Planet
var buildings: Array = []
var links: Array = []          ## [[a, b], ...] pairs that have at least one bonus between them
var beam_mesh: ImmediateMesh
var beam_instance: MeshInstance3D
signal recalculated


func _init(p: Planet = null) -> void:
	planet = p


func _ready() -> void:
	beam_mesh = ImmediateMesh.new()
	beam_instance = MeshInstance3D.new()
	beam_instance.mesh = beam_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.4, 1.0, 0.6)
	m.emission_enabled = true
	m.emission = Color(0.4, 1.0, 0.6)
	beam_instance.material_override = m
	add_child(beam_instance)
	_redraw()


func register(b: BuildingBase) -> void:
	if b in buildings:
		return
	buildings.append(b)
	if not b.tree_exiting.is_connected(unregister.bind(b)):
		b.tree_exiting.connect(unregister.bind(b))
	recalculate()


func unregister(b: BuildingBase) -> void:
	if b in buildings:
		buildings.erase(b)
		b.apply_adjacency({}, [], [])
		recalculate()


func are_adjacent(a: BuildingBase, b: BuildingBase) -> bool:
	if a == b or not is_instance_valid(planet):
		return false
	var d := planet.great_circle_distance(a.position, b.position)
	return d <= a.footprint_radius + b.footprint_radius + MARGIN


func recalculate() -> void:
	if not is_instance_valid(planet):
		return
	var nbrs := {}
	var bonuses := {}
	var details := {}
	for b in buildings:
		nbrs[b] = []
		bonuses[b] = {}
		details[b] = []
	for i in buildings.size():
		for j in range(i + 1, buildings.size()):
			if are_adjacent(buildings[i], buildings[j]):
				nbrs[buildings[i]].append(buildings[j])
				nbrs[buildings[j]].append(buildings[i])
	links.clear()
	for target in buildings:
		for rule in RULES:
			if not (target.building_type in rule[1]):
				continue
			var sources: Array = nbrs[target].filter(func(n): return n.building_type == rule[0])
			if sources.is_empty():
				continue
			var key: String = rule[2]
			var total := minf(sources.size() * float(rule[3]), float(rule[4]))
			bonuses[target][key] = total
			var remaining := total
			for s in sources:
				var share := minf(float(rule[3]), remaining)   # itemised; capped sources show 0
				remaining -= share
				details[target].append({"source": s, "key": key, "value": share})
				links.append([s, target])
	for b in buildings:
		b.apply_adjacency(bonuses[b], details[b], nbrs[b])
	_redraw()
	recalculated.emit()


func _redraw() -> void:
	if beam_mesh == null:
		return
	beam_mesh.clear_surfaces()
	if links.is_empty():
		return
	beam_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var seen := {}
	for pair in links:
		var key := [pair[0].get_instance_id(), pair[1].get_instance_id()]
		if seen.has(key):
			continue
		seen[key] = true
		var pa: Vector3 = pair[0].position
		var pb: Vector3 = pair[1].position
		var prev := pa.normalized() * (planet.radius + 3.0)
		for s in range(1, 7):
			var dir := pa.normalized().slerp(pb.normalized(), s / 6.0)
			var pt := dir * (planet.radius + 3.0 + sin(s / 6.0 * PI) * 2.0)
			beam_mesh.surface_add_vertex(prev)
			beam_mesh.surface_add_vertex(pt)
			prev = pt
	beam_mesh.surface_end()
