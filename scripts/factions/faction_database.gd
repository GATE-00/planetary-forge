class_name FactionDatabase
extends RefCounted
## In-engine data for the four asymmetric factions: theme, signature mechanics, palette, adjacency
## modifiers, metal logistics mode, and complete Tier 1-5 Land / Air / Sea unit and building rosters.
## Design reference: docs/FACTIONS.md. All data is static and deterministic (safe for multiplayer).

const F := FactionTypes.FactionId
const LM := FactionTypes.LogisticsMode
const L := 0     # UnitBase.UnitDomain.LAND
const A := 1     # AIR
const S := 2     # SEA
const AM := 3    # AMPHIBIOUS
const ECO := FactionTypes.BuildingRole.ECONOMY
const LOG := FactionTypes.BuildingRole.LOGISTICS
const PRO := FactionTypes.BuildingRole.PRODUCTION
const DEF := FactionTypes.BuildingRole.DEFENSE
const SUP := FactionTypes.BuildingRole.SUPERWEAPON
const BAR := 0   # FactoryBuilding.FactoryRole.BARRACKS
const VEH := 1   # VEHICLE_FACTORY
const AIR := 2   # AIRFIELD
const YRD := 3   # SHIPYARD
const DEP := 4   # LOGISTICS_DEPOT

static var _cache: Array = []
static var _unit_index: Dictionary = {}    ## unit id -> definition (each carries `faction_id`)


## Compact unit constructor (see FactionTypes.unit): id, name, tier, domain, factory role, unit role,
## cost_metal, cost_alloy, hp, summary, special rules.
static func u(id: String, name: String, tier: int, domain: int, factory_role: int, unit_role: int,
		cost_metal: float, cost_alloy: float, hp: float, summary: String, special := {}) -> Dictionary:
	return FactionTypes.unit(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special)


static func b(key: String, name: String, tier: int, role: int, scale_m: float, hp: float, desc: String,
		produces: Array = [], factory_role := -1, units: Array = []) -> Dictionary:
	return FactionTypes.building(key, name, tier, role, scale_m, hp, desc, produces, factory_role, units)


## Production buildings with a given FactoryBuilding.FactoryRole.
static func buildings_with_role(id: int, factory_role: int) -> Array:
	return get_faction(id).buildings.filter(func(x): return x.factory_role == factory_role)


## All factions (index == FactionId).
static func factions() -> Array:
	if _cache.is_empty():
		_cache = [_terran(), _helios(), _zephyr(), _ironclad()]
		var rosters := [RosterTerran.units(), RosterHelios.units(), RosterZephyr.units(), RosterIronclad.units()]
		for i in _cache.size():
			_cache[i].units = rosters[i]
			for x in rosters[i]:
				x["faction_id"] = i
				_unit_index[x.id] = x
			_cache[i].logistics_units = rosters[i].filter(func(x): return x.unit_role == FactionTypes.UnitRole.LOGISTICS_CARRIER)
	return _cache


static func get_faction(id: int) -> Dictionary:
	return factions()[id]


static func faction_count() -> int:
	return factions().size()


static func units_for(id: int, tier: int = 0) -> Array:
	return get_faction(id).units.filter(func(x): return tier == 0 or x.tier == tier)


static func buildings_for(id: int, tier: int = 0) -> Array:
	return get_faction(id).buildings.filter(func(x): return tier == 0 or x.tier == tier)


static func find_unit(key: String) -> Dictionary:
	factions()
	return _unit_index.get(key, {})


## Units a given production building role of a faction can ever build (all tiers), optionally one tier.
static func roster(id: int, factory_role: int, tier: int = 0) -> Array:
	return get_faction(id).units.filter(func(x): return x.factory_role == factory_role and (tier == 0 or x.tier == tier))


## Cumulative access: everything a production building at `tech_tier` can build (tiers 1..tech_tier).
static func available_units(id: int, factory_role: int, tech_tier: int) -> Array:
	return get_faction(id).units.filter(func(x): return x.factory_role == factory_role and x.tier <= tech_tier)


## Same, grouped as {tier: [units]} for tiers 1..tech_tier.
static func available_units_by_tier(id: int, factory_role: int, tech_tier: int) -> Dictionary:
	var out := {}
	for t in range(1, tech_tier + 1):
		out[t] = roster(id, factory_role, t)
	return out


