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


static func u(key: String, name: String, tier: int, domain: int, role: String, scale_m: float, hp: float,
		armor: float, shield: float, speed: float, weapon: String, desc: String, climbs := false) -> Dictionary:
	return FactionTypes.unit(key, name, tier, domain, role, scale_m, hp, armor, shield, speed, weapon, desc, climbs)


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
	for f in factions():
		for x in f.units:
			if x.key == key:
				return x
	return {}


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
		"logistics_units": [u("tv_haul_truck", "Haul Truck", 1, L, "Logistics carrier (3 metal/trip)", 3.6, 300, 10, 0, 12, "None", "Drives truck routes over plains, forest and hills.")],
		"palette": {"primary": Color("4a5340"), "secondary": Color("2d343d"), "accent": Color("ffb830")},
		"adjacency_multiplier": {"all": 1.10},
		"weapon_style": "Ballistic / kinetic", "defense_style": "Walls + turrets + standard shields",
		"units": [
			u("tv_rifleman_bn", "Rifleman Battalion", 1, L, "Infantry battalion (24 x 1.2 m)", 1.2, 480, 5, 0, 6, "Assault rifles + AT rockets", "Cheap, flexible line infantry that garrisons walls."),
			u("tv_warden_mbt", "Warden MBT", 1, L, "Main battle tank", 4.5, 900, 30, 0, 10, "105 mm cannon", "Reliable workhorse tank."),
			u("tv_sparrow_vtol", "Sparrow VTOL Scout", 1, A, "Recon VTOL", 3.0, 220, 4, 0, 34, "Light autocannon", "Fast scout with wide radar."),
			u("tv_picket_corvette", "Picket Corvette", 1, S, "Light patrol ship", 18.0, 1100, 15, 0, 12, "Twin 40 mm + depth charges", "Coastal patrol and sub-hunting."),
			u("tv_bulwark_tank", "Bulwark Heavy Tank", 2, L, "Heavy tank", 5.5, 1800, 50, 0, 8, "120 mm smoothbore", "Front-line breakthrough armor."),
			u("tv_mariner_apc", "Mariner Amphibious APC", 2, AM, "Amphibious transport", 5.0, 1100, 25, 0, 9, "HMG", "Carries a battalion across shallow and deep water."),
			u("tv_kestrel_gunship", "Kestrel Gunship", 2, A, "Tilt-rotor gunship", 8.0, 900, 15, 0, 26, "Rotary cannon + rockets", "Close air support."),
			u("tv_trident_frigate", "Trident Frigate", 2, S, "Multi-role frigate", 32.0, 3200, 35, 0, 11, "76 mm gun + SAM cells", "Escorts convoys, screens aircraft."),
			u("tv_longbow_artillery", "Longbow Artillery Battery", 3, L, "Mobile artillery", 7.0, 1400, 25, 0, 7, "155 mm howitzer", "Long-range indirect fire."),
			u("tv_falcon_bomber", "Falcon Strike Bomber", 3, A, "Strike bomber", 14.0, 1600, 20, 0, 30, "Guided bombs", "Precision strikes on fortifications."),
			u("tv_sovereign_destroyer", "Sovereign Destroyer", 3, S, "Destroyer", 48.0, 6800, 60, 600, 10, "Twin 127 mm + cruise missiles", "Shore bombardment and fleet AA."),
			u("tv_colossus_mech", "Colossus Heavy Siege Mech", 4, L, "Sub-experimental siege walker", 24.0, 16000, 120, 3000, 4, "Twin rail-howitzers", "Walking siege battery that cracks bases."),
			u("tv_thunderhead_airship", "Thunderhead Heavy Airship", 4, A, "Armored gunship airship", 40.0, 12000, 80, 2000, 12, "Broadside autocannons", "Slow, heavily armored flying battery."),
			u("tv_leviathan_battlecruiser", "Leviathan Battlecruiser", 4, S, "Battlecruiser", 90.0, 24000, 140, 4000, 8, "Triple 305 mm turrets", "Capital ship for naval dominance."),
			u("tv_bastion_dreadnought", "Bastion Dreadnought", 5, L, "Fortress-class mobile command walker", 85.0, 90000, 280, 25000, 2.5, "Siege cannons, flak, point defense, unit bay", "Mountain-scale walking fortress that deploys walls and turrets around itself."),
			u("tv_aegis_skyfortress", "Aegis Sky-Fortress", 5, A, "Flying fortress", 120.0, 60000, 180, 20000, 6, "Flak arrays + missile batteries", "Hovering command fortress with shield umbrella."),
			u("tv_citadel_supercarrier", "Citadel Super-Carrier", 5, S, "Super-carrier", 220.0, 110000, 220, 30000, 5, "Air wing + CIWS", "Floating airbase that launches Kestrel wings."),
		],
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
		"logistics_units": [],
		"palette": {"primary": Color("101319"), "secondary": Color("38d9ff"), "accent": Color("ffcf5a")},
		"adjacency_multiplier": {"power_to_defense": 1.5, "power_to_factory": 1.5},
		"weapon_style": "Lasers / plasma / particle beams", "defense_style": "Overlapping Fresnel shield domes",
		"units": [
			u("ha_beam_troopers", "Beam Trooper Cohort", 1, L, "Laser infantry", 1.3, 520, 4, 120, 6, "Pulse lasers", "Shielded infantry with regenerating barriers."),
			u("ha_prism_hovertank", "Prism Hover-Tank", 1, AM, "Hover tank", 4.2, 760, 18, 300, 13, "Prism laser", "Glides over land and water."),
			u("ha_glint_interceptor", "Glint Interceptor", 1, A, "Interceptor", 6.0, 300, 4, 100, 42, "Twin beam lances", "Fast air-superiority fighter."),
			u("ha_lumen_skimmer", "Lumen Skimmer", 1, S, "Patrol skimmer", 14.0, 900, 10, 300, 15, "Pulse laser", "Light naval picket."),
			u("ha_refractor_tank", "Refractor Laser Tank", 2, L, "Beam tank", 5.0, 1500, 35, 800, 9, "Continuous beam", "Melts armor at medium range."),
			u("ha_halo_drone", "Halo Shield Drone", 2, AM, "Mobile shield projector", 4.0, 700, 10, 2000, 11, "None (shield bubble)", "Projects a mobile shield dome."),
			u("ha_corona_gunship", "Corona Beam Gunship", 2, A, "Beam gunship", 9.0, 1000, 12, 600, 24, "Sweeping beam", "Burns lines of ground units."),
			u("ha_aurora_cruiser", "Aurora Shield Cruiser", 2, S, "Shield cruiser", 34.0, 2800, 25, 3000, 11, "Beam batteries + fleet shield", "Shields the fleet."),
			u("ha_lance_artillery", "Lance Particle Artillery", 3, L, "Particle artillery", 7.0, 1300, 20, 900, 7, "Particle accelerator", "Long-range beam bombardment."),
			u("ha_zenith_bomber", "Zenith Plasma Bomber", 3, A, "Plasma bomber", 15.0, 1500, 15, 1200, 28, "Plasma bombs", "Splash plasma strikes."),
			u("ha_radiant_battleship", "Radiant Battleship", 3, S, "Beam battleship", 60.0, 7200, 50, 4000, 9, "Heavy particle cannons", "Long-range beam broadsides."),
			u("ha_ion_strider", "Ion Strider", 4, L, "Sub-experimental walker", 26.0, 14000, 90, 9000, 5, "Ion cannon + arc lances", "Tripod walker that chains lightning through formations."),
			u("ha_seraph_carrier", "Seraph Beam Carrier", 4, A, "Flying beam carrier", 45.0, 11000, 60, 8000, 11, "Beam drones", "Launches beam drones; projects air shield."),
			u("ha_prism_leviathan", "Prism Leviathan", 4, S, "Submersible beam ship", 80.0, 20000, 100, 10000, 8, "Refraction array", "Surfaces to fire a refracted beam fan."),
			u("ha_solaris_archon", "Solaris Archon / Forge Titan", 5, L, "Winged plasma-beam experimental", 60.0, 60000, 250, 20000, 3, "Twin heavy plasma cannons", "Winged colossus with orbital shield projection (the prototype Forge Titan)."),
			u("ha_helion_sunlance", "Helion Sun-Lance", 5, A, "Orbital beam platform", 110.0, 50000, 150, 30000, 5, "Orbital solar lance", "Low-orbit platform that focuses a solar lance."),
			u("ha_abyssal_radiance", "Abyssal Radiance Dreadnought", 5, S, "Shield dreadnought", 200.0, 100000, 200, 45000, 5, "Particle spinal cannon", "Sea-borne fortress under a triple-layer dome."),
		],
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
		"logistics_units": [u("zc_cargo_airship", "Cargo Airship", 1, A, "Logistics carrier (1.5 metal/trip)", 6.0, 200, 3, 0, 16, "None", "Flies airship routes over mountains and seas; vulnerable to AA.")],
		"palette": {"primary": Color("39424d"), "secondary": Color("cfd8e0"), "accent": Color("46e07a")},
		"adjacency_multiplier": {"air_pad_to_air_factory": 1.25},
		"weapon_style": "Missiles / rotary guns / bombs", "defense_style": "Mobility, AA nets, light armor",
		"units": [
			u("zc_recon_swarm", "Recon Spider-Swarm", 1, L, "Spider scout swarm", 1.0, 360, 3, 0, 12, "Micro-darts", "Scuttles over any ridge to spot.", true),
			u("zc_wisp_gunship", "Wisp VTOL Gunship", 1, A, "Light VTOL gunship", 4.0, 380, 5, 0, 30, "Rotary gun", "Cheap harassment gunship."),
			u("zc_skiff", "Skiff Hydrofoil", 1, S, "Hydrofoil raider", 12.0, 700, 8, 0, 20, "Rocket pods", "Fast hit-and-run boat."),
			u("zc_talon_spider", "Talon Spider Bot", 2, L, "Mountain-climbing assault spider", 3.2, 1100, 25, 0, 9, "Twin dorsal autocannons", "Six-legged walker that crests impassable ridges.", true),
			u("zc_harrier_interceptor", "Harrier Interceptor", 2, A, "Interceptor", 7.0, 650, 8, 0, 44, "AA missiles", "Best-in-class air superiority."),
			u("zc_petrel_frigate", "Petrel Hydrofoil Frigate", 2, S, "AA frigate", 28.0, 2400, 20, 0, 16, "SAM launchers", "Fleet air defense."),
			u("zc_widow_spider", "Widow Siege Spider", 3, L, "Artillery spider", 6.0, 2200, 35, 0, 7, "Ridge mortar", "Bombards valleys from mountain tops.", true),
			u("zc_tempest_bomber", "Tempest Strategic Bomber", 3, A, "Strategic bomber", 22.0, 2400, 20, 0, 32, "Carpet bombs", "Long-range strategic strikes."),
			u("zc_squall_cruiser", "Squall Missile Cruiser", 3, S, "Missile cruiser", 52.0, 5600, 40, 0, 13, "Cruise missiles", "Over-the-horizon strikes."),
			u("zc_tarantula", "Tarantula Heavy Siege Arachnid", 4, L, "Sub-experimental siege spider", 22.0, 13000, 90, 2000, 5, "Siege lance + mortars", "Climbs mountains to shell bases from the peaks.", true),
			u("zc_stormcrow", "Stormcrow Wing-Leader", 4, A, "Heavy gunship command", 30.0, 9000, 50, 2000, 22, "Rotary cannons + EMP", "Leads gunship wings; EMP bursts."),
			u("zc_kraken_subcarrier", "Kraken Sub-Carrier", 4, S, "Submarine carrier", 75.0, 16000, 80, 0, 10, "Launches Wisps from underwater", "Hidden forward airbase."),
			u("zc_apex_ridgestrider", "Apex Ridge-Strider", 5, L, "Mountain-scaling colossal spider experimental", 70.0, 70000, 200, 12000, 3.5, "Ridge-splitter beam + spider hatchery", "Colossal eight-legged spider that crosses mountain ranges and spawns Talons.", true),
			u("zc_sky_sovereign", "Sky-Sovereign Mothership", 5, A, "Hovering orbital carrier", 150.0, 65000, 140, 25000, 5, "Fighter swarms + orbital bombs", "Vast hovering carrier that darkens the sky."),
			u("zc_typhoon_seacarrier", "Typhoon Sea-Carrier", 5, S, "Fleet carrier", 210.0, 95000, 180, 15000, 7, "Air wing", "Mobile ocean airbase."),
		],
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
		"logistics_units": [u("is_freight_train", "Armored Freight Train", 1, L, "Logistics carrier (10 metal/trip)", 14.0, 1500, 60, 0, 20, "Flak car", "Runs on laid rail tracks; highest bulk throughput.")],
		"palette": {"primary": Color("3b3631"), "secondary": Color("6b6158"), "accent": Color("ff7a2a")},
		"adjacency_multiplier": {"production_to_production": 1.25},
		"weapon_style": "Kinetic artillery / flak / flame", "defense_style": "Heavy armor plate, bunkers, flak",
		"units": [
			u("is_automaton_bn", "Automaton Battalion", 1, L, "Robot infantry battalion", 1.4, 600, 15, 0, 5, "Rivet guns", "Mass-produced, expendable."),
			u("is_bruiser", "Bruiser Heavy Tracked", 1, L, "Heavy tracked tank", 5.0, 1200, 45, 0, 7, "Short-barrel cannon", "Slow, thick-skinned brawler."),
			u("is_locust_swarm", "Locust Drone Swarm", 1, A, "Drone swarm", 1.5, 300, 5, 0, 28, "Kamikaze drones", "Cheap expendable air swarm."),
			u("is_barge_gunboat", "Barge Gunboat", 1, S, "Armored gunboat", 16.0, 1400, 40, 0, 9, "Twin cannons", "Floating pillbox."),
			u("is_mortar_train", "Rolling Mortar Train", 2, L, "Rolling artillery", 9.0, 1800, 40, 0, 7, "Mortar battery", "Artillery on tracks."),
			u("is_hornet_gunship", "Hornet Flak Gunship", 2, A, "Armored gunship", 9.0, 1300, 35, 0, 20, "Flak cannons", "Armored, slow gunship."),
			u("is_ironside_monitor", "Ironside Monitor", 2, S, "Monitor", 30.0, 4200, 70, 0, 8, "Heavy turret", "Shore-bombardment monitor."),
			u("is_grinder_crawler", "Grinder Assault Crawler", 3, L, "Assault crawler", 9.0, 3600, 80, 0, 6, "Flame + saw", "Shreds walls."),
			u("is_anvil_bomber", "Anvil Heavy Bomber", 3, A, "Heavy bomber", 20.0, 3000, 50, 0, 24, "Bunker-busters", "Slow, armored bomber."),
			u("is_bulwark_battleship", "Bulwark Ironclad Battleship", 3, S, "Battleship", 70.0, 9500, 120, 0, 7, "Quad heavy turrets", "Armored battleship."),
			u("is_siege_crawler", "Automated Siege Crawler", 4, L, "Sub-experimental crawler", 28.0, 20000, 160, 0, 3.5, "Siege howitzers + flak", "Self-repairing tracked siege platform."),
			u("is_foundry_airship", "Foundry Airship", 4, A, "Flying factory", 48.0, 14000, 100, 0, 9, "Flak + drone bays", "Builds Locust swarms in flight."),
			u("is_dredger_sub", "Dredger Submarine Factory", 4, S, "Submarine factory", 85.0, 18000, 110, 0, 7, "Torpedoes", "Mines seabed deposits and builds subs."),
			u("is_world_foundry", "World-Foundry Behemoth", 5, L, "Mountain-scale mobile factory/dreadnought", 95.0, 120000, 320, 0, 2, "Mass drivers + flak + assembly bays", "Crawling industrial city that builds units on the move."),
			u("is_smog_titan", "Smog-Titan Sky-Barge", 5, A, "Armored sky-barge", 130.0, 70000, 220, 0, 5, "Flak walls + bomb bays", "Smoke-belching flying fortress."),
			u("is_megaforge_platform", "Megaforge Sea Platform", 5, S, "Mobile sea factory", 230.0, 130000, 260, 0, 4, "Coastal guns + shipyard", "Floating factory-city."),
		],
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
