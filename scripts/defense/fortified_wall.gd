class_name FortifiedWall
extends BuildingBase
## High-HP wall segment. Adjacent turrets/shield generators gain +15% max HP/armor each.


func _init() -> void:
	super._init()
	building_type = BuildingType.WALL
	display_name = "Fortified Wall"
	footprint_radius = 7.0
	scale_meters = 8.0
	max_hp = 5000.0
	armor = 60.0
	reset_stats()


func _ready() -> void:
	add_box(Vector3(14, 6, 3), Vector3(0, 3, 0), Palette.GUNMETAL)
	add_box(Vector3(14.4, 0.8, 3.4), Vector3(0, 6.2, 0), Palette.OBSIDIAN)
	for i in 5:
		add_box(Vector3(1.8, 1.5, 3.4), Vector3(-5.6 + i * 2.8, 7.0, 0), Palette.OLIVE_STEEL)
	add_box(Vector3(12.0, 0.3, 0.3), Vector3(0, 4.2, 1.6), Palette.CYAN, null, 2.5)