## Unit definitions with a given unit role (e.g. FactionTypes.UnitRole.MOBILE_SHIELD).
static func units_with_role(id: int, unit_role: int, tier: int = 0) -> Array:
	return get_faction(id).units.filter(func(x): return x.unit_role == unit_role and (tier == 0 or x.tier == tier))


static func logistics_mode(id: int) -> int:
	return get_faction(id).logistics_mode


## Signature T5 experimental names, e.g. for HUD summaries.
static func tier_highlights(id: int) -> Array[String]:
	var out: Array[String] = []
	for t in range(1, 6):
		var names: Array[String] = []
		for x in units_for(id, t):
			names.append(x.name)
		out.append("T%d: %s" % [t, ", ".join(names)])
	return out


# ==================================================================================================
static func _terran() -> Dictionary:
	return {
		"id": F.TERRAN_VANGUARD, "name": "Terran Vanguard", "tagline": "Jack of All Trades, Master of None",
		"theme": "Balanced combined arms: reliable ballistic/kinetic firepower, adaptable modular bases, solid walls, turrets and shields, steady adjacency bonuses across the board.",
		"mechanics": [
			"Modular Doctrine: every adjacency bonus +10% (no specialty, no weakness).",
			"Combined Arms: +10% damage while land, air and sea units fight within 80 m of each other.",
			"Field Engineering: walls, turrets and shields build 25% faster.",
			"Haul Truck logistics: flexible trucks drive between extractors, smelters and storage - no track needed, medium capacity, blocked by mountains and seas."],
		"logistics_mode": LM.TRUCK_ROUTE,
		"palette": {"primary": Color("4a5340"), "secondary": Color("2d343d"), "accent": Color("ffb830")},
		"adjacency_multiplier": {"all": 1.10},
		"weapon_style": "Ballistic / kinetic", "defense_style": "Walls + turrets + standard shields",
		"units": [],   # filled from scripts/factions/rosters/ by factions()
		"buildings": [
			b("tv_extractor_t1", "T1 Basic Metal Extractor", 1, ECO, 5, 600, "Extracts raw metal ore; +12.5% per adjacent Metal Storage (cap +50%)."),
			b("tv_power_gen", "Power Generator", 1, ECO, 6, 700, "Grid power; boosts adjacent factories, smelters and defenses."),
			b("tv_metal_storage", "Metal Storage", 1, ECO, 5, 450, "Buffers metal and boosts adjacent extractors."),
			b("tv_truck_depot", "Truck Depot (Logistics Depot)", 1, LOG, 8, 900, "Builds Haul Trucks; each adds +5% truck-route capacity.", [], DEP, ["haul_truck"]),
			b("tv_barracks", "Barracks / Garrison", 1, PRO, 8, 1100, "Trains Rifleman Battalions.", [L], BAR, ["infantry"]),
			b("tv_vehicle_factory", "Vehicle Factory", 1, PRO, 11, 1400, "Builds MBTs, APCs and armor.", [L, AM], VEH, ["tank"]),
			b("tv_airfield", "Airfield / Hangar", 1, PRO, 10, 1200, "Builds VTOLs, gunships and bombers.", [A], AIR, ["air"]),
			b("tv_shipyard", "Shipyard / Drydock", 1, PRO, 14, 1800, "Coastal dry-dock for warships.", [S], YRD, ["naval"]),
			b("tv_point_defense", "Point Defense Turret", 1, DEF, 6, 1100, "Ballistic turret; fire-rate bonus from adjacent power."),
			b("tv_fort_wall", "Fortified Wall", 1, DEF, 5, 2400, "Fortifies adjacent defenses (+15% each)."),
			b("tv_extractor_t2", "T2 Industrial Extractor", 2, ECO, 6, 1400, "2.2x extraction."),
			b("tv_smelter", "Smelter / Refinery", 2, ECO, 7, 900, "Raw ore -> refined metal."),
			b("tv_shield_gen", "Shield Generator", 2, DEF, 6, 1300, "Standard energy dome."),
			b("tv_flak_battery", "Flak Battery", 2, DEF, 6, 1400, "Anti-air flak."),
			b("tv_extractor_t3", "T3 Deep-Core Mantle Extractor", 3, ECO, 8, 3200, "4.0x extraction."),
			b("tv_fabricator", "Component Fabricator", 3, ECO, 7, 1000, "Refined metal -> alloy components."),
			b("tv_artillery_emplacement", "Artillery Emplacement", 3, DEF, 9, 3500, "Long-range base defense."),
			b("tv_heavy_shipyard", "Heavy Shipyard", 3, PRO, 22, 4200, "Builds destroyers and capital ships.", [S]),
			b("tv_experimental_gantry", "Experimental Gantry", 4, PRO, 30, 9000, "Assembles sub-experimentals.", [L, A, S]),
			b("tv_missile_defense", "Strategic Missile Defense", 4, DEF, 10, 5000, "Intercepts strategic missiles."),
			b("tv_bulwark_citadel", "Bulwark Citadel", 5, SUP, 40, 40000, "Fortress-superweapon with a Hammerfall strategic railgun.", [L]),
		],
	}


