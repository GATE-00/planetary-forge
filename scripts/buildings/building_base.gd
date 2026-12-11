class_name BuildingBase
extends UnitBase
## Base for every structure: footprint, item inventories, adjacency bonuses.

enum BuildingType { MASS_EXTRACTOR, MASS_STORAGE, POWER_GENERATOR, PROCESSOR, FACTORY,
		POINT_DEFENSE, SHIELD_GENERATOR, WALL, FABRICATOR, MONOLITH }
const TYPE_NAMES := ["Metal Extractor", "Metal Storage", "Power Generator", "Smelter / Refinery",
		"Land Factory", "Point Defense", "Shield Generator", "Fortified Wall", "Component Fabricator",
		"Helios Monolith Facility"]

var building_type: BuildingType = BuildingType.MASS_STORAGE
var footprint_radius := 4.0
var base_max_hp := 100.0
var base_armor := 0.0
var input: Dictionary = {}        ## ResourceTypes.Kind -> float
var output: Dictionary = {}       ## ResourceTypes.Kind -> float
var accepts: Array = []           ## kinds this building accepts as input
var input_cap := 40.0
var output_cap := 40.0
var output_reserve: Dictionary = {}  ## amount links must leave behind
var adjacency_bonuses: Dictionary = {}   ## key -> summed fraction (0.125 = +12.5%)
var adjacency_details: Array = []        ## [{source: BuildingBase, key, value}]
var neighbors: Array = []                ## adjacent BuildingBase (set by AdjacencySystem)
var energy_sat := 1.0                    ## 0..1 grid satisfaction (set by ResourceManager)
var manager: Node = null
## Offshore platforms (e.g. extractors on seabed deposits) may be built on SHALLOW/DEEP sea.
var allow_offshore := false
## Animated procedural architecture parts (see BuildingArt); empty for static structures.
var art: Dictionary = {}
var _art_t := 0.0


func _init() -> void:
	tier = ScaleTier.STRUCTURE
	scale_meters = 6.0
	visual_scale = 0.5
	sensor_range = 24.0


func is_structure() -> bool:
	return true


func _process(delta: float) -> void:
	recoil = maxf(0.0, recoil - delta * 4.0)
	if art.is_empty() or not is_visible_in_tree():
		return
	_art_t += delta
	BuildingArt.animate(self, art, _art_t, delta)


## Number of MeshInstance3D pieces in the procedural model (used by tests / LOD budgeting).
func mesh_part_count() -> int:
	return visual_root().find_children("*", "MeshInstance3D", true, false).size()


func reset_stats() -> void:
	super.reset_stats()
	base_max_hp = max_hp
	base_armor = armor


func get_bonus(key: String) -> float:
	return adjacency_bonuses.get(key, 0.0)


## Called by AdjacencySystem after recalculation.
func apply_adjacency(bonuses: Dictionary, details: Array, nbrs: Array) -> void:
	adjacency_bonuses = bonuses
	adjacency_details = details
	neighbors = nbrs
	var fort := get_bonus("fortification")
	var ratio := hp / max_hp if max_hp > 0.0 else 1.0
	max_hp = base_max_hp * (1.0 + fort)
	armor = base_armor * (1.0 + fort)
	hp = max_hp * ratio


# ---- item flow ----------------------------------------------------------------

func can_accept(kind: int) -> bool:
	return kind in accepts and input.get(kind, 0.0) < input_cap - 0.001


func accept(kind: int, amount: float) -> float:
	if not can_accept(kind):
		return 0.0
	var room: float = input_cap - input.get(kind, 0.0)
	var taken := minf(room, amount)
	input[kind] = input.get(kind, 0.0) + taken
	return taken


## Remove up to `amount` of `kind` from the output buffer (respecting reserve). Returns amount taken.
func take_output(kind: int, amount: float) -> float:
	var avail: float = maxf(0.0, output.get(kind, 0.0) - output_reserve.get(kind, 0.0))
	var taken := minf(avail, amount)
	if taken > 0.0:
		output[kind] = output.get(kind, 0.0) - taken
	return taken


func output_total() -> float:
	var s := 0.0
	for k in output:
		s += output[k]
	return s


func add_output(kind: int, amount: float) -> float:
	var room: float = output_cap - output.get(kind, 0.0)
	var added := clampf(amount, 0.0, maxf(0.0, room))
	output[kind] = output.get(kind, 0.0) + added
	return added


func energy_demand() -> float:
	return 0.0


func sim_tick(_dt: float) -> void:
	pass


func neighbors_of_type(t: int) -> Array:
	return neighbors.filter(func(n): return n.building_type == t)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Footprint radius: %.1f m" % footprint_radius)
	if not input.is_empty():
		l.append("Input: " + _inv_text(input))
	if not output.is_empty():
		l.append("Output: " + _inv_text(output))
	if adjacency_details.is_empty():
		l.append("Adjacency: none")
	else:
		l.append("Adjacency bonuses:")
		for k in adjacency_bonuses:
			l.append("  %s: %+.1f%%" % [k, adjacency_bonuses[k] * 100.0])
		for d in adjacency_details:
			l.append("   - %s  %s %+.1f%%" % [d.source.display_name, d.key, d.value * 100.0])
	return l


func _inv_text(inv: Dictionary) -> String:
	var parts: Array[String] = []
	for k in inv:
		parts.append("%s %.1f" % [ResourceTypes.kind_name(k), inv[k]])
	return ", ".join(parts)
