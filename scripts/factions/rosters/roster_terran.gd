class_name RosterTerran
extends RosterBase
## Terran Vanguard: complete Tier 1-5 roster for Barracks / Vehicle Factory / Airfield / Shipyard / Logistics Depot.
## Data table (hand-editable): one `_u(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special)` per unit.
## Shield rules: only MOBILE_SHIELD units carry `shield_strength` / `shield_recharge`.


static func units() -> Array:
	return [
	# --- BAR T1 ---
		_u("tv_bar1_rifleman_battalion", "Rifleman Battalion", 1, L, BAR, UR.ASSAULT, 50, 5, 480, "Assault - assault rifles + AT rockets"),
		_u("tv_bar1_scout_patrol", "Scout Patrol", 1, L, BAR, UR.SCOUT_RECON, 25, 0, 190, "Scout - marksman recon, wide sight"),
		_u("tv_bar1_stinger_team_battalion", "Stinger Team Battalion", 1, L, BAR, UR.ANTI_AIR, 45, 5, 380, "Anti-air - shoulder-fired SAMs"),
		_u("tv_bar1_mortar_section", "Mortar Section", 1, L, BAR, UR.ARTILLERY, 55, 5, 340, "Artillery - 60 mm mortars"),
		_u("tv_bar1_combat_engineer_platoon", "Combat Engineer Platoon", 1, L, BAR, UR.ENGINEER, 45, 5, 380, "Engineer - repairs and builds fortifications"),
	# --- BAR T2 ---
		_u("tv_bar2_marine_assault_battalion", "Marine Assault Battalion", 2, L, BAR, UR.ASSAULT, 140, 40, 1300, "Assault - rifles + frag launchers"),
		_u("tv_bar2_javelin_missile_battalion", "Javelin Missile Battalion", 2, L, BAR, UR.MOBILE_MISSILE, 150, 45, 960, "Missile - man-portable guided missiles"),
		_u("tv_bar2_skyhook_aa_battalion", "Skyhook AA Battalion", 2, L, BAR, UR.ANTI_AIR, 130, 40, 1000, "Anti-air - quad-tube SAM teams"),
		_u("tv_bar2_marksman_overwatch_battalion", "Marksman Overwatch Battalion", 2, L, BAR, UR.SNIPER_RAIL, 130, 40, 640, "Sniper - anti-materiel rifles"),
		_u("tv_bar2_field_engineer_corps", "Field Engineer Corps", 2, L, BAR, UR.ENGINEER, 130, 40, 1000, "Engineer - fast repair, mine laying"),
		_u("tv_bar2_pathfinder_recon_battalion", "Pathfinder Recon Battalion", 2, L, BAR, UR.SCOUT_RECON, 70, 20, 510, "Scout - drone-assisted scouting"),
	# --- BAR T3 ---
		_u("tv_bar3_powered_armor_battalion", "Powered Armor Battalion", 3, L, BAR, UR.ASSAULT, 380, 170, 3600, "Assault - exo-armor + heavy rifles"),
		_u("tv_bar3_hellfire_rocket_battalion", "Hellfire Rocket Battalion", 3, L, BAR, UR.MOBILE_MISSILE, 420, 190, 2700, "Missile - backpack rocket pods"),
		_u("tv_bar3_tracker_aa_battalion", "Tracker AA Battalion", 3, L, BAR, UR.ANTI_AIR, 340, 150, 2900, "Anti-air - radar-guided AA missiles"),
		_u("tv_bar3_siege_mortar_battalion", "Siege Mortar Battalion", 3, L, BAR, UR.ARTILLERY, 420, 190, 2500, "Artillery - 120 mm heavy mortars"),
		_u("tv_bar3_combat_medic_engineer_corps", "Combat Medic-Engineer Corps", 3, L, BAR, UR.ENGINEER, 340, 150, 2900, "Engineer - field repair + heal aura"),
		_u("tv_bar3_shadow_commando_battalion", "Shadow Commando Battalion", 3, L, BAR, UR.STEALTH_EMP, 380, 170, 2150, "Stealth/EMP - cloaked raiders, EMP charges"),
	# --- BAR T4 ---
		_u("tv_bar4_heavy_exo_frame_battalion", "Heavy Exo-Frame Battalion", 4, L, BAR, UR.ASSAULT, 1000, 600, 11200, "Assault - autocannon exo-frames"),
		_u("tv_bar4_rail_marksman_battalion", "Rail Marksman Battalion", 4, L, BAR, UR.SNIPER_RAIL, 900, 540, 5600, "Sniper - man-portable rail rifles"),
		_u("tv_bar4_skybreaker_aa_battalion", "Skybreaker AA Battalion", 4, L, BAR, UR.ANTI_AIR, 900, 540, 8950, "Anti-air - burst AA missiles"),
		_u("tv_bar4_mortar_walker_battalion", "Mortar Walker Battalion", 4, L, BAR, UR.ARTILLERY, 1100, 660, 7850, "Artillery - walker-mounted siege mortars"),
		_u("tv_bar4_fortress_engineer_battalion", "Fortress Engineer Battalion", 4, L, BAR, UR.ENGINEER, 900, 540, 8950, "Engineer - rapid wall + turret deploy"),
	# --- BAR T5 ---
		_u("tv_bar5_vanguard_juggernaut_exo_legion", "Vanguard Juggernaut Exo-Legion", 5, L, BAR, UR.EXPERIMENTAL, 14000, 9800, 120000, "Experimental - mountain-scale exo-suit host"),
		_u("tv_bar5_paladin_elite_battalion", "Paladin Elite Battalion", 5, L, BAR, UR.ASSAULT, 4000, 2800, 48000, "Assault - elite power-armor line"),
		_u("tv_bar5_orbital_spotter_battalion", "Orbital Spotter Battalion", 5, L, BAR, UR.SCOUT_RECON, 2000, 1400, 19200, "Scout - designates targets for artillery"),
		_u("tv_bar5_stormcaller_aa_legion", "Stormcaller AA Legion", 5, L, BAR, UR.ANTI_AIR, 3600, 2500, 38400, "Anti-air - saturation SAM barrage"),
		_u("tv_bar5_siege_engineer_legion", "Siege Engineer Legion", 5, L, BAR, UR.ENGINEER, 3600, 2500, 38400, "Engineer - instant fortification kits"),
	# --- VEH T1 ---
		_u("tv_veh1_warden_mbt", "Warden MBT", 1, L, VEH, UR.ASSAULT, 50, 5, 600, "Assault - 105 mm cannon"),
		_u("tv_veh1_ranger_scout_buggy", "Ranger Scout Buggy", 1, L, VEH, UR.SCOUT_RECON, 25, 0, 240, "Scout - fast recon, radar ping"),
		_u("tv_veh1_hawk_mobile_aa", "Hawk Mobile AA", 1, L, VEH, UR.ANTI_AIR, 45, 5, 480, "Anti-air - twin 25 mm AA"),
		_u("tv_veh1_hammer_mobile_artillery", "Hammer Mobile Artillery", 1, L, VEH, UR.ARTILLERY, 55, 5, 420, "Artillery - self-propelled 155 mm"),
		_u("tv_veh1_lancer_missile_truck", "Lancer Missile Truck", 1, L, VEH, UR.MOBILE_MISSILE, 55, 5, 450, "Missile - ATGM + rocket rack"),
		_u("tv_veh1_pioneer_construction_rig", "Pioneer Construction Rig", 1, L, VEH, UR.ENGINEER, 45, 5, 480, "Engineer - field builder, repairs"),
	# --- VEH T2 ---
		_u("tv_veh2_bulwark_heavy_tank", "Bulwark Heavy Tank", 2, L, VEH, UR.ASSAULT, 140, 40, 1600, "Assault - 120 mm smoothbore"),
		_u("tv_veh2_sentinel_mobile_shield", "Sentinel Mobile Shield", 2, L, VEH, UR.MOBILE_SHIELD, 200, 60, 1450, "Mobile shield - moderate shield bubble", {"shield_strength": 1600, "shield_recharge": 30, "shield_radius": 16}),
		_u("tv_veh2_phalanx_aa_tank", "Phalanx AA Tank", 2, L, VEH, UR.ANTI_AIR, 130, 40, 1300, "Anti-air - autocannon + SAM"),
		_u("tv_veh2_thunder_howitzer", "Thunder Howitzer", 2, L, VEH, UR.ARTILLERY, 150, 45, 1100, "Artillery - armored 155 mm howitzer"),
		_u("tv_veh2_harpoon_missile_launcher", "Harpoon Missile Launcher", 2, L, VEH, UR.MOBILE_MISSILE, 150, 45, 1200, "Missile - long-range tactical missiles"),
		_u("tv_veh2_otter_amphibious_apc", "Otter Amphibious APC", 2, AM, VEH, UR.AMPHIBIOUS, 150, 45, 1750, "Amphibious - swims, carries infantry"),
	# --- VEH T3 ---
		_u("tv_veh3_marauder_siege_tank", "Marauder Siege Tank", 3, L, VEH, UR.ASSAULT, 380, 170, 4500, "Assault - 150 mm siege cannon"),
		_u("tv_veh3_skysweeper_mobile_aa", "Skysweeper Mobile AA", 3, L, VEH, UR.ANTI_AIR, 340, 150, 3600, "Anti-air - radar AA + missile pods"),
		_u("tv_veh3_colossus_rocket_artillery", "Colossus Rocket Artillery", 3, L, VEH, UR.ARTILLERY, 420, 190, 3150, "Artillery - MLRS salvos"),
		_u("tv_veh3_hydra_missile_platform", "Hydra Missile Platform", 3, L, VEH, UR.MOBILE_MISSILE, 420, 190, 3400, "Missile - multi-tube cruise missiles"),
		_u("tv_veh3_mule_amphibious_assault", "Mule Amphibious Assault", 3, AM, VEH, UR.AMPHIBIOUS, 420, 190, 4950, "Amphibious - amphibious heavy gun carrier"),
		_u("tv_veh3_redoubt_command_engineer", "Redoubt Command Engineer", 3, L, VEH, UR.ENGINEER, 340, 150, 3600, "Engineer - fast fortification builder"),
	# --- VEH T4 ---
		_u("tv_veh4_goliath_assault_walker", "Goliath Assault Walker", 4, L, VEH, UR.ASSAULT, 1000, 600, 14000, "Assault - dual heavy autocannons"),
		_u("tv_veh4_bastion_shield_mobile", "Bastion Shield Mobile", 4, L, VEH, UR.MOBILE_SHIELD, 1400, 840, 12600, "Mobile shield - medium shield bubble", {"shield_strength": 11000, "shield_recharge": 176, "shield_radius": 32}),
		_u("tv_veh4_ravager_mobile_aa", "Ravager Mobile AA", 4, L, VEH, UR.ANTI_AIR, 900, 540, 11200, "Anti-air - heavy SAM battery"),
		_u("tv_veh4_titan_siege_gun", "Titan Siege Gun", 4, L, VEH, UR.ARTILLERY, 1100, 660, 9800, "Artillery - rail-assisted howitzer"),
		_u("tv_veh4_cyclone_mlrs_platform", "Cyclone MLRS Platform", 4, L, VEH, UR.MOBILE_MISSILE, 1100, 660, 10500, "Missile - ballistic missile salvos"),
		_u("tv_veh4_sapper_super_engineer", "Sapper Super-Engineer", 4, L, VEH, UR.ENGINEER, 900, 540, 11200, "Engineer - mobile factory-grade builder"),
		_u("tv_veh4_kraken_amphibious_walker", "Kraken Amphibious Walker", 4, AM, VEH, UR.AMPHIBIOUS, 1100, 660, 15400, "Amphibious - swimming heavy assault walker"),
	# --- VEH T5 ---
		_u("tv_bastion_dreadnought", "Bastion Dreadnought", 5, L, VEH, UR.EXPERIMENTAL, 14000, 9800, 150000, "Experimental - mountain-scale ballistic dreadnought"),
		_u("tv_veh5_warlord_super_heavy_tank", "Warlord Super-Heavy Tank", 5, L, VEH, UR.ASSAULT, 4000, 2800, 60000, "Assault - triple heavy cannons"),
		_u("tv_veh5_siege_titan_artillery", "Siege Titan Artillery", 5, L, VEH, UR.ARTILLERY, 4400, 3100, 42000, "Artillery - orbital-range mass cannon"),
		_u("tv_veh5_skyfall_aa_fortress", "Skyfall AA Fortress", 5, L, VEH, UR.ANTI_AIR, 3600, 2500, 48000, "Anti-air - layered SAM + flak walls"),
		_u("tv_veh5_hellstorm_missile_carrier", "Hellstorm Missile Carrier", 5, L, VEH, UR.MOBILE_MISSILE, 4400, 3100, 45000, "Missile - strategic missile barrage"),
		_u("tv_veh5_forge_engineer_crawler", "Forge Engineer Crawler", 5, L, VEH, UR.ENGINEER, 3600, 2500, 48000, "Engineer - builds T3 structures in the field"),
	# --- AIR T1 ---
		_u("tv_air1_sparrow_vtol_scout", "Sparrow VTOL Scout", 1, A, AIR, UR.SCOUT_RECON, 30, 5, 140, "Scout - fast recon, wide radar"),
		_u("tv_air1_falcon_interceptor", "Falcon Interceptor", 1, A, AIR, UR.INTERCEPTOR, 50, 5, 200, "Interceptor - air-to-air missiles"),
		_u("tv_air1_wasp_gunship", "Wasp Gunship", 1, A, AIR, UR.GUNSHIP, 60, 5, 360, "Gunship - chin gun + rockets"),
		_u("tv_air1_hornet_light_bomber", "Hornet Light Bomber", 1, A, AIR, UR.BOMBER, 65, 5, 400, "Bomber - light bomb load"),
		_u("tv_air1_skiff_transport", "Skiff Transport", 1, A, AIR, UR.TRANSPORT, 45, 5, 430, "Transport - carries a battalion"),
	# --- AIR T2 ---
		_u("tv_air2_kestrel_fighter", "Kestrel Fighter", 2, A, AIR, UR.INTERCEPTOR, 140, 40, 530, "Interceptor - dogfighter"),
		_u("tv_air2_cobra_gunship", "Cobra Gunship", 2, A, AIR, UR.GUNSHIP, 170, 50, 960, "Gunship - rocket pods"),
		_u("tv_air2_lancer_strike_bomber", "Lancer Strike Bomber", 2, A, AIR, UR.BOMBER, 180, 55, 1050, "Bomber - precision bombs"),
		_u("tv_air2_raven_recon_drone", "Raven Recon Drone", 2, A, AIR, UR.SCOUT_RECON, 75, 20, 380, "Scout - long-range recon drone"),
		_u("tv_air2_mule_vtol_transport", "Mule VTOL Transport", 2, A, AIR, UR.TRANSPORT, 120, 35, 1150, "Transport - carries vehicles"),
		_u("tv_air2_skyguard_aa_flyer", "Skyguard AA Flyer", 2, A, AIR, UR.ANTI_AIR, 140, 40, 770, "Anti-air - AA missiles vs. aircraft"),
	# --- AIR T3 ---
		_u("tv_air3_harrier_air_superiority_fighter", "Harrier Air-Superiority Fighter", 3, A, AIR, UR.INTERCEPTOR, 380, 170, 1500, "Interceptor - BVR missiles"),
		_u("tv_air3_warhawk_gunship", "Warhawk Gunship", 3, A, AIR, UR.GUNSHIP, 460, 210, 2700, "Gunship - heavy cannons + rockets"),
		_u("tv_air3_thunderbolt_bomber", "Thunderbolt Bomber", 3, A, AIR, UR.BOMBER, 500, 220, 2950, "Bomber - carpet bombs"),
		_u("tv_air3_condor_heavy_transport", "Condor Heavy Transport", 3, A, AIR, UR.TRANSPORT, 330, 150, 3250, "Transport - carries heavy vehicles"),
		_u("tv_air3_specter_ew_drone", "Specter EW Drone", 3, A, AIR, UR.STEALTH_EMP, 420, 190, 1600, "Stealth/EMP - jams radar, EMP burst"),
		_u("tv_air3_dropship_repair_wing", "Dropship Repair Wing", 3, A, AIR, UR.ENGINEER, 380, 170, 2150, "Engineer - repairs units in the field"),
	# --- AIR T4 ---
		_u("tv_air4_eagle_interceptor_wing", "Eagle Interceptor Wing", 4, A, AIR, UR.INTERCEPTOR, 990, 590, 4600, "Interceptor - squadron air-to-air missiles"),
		_u("tv_air4_reaper_gunship", "Reaper Gunship", 4, A, AIR, UR.GUNSHIP, 1200, 720, 8400, "Gunship - heavy cannon + missile pods"),
		_u("tv_air4_hammerhead_heavy_bomber", "Hammerhead Heavy Bomber", 4, A, AIR, UR.BOMBER, 1300, 780, 9250, "Bomber - bunker-buster bombs"),
		_u("tv_air4_atlas_heavy_lifter", "Atlas Heavy Lifter", 4, A, AIR, UR.TRANSPORT, 880, 530, 10100, "Transport - lifts sub-experimentals"),
		_u("tv_air4_watcher_awacs", "Watcher AWACS", 4, A, AIR, UR.SCOUT_RECON, 550, 330, 3350, "Scout - map-wide radar"),
	# --- AIR T5 ---
		_u("tv_aegis_sky_fortress", "Aegis Sky-Fortress", 5, A, AIR, UR.EXPERIMENTAL, 15400, 10800, 90000, "Experimental - flying fortress with AA + bombs"),
		_u("tv_air5_valkyrie_escort_fighter", "Valkyrie Escort Fighter", 5, A, AIR, UR.INTERCEPTOR, 3950, 2750, 19800, "Interceptor - elite air-to-air escort"),
		_u("tv_air5_armageddon_strategic_bomber", "Armageddon Strategic Bomber", 5, A, AIR, UR.BOMBER, 5300, 3700, 39600, "Bomber - planetary-range heavy bombs"),
		_u("tv_air5_ironwing_gunship_carrier", "Ironwing Gunship Carrier", 5, A, AIR, UR.GUNSHIP, 4850, 3400, 36000, "Gunship - gunship carrier"),
		_u("tv_air5_leviathan_troop_lifter", "Leviathan Troop Lifter", 5, A, AIR, UR.TRANSPORT, 3500, 2450, 43200, "Transport - lifts whole battalions"),
	# --- YRD T1 ---
		_u("tv_yrd1_picket_corvette", "Picket Corvette", 1, S, YRD, UR.ASSAULT, 80, 10, 1300, "Assault - twin 40 mm"),
		_u("tv_yrd1_depthwatch_patrol_boat", "Depthwatch Patrol Boat", 1, S, YRD, UR.ANTI_SUB, 80, 10, 1200, "Anti-sub - depth charges"),
		_u("tv_yrd1_seahawk_hovercraft", "Seahawk Hovercraft", 1, AM, YRD, UR.AMPHIBIOUS, 90, 10, 1450, "Amphibious - hovers across land and sea"),
		_u("tv_yrd1_skiff_missile_boat", "Skiff Missile Boat", 1, S, YRD, UR.MOBILE_MISSILE, 90, 10, 990, "Missile - anti-ship missiles"),
		_u("tv_yrd1_gull_scout_cutter", "Gull Scout Cutter", 1, S, YRD, UR.SCOUT_RECON, 40, 5, 530, "Scout - coastal recon"),
	# --- YRD T2 ---
		_u("tv_yrd2_warden_frigate", "Warden Frigate", 2, S, YRD, UR.ASSAULT, 220, 65, 3500, "Assault - dual-purpose guns"),
		_u("tv_yrd2_trident_sub_hunter", "Trident Sub-Hunter", 2, S, YRD, UR.ANTI_SUB, 220, 65, 3150, "Anti-sub - torpedoes + sonar"),
		_u("tv_yrd2_longshot_missile_destroyer", "Longshot Missile Destroyer", 2, S, YRD, UR.MOBILE_MISSILE, 250, 75, 2650, "Missile - long-range missile cells"),
		_u("tv_yrd2_skyshield_escort", "Skyshield Escort", 2, S, YRD, UR.ANTI_AIR, 200, 60, 2800, "Anti-air - naval SAM + flak"),
		_u("tv_yrd2_marlin_landing_hovercraft", "Marlin Landing Hovercraft", 2, AM, YRD, UR.AMPHIBIOUS, 250, 75, 3850, "Amphibious - assault landing craft"),
		_u("tv_yrd2_bombard_gunboat", "Bombard Gunboat", 2, S, YRD, UR.ARTILLERY, 250, 75, 2450, "Artillery - shore bombardment"),
	# --- YRD T3 ---
		_u("tv_yrd3_sentinel_cruiser", "Sentinel Cruiser", 3, S, YRD, UR.ASSAULT, 610, 270, 9900, "Assault - heavy naval guns"),
		_u("tv_yrd3_aegis_shield_cruiser", "Aegis Shield Cruiser", 3, S, YRD, UR.MOBILE_SHIELD, 850, 380, 8900, "Mobile shield - fleet shield bubble", {"shield_strength": 4400, "shield_recharge": 77, "shield_radius": 22}),
		_u("tv_yrd3_hammerhead_missile_cruiser", "Hammerhead Missile Cruiser", 3, S, YRD, UR.MOBILE_MISSILE, 670, 300, 7400, "Missile - VLS missile cells"),
		_u("tv_yrd3_bombardier_artillery_ship", "Bombardier Artillery Ship", 3, S, YRD, UR.ARTILLERY, 670, 300, 6950, "Artillery - long-range shore bombardment"),
		_u("tv_yrd3_seawall_aa_cruiser", "Seawall AA Cruiser", 3, S, YRD, UR.ANTI_AIR, 550, 250, 7900, "Anti-air - area air defense"),
		_u("tv_yrd3_leviathan_landing_ship", "Leviathan Landing Ship", 3, S, YRD, UR.TRANSPORT, 490, 220, 11900, "Transport - carries a vehicle company"),
		_u("tv_yrd3_silent_hunter_submarine", "Silent Hunter Submarine", 3, S, YRD, UR.ANTI_SUB, 610, 270, 8900, "Anti-sub - stealth torpedoes"),
	# --- YRD T4 ---
		_u("tv_yrd4_dominion_battlecruiser", "Dominion Battlecruiser", 4, S, YRD, UR.ASSAULT, 1600, 960, 30800, "Assault - triple heavy turrets"),
		_u("tv_yrd4_typhoon_aa_cruiser", "Typhoon AA Cruiser", 4, S, YRD, UR.ANTI_AIR, 1450, 870, 24650, "Anti-air - layered naval AA"),
		_u("tv_yrd4_trident_missile_submarine", "Trident Missile Submarine", 4, S, YRD, UR.MOBILE_MISSILE, 1750, 1050, 23100, "Missile - submerged missile launch"),
		_u("tv_yrd4_siege_monitor", "Siege Monitor", 4, S, YRD, UR.ARTILLERY, 1750, 1050, 21550, "Artillery - super-heavy bombard guns"),
		_u("tv_yrd4_hunter_killer_submarine", "Hunter-Killer Submarine", 4, S, YRD, UR.ANTI_SUB, 1600, 960, 27700, "Anti-sub - deep torpedoes"),
	# --- YRD T5 ---
		_u("tv_citadel_super_carrier", "Citadel Super-Carrier", 5, S, YRD, UR.EXPERIMENTAL, 22400, 15700, 330000, "Experimental - mountain-scale carrier"),
		_u("tv_yrd5_bulwark_battleship", "Bulwark Battleship", 5, S, YRD, UR.ASSAULT, 6400, 4500, 132000, "Assault - nine heavy guns"),
		_u("tv_yrd5_armada_command_cruiser", "Armada Command Cruiser", 5, S, YRD, UR.ANTI_AIR, 5750, 4000, 105600, "Anti-air - fleet-wide AA umbrella"),
		_u("tv_yrd5_fleet_support_ship", "Fleet Support Ship", 5, S, YRD, UR.ENGINEER, 5750, 4000, 105600, "Engineer - repairs and resupplies fleets"),
		_u("tv_yrd5_tidal_wave_missile_barge", "Tidal Wave Missile Barge", 5, S, YRD, UR.MOBILE_MISSILE, 7050, 4950, 99000, "Missile - strategic missile salvos"),
		_u("tv_yrd5_deepwatch_sub_killer_flagship", "Deepwatch Sub-Killer Flagship", 5, S, YRD, UR.ANTI_SUB, 6400, 4500, 118800, "Anti-sub - anti-submarine flagship"),
	# --- DEP T1 ---
		_u("tv_haul_truck", "Haul Truck", 1, L, DEP, UR.LOGISTICS_CARRIER, 20, 0, 430, "Logistics - 3 metal per trip", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 3}),
	# --- DEP T2 ---
		_u("tv_dep2_heavy_hauler", "Heavy Hauler", 2, L, DEP, UR.LOGISTICS_CARRIER, 50, 15, 1150, "Logistics - 6 metal per trip", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 6}),
	# --- DEP T3 ---
		_u("tv_dep3_convoy_rig", "Convoy Rig", 3, L, DEP, UR.LOGISTICS_CARRIER, 140, 65, 3250, "Logistics - 12 metal per trip", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 12}),
	# --- DEP T4 ---
		_u("tv_dep4_mega_hauler", "Mega Hauler", 4, L, DEP, UR.LOGISTICS_CARRIER, 360, 220, 10100, "Logistics - 24 metal per trip", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 24}),
	# --- DEP T5 ---
		_u("tv_dep5_planet_crawler_convoy", "Planet-Crawler Convoy", 5, L, DEP, UR.LOGISTICS_CARRIER, 1450, 1000, 43200, "Logistics - 48 metal per trip", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 48}),
	# --- DEP: dedicated METAL SUPPLY carriers (raw ore + refined metal only) ---
		_u("tv_dep1_metal_supply_truck", "Metal Supply Truck", 1, L, DEP, UR.LOGISTICS_CARRIER, 25, 0, 460, "Metal supply - ore + refined metal only, paves roads", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 4, "logistics_specialty": "metal_supply"}),
		_u("tv_dep3_ore_freighter_rig", "Ore Freighter Rig", 3, L, DEP, UR.LOGISTICS_CARRIER, 150, 50, 3400, "Metal supply - heavy ore + refined metal convoy", {"carrier_mode": LM.TRUCK_ROUTE, "carrier_capacity": 14, "logistics_specialty": "metal_supply"}),
	]