# ==================================================================================================
static func _helios() -> Dictionary:
	return {
		"id": F.HELIOS_ASCENDANCY, "name": "Helios Ascendancy", "tagline": "Energy Weapons & Layered Energy Defense",
		"theme": "Directed-energy lasers, plasma and particle beams; superior overlapping Fresnel shield domes; high-efficiency solar/fusion reactors with amplified Power-to-Defense and Power-to-Factory adjacency; sleek dark-obsidian with cyan/gold glow.",
		"mechanics": [
			"Power Amplification: Power Generator adjacency bonuses x1.5 (factories, shields, beam turrets).",
			"Layered Shields: overlapping shield domes share 25% of incoming damage.",
			"Beam Weapons: no ammunition, damage scales with grid satisfaction.",
			"All-in-One Monolith logistics: a single sealed facility extracts, refines and stores metal with zero exposed transit lines (high power draw)."],
		"logistics_mode": LM.ALL_IN_ONE,
		"palette": {"primary": Color("101319"), "secondary": Color("38d9ff"), "accent": Color("ffcf5a")},
		"adjacency_multiplier": {"power_to_defense": 1.5, "power_to_factory": 1.5},
		"weapon_style": "Lasers / plasma / particle beams", "defense_style": "Overlapping Fresnel shield domes",
		"units": [],   # filled from scripts/factions/rosters/ by factions()
		"buildings": [
			b("ha_monolith", "Monolith All-in-One Metal Facility", 1, ECO, 9, 2600, "Extracts, refines and stores metal in one sealed building; 18 energy/s; +25% per adjacent Power Generator (cap +100%)."),
			b("ha_solar_array", "Solar Array", 1, ECO, 6, 600, "Efficient power; amplified Power-to-Defense adjacency."),
			b("ha_capacitor_bank", "Capacitor Bank", 1, ECO, 5, 500, "Stores energy; boosts adjacent beam turrets."),
			b("ha_beam_relay", "Beam Relay Pylon", 1, LOG, 7, 500, "Links grid sectors (power only - metal never leaves a Monolith)."),
			b("ha_sanctum_barracks", "Sanctum Garrison (Barracks)", 1, PRO, 8, 1200, "Trains shielded Beam Trooper Cohorts.", [L], BAR, ["infantry"]),
			b("ha_land_foundry", "Prism Vehicle Foundry", 1, PRO, 11, 1500, "Builds hover-tanks and beam tanks.", [L, AM], VEH, ["tank"]),
			b("ha_aerie", "Aerie Airfield", 1, PRO, 10, 1300, "Builds interceptors and gunships.", [A], AIR, ["air"]),
			b("ha_lagoon_shipyard", "Lagoon Shipyard", 1, PRO, 14, 1800, "Builds skimmers and cruisers.", [S], YRD, ["naval"]),
			b("ha_beam_turret", "Beam Turret", 1, DEF, 6, 1000, "Laser point defense; +50% from adjacent power."),
			b("ha_shield_gen", "Fresnel Shield Generator", 1, DEF, 6, 1400, "Overlapping shield dome."),
			b("ha_fusion_reactor", "Fusion Reactor", 2, ECO, 9, 2200, "High-output power plant."),
			b("ha_monolith_t2", "Monolith Mk II", 2, ECO, 10, 4000, "Doubles monolith throughput."),
			b("ha_prism_tower", "Prism Tower", 2, DEF, 9, 2000, "Chained beam defense."),
			b("ha_aegis_dome", "Aegis Heavy Shield", 3, DEF, 9, 3600, "Large layered dome."),
			b("ha_particle_battery", "Particle Battery", 3, DEF, 10, 3800, "Long-range particle cannon."),
			b("ha_stellar_forge", "Stellar Forge", 3, PRO, 20, 5000, "Builds T3 beam units.", [L, A, S]),
			b("ha_ascension_gantry", "Ascension Gantry", 4, PRO, 30, 9000, "Builds sub-experimentals.", [L, A, S]),
			b("ha_orbital_mirror", "Orbital Shield Mirror", 4, DEF, 12, 6000, "Projects a shield from orbit."),
			b("ha_solar_crown", "Solar Crown", 5, SUP, 45, 38000, "Superweapon: focused solar beam from an orbital mirror ring."),
		],
	}


