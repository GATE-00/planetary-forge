class_name RosterBase
extends RefCounted
## Shared aliases + the compact `_u(...)` row constructor used by the per-faction roster tables.

const L := 0     # UnitBase.UnitDomain.LAND
const A := 1     # AIR
const S := 2     # SEA
const AM := 3    # AMPHIBIOUS
const BAR := 0   # FactoryBuilding.FactoryRole.BARRACKS
const VEH := 1   # VEHICLE_FACTORY
const AIR := 2   # AIRFIELD
const YRD := 3   # SHIPYARD
const DEP := 4   # LOGISTICS_DEPOT
const UR := FactionTypes.UnitRole
const LM := FactionTypes.LogisticsMode


static func _u(id: String, name: String, tier: int, domain: int, factory_role: int, unit_role: int,
		cost_metal: float, cost_alloy: float, hp: float, summary: String, special := {}) -> Dictionary:
	return FactionTypes.unit(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special)
