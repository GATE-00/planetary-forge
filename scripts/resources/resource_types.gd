class_name ResourceTypes
extends RefCounted

enum Kind { RAW_ORE, REFINED_MASS, COMPONENTS, ENERGY }
const NAMES := ["Raw Ore", "Refined Mass", "Components", "Energy"]
const COLORS := [Color(0.85, 0.55, 0.25), Color(0.4, 0.8, 0.95), Color(0.95, 0.9, 0.35), Color(1.0, 0.95, 0.4)]


static func kind_name(k: int) -> String:
	return NAMES[k]


static func kind_color(k: int) -> Color:
	return COLORS[k]
