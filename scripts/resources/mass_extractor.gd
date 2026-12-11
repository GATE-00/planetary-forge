class_name MassExtractor
extends BuildingBase
## Tiered Metal Extractor: pulls RAW_METAL_ORE out of a land or offshore metal deposit.
##   T1 Basic Metal Extractor        1.0x rate, 2 energy/s
##   T2 Industrial Extractor         2.2x rate, 5 energy/s
##   T3 Deep-Core Mantle Extractor   4.0x rate, 10 energy/s
## Adjacent Metal Storages boost output (+12.5% each, cap +50%) and automatically receive the
## ore (round-robin). Adjacent Power Generators cut its energy draw (+10% each, cap 30%).
## Offshore deposits are tapped by the same building as an offshore platform.

const BASE_RATE := 3.0
const EXTRACTOR_TIER_NAMES := ["", "Basic Metal Extractor", "Industrial Extractor", "Deep-Core Mantle Extractor"]
const TIER_RATE := [0.0, 1.0, 2.2, 4.0]
const TIER_ENERGY := [0.0, 2.0, 5.0, 10.0]
const TIER_HP := [0.0, 600.0, 1400.0, 3200.0]
var extractor_tier := 1
var deposit: ResourceNode = null
var total_extracted := 0.0
var _rr := 0


func _init() -> void:
	super._init()
	building_type = BuildingType.MASS_EXTRACTOR
	display_name = "Metal Extractor"
	footprint_radius = 2.5
	scale_meters = 5.0
	armor = 10.0
	output_cap = 60.0
	set_extractor_tier(1)


## Set T1..T3 (rate, energy draw, HP and name scale with tier).
func set_extractor_tier(t: int) -> void:
	extractor_tier = clampi(t, 1, 3)
	display_name = "T%d %s" % [extractor_tier, EXTRACTOR_TIER_NAMES[extractor_tier]]
	max_hp = TIER_HP[extractor_tier]
	armor = 10.0 * extractor_tier
	reset_stats()


func upgrade() -> bool:
	if extractor_tier >= 3:
		return false
	set_extractor_tier(extractor_tier + 1)
	return true


func bind_nearest_deposit(nodes: Array, max_dist := 12.0) -> bool:
	var best: ResourceNode = null
	var best_d := max_dist
	for n in nodes:
		if not n.is_metal() or (n.claimed_by != null and n.claimed_by != self):
			continue
		var d := planet.great_circle_distance(position, n.position)
		if d <= best_d:
			best_d = d
			best = n
	if best != null:
		deposit = best
		best.claimed_by = self
		allow_offshore = best.is_offshore()
	return best != null


func extraction_rate() -> float:
	if deposit == null:
		return 0.0
	return BASE_RATE * TIER_RATE[extractor_tier] * deposit.richness * (1.0 + get_bonus("extraction")) * energy_sat


func energy_demand() -> float:
	return TIER_ENERGY[extractor_tier] * (1.0 - get_bonus("energy_cost_reduction")) if deposit != null else 0.0


func sim_tick(dt: float) -> void:
	var made := add_output(ResourceTypes.Kind.RAW_METAL_ORE, extraction_rate() * dt)
	total_extracted += made
	# Push into adjacent storages (round-robin) so the bonus cluster is a real storage hub.
	var stores := neighbors_of_type(BuildingType.MASS_STORAGE)
	if stores.is_empty():
		return
	for i in stores.size():
		var s: BuildingBase = stores[(_rr + i) % stores.size()]
		var ore: float = output.get(ResourceTypes.Kind.RAW_METAL_ORE, 0.0)
		var moved: float = s.accept(ResourceTypes.Kind.RAW_METAL_ORE, ore)
		output[ResourceTypes.Kind.RAW_METAL_ORE] = ore - moved
		if moved > 0.0:
			_rr = (_rr + i + 1) % stores.size()
			break


func _ready() -> void:
	if allow_offshore:
		# offshore platform: pontoon legs + deck on the sea surface
		add_cylinder(5.6, 5.6, 0.8, Vector3(0, 0.2, 0), Palette.OBSIDIAN)
		for i in 4:
			var a := i * TAU / 4.0 + PI / 4.0
			add_cylinder(0.7, 0.9, 3.0, Vector3(cos(a) * 4.6, -1.0, sin(a) * 4.6), Palette.GUNMETAL)
	add_cylinder(4.4, 5.2, 3.0, Vector3(0, 1.5, 0), Palette.GUNMETAL)
	add_torus(4.0, 4.5, Vector3(0, 3.1, 0), Palette.AMBER, null, 1.5)
	add_cylinder(1.8, 2.6, 8.0, Vector3(0, 7.0, 0), Palette.OLIVE_STEEL)
	add_cylinder(0.9, 0.9, 5.0, Vector3(0, 10.5, 0), Palette.OBSIDIAN)
	add_box(Vector3(1.0, 1.0, 8), Vector3(0, 12.0, 0), Palette.GUNMETAL)
	add_sphere(1.0, Vector3(0, 5.5, -2.0), Palette.AMBER, null, 2.0)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.insert(3, "Extraction: %.2f ore/s (T%d, base %.1f)%s" % [extraction_rate(), extractor_tier, BASE_RATE,
			"  [offshore platform]" if allow_offshore else ""])
	return l
