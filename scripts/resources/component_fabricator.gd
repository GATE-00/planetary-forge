class_name ComponentFabricator
extends BuildingBase
## Stage 3 of the metal pipeline - Component Fabricator / Assembler:
## REFINED_METAL -> ALLOY_COMPONENTS (2:1), precision parts for T2-T5 land/air/sea units and
## experimentals. Keeps a working stock of refined metal and passes the surplus downstream so a
## factory fed only by the fabricator still receives both refined metal and alloy components.
## Adjacent Power Generators speed it up / cut energy; adjacent Metal Storages cut metal cost.

const METAL_PER_COMPONENT := 2.0
const COMPONENT_RATE := 0.5          ## alloy components per second at 100% speed
const WORKING_STOCK := 10.0          ## refined metal kept for fabrication; surplus is passed through

var total_components := 0.0
var total_passthrough := 0.0


func _init() -> void:
	super._init()
	building_type = BuildingType.FABRICATOR
	display_name = "Component Fabricator"
	footprint_radius = 3.5
	scale_meters = 7.0
	max_hp = 1000.0
	armor = 12.0
	accepts = [ResourceTypes.Kind.REFINED_METAL]
	reset_stats()


func speed_multiplier() -> float:
	return (1.0 + get_bonus("production_speed")) * energy_sat


func metal_per_component() -> float:
	return METAL_PER_COMPONENT * (1.0 - get_bonus("mass_cost_reduction"))


func energy_demand() -> float:
	var active: bool = input.get(ResourceTypes.Kind.REFINED_METAL, 0.0) >= metal_per_component()
	return 8.0 * (1.0 - get_bonus("energy_cost_reduction")) if active else 0.0


func sim_tick(dt: float) -> void:
	var metal: float = input.get(ResourceTypes.Kind.REFINED_METAL, 0.0)
	var mpc := metal_per_component()
	var room: float = output_cap - output.get(ResourceTypes.Kind.ALLOY_COMPONENTS, 0.0)
	var made := minf(COMPONENT_RATE * speed_multiplier() * dt, minf(metal / mpc, room))
	if made > 0.0:
		metal -= made * mpc
		output[ResourceTypes.Kind.ALLOY_COMPONENTS] = output.get(ResourceTypes.Kind.ALLOY_COMPONENTS, 0.0) + made
		total_components += made
	# pass surplus refined metal downstream
	if metal > WORKING_STOCK:
		var moved := add_output(ResourceTypes.Kind.REFINED_METAL, metal - WORKING_STOCK)
		metal -= moved
		total_passthrough += moved
	input[ResourceTypes.Kind.REFINED_METAL] = metal


func _ready() -> void:
	add_box(Vector3(10, 4.5, 9), Vector3(0, 2.25, 0), Palette.GUNMETAL)
	add_box(Vector3(10.4, 0.6, 9.4), Vector3(0, 4.8, 0), Palette.OBSIDIAN)
	for i in 3:
		add_box(Vector3(2.2, 2.4, 6.5), Vector3(-3.2 + i * 3.2, 6.3, 0), Palette.OLIVE_STEEL)
		add_box(Vector3(2.3, 0.18, 0.4), Vector3(-3.2 + i * 3.2, 7.6, 3.1), Palette.GREEN, null, 2.0)
	add_cylinder(0.8, 1.0, 6.0, Vector3(4.0, 7.5, -3.0), Palette.GUNMETAL)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.insert(3, "Fabricating: metal -> alloy components (%.2f/s)  total %.1f" % [COMPONENT_RATE * speed_multiplier(), total_components])
	return l
