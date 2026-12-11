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


## Battlefield role of a unit (what it is *for*). Rosters are asymmetric: factions unlock roles at
## different tiers and with different strengths (see FactionDatabase / docs/FACTIONS.md).
enum UnitRole { ASSAULT, SCOUT_RECON, ANTI_AIR, ARTILLERY, MOBILE_MISSILE, MOBILE_SHIELD, ENGINEER, FLAK,
		AMPHIBIOUS, STEALTH_EMP, SNIPER_RAIL, ANTI_SUB, GUNSHIP, INTERCEPTOR, BOMBER, TRANSPORT, EXPERIMENTAL,
		LOGISTICS_CARRIER }
const ROLE_LABELS := ["Assault", "Scout / Recon", "Anti-Air", "Artillery", "Mobile Missile", "Mobile Shield",
		"Engineer", "Flak", "Amphibious", "Stealth / EMP", "Sniper / Rail", "Anti-Sub", "Gunship", "Interceptor",
		"Bomber", "Transport", "Experimental", "Logistics Carrier"]
## Production buildings (same order as FactoryBuilding.FactoryRole).
const FACTORY_NAMES := ["Barracks", "Vehicle Factory", "Airfield", "Shipyard", "Logistics Depot"]

# Per-tier / per-role stat templates used by `unit()` so roster rows stay one compact line each.
const _SCALE_BY_FACTORY := [[0, 1.2, 1.2, 1.4, 6.0, 14.0], [0, 4.0, 5.5, 8.0, 28.0, 95.0],
		[0, 3.0, 4.5, 8.0, 24.0, 120.0], [0, 18.0, 30.0, 70.0, 110.0, 230.0], [0, 3.6, 5.0, 8.0, 14.0, 30.0]]
const _SPEED_BY_FACTORY := [[0, 6.0, 6.0, 5.5, 4.5, 3.0], [0, 10.0, 8.0, 7.0, 3.5, 2.0],
		[0, 34.0, 30.0, 26.0, 12.0, 6.0], [0, 12.0, 11.0, 8.0, 7.0, 4.0], [0, 12.0, 11.0, 10.0, 8.0, 6.0]]
const _ARMOR_BY_TIER := [0.0, 8.0, 25.0, 55.0, 130.0, 280.0]
## Roles that are light / heavily armoured relative to the tier baseline.
const _ARMOR_MULT := {UnitRole.SCOUT_RECON: 0.3, UnitRole.STEALTH_EMP: 0.3, UnitRole.SNIPER_RAIL: 0.4, UnitRole.INTERCEPTOR: 0.4,
		UnitRole.ENGINEER: 0.7, UnitRole.ARTILLERY: 0.6, UnitRole.MOBILE_MISSILE: 0.6, UnitRole.ASSAULT: 1.2,
		UnitRole.EXPERIMENTAL: 1.2, UnitRole.FLAK: 1.0}


static func role_label(r: int) -> String:
	return ROLE_LABELS[r] if r >= 0 and r < ROLE_LABELS.size() else "?"


## Compact unit definition. Stats not passed in (size, speed, armor) are derived from tier / production
## building / role; `special` holds data-driven rules, e.g.
##   shield_strength / shield_recharge / shield_radius  (MOBILE_SHIELD projectors)
##   shield_stationary_only (shield is offline while the unit moves)
##   can_climb_mountains    (Zephyr spider bots)
##   carrier_mode / carrier_capacity (LOGISTICS_CARRIER)
static func unit(id: String, name: String, tier: int, domain: int, factory_role: int, unit_role: int,
		cost_metal: float, cost_alloy: float, hp: float, summary: String, special := {}) -> Dictionary:
	var scale_m: float = _SCALE_BY_FACTORY[factory_role][tier]
	var speed: float = _SPEED_BY_FACTORY[factory_role][tier]
	if unit_role == UnitRole.EXPERIMENTAL:
		speed *= 0.6
	elif tier >= 4 and unit_role != UnitRole.LOGISTICS_CARRIER:
		scale_m *= 0.55            # escorts / support are smaller than the flagship of the tier
	elif unit_role in [UnitRole.SCOUT_RECON, UnitRole.INTERCEPTOR, UnitRole.STEALTH_EMP]:
		speed *= 1.25
	elif unit_role in [UnitRole.ARTILLERY, UnitRole.MOBILE_SHIELD, UnitRole.MOBILE_MISSILE]:
		speed *= 0.8
	var armor: float = _ARMOR_BY_TIER[tier] * float(_ARMOR_MULT.get(unit_role, 1.0))
	var climbs: bool = bool(special.get("can_climb_mountains", false))
	return {"id": id, "key": id, "name": name, "tier": tier, "domain": domain, "factory_role": factory_role,
			"unit_role": unit_role, "role": role_label(unit_role), "cost_metal": cost_metal, "cost_alloy": cost_alloy,
			"hp": hp, "armor": snappedf(armor, 0.1), "scale_m": scale_m, "speed": speed,
			"shield": float(special.get("shield_strength", special.get("personal_shield", 0.0))),
			"summary": summary, "description": summary, "special_rules": special, "can_climb_mountains": climbs}


## Short HUD / doc tags for a unit's special rules, e.g. "[Stationary Shield] [Mountain Climber]".
static func special_tags(u: Dictionary) -> String:
	var sr: Dictionary = u.special_rules
	var tags: Array[String] = []
	if sr.get("shield_stationary_only", false):
		tags.append("[Stationary Shield]")
	elif sr.has("shield_strength") and u.unit_role == UnitRole.MOBILE_SHIELD:
		tags.append("[Mobile Shield %d]" % int(sr.shield_strength))
	if u.can_climb_mountains:
		tags.append("[Mountain Climber]")
	if sr.has("carrier_capacity"):
		tags.append("[Carries %d]" % int(sr.carrier_capacity))
	if u.unit_role == UnitRole.LOGISTICS_CARRIER:
		tags.append("[METAL SUPPLY]" if sr.get("logistics_specialty", "") == "metal_supply" else "[GENERAL]")
	return " ".join(tags)


## Compact building definition. `produces` = unit domains a PRODUCTION building builds.
## `factory_role` = FactoryBuilding.FactoryRole for production / logistics-depot buildings (-1 = none),
## `units` = unit ids that building produces (e.g. "haul_truck" for a Logistics Depot).
static func building(key: String, name: String, tier: int, role: int, scale_m: float, hp: float,
		desc: String, produces: Array = [], factory_role := -1, units: Array = []) -> Dictionary:
	return {"key": key, "name": name, "tier": tier, "role": role, "scale_m": scale_m, "hp": hp,
			"description": desc, "produces": produces, "factory_role": factory_role, "produces_units": units}
