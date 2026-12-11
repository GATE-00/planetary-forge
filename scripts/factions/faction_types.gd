class_name FactionTypes
extends RefCounted
## Shared enums / helpers for the four asymmetric factions (data lives in FactionDatabase).

enum FactionId { TERRAN_VANGUARD, HELIOS_ASCENDANCY, ZEPHYR_COLLECTIVE, IRONCLAD_SYNDICATE }
const FACTION_NAMES := ["Terran Vanguard", "Helios Ascendancy", "Zephyr Collective", "Ironclad Syndicate"]

## How each faction moves metal from deposits to smelters, fabricators and factories.
enum LogisticsMode { TRUCK_ROUTE, AIRSHIP_ROUTE, RAIL_TRACK, ALL_IN_ONE }
const LOGISTICS_NAMES := ["Haul Truck Route", "Cargo Airship Route", "Rail Track + Freight Trains", "All-in-One Monolith"]

## Tier ladder (1-5) shared by units and buildings.
const TIER_LABELS := ["", "T1 Light / Infantry", "T2 Armored / Air / Naval", "T3 Heavy / Siege",
		"T4 Sub-Experimental", "T5 Mountain-Scale Experimental"]

## Building roles. PRODUCTION buildings list which unit domains they produce.
enum BuildingRole { ECONOMY, LOGISTICS, PRODUCTION, DEFENSE, SUPERWEAPON }
const ROLE_NAMES := ["Economy", "Logistics", "Production", "Defense", "Superweapon / Fortress"]

## Unit domains mirror UnitBase.UnitDomain (LAND, AIR, SEA, AMPHIBIOUS).
const DOMAIN_NAMES := ["Land", "Air", "Sea", "Amphibious"]


static func faction_name(id: int) -> String:
	return FACTION_NAMES[id] if id >= 0 and id < FACTION_NAMES.size() else "Unaligned"


## Compact unit definition.
static func unit(key: String, name: String, tier: int, domain: int, role: String, scale_m: float,
		hp: float, armor: float, shield: float, speed: float, weapon: String, desc: String,
		climbs := false) -> Dictionary:
	return {"key": key, "name": name, "tier": tier, "domain": domain, "role": role, "scale_m": scale_m,
			"hp": hp, "armor": armor, "shield": shield, "speed": speed, "weapon": weapon,
			"description": desc, "can_climb_mountains": climbs}


## Compact building definition. `produces` = unit domains a PRODUCTION building builds.
## `factory_role` = FactoryBuilding.FactoryRole for production / logistics-depot buildings (-1 = none),
## `units` = unit ids that building produces (e.g. "haul_truck" for a Logistics Depot).
static func building(key: String, name: String, tier: int, role: int, scale_m: float, hp: float,
		desc: String, produces: Array = [], factory_role := -1, units: Array = []) -> Dictionary:
	return {"key": key, "name": name, "tier": tier, "role": role, "scale_m": scale_m, "hp": hp,
			"description": desc, "produces": produces, "factory_role": factory_role, "produces_units": units}