# ==================================================================================================
static func _zephyr() -> Dictionary:
	return {
		"id": F.ZEPHYR_COLLECTIVE, "name": "Zephyr Collective", "tagline": "Air Supremacy & Mountain-Climbing Spider Bots",
		"theme": "Dominant VTOL, interceptor, gunship and strategic bomber air wing paired with all-terrain Spider-Bot ground units - the ONLY faction whose ground units can climb and fight across impassable mountains. Ridge-top ambushes, light forward airbases, mobility over static armor.",
		"mechanics": [
			"Ridge Walkers: all Zephyr land units are spider bots with can_climb_mountains = true.",
			"High Ground: +20% range and +15% damage while standing on MOUNTAINS or HILLS.",
			"Forward Airbases: air pads build anywhere, even on hill tops; aircraft rearm 40% faster.",
			"Cargo Airship logistics: low-capacity airships fly straight over mountains and seas (immune to terrain, vulnerable to AA)."],
		"logistics_mode": LM.AIRSHIP_ROUTE,
		"palette": {"primary": Color("39424d"), "secondary": Color("cfd8e0"), "accent": Color("46e07a")},
		"adjacency_multiplier": {"air_pad_to_air_factory": 1.25},
		"weapon_style": "Missiles / rotary guns / bombs", "defense_style": "Mobility, AA nets, light armor",
		"units": [],   # filled from scripts/factions/rosters/ by factions()
		"buildings": [
			b("zc_extractor_t1", "T1 Basic Metal Extractor", 1, ECO, 5, 500, "Light extractor; can be built on hills."),
			b("zc_wind_turbine", "Wind Turbine", 1, ECO, 7, 500, "Power; +25% output on hills/mountains."),
			b("zc_metal_silo", "Metal Silo", 1, ECO, 5, 400, "Storage; boosts adjacent extractors."),
			b("zc_airship_dock", "Airship Dock (Logistics Depot)", 1, LOG, 9, 900, "Builds Cargo Airships; each adds +5% airship-route capacity.", [], DEP, ["cargo_airship"]),
			b("zc_swarm_nest", "Swarm Nest (Barracks)", 1, PRO, 7, 800, "Hatches Recon Spider-Swarms.", [L], BAR, ["infantry"]),
			b("zc_spider_hatchery", "Spider Hatchery (Vehicle Factory)", 1, PRO, 9, 1200, "Builds Talon spider-bot walkers.", [L], VEH, ["spider"]),
			b("zc_air_pad", "Forward Air Pad (Airfield)", 1, PRO, 9, 900, "Builds and rearms aircraft.", [A], AIR, ["air"]),
			b("zc_marina", "Hydrofoil Marina (Shipyard)", 1, PRO, 12, 1300, "Builds hydrofoils and frigates.", [S], YRD, ["naval"]),
			b("zc_aa_nest", "AA Missile Nest", 1, DEF, 5, 800, "Anti-air missiles."),
			b("zc_sensor_spire", "Sensor Spire", 1, DEF, 9, 600, "Long-range radar."),
			b("zc_extractor_t2", "T2 Industrial Extractor", 2, ECO, 6, 1300, "2.2x extraction."),
			b("zc_smelter", "Smelter / Refinery", 2, ECO, 7, 850, "Raw ore -> refined metal."),
			b("zc_ridge_battery", "Ridge Battery", 2, DEF, 6, 1200, "Mountain-top missile emplacement."),
			b("zc_fabricator", "Component Fabricator", 3, ECO, 7, 950, "Refined metal -> alloy components."),
			b("zc_heavy_airfield", "Heavy Airfield", 3, PRO, 20, 3800, "Builds strategic bombers.", [A]),
			b("zc_flak_web", "Flak Web", 3, DEF, 8, 2600, "Area-denial flak."),
			b("zc_skyforge", "Skyforge Gantry", 4, PRO, 30, 8000, "Builds sub-experimentals.", [L, A, S]),
			b("zc_jamming_tower", "Storm Jamming Tower", 4, DEF, 12, 4500, "Jams enemy radar and missiles."),
			b("zc_storm_spire", "Tempest Spire", 5, SUP, 50, 30000, "Superweapon: weather-control spire calling lightning storms."),
		],
	}


