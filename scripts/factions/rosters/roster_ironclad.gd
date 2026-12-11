class_name RosterIronclad
extends RosterBase
## Ironclad Syndicate: complete Tier 1-5 roster for Barracks / Vehicle Factory / Airfield / Shipyard / Logistics Depot.
## Data table (hand-editable): one `_u(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special)` per unit.
## Shield rules: only MOBILE_SHIELD units carry `shield_strength` / `shield_recharge`.


static func units() -> Array:
	return [
	# --- BAR T1 ---
		_u("is_bar1_automaton_battalion", "Automaton Battalion", 1, L, BAR, UR.ASSAULT, 50, 5, 600, "Assault - riveted autorifles"),
		_u("is_bar1_scrap_flak_gunners", "Scrap Flak Gunners", 1, L, BAR, UR.FLAK, 45, 5, 510, "Flak - flak guns"),
		_u("is_bar1_sapper_drone_swarm", "Sapper Drone Swarm", 1, L, BAR, UR.ENGINEER, 45, 5, 480, "Engineer - repair + demolition drones"),
		_u("is_bar1_rivet_mortar_crew", "Rivet Mortar Crew", 1, L, BAR, UR.ARTILLERY, 55, 5, 420, "Artillery - crude mortars"),
		_u("is_bar1_locust_rocket_squad", "Locust Rocket Squad", 1, L, BAR, UR.MOBILE_MISSILE, 55, 5, 450, "Missile - rocket racks"),
	# --- BAR T2 ---
		_u("is_bar2_riveted_automaton_battalion", "Riveted Automaton Battalion", 2, L, BAR, UR.ASSAULT, 140, 40, 1600, "Assault - heavy autocannons"),
		_u("is_bar2_flak_automaton_battalion", "Flak Automaton Battalion", 2, L, BAR, UR.FLAK, 130, 40, 1350, "Flak - flak batteries"),
		_u("is_bar2_siege_mortar_automatons", "Siege Mortar Automatons", 2, L, BAR, UR.ARTILLERY, 150, 45, 1100, "Artillery - siege mortars"),
		_u("is_bar2_foundry_engineer_automatons", "Foundry Engineer Automatons", 2, L, BAR, UR.ENGINEER, 130, 40, 1300, "Engineer - assembly repair"),
		_u("is_bar2_tin_scout_automatons", "Tin-Scout Automatons", 2, L, BAR, UR.SCOUT_RECON, 70, 20, 640, "Scout - cheap scouts"),
	# --- BAR T3 ---
		_u("is_bar3_ironhide_automaton_battalion", "Ironhide Automaton Battalion", 3, L, BAR, UR.ASSAULT, 380, 170, 4500, "Assault - ironhide armor"),
		_u("is_bar3_barrage_flak_battalion", "Barrage Flak Battalion", 3, L, BAR, UR.FLAK, 340, 150, 3800, "Flak - barrage flak"),
		_u("is_bar3_heavy_mortar_automatons", "Heavy Mortar Automatons", 3, L, BAR, UR.ARTILLERY, 420, 190, 3150, "Artillery - heavy mortars"),
		_u("is_bar3_rocket_automaton_battalion", "Rocket Automaton Battalion", 3, L, BAR, UR.MOBILE_MISSILE, 420, 190, 3400, "Missile - rocket automatons"),
		_u("is_bar3_rail_layer_engineer_battalion", "Rail-Layer Engineer Battalion", 3, L, BAR, UR.ENGINEER, 340, 150, 3600, "Engineer - lays rail + builds"),
		_u("is_bar3_shock_automaton_battalion", "Shock Automaton Battalion", 3, L, BAR, UR.STEALTH_EMP, 380, 170, 2700, "Stealth/EMP - EMP shock troops"),
	# --- BAR T4 ---
		_u("is_bar4_siege_automaton_legion", "Siege Automaton Legion", 4, L, BAR, UR.ASSAULT, 1000, 600, 14000, "Assault - siege autocannons"),
		_u("is_bar4_anvil_flak_legion", "Anvil Flak Legion", 4, L, BAR, UR.FLAK, 900, 540, 11900, "Flak - anvil flak"),
		_u("is_bar4_colossus_mortar_legion", "Colossus Mortar Legion", 4, L, BAR, UR.ARTILLERY, 1100, 660, 9800, "Artillery - colossal mortars"),
		_u("is_bar4_bulwark_engineer_legion", "Bulwark Engineer Legion", 4, L, BAR, UR.ENGINEER, 900, 540, 11200, "Engineer - bulwark builders"),
		_u("is_bar4_hammer_rocket_legion", "Hammer Rocket Legion", 4, L, BAR, UR.MOBILE_MISSILE, 1100, 660, 10500, "Missile - hammer rockets"),
	# --- BAR T5 ---
		_u("is_bar5_iron_legion_mega_automaton", "Iron Legion Mega-Automaton", 5, L, BAR, UR.EXPERIMENTAL, 14000, 9800, 150000, "Experimental - mountain-scale automaton host"),
		_u("is_bar5_crusher_automaton_corps", "Crusher Automaton Corps", 5, L, BAR, UR.ASSAULT, 4000, 2800, 60000, "Assault - crushing assault"),
		_u("is_bar5_skyshredder_flak_corps", "Skyshredder Flak Corps", 5, L, BAR, UR.FLAK, 3600, 2500, 51000, "Flak - flak corps"),
		_u("is_bar5_behemoth_mortar_corps", "Behemoth Mortar Corps", 5, L, BAR, UR.ARTILLERY, 4400, 3100, 42000, "Artillery - behemoth mortars"),
		_u("is_bar5_foundry_master_engineer_corps", "Foundry-Master Engineer Corps", 5, L, BAR, UR.ENGINEER, 3600, 2500, 48000, "Engineer - master builders"),
	# --- VEH T1 ---
		_u("is_veh1_bruiser_assault_tank", "Bruiser Assault Tank", 1, L, VEH, UR.ASSAULT, 50, 5, 750, "Assault - heavy cannon"),
		_u("is_veh1_smokestack_flak_truck", "Smokestack Flak Truck", 1, L, VEH, UR.FLAK, 45, 5, 640, "Flak - flak truck"),
		_u("is_veh1_rivet_light_howitzer", "Rivet Light Howitzer", 1, L, VEH, UR.ARTILLERY, 55, 5, 520, "Artillery - light howitzer"),
		_u("is_veh1_crawler_scout", "Crawler Scout", 1, L, VEH, UR.SCOUT_RECON, 25, 0, 300, "Scout - slow scout crawler"),
		_u("is_veh1_scrapper_repair_crawler", "Scrapper Repair Crawler", 1, L, VEH, UR.ENGINEER, 45, 5, 600, "Engineer - repair crawler"),
		_u("is_veh1_locust_rocket_rack", "Locust Rocket Rack", 1, L, VEH, UR.MOBILE_MISSILE, 55, 5, 560, "Missile - rocket rack"),
	# --- VEH T2 ---
		_u("is_veh2_heavy_bruiser", "Heavy Bruiser", 2, L, VEH, UR.ASSAULT, 140, 40, 2000, "Assault - armored cannon"),
		_u("is_veh2_flak_bruiser", "Flak Bruiser", 2, L, VEH, UR.FLAK, 130, 40, 1700, "Flak - armored flak"),
		_u("is_veh2_siege_howitzer", "Siege Howitzer", 2, L, VEH, UR.ARTILLERY, 150, 45, 1400, "Artillery - siege howitzer"),
		_u("is_veh2_rocket_crawler", "Rocket Crawler", 2, L, VEH, UR.MOBILE_MISSILE, 150, 45, 1500, "Missile - rocket crawler"),
		_u("is_veh2_assembly_crawler", "Assembly Crawler", 2, L, VEH, UR.ENGINEER, 130, 40, 1600, "Engineer - mobile assembly"),
	# --- VEH T3 ---
		_u("is_veh3_ironclad_siege_tank", "Ironclad Siege Tank", 3, L, VEH, UR.ASSAULT, 380, 170, 5600, "Assault - siege cannon"),
		_u("is_veh3_bunker_shield_crawler", "Bunker-Shield Crawler", 3, L, VEH, UR.MOBILE_SHIELD, 530, 240, 5050, "Mobile shield - armored bunker shield, works on the move", {"shield_strength": 4800, "shield_recharge": 84, "shield_radius": 22}),
		_u("is_veh3_heavy_flak_crawler", "Heavy Flak Crawler", 3, L, VEH, UR.FLAK, 340, 150, 4800, "Flak - heavy flak"),
		_u("is_veh3_barrage_howitzer", "Barrage Howitzer", 3, L, VEH, UR.ARTILLERY, 420, 190, 3950, "Artillery - barrage howitzer"),
		_u("is_veh3_hellrain_rocket_crawler", "Hellrain Rocket Crawler", 3, L, VEH, UR.MOBILE_MISSILE, 420, 190, 4200, "Missile - hellrain rockets"),
		_u("is_veh3_rail_layer_crawler", "Rail-Layer Crawler", 3, L, VEH, UR.ENGINEER, 340, 150, 4500, "Engineer - lays rail tracks"),
	# --- VEH T4 ---
		_u("is_veh4_mauler_heavy_tank", "Mauler Heavy Tank", 4, L, VEH, UR.ASSAULT, 1000, 600, 17500, "Assault - heavy cannons"),
		_u("is_veh4_hammer_flak_crawler", "Hammer Flak Crawler", 4, L, VEH, UR.FLAK, 900, 540, 14900, "Flak - hammer flak"),
		_u("is_veh4_colossus_howitzer", "Colossus Howitzer", 4, L, VEH, UR.ARTILLERY, 1100, 660, 12250, "Artillery - colossus howitzer"),
		_u("is_veh4_cataclysm_rocket_crawler", "Cataclysm Rocket Crawler", 4, L, VEH, UR.MOBILE_MISSILE, 1100, 660, 13100, "Missile - cataclysm rockets"),
		_u("is_veh4_autoforge_engineer_crawler", "Autoforge Engineer Crawler", 4, L, VEH, UR.ENGINEER, 900, 540, 14000, "Engineer - autoforge builder"),
		_u("is_siege_crawler", "Automated Siege Crawler", 4, L, VEH, UR.EXPERIMENTAL, 3500, 2100, 43750, "Experimental - sub-experimental siege platform"),
	# --- VEH T5 ---
		_u("is_world_foundry", "World-Foundry Behemoth", 5, L, VEH, UR.EXPERIMENTAL, 14000, 9800, 187500, "Experimental - mountain-scale mobile factory"),
		_u("is_veh5_siege_bastion_crawler", "Siege Bastion Crawler", 5, L, VEH, UR.MOBILE_SHIELD, 5600, 3900, 67500, "Mobile shield - siege bastion shield - ONLY while stationary", {"shield_strength": 35000, "shield_recharge": 490, "shield_radius": 56, "shield_stationary_only": true}),
		_u("is_veh5_juggernaut_super_heavy_tank", "Juggernaut Super-Heavy Tank", 5, L, VEH, UR.ASSAULT, 4000, 2800, 75000, "Assault - juggernaut cannons"),
		_u("is_veh5_annihilator_siege_gun", "Annihilator Siege Gun", 5, L, VEH, UR.ARTILLERY, 4400, 3100, 52500, "Artillery - annihilator siege gun"),
		_u("is_veh5_skybreaker_flak_fortress", "Skybreaker Flak Fortress", 5, L, VEH, UR.FLAK, 3600, 2500, 63750, "Flak - flak fortress"),
		_u("is_veh5_doomrain_rocket_fortress", "Doomrain Rocket Fortress", 5, L, VEH, UR.MOBILE_MISSILE, 4400, 3100, 56250, "Missile - doomrain rocket fortress"),
	# --- AIR T1 ---
		_u("is_locust_swarm", "Locust Drone Swarm", 1, A, AIR, UR.GUNSHIP, 60, 5, 450, "Gunship - swarm drones"),
		_u("is_air1_scrap_scout_drone", "Scrap Scout Drone", 1, A, AIR, UR.SCOUT_RECON, 30, 5, 180, "Scout - cheap scout"),
		_u("is_air1_rivet_dive_bomber", "Rivet Dive-Bomber", 1, A, AIR, UR.BOMBER, 65, 5, 500, "Bomber - dive bomb"),
		_u("is_air1_cargo_hauler_drone", "Cargo Hauler Drone", 1, A, AIR, UR.TRANSPORT, 45, 5, 540, "Transport - hauler"),
		_u("is_air1_smokestack_flak_blimp", "Smokestack Flak Blimp", 1, A, AIR, UR.FLAK, 50, 5, 380, "Flak - blimp flak"),
	# --- AIR T2 ---
		_u("is_air2_locust_gunship_swarm", "Locust Gunship Swarm", 2, A, AIR, UR.GUNSHIP, 170, 50, 1200, "Gunship - gunship swarm"),
		_u("is_air2_anvil_bomber", "Anvil Bomber", 2, A, AIR, UR.BOMBER, 180, 55, 1300, "Bomber - bomber"),
		_u("is_air2_flak_zeppelin", "Flak Zeppelin", 2, A, AIR, UR.FLAK, 140, 40, 1000, "Flak - zeppelin flak"),
		_u("is_air2_spotter_drone", "Spotter Drone", 2, A, AIR, UR.SCOUT_RECON, 75, 20, 480, "Scout - spotter"),
		_u("is_air2_hauler_gunship_lifter", "Hauler Gunship Lifter", 2, A, AIR, UR.TRANSPORT, 120, 35, 1450, "Transport - lifter"),
	# --- AIR T3 ---
		_u("is_anvil_bomber", "Anvil Heavy Bomber", 3, A, AIR, UR.BOMBER, 500, 220, 3700, "Bomber - bunker busters"),
		_u("is_air3_hornet_drone_interceptor", "Hornet Drone Interceptor", 3, A, AIR, UR.INTERCEPTOR, 380, 170, 1850, "Interceptor - drone interceptors"),
		_u("is_air3_aerial_flak_barge", "Aerial Flak Barge", 3, A, AIR, UR.FLAK, 380, 170, 2850, "Flak - flying flak barge"),
		_u("is_air3_pitch_gunship", "Pitch Gunship", 3, A, AIR, UR.GUNSHIP, 460, 210, 3400, "Gunship - pitch gunship"),
		_u("is_air3_rivet_hauler", "Rivet Hauler", 3, A, AIR, UR.TRANSPORT, 330, 150, 4050, "Transport - heavy hauler"),
	# --- AIR T4 ---
		_u("is_foundry_airship", "Foundry Airship", 4, A, AIR, UR.EXPERIMENTAL, 3850, 2300, 26250, "Experimental - flying factory"),
		_u("is_air4_carpet_bomber", "Carpet Bomber", 4, A, AIR, UR.BOMBER, 1300, 780, 11550, "Bomber - carpet bombs"),
		_u("is_air4_flak_dirigible", "Flak Dirigible", 4, A, AIR, UR.FLAK, 990, 590, 8900, "Flak - dirigible flak"),
		_u("is_air4_locust_mothership", "Locust Mothership", 4, A, AIR, UR.GUNSHIP, 1200, 720, 10500, "Gunship - locust carrier"),
		_u("is_air4_iron_lifter", "Iron Lifter", 4, A, AIR, UR.TRANSPORT, 880, 530, 12600, "Transport - iron lifter"),
	# --- AIR T5 ---
		_u("is_smog_titan", "Smog-Titan Sky-Barge", 5, A, AIR, UR.EXPERIMENTAL, 15400, 10800, 112500, "Experimental - mountain-scale flying fortress"),
		_u("is_air5_doomfall_carpet_fortress", "Doomfall Carpet Fortress", 5, A, AIR, UR.BOMBER, 5300, 3700, 49500, "Bomber - carpet fortress"),
		_u("is_air5_skybarge_flak_platform", "Skybarge Flak Platform", 5, A, AIR, UR.FLAK, 3950, 2750, 38250, "Flak - flak platform"),
		_u("is_air5_locust_hive_carrier", "Locust Hive Carrier", 5, A, AIR, UR.GUNSHIP, 4850, 3400, 45000, "Gunship - hive carrier"),
		_u("is_air5_iron_hauler_airlift", "Iron Hauler Airlift", 5, A, AIR, UR.TRANSPORT, 3500, 2450, 54000, "Transport - airlift"),
	# --- YRD T1 ---
		_u("is_yrd1_gunboat", "Gunboat", 1, S, YRD, UR.ASSAULT, 80, 10, 1650, "Assault - deck guns"),
		_u("is_yrd1_depth_charge_tug", "Depth Charge Tug", 1, S, YRD, UR.ANTI_SUB, 80, 10, 1500, "Anti-sub - depth charges"),
		_u("is_yrd1_flak_barge", "Flak Barge", 1, S, YRD, UR.FLAK, 70, 5, 1400, "Flak - flak barge"),
		_u("is_yrd1_rivet_mortar_boat", "Rivet Mortar Boat", 1, S, YRD, UR.ARTILLERY, 90, 10, 1150, "Artillery - mortar boat"),
		_u("is_yrd1_scout_tug", "Scout Tug", 1, S, YRD, UR.SCOUT_RECON, 40, 5, 660, "Scout - scout"),
	# --- YRD T2 ---
		_u("is_yrd2_ironclad_monitor", "Ironclad Monitor", 2, S, YRD, UR.ASSAULT, 220, 65, 4400, "Assault - monitor guns"),
		_u("is_yrd2_flak_monitor", "Flak Monitor", 2, S, YRD, UR.FLAK, 200, 60, 3750, "Flak - flak monitor"),
		_u("is_yrd2_siege_mortar_barge", "Siege Mortar Barge", 2, S, YRD, UR.ARTILLERY, 250, 75, 3100, "Artillery - mortar barge"),
		_u("is_yrd2_sub_chaser", "Sub Chaser", 2, S, YRD, UR.ANTI_SUB, 220, 65, 3950, "Anti-sub - sub chaser"),
		_u("is_yrd2_rocket_barge", "Rocket Barge", 2, S, YRD, UR.MOBILE_MISSILE, 250, 75, 3300, "Missile - rocket barge"),
		_u("is_yrd2_dock_tender", "Dock Tender", 2, S, YRD, UR.ENGINEER, 200, 60, 3500, "Engineer - tender"),
	# --- YRD T3 ---
		_u("is_bulwark_battleship", "Bulwark Ironclad Battleship", 3, S, YRD, UR.ASSAULT, 610, 270, 12400, "Assault - quad heavy turrets"),
		_u("is_yrd3_flak_battleship", "Flak Battleship", 3, S, YRD, UR.FLAK, 550, 250, 10500, "Flak - flak battleship"),
		_u("is_yrd3_siege_bombard_ship", "Siege Bombard Ship", 3, S, YRD, UR.ARTILLERY, 670, 300, 8650, "Artillery - bombard"),
		_u("is_yrd3_hellrain_rocket_ship", "Hellrain Rocket Ship", 3, S, YRD, UR.MOBILE_MISSILE, 670, 300, 9300, "Missile - rocket ship"),
		_u("is_yrd3_dredger_hunter_sub", "Dredger Hunter Sub", 3, S, YRD, UR.ANTI_SUB, 610, 270, 11150, "Anti-sub - hunter sub"),
		_u("is_yrd3_landing_barge", "Landing Barge", 3, S, YRD, UR.TRANSPORT, 490, 220, 14850, "Transport - landing barge"),
	# --- YRD T4 ---
		_u("is_dredger_sub", "Dredger Submarine Factory", 4, S, YRD, UR.EXPERIMENTAL, 5600, 3350, 96250, "Experimental - submarine factory"),
		_u("is_yrd4_ironclad_dreadnought", "Ironclad Dreadnought", 4, S, YRD, UR.ASSAULT, 1600, 960, 38500, "Assault - dreadnought"),
		_u("is_yrd4_flak_fortress_ship", "Flak Fortress Ship", 4, S, YRD, UR.FLAK, 1450, 870, 32750, "Flak - flak fortress"),
		_u("is_yrd4_colossus_siege_ship", "Colossus Siege Ship", 4, S, YRD, UR.ARTILLERY, 1750, 1050, 26950, "Artillery - colossus siege"),
		_u("is_yrd4_rocket_cruiser", "Rocket Cruiser", 4, S, YRD, UR.MOBILE_MISSILE, 1750, 1050, 28900, "Missile - rocket cruiser"),
	# --- YRD T5 ---
		_u("is_megaforge_platform", "Megaforge Sea Platform", 5, S, YRD, UR.EXPERIMENTAL, 22400, 15700, 412500, "Experimental - floating factory-city"),
		_u("is_yrd5_leviathan_ironclad", "Leviathan Ironclad", 5, S, YRD, UR.ASSAULT, 6400, 4500, 165000, "Assault - leviathan ironclad"),
		_u("is_yrd5_skyshredder_flak_platform", "Skyshredder Flak Platform", 5, S, YRD, UR.FLAK, 5750, 4000, 140250, "Flak - flak platform"),
		_u("is_yrd5_titan_siege_platform", "Titan Siege Platform", 5, S, YRD, UR.ARTILLERY, 7050, 4950, 115500, "Artillery - titan siege"),
		_u("is_yrd5_deepforge_sub_carrier", "Deepforge Sub Carrier", 5, S, YRD, UR.ANTI_SUB, 6400, 4500, 148500, "Anti-sub - sub carrier"),
	# --- DEP T1 ---
		_u("is_freight_train", "Armored Freight Train", 1, L, DEP, UR.LOGISTICS_CARRIER, 20, 0, 540, "Logistics - 10 metal per trip", {"carrier_mode": LM.RAIL_TRACK, "carrier_capacity": 10}),
	# --- DEP T2 ---
		_u("is_dep2_heavy_freight_train", "Heavy Freight Train", 2, L, DEP, UR.LOGISTICS_CARRIER, 50, 15, 1450, "Logistics - 20 metal per trip", {"carrier_mode": LM.RAIL_TRACK, "carrier_capacity": 20}),
	# --- DEP T3 ---
		_u("is_dep3_ore_express", "Ore Express", 3, L, DEP, UR.LOGISTICS_CARRIER, 140, 65, 4050, "Logistics - 40 metal per trip", {"carrier_mode": LM.RAIL_TRACK, "carrier_capacity": 40}),
	# --- DEP T4 ---
		_u("is_dep4_mega_freight_train", "Mega Freight Train", 4, L, DEP, UR.LOGISTICS_CARRIER, 360, 220, 12600, "Logistics - 80 metal per trip", {"carrier_mode": LM.RAIL_TRACK, "carrier_capacity": 80}),
	# --- DEP T5 ---
		_u("is_dep5_planet_loop_rail_behemoth", "Planet-Loop Rail Behemoth", 5, L, DEP, UR.LOGISTICS_CARRIER, 1450, 1000, 54000, "Logistics - 160 metal per trip", {"carrier_mode": LM.RAIL_TRACK, "carrier_capacity": 160}),
	]
