class_name ProcessorBuilding
extends BuildingBase
## Stage 2 of the metal pipeline - Smelter / Refinery: RAW_METAL_ORE -> REFINED_METAL (2:1).
## Adjacent Power Generators speed it up (+15% each, cap +60%) and cut its energy draw; adjacent
## Metal Storages discount downstream metal costs. Refined metal is exported over logistics links
## to Component Fabricators, factories and storage.

const ORE_PER_METAL := 2.0
const METAL_RATE := 1.0        ## refined metal per second at 100% speed

var total_metal := 0.0


func _init() -> void:
	super._init()
	building_type = BuildingType.PROCESSOR
	display_name = "Smelter / Refinery"
	footprint_radius = 3.5
	scale_meters = 7.0
	max_hp = 900.0
	armor = 12.0
	accepts = [ResourceTypes.Kind.RAW_METAL_ORE]
	reset_stats()


func speed_multiplier() -> float:
	return (1.0 + get_bonus("production_speed")) * energy_sat


func energy_demand() -> float:
	var active: bool = input.get(ResourceTypes.Kind.RAW_METAL_ORE, 0.0) >= 1.0
	return 6.0 * (1.0 - get_bonus("energy_cost_reduction")) if active else 0.0


func sim_tick(dt: float) -> void:
	var sp := speed_multiplier()
	var ore: float = input.get(ResourceTypes.Kind.RAW_METAL_ORE, 0.0)
	var room: float = output_cap - output.get(ResourceTypes.Kind.REFINED_METAL, 0.0)
	var made := minf(METAL_RATE * sp * dt, minf(ore / ORE_PER_METAL, room))
	if made > 0.0:
		input[ResourceTypes.Kind.RAW_METAL_ORE] = ore - made * ORE_PER_METAL
		output[ResourceTypes.Kind.REFINED_METAL] = output.get(ResourceTypes.Kind.REFINED_METAL, 0.0) + made
		total_metal += made


func _ready() -> void:
	add_box(Vector3(11, 5, 9), Vector3(0, 2.5, 0), Palette.OLIVE_STEEL)
	add_box(Vector3(11.6, 1.0, 9.6), Vector3(0, 5.3, 0), Palette.OBSIDIAN)
	add_cylinder(1.2, 1.5, 9.0, Vector3(-3, 9.5, 0), Palette.GUNMETAL)
	add_cylinder(1.2, 1.5, 7.0, Vector3(3, 8.5, 0), Palette.GUNMETAL)
	add_torus(1.0, 1.6, Vector3(-3, 14.0, 0), Palette.AMBER, null, 2.0)
	add_box(Vector3(5, 0.8, 3), Vector3(0, 6.1, 0), Palette.AMBER, null, 1.8)
	add_box(Vector3(11.2, 0.4, 0.5), Vector3(0, 3.0, 4.6), Palette.CYAN, null, 1.2)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.insert(3, "Refining: ore -> refined metal (%.1f/s at 100%%)  total %.0f" % [METAL_RATE * speed_multiplier(), total_metal])
	return l