# ==================================================================================================
static func _ironclad() -> Dictionary:
	return {
		"id": F.IRONCLAD_SYNDICATE, "name": "Ironclad Syndicate", "tagline": "Hyper-Automation, Logistics & Heavy Attrition",
		"theme": "Dyson Sphere Program-style dense industrial automation, high-throughput rail freight, heavy physical armor and kinetic flak over shields, cheap mass-produced automaton battalions and rolling artillery.",
		"mechanics": [
			"Assembly Lines: every adjacent production building +10% speed (stacking dense blocks).",
			"Plated Hulls: +40% armor, -50% shields on every unit.",
			"Attrition Doctrine: unit costs -20%, wrecks are reclaimed for 50% metal.",
			"Rail Track logistics: lay physical tracks, then run high-capacity armored freight trains - the highest bulk throughput."],
		"logistics_mode": LM.RAIL_TRACK,
		"palette": {"primary": Color("3b3631"), "secondary": Color("6b6158"), "accent": Color("ff7a2a")},
		"adjacency_multiplier": {"production_to_production": 1.25},
		"weapon_style": "Kinetic artillery / flak / flame", "defense_style": "Heavy armor plate, bunkers, flak",
		"units": [],   # filled from scripts/factions/rosters/ by factions()
		"buildings": [
			b("is_extractor_t1", "T1 Basic Metal Extractor", 1, ECO, 5, 800, "Armored extractor."),
			b("is_coal_plant", "Combustion Power Plant", 1, ECO, 7, 900, "Cheap dirty power."),
			b("is_ore_bunker", "Ore Bunker", 1, ECO, 5, 700, "Armored storage; boosts adjacent extractors."),
			b("is_rail_track", "Rail Track", 1, LOG, 1, 300, "Physical track segment; freight trains run on it."),
			b("is_freight_yard", "Rail Yard (Logistics Depot)", 1, LOG, 10, 1600, "Builds armored Freight Trains; each adds +5% rail capacity.", [], DEP, ["freight_train"]),
			b("is_automaton_barracks", "Automaton Barracks", 1, PRO, 9, 1400, "Mass-produces Automaton Battalions.", [L], BAR, ["infantry"]),
			b("is_assembly_plant", "Assembly Plant (Vehicle Factory)", 1, PRO, 12, 1800, "Builds Bruisers and crawlers.", [L], VEH, ["tank"]),
			b("is_drone_works", "Drone Works (Airfield)", 1, PRO, 10, 1400, "Builds drone swarms and gunships.", [A], AIR, ["air"]),
			b("is_dry_dock", "Dry Dock (Shipyard)", 1, PRO, 14, 2000, "Builds gunboats and monitors.", [S], YRD, ["naval"]),
			b("is_flak_bunker", "Flak Bunker", 1, DEF, 6, 1800, "Armored flak emplacement."),
			b("is_extractor_t2", "T2 Industrial Extractor", 2, ECO, 6, 1800, "2.2x extraction."),
			b("is_smelter", "Blast Furnace Smelter", 2, ECO, 8, 1300, "Raw ore -> refined metal (+20% speed)."),
			b("is_pillbox", "Heavy Pillbox", 2, DEF, 6, 3000, "Thick armored bunker."),
			b("is_extractor_t3", "T3 Deep-Core Mantle Extractor", 3, ECO, 8, 3800, "4.0x extraction."),
			b("is_fabricator", "Automated Fabricator Line", 3, ECO, 9, 1500, "Refined metal -> alloy components (+25% per adjacent fabricator)."),
			b("is_artillery_bunker", "Artillery Bunker", 3, DEF, 9, 4500, "Long-range artillery."),
			b("is_mega_assembler", "Mega Assembler", 4, PRO, 32, 11000, "Builds sub-experimentals.", [L, A, S]),
			b("is_bulwark_fort", "Bulwark Fortress Wall", 4, DEF, 12, 9000, "Heavy fortress segment."),
			b("is_mass_driver", "Orbital Mass Driver", 5, SUP, 55, 45000, "Superweapon: hurls slag slugs across the planet."),
		],
	}
