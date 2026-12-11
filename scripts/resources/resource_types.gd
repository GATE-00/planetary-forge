class_name ResourceTypes
extends RefCounted
## Metal economy item kinds (see docs/ECONOMY.md):
##   RAW_METAL_ORE    - extracted from land / offshore metal deposits
##   REFINED_METAL    - structural ingots & plates from a Smelter / Refinery
##   ALLOY_COMPONENTS - precision parts from a Component Fabricator (T2-T5 units, experimentals)
##   ENERGY           - grid power (flow, never stored as items)

enum Kind { RAW_METAL_ORE, REFINED_METAL, ALLOY_COMPONENTS, ENERGY }
const NAMES := ["Raw Metal Ore", "Refined Metal", "Alloy Components", "Energy"]
const SHORT := ["ORE", "METAL", "ALLOY", "POWER"]
const COLORS := [Color(0.85, 0.55, 0.25), Color(0.4, 0.8, 0.95), Color(0.95, 0.9, 0.35), Color(1.0, 0.95, 0.4)]
## Ordered processing stages of the metal pipeline.
const PIPELINE := [Kind.RAW_METAL_ORE, Kind.REFINED_METAL, Kind.ALLOY_COMPONENTS]


static func kind_name(k: int) -> String:
	return NAMES[k]


static func kind_color(k: int) -> Color:
	return COLORS[k]
