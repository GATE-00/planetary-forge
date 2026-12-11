class_name MassExtractor
extends BuildingBase
## Extracts Raw Ore from a deposit. Adjacent Mass Storages boost output (+12.5% each, cap +50%)
## and automatically receive ore from the extractor (round-robin).

const BASE_RATE := 3.0
var deposit: ResourceNode = null
var total_extracted := 0.0
var _rr := 0


func _init() -> void:
	super._init()
	building_type = BuildingType.MASS_EXTRACTOR
	display_name = "Mass Extractor"
	footprint_radius = 5.0
	scale_meters = 10.0
	max_hp = 600.0
	armor = 10.0
	output_cap = 60.0
	reset_stats()


func bind_nearest_deposit(nodes: Array, max_dist := 12.0) -> bool:
	var best: ResourceNode = null
	var best_d := max_dist
	for n in nodes:
		if n.node_kind != ResourceNode.NodeKind.MASS_DEPOSIT or (n.claimed_by != null and n.claimed_by != self):
			continue
		var d := planet.great_circle_distance(position, n.position)
		if d <= best_d:
			best_d = d
			best = n
	if best != null:
		deposit = best
		best.claimed_by = self
	return best != null


func extraction_rate() -> float:
	if deposit == null:
		return 0.0
	return BASE_RATE * deposit.richness * (1.0 + get_bonus("extraction")) * energy_sat


func energy_demand() -> float:
	return 2.0 if deposit != null else 0.0


func sim_tick(dt: float) -> void:
	var made := add_output(ResourceTypes.Kind.RAW_ORE, extraction_rate() * dt)
	total_extracted += made
	# Push into adjacent storages (round-robin) so the bonus cluster is a real storage hub.
	var stores := neighbors_of_type(BuildingType.MASS_STORAGE)
	if stores.is_empty():
		return
	for i in stores.size():
		var s: BuildingBase = stores[(_rr + i) % stores.size()]
		var ore: float = output.get(ResourceTypes.Kind.RAW_ORE, 0.0)
		var moved: float = s.accept(ResourceTypes.Kind.RAW_ORE, ore)
		output[ResourceTypes.Kind.RAW_ORE] = ore - moved
		if moved > 0.0:
			_rr = (_rr + i + 1) % stores.size()
			break


func _ready() -> void:
	add_cylinder(4.4, 5.2, 3.0, Vector3(0, 1.5, 0), Palette.GUNMETAL)
	add_torus(4.0, 4.5, Vector3(0, 3.1, 0), Palette.AMBER, null, 3.0)
	add_cylinder(1.8, 2.6, 8.0, Vector3(0, 7.0, 0), Palette.OLIVE_STEEL)
	add_cylinder(0.9, 0.9, 5.0, Vector3(0, 10.5, 0), Palette.OBSIDIAN)
	add_box(Vector3(1.0, 1.0, 8), Vector3(0, 12.0, 0), Palette.GUNMETAL)
	add_sphere(1.0, Vector3(0, 5.5, -2.0), Palette.AMBER, null, 4.0)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.insert(3, "Extraction: %.2f ore/s (base %.1f)" % [extraction_rate(), BASE_RATE])
	return l
