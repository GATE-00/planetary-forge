class_name AdjacencySystem
extends Node3D
## SC:FA-style adjacency graph on a sphere. Buildings are adjacent when the great-circle
## distance between their centres <= footprint_a + footprint_b + MARGIN. Bonuses are
## recalculated on every placement/removal and visualised with glowing beams.

const MARGIN := 1.5
const CONDUIT_SHADER := preload("res://shaders/conduit.gdshader")
## Conduit colours: amber = extraction, cyan = power/production/defense, green = fortification/cost.
const KEY_COLORS := {
	"extraction": Palette.AMBER,
	"production_speed": Palette.CYAN, "energy_cost_reduction": Palette.CYAN,
	"shield_recharge": Palette.CYAN, "fire_rate": Palette.CYAN,
	"fortification": Palette.GREEN, "mass_cost_reduction": Palette.GREEN,
}
const B := BuildingBase.BuildingType

## [source type, [target types], bonus key, per-adjacent value, cap]
const RULES := [
	[B.MASS_STORAGE, [B.MASS_EXTRACTOR], "extraction", 0.125, 0.5],
	[B.POWER_GENERATOR, [B.FACTORY, B.PROCESSOR, B.FABRICATOR], "production_speed", 0.15, 0.6],
	[B.POWER_GENERATOR, [B.FACTORY, B.PROCESSOR, B.FABRICATOR], "energy_cost_reduction", 0.10, 0.4],
	[B.POWER_GENERATOR, [B.MASS_EXTRACTOR], "energy_cost_reduction", 0.10, 0.3],
	[B.POWER_GENERATOR, [B.MONOLITH], "production_speed", 0.25, 1.0],
	[B.POWER_GENERATOR, [B.MONOLITH], "energy_cost_reduction", 0.10, 0.4],
	[B.POWER_GENERATOR, [B.SHIELD_GENERATOR], "shield_recharge", 0.20, 0.6],
	[B.POWER_GENERATOR, [B.POINT_DEFENSE], "fire_rate", 0.15, 0.6],
	[B.WALL, [B.POINT_DEFENSE, B.SHIELD_GENERATOR], "fortification", 0.15, 0.6],
	[B.MASS_STORAGE, [B.FACTORY, B.PROCESSOR, B.FABRICATOR], "mass_cost_reduction", 0.10, 0.3],
]

var planet: Planet
var buildings: Array = []
var links: Array = []          ## [[a, b], ...] pairs that have at least one bonus between them
var link_info: Array = []      ## [{a, b, key}] for conduit rendering
var conduit_mm: MultiMesh
var beam_instance: MultiMeshInstance3D
signal recalculated


func _init(p: Planet = null) -> void:
	planet = p


func _ready() -> void:
	conduit_mm = MultiMesh.new()
	conduit_mm.transform_format = MultiMesh.TRANSFORM_3D
	conduit_mm.use_colors = true
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.12
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	conduit_mm.mesh = cyl
	conduit_mm.instance_count = 0
	beam_instance = MultiMeshInstance3D.new()
	beam_instance.multimesh = conduit_mm
	var m := ShaderMaterial.new()
	m.shader = CONDUIT_SHADER
	beam_instance.material_override = m
	beam_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	link_info.clear()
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
				link_info.append({"a": s, "b": target, "key": key})
	for b in buildings:
		b.apply_adjacency(bonuses[b], details[b], nbrs[b])
	_redraw()
	recalculated.emit()


func _redraw() -> void:
	if conduit_mm == null:
		return
	var seen := {}
	var segs: Array = []      # [a, b, color]
	for info in link_info:
		var key := [info.a.get_instance_id(), info.b.get_instance_id(), info.key]
		if seen.has(key):
			continue
		seen[key] = true
		var color := KEY_COLORS.get(info.key, Palette.CYAN) as Color
		# Spread overlapping conduits between the same pair slightly.
		var lane := float(seen.size() % 3) * 0.6
		var pa: Vector3 = info.a.position
		var pb: Vector3 = info.b.position
		var h := planet.get_elevation_at(pa.normalized()) + 1.2 + lane * 0.5
		var prev := pa.normalized() * h
		for s in range(1, 7):
			var t := s / 6.0
			var pt := pa.normalized().slerp(pb.normalized(), t) * (h + sin(t * PI) * 1.0)
			segs.append([prev, pt, color])
			prev = pt
	conduit_mm.instance_count = segs.size()
	for i in segs.size():
		var a: Vector3 = segs[i][0]
		var b: Vector3 = segs[i][1]
		var d := b - a
		var basis := Basis(Quaternion(Vector3.UP, d.normalized())).scaled(Vector3(1, d.length(), 1))
		conduit_mm.set_instance_transform(i, Transform3D(basis, (a + b) * 0.5))
		conduit_mm.set_instance_color(i, segs[i][2])
