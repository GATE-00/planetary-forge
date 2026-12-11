class_name ProcessorBuilding
extends BuildingBase
## Smelter: Raw Ore -> Refined Mass (2:1) -> Components (2 mass : 1 component).
## Keeps `MASS_RESERVE` refined mass back so the component stage always has feedstock;
## only the surplus is exported to logistics links.

const ORE_PER_MASS := 2.0
const MASS_PER_COMPONENT := 2.0
const MASS_RATE := 1.0        ## refined mass per second at 100% speed
const COMPONENT_RATE := 0.4   ## components per second at 100% speed
const MASS_RESERVE := 2.0

var total_mass := 0.0
var total_components := 0.0


func _init() -> void:
	super._init()
	building_type = BuildingType.PROCESSOR
	display_name = "Smelter"
	footprint_radius = 7.0
	scale_meters = 14.0
	max_hp = 900.0
	armor = 12.0
	accepts = [ResourceTypes.Kind.RAW_ORE]
	output_reserve = {ResourceTypes.Kind.REFINED_MASS: MASS_RESERVE}
	reset_stats()


func speed_multiplier() -> float:
	return (1.0 + get_bonus("production_speed")) * energy_sat


func energy_demand() -> float:
	var active: bool = input.get(ResourceTypes.Kind.RAW_ORE, 0.0) >= 1.0 or output.get(ResourceTypes.Kind.REFINED_MASS, 0.0) >= MASS_PER_COMPONENT
	return 6.0 * (1.0 - get_bonus("energy_cost_reduction")) if active else 0.0


func sim_tick(dt: float) -> void:
	var sp := speed_multiplier()
	# Stage 1: ore -> refined mass
	var ore: float = input.get(ResourceTypes.Kind.RAW_ORE, 0.0)
	var mass_cap_room: float = output_cap - output.get(ResourceTypes.Kind.REFINED_MASS, 0.0)
	var mass_made := minf(MASS_RATE * sp * dt, minf(ore / ORE_PER_MASS, mass_cap_room))
	if mass_made > 0.0:
		input[ResourceTypes.Kind.RAW_ORE] = ore - mass_made * ORE_PER_MASS
		output[ResourceTypes.Kind.REFINED_MASS] = output.get(ResourceTypes.Kind.REFINED_MASS, 0.0) + mass_made
		total_mass += mass_made
	# Stage 2: refined mass -> components
	var mass: float = output.get(ResourceTypes.Kind.REFINED_MASS, 0.0)
	var comp_room: float = output_cap - output.get(ResourceTypes.Kind.COMPONENTS, 0.0)
	var comp_made := minf(COMPONENT_RATE * sp * dt, minf(mass / MASS_PER_COMPONENT, comp_room))
	if comp_made > 0.0:
		output[ResourceTypes.Kind.REFINED_MASS] = mass - comp_made * MASS_PER_COMPONENT
		output[ResourceTypes.Kind.COMPONENTS] = output.get(ResourceTypes.Kind.COMPONENTS, 0.0) + comp_made
		total_components += comp_made


func _ready() -> void:
	add_box(Vector3(11, 5, 9), Vector3(0, 2.5, 0), Palette.OLIVE_STEEL)
	add_box(Vector3(11.6, 1.0, 9.6), Vector3(0, 5.3, 0), Palette.OBSIDIAN)
	add_cylinder(1.2, 1.5, 9.0, Vector3(-3, 9.5, 0), Palette.GUNMETAL)
	add_cylinder(1.2, 1.5, 7.0, Vector3(3, 8.5, 0), Palette.GUNMETAL)
	add_torus(1.0, 1.6, Vector3(-3, 14.0, 0), Palette.AMBER, null, 4.0)
	add_box(Vector3(5, 0.8, 3), Vector3(0, 6.1, 0), Palette.AMBER, null, 3.5)
	add_box(Vector3(11.2, 0.4, 0.5), Vector3(0, 3.0, 4.6), Palette.CYAN, null, 2.5)
