class_name MassStorage
extends BuildingBase
## Metal Storage: stores any metal-pipeline kind (shared capacity) and boosts adjacent
## extractors (+12.5% each, SC:FA-style cap +50%) and factories/smelters (mass cost reduction).

const CAPACITY := 500.0


func _init() -> void:
	super._init()
	building_type = BuildingType.MASS_STORAGE
	display_name = "Metal Storage"
	footprint_radius = 2.0
	scale_meters = 5.0
	max_hp = 450.0
	armor = 8.0
	accepts = [ResourceTypes.Kind.RAW_METAL_ORE, ResourceTypes.Kind.REFINED_METAL, ResourceTypes.Kind.ALLOY_COMPONENTS]
	reset_stats()


func stored_total() -> float:
	return output_total()


# Storage keeps everything directly in `output` (taken by logistics links).
func can_accept(kind: int) -> bool:
	return kind in accepts and stored_total() < CAPACITY - 0.001


func accept(kind: int, amount: float) -> float:
	var room := CAPACITY - stored_total()
	var taken := clampf(amount, 0.0, maxf(0.0, room))
	if taken > 0.0:
		output[kind] = output.get(kind, 0.0) + taken
	return taken


func _ready() -> void:
	add_box(Vector3(6, 5, 6), Vector3(0, 2.5, 0), Palette.GUNMETAL)
	add_box(Vector3(6.4, 0.5, 6.4), Vector3(0, 5.2, 0), Palette.OBSIDIAN)
	add_box(Vector3(5.2, 0.5, 5.2), Vector3(0, 5.6, 0), Palette.CYAN, null, 1.8)
	for sx in [-1.0, 1.0]:
		add_box(Vector3(0.4, 3.6, 0.8), Vector3(sx * 3.05, 2.6, 0), Palette.CYAN, null, 1.2)


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Stored: %.0f / %.0f" % [stored_total(), CAPACITY])
	return l
