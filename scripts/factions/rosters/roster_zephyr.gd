class_name RosterZephyr
extends RosterBase
## Zephyr Collective: complete Tier 1-5 roster for Barracks / Vehicle Factory / Airfield / Shipyard / Logistics Depot.
## Data table (hand-editable): one `_u(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special)` per unit.
## Shield rules: only MOBILE_SHIELD units carry `shield_strength` / `shield_recharge`.


static func units() -> Array:
	return [
	# --- BAR T1 ---
		_u("zc_recon_spider_swarm", "Recon Spider-Swarm", 1, L, BAR, UR.SCOUT_RECON, 25, 0, 160, "Scout - scouting spiderlings", {"can_climb_mountains": true}),
		_u("zc_bar1_skitter_rifle_squad", "Skitter Rifle Squad", 1, L, BAR, UR.ASSAULT, 50, 5, 410, "Assault - light rifles, climbs ridges", {"can_climb_mountains": true}),
		_u("zc_bar1_ridge_mortar_spiders", "Ridge Mortar Spiders", 1, L, BAR, UR.ARTILLERY, 55, 5, 290, "Artillery - ridge-perched mortars", {"can_climb_mountains": true}),
		_u("zc_bar1_skylance_aa_spiderlings", "Skylance AA Spiderlings", 1, L, BAR, UR.ANTI_AIR, 45, 5, 330, "Anti-air - AA from high ground", {"can_climb_mountains": true}),
		_u("zc_bar1_web_weaver_engineers", "Web-Weaver Engineers", 1, L, BAR, UR.ENGINEER, 45, 5, 330, "Engineer - silk-line builders", {"can_climb_mountains": true}),
	# --- BAR T2 ---
		_u("zc_bar2_crag_skirmisher_battalion", "Crag Skirmisher Battalion", 2, L, BAR, UR.ASSAULT, 140, 40, 1100, "Assault - rifles + grapple lines", {"can_climb_mountains": true}),
		_u("zc_bar2_cliff_missile_spiders", "Cliff Missile Spiders", 2, L, BAR, UR.MOBILE_MISSILE, 150, 45, 820, "Missile - cliff-top missile teams", {"can_climb_mountains": true}),
		_u("zc_bar2_updraft_aa_spiders", "Updraft AA Spiders", 2, L, BAR, UR.ANTI_AIR, 130, 40, 870, "Anti-air - updraft SAMs", {"can_climb_mountains": true}),
		_u("zc_bar2_silkshot_sniper_spiders", "Silkshot Sniper Spiders", 2, L, BAR, UR.SNIPER_RAIL, 130, 40, 540, "Sniper - ridge snipers", {"can_climb_mountains": true}),
		_u("zc_bar2_shadow_stalker_spiders", "Shadow Stalker Spiders", 2, L, BAR, UR.STEALTH_EMP, 140, 40, 650, "Stealth/EMP - cloaked ambushers", {"can_climb_mountains": true}),
	# --- BAR T3 ---
		_u("zc_bar3_ridgeback_assault_battalion", "Ridgeback Assault Battalion", 3, L, BAR, UR.ASSAULT, 380, 170, 3050, "Assault - armored spiders", {"can_climb_mountains": true}),
		_u("zc_bar3_peak_mortar_battalion", "Peak Mortar Battalion", 3, L, BAR, UR.ARTILLERY, 420, 190, 2150, "Artillery - summit mortars", {"can_climb_mountains": true}),
		_u("zc_bar3_gale_aa_spiders", "Gale AA Spiders", 3, L, BAR, UR.ANTI_AIR, 340, 150, 2450, "Anti-air - gale AA missiles", {"can_climb_mountains": true}),
		_u("zc_bar3_flicker_shield_spiders", "Flicker-Shield Spiders", 3, L, BAR, UR.MOBILE_SHIELD, 530, 240, 2750, "Mobile shield - light flicker shields", {"can_climb_mountains": true, "shield_strength": 3200, "shield_recharge": 56, "shield_radius": 22}),
		_u("zc_bar3_thread_mender_engineers", "Thread-Mender Engineers", 3, L, BAR, UR.ENGINEER, 340, 150, 2450, "Engineer - spider-silk repair", {"can_climb_mountains": true}),
		_u("zc_bar3_pass_runner_recon_battalion", "Pass-Runner Recon Battalion", 3, L, BAR, UR.SCOUT_RECON, 190, 85, 1200, "Scout - fast pass scouts", {"can_climb_mountains": true}),
	# --- BAR T4 ---
		_u("zc_bar4_warden_spider_battalion", "Warden Spider Battalion", 4, L, BAR, UR.ASSAULT, 1000, 600, 9500, "Assault - heavy spider line", {"can_climb_mountains": true}),
		_u("zc_bar4_spire_sniper_battalion", "Spire Sniper Battalion", 4, L, BAR, UR.SNIPER_RAIL, 900, 540, 4750, "Sniper - long-range rail snipers", {"can_climb_mountains": true}),
		_u("zc_bar4_stormcall_aa_battalion", "Stormcall AA Battalion", 4, L, BAR, UR.ANTI_AIR, 900, 540, 7600, "Anti-air - storm AA", {"can_climb_mountains": true}),
		_u("zc_bar4_summit_rocket_spiders", "Summit Rocket Spiders", 4, L, BAR, UR.MOBILE_MISSILE, 1100, 660, 7150, "Missile - high-ground rockets", {"can_climb_mountains": true}),
		_u("zc_bar4_skyhook_engineer_battalion", "Skyhook Engineer Battalion", 4, L, BAR, UR.ENGINEER, 900, 540, 7600, "Engineer - cliffside builders", {"can_climb_mountains": true}),
	# --- BAR T5 ---
		_u("zc_bar5_elder_spider_legion", "Elder Spider Legion", 5, L, BAR, UR.ASSAULT, 4000, 2800, 40800, "Assault - elder armored spiders", {"can_climb_mountains": true}),
		_u("zc_bar5_stormweaver_aa_legion", "Stormweaver AA Legion", 5, L, BAR, UR.ANTI_AIR, 3600, 2500, 32650, "Anti-air - storm AA legion", {"can_climb_mountains": true}),
		_u("zc_bar5_highland_barrage_legion", "Highland Barrage Legion", 5, L, BAR, UR.ARTILLERY, 4400, 3100, 28550, "Artillery - highland rocket barrage", {"can_climb_mountains": true}),
		_u("zc_bar5_mistveil_stalker_legion", "Mistveil Stalker Legion", 5, L, BAR, UR.STEALTH_EMP, 4000, 2800, 24500, "Stealth/EMP - mist-cloak stalkers", {"can_climb_mountains": true}),
		_u("zc_bar5_loom_mother_engineer_legion", "Loom-Mother Engineer Legion", 5, L, BAR, UR.ENGINEER, 3600, 2500, 32650, "Engineer - brood-builders", {"can_climb_mountains": true}),
	# --- VEH T1 ---
		_u("zc_veh1_skitter_light_walker", "Skitter Light Walker", 1, L, VEH, UR.ASSAULT, 50, 5, 510, "Assault - autocannon spider", {"can_climb_mountains": true}),
		_u("zc_veh1_pathfinder_strider", "Pathfinder Strider", 1, L, VEH, UR.SCOUT_RECON, 25, 0, 200, "Scout - fast scout strider", {"can_climb_mountains": true}),
		_u("zc_veh1_crag_aa_spider", "Crag AA Spider", 1, L, VEH, UR.ANTI_AIR, 45, 5, 410, "Anti-air - early ridge AA", {"can_climb_mountains": true}),
		_u("zc_veh1_ridge_mortar_strider", "Ridge Mortar Strider", 1, L, VEH, UR.ARTILLERY, 55, 5, 360, "Artillery - mortar strider", {"can_climb_mountains": true}),
		_u("zc_veh1_tether_engineer_spider", "Tether Engineer Spider", 1, L, VEH, UR.ENGINEER, 45, 5, 410, "Engineer - climbing builder", {"can_climb_mountains": true}),
	# --- VEH T2 ---
		_u("zc_veh2_ridgewalker_assault_strider", "Ridgewalker Assault Strider", 2, L, VEH, UR.ASSAULT, 140, 40, 1350, "Assault - dual autocannons", {"can_climb_mountains": true}),
		_u("zc_veh2_cliffhanger_missile_strider", "Cliffhanger Missile Strider", 2, L, VEH, UR.MOBILE_MISSILE, 150, 45, 1000, "Missile - ridge missile launcher", {"can_climb_mountains": true}),
		_u("zc_veh2_aloft_mobile_aa", "Aloft Mobile AA", 2, L, VEH, UR.ANTI_AIR, 130, 40, 1100, "Anti-air - AA missile strider", {"can_climb_mountains": true}),
		_u("zc_veh2_ridge_howitzer_strider", "Ridge Howitzer Strider", 2, L, VEH, UR.ARTILLERY, 150, 45, 950, "Artillery - ridge artillery", {"can_climb_mountains": true}),
		_u("zc_veh2_stalker_emp_strider", "Stalker EMP Strider", 2, L, VEH, UR.STEALTH_EMP, 140, 40, 820, "Stealth/EMP - EMP + cloak", {"can_climb_mountains": true}),
	# --- VEH T3 ---
		_u("zc_veh3_stormcrag_heavy_strider", "Stormcrag Heavy Strider", 3, L, VEH, UR.ASSAULT, 380, 170, 3800, "Assault - heavy cannon strider", {"can_climb_mountains": true}),
		_u("zc_veh3_flicker_shield_strider", "Flicker-Shield Strider", 3, L, VEH, UR.MOBILE_SHIELD, 530, 240, 3450, "Mobile shield - light flicker shield", {"can_climb_mountains": true, "shield_strength": 3200, "shield_recharge": 56, "shield_radius": 22}),
		_u("zc_veh3_highland_rocket_strider", "Highland Rocket Strider", 3, L, VEH, UR.MOBILE_MISSILE, 420, 190, 2850, "Missile - rocket strider", {"can_climb_mountains": true}),
		_u("zc_veh3_cloudpiercer_aa_strider", "Cloudpiercer AA Strider", 3, L, VEH, UR.ANTI_AIR, 340, 150, 3050, "Anti-air - heavy AA strider", {"can_climb_mountains": true}),
		_u("zc_veh3_skyline_siege_strider", "Skyline Siege Strider", 3, L, VEH, UR.ARTILLERY, 420, 190, 2700, "Artillery - siege artillery strider", {"can_climb_mountains": true}),
		_u("zc_veh3_silkline_engineer_strider", "Silkline Engineer Strider", 3, L, VEH, UR.ENGINEER, 340, 150, 3050, "Engineer - bridge-line builder", {"can_climb_mountains": true}),
	# --- VEH T4 ---
		_u("zc_veh4_peakbreaker_assault_walker", "Peakbreaker Assault Walker", 4, L, VEH, UR.ASSAULT, 1000, 600, 11900, "Assault - peak-breaking cannon", {"can_climb_mountains": true}),
		_u("zc_veh4_aurora_flicker_shield_walker", "Aurora Flicker-Shield Walker", 4, L, VEH, UR.MOBILE_SHIELD, 1400, 840, 10700, "Mobile shield - flicker shield bubble", {"can_climb_mountains": true, "shield_strength": 9000, "shield_recharge": 144, "shield_radius": 32}),
		_u("zc_veh4_thunderhead_aa_walker", "Thunderhead AA Walker", 4, L, VEH, UR.ANTI_AIR, 900, 540, 9500, "Anti-air - thunderhead AA", {"can_climb_mountains": true}),
		_u("zc_veh4_ridge_bombard_walker", "Ridge Bombard Walker", 4, L, VEH, UR.ARTILLERY, 1100, 660, 8350, "Artillery - ridge bombard", {"can_climb_mountains": true}),
		_u("zc_veh4_summit_rail_sniper_walker", "Summit Rail Sniper Walker", 4, L, VEH, UR.SNIPER_RAIL, 900, 540, 5950, "Sniper - rail sniper", {"can_climb_mountains": true}),
		_u("zc_veh4_tendril_engineer_walker", "Tendril Engineer Walker", 4, L, VEH, UR.ENGINEER, 900, 540, 9500, "Engineer - tendril builder", {"can_climb_mountains": true}),
	# --- VEH T5 ---
		_u("zc_apex_ridgestrider", "Apex Ridge-Strider", 5, L, VEH, UR.EXPERIMENTAL, 14000, 9800, 127500, "Experimental - mountain-scale spider colossus", {"can_climb_mountains": true}),
		_u("zc_veh5_mountain_eater_walker", "Mountain-Eater Walker", 5, L, VEH, UR.ASSAULT, 4000, 2800, 51000, "Assault - siege-cannon walker", {"can_climb_mountains": true}),
		_u("zc_veh5_zenith_flicker_bastion", "Zenith Flicker Bastion", 5, L, VEH, UR.MOBILE_SHIELD, 5600, 3900, 45900, "Mobile shield - flicker bastion shield", {"can_climb_mountains": true, "shield_strength": 25000, "shield_recharge": 350, "shield_radius": 56}),
		_u("zc_veh5_stormfront_aa_spider_fortress", "Stormfront AA Spider-Fortress", 5, L, VEH, UR.ANTI_AIR, 3600, 2500, 40800, "Anti-air - AA spider fortress", {"can_climb_mountains": true}),
		_u("zc_veh5_highland_artillery_strider", "Highland Artillery Strider", 5, L, VEH, UR.ARTILLERY, 4400, 3100, 35700, "Artillery - highland planetary artillery", {"can_climb_mountains": true}),
	# --- AIR T1 ---
		_u("zc_wisp_vtol", "Wisp VTOL", 1, A, AIR, UR.SCOUT_RECON, 30, 5, 110, "Scout - fast stealth recon"),
		_u("zc_air1_zephyr_dart_interceptor", "Zephyr Dart Interceptor", 1, A, AIR, UR.INTERCEPTOR, 50, 5, 150, "Interceptor - dart missiles"),
		_u("zc_air1_gale_gunship", "Gale Gunship", 1, A, AIR, UR.GUNSHIP, 60, 5, 280, "Gunship - light rockets"),
		_u("zc_air1_updraft_light_bomber", "Updraft Light Bomber", 1, A, AIR, UR.BOMBER, 65, 5, 300, "Bomber - light bombs"),
		_u("zc_air1_breeze_skiff", "Breeze Skiff", 1, A, AIR, UR.TRANSPORT, 45, 5, 330, "Transport - spider transport"),
		_u("zc_air1_pinprick_aa_flyer", "Pinprick AA Flyer", 1, A, AIR, UR.ANTI_AIR, 50, 5, 220, "Anti-air - AA missiles"),
	# --- AIR T2 ---
		_u("zc_air2_gust_interceptor", "Gust Interceptor", 2, A, AIR, UR.INTERCEPTOR, 140, 40, 400, "Interceptor - swift interceptors"),
		_u("zc_air2_squall_gunship", "Squall Gunship", 2, A, AIR, UR.GUNSHIP, 170, 50, 730, "Gunship - gun + rockets"),
		_u("zc_air2_cloudburst_bomber", "Cloudburst Bomber", 2, A, AIR, UR.BOMBER, 180, 55, 810, "Bomber - bomb bays"),
		_u("zc_air2_mistwing_stealth_raider", "Mistwing Stealth Raider", 2, A, AIR, UR.STEALTH_EMP, 150, 45, 440, "Stealth/EMP - stealth raid, EMP"),
		_u("zc_air2_tailwind_transport", "Tailwind Transport", 2, A, AIR, UR.TRANSPORT, 120, 35, 880, "Transport - vehicle lifter"),
		_u("zc_air2_halo_projector_drone", "Halo Projector Drone", 2, A, AIR, UR.MOBILE_SHIELD, 220, 65, 660, "Mobile shield - airborne flicker projector", {"shield_strength": 1100, "shield_recharge": 21, "shield_radius": 16}),
	# --- AIR T3 ---
		_u("zc_air3_cyclone_air_superiority_fighter", "Cyclone Air-Superiority Fighter", 3, A, AIR, UR.INTERCEPTOR, 380, 170, 1150, "Interceptor - elite fighters"),
		_u("zc_air3_tempest_gunship", "Tempest Gunship", 3, A, AIR, UR.GUNSHIP, 460, 210, 2050, "Gunship - heavy gunship"),
		_u("zc_air3_thunderhead_heavy_bomber", "Thunderhead Heavy Bomber", 3, A, AIR, UR.BOMBER, 500, 220, 2250, "Bomber - heavy payload"),
		_u("zc_air3_skyline_recon_wing", "Skyline Recon Wing", 3, A, AIR, UR.SCOUT_RECON, 210, 95, 830, "Scout - recon"),
		_u("zc_air3_skyhook_heavy_lifter", "Skyhook Heavy Lifter", 3, A, AIR, UR.TRANSPORT, 330, 150, 2500, "Transport - heavy lifter"),
		_u("zc_air3_weaver_repair_drones", "Weaver Repair Drones", 3, A, AIR, UR.ENGINEER, 380, 170, 1650, "Engineer - aerial repair"),
		_u("zc_air3_auroral_shield_kite", "Auroral Shield Kite", 3, A, AIR, UR.MOBILE_SHIELD, 590, 270, 1850, "Mobile shield - kite-borne shield", {"shield_strength": 3200, "shield_recharge": 56, "shield_radius": 22}),
	# --- AIR T4 ---
		_u("zc_air4_storm_fighter_wing", "Storm Fighter Wing", 4, A, AIR, UR.INTERCEPTOR, 990, 590, 3550, "Interceptor - squadron fighters"),
		_u("zc_air4_maelstrom_gunship", "Maelstrom Gunship", 4, A, AIR, UR.GUNSHIP, 1200, 720, 6450, "Gunship - gunship"),
		_u("zc_air4_anvilcloud_bomber", "Anvilcloud Bomber", 4, A, AIR, UR.BOMBER, 1300, 780, 7050, "Bomber - bomber"),
		_u("zc_air4_stratus_awacs", "Stratus AWACS", 4, A, AIR, UR.SCOUT_RECON, 550, 330, 2550, "Scout - map radar"),
		_u("zc_air4_cirrus_lifter", "Cirrus Lifter", 4, A, AIR, UR.TRANSPORT, 880, 530, 7700, "Transport - lifter"),
		_u("zc_air4_typhoon_aa_flyer", "Typhoon AA Flyer", 4, A, AIR, UR.ANTI_AIR, 990, 590, 5150, "Anti-air - AA flyer"),
	# --- AIR T5 ---
		_u("zc_sky_sovereign", "Sky-Sovereign Mothership", 5, A, AIR, UR.EXPERIMENTAL, 15400, 10800, 68850, "Experimental - mountain-scale flying carrier"),
		_u("zc_air5_tornado_strike_wing", "Tornado Strike Wing", 5, A, AIR, UR.BOMBER, 5300, 3700, 30300, "Bomber - strike wing"),
		_u("zc_air5_stormrider_escort_fighter", "Stormrider Escort Fighter", 5, A, AIR, UR.INTERCEPTOR, 3950, 2750, 15150, "Interceptor - elite escorts"),
		_u("zc_air5_ozone_shield_mothership", "Ozone Shield Mothership", 5, A, AIR, UR.MOBILE_SHIELD, 6150, 4300, 24800, "Mobile shield - airborne shield mothership", {"shield_strength": 25000, "shield_recharge": 350, "shield_radius": 56}),
		_u("zc_air5_hurricane_gunship_carrier", "Hurricane Gunship Carrier", 5, A, AIR, UR.GUNSHIP, 4850, 3400, 27550, "Gunship - gunship carrier"),
		_u("zc_air5_jetstream_airlifter", "Jetstream Airlifter", 5, A, AIR, UR.TRANSPORT, 3500, 2450, 33050, "Transport - mass lifter"),
	# --- YRD T1 ---
		_u("zc_yrd1_gull_scout", "Gull Scout", 1, S, YRD, UR.SCOUT_RECON, 40, 5, 450, "Scout - coastal recon"),
		_u("zc_yrd1_spray_gunboat", "Spray Gunboat", 1, S, YRD, UR.ASSAULT, 80, 10, 1100, "Assault - light guns"),
		_u("zc_yrd1_skerry_aa_boat", "Skerry AA Boat", 1, S, YRD, UR.ANTI_AIR, 70, 5, 900, "Anti-air - AA boat"),
		_u("zc_yrd1_reef_sub_chaser", "Reef Sub-Chaser", 1, S, YRD, UR.ANTI_SUB, 80, 10, 1000, "Anti-sub - depth charges"),
		_u("zc_yrd1_tide_skimmer_missile_boat", "Tide Skimmer Missile Boat", 1, S, YRD, UR.MOBILE_MISSILE, 90, 10, 840, "Missile - missile boat"),
	# --- YRD T2 ---
		_u("zc_yrd2_squall_corvette", "Squall Corvette", 2, S, YRD, UR.ASSAULT, 220, 65, 3000, "Assault - corvette guns"),
		_u("zc_yrd2_mistral_aa_frigate", "Mistral AA Frigate", 2, S, YRD, UR.ANTI_AIR, 200, 60, 2400, "Anti-air - AA frigate"),
		_u("zc_yrd2_cutwater_missile_frigate", "Cutwater Missile Frigate", 2, S, YRD, UR.MOBILE_MISSILE, 250, 75, 2250, "Missile - missile frigate"),
		_u("zc_yrd2_fathom_sub_hunter", "Fathom Sub-Hunter", 2, S, YRD, UR.ANTI_SUB, 220, 65, 2700, "Anti-sub - torpedoes"),
		_u("zc_yrd2_sailwright_tender", "Sailwright Tender", 2, S, YRD, UR.ENGINEER, 200, 60, 2400, "Engineer - naval repair"),
	# --- YRD T3 ---
		_u("zc_yrd3_gale_cruiser", "Gale Cruiser", 3, S, YRD, UR.ASSAULT, 610, 270, 8400, "Assault - cruiser guns"),
		_u("zc_yrd3_anvil_aa_cruiser", "Anvil AA Cruiser", 3, S, YRD, UR.ANTI_AIR, 550, 250, 6750, "Anti-air - AA cruiser"),
		_u("zc_yrd3_typhoon_missile_cruiser", "Typhoon Missile Cruiser", 3, S, YRD, UR.MOBILE_MISSILE, 670, 300, 6300, "Missile - missile cruiser"),
		_u("zc_yrd3_stormbreaker_bombard_ship", "Stormbreaker Bombard Ship", 3, S, YRD, UR.ARTILLERY, 670, 300, 5900, "Artillery - bombard"),
		_u("zc_yrd3_skydeck_escort_carrier", "Skydeck Escort Carrier", 3, S, YRD, UR.TRANSPORT, 490, 220, 10100, "Transport - drone carrier"),
	# --- YRD T4 ---
		_u("zc_yrd4_tempest_battlecruiser", "Tempest Battlecruiser", 4, S, YRD, UR.ASSAULT, 1600, 960, 26200, "Assault - battlecruiser guns"),
		_u("zc_yrd4_cyclone_aa_cruiser", "Cyclone AA Cruiser", 4, S, YRD, UR.ANTI_AIR, 1450, 870, 20950, "Anti-air - AA cruiser"),
		_u("zc_yrd4_monsoon_missile_cruiser", "Monsoon Missile Cruiser", 4, S, YRD, UR.MOBILE_MISSILE, 1750, 1050, 19650, "Missile - missile cruiser"),
		_u("zc_yrd4_maelstrom_drone_carrier", "Maelstrom Drone Carrier", 4, S, YRD, UR.TRANSPORT, 1300, 780, 31400, "Transport - drone carrier"),
		_u("zc_yrd4_abyss_raider_submarine", "Abyss Raider Submarine", 4, S, YRD, UR.STEALTH_EMP, 1600, 960, 15700, "Stealth/EMP - stealth submarine"),
	# --- YRD T5 ---
		_u("zc_typhoon_sea_carrier", "Typhoon Sea-Carrier", 5, S, YRD, UR.EXPERIMENTAL, 22400, 15700, 280500, "Experimental - mountain-scale sea carrier"),
		_u("zc_yrd5_hurricane_battleship", "Hurricane Battleship", 5, S, YRD, UR.ASSAULT, 6400, 4500, 112200, "Assault - battleship guns"),
		_u("zc_yrd5_whirlwind_aa_dreadnought", "Whirlwind AA Dreadnought", 5, S, YRD, UR.ANTI_AIR, 5750, 4000, 89750, "Anti-air - AA dreadnought"),
		_u("zc_yrd5_stormfront_missile_barge", "Stormfront Missile Barge", 5, S, YRD, UR.MOBILE_MISSILE, 7050, 4950, 84150, "Missile - missile barge"),
		_u("zc_yrd5_riptide_sub_hunter", "Riptide Sub-Hunter", 5, S, YRD, UR.ANTI_SUB, 6400, 4500, 101000, "Anti-sub - sub-hunter"),
	# --- DEP T1 ---
		_u("zc_cargo_airship", "Cargo Airship", 1, A, DEP, UR.LOGISTICS_CARRIER, 20, 0, 370, "Logistics - 1.5 metal per trip", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 1.5}),
	# --- DEP T2 ---
		_u("zc_dep2_skybarge_hauler", "Skybarge Hauler", 2, A, DEP, UR.LOGISTICS_CARRIER, 50, 15, 980, "Logistics - 3 metal per trip", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 3}),
	# --- DEP T3 ---
		_u("zc_dep3_cloudfreighter", "Cloudfreighter", 3, A, DEP, UR.LOGISTICS_CARRIER, 140, 65, 2750, "Logistics - 6 metal per trip", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 6}),
	# --- DEP T4 ---
		_u("zc_dep4_stratus_freight_zeppelin", "Stratus Freight Zeppelin", 4, A, DEP, UR.LOGISTICS_CARRIER, 360, 220, 8550, "Logistics - 12 metal per trip", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 12}),
	# --- DEP T5 ---
		_u("zc_dep5_jetstream_mega_airship", "Jetstream Mega-Airship", 5, A, DEP, UR.LOGISTICS_CARRIER, 1450, 1000, 36700, "Logistics - 24 metal per trip", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 24}),
	# --- DEP: dedicated METAL SUPPLY carriers (raw ore + refined metal only) ---
		_u("zc_dep1_metal_supply_airship", "Metal Supply Airship", 1, A, DEP, UR.LOGISTICS_CARRIER, 25, 0, 400, "Metal supply - ore + refined metal only", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 2, "logistics_specialty": "metal_supply"}),
		_u("zc_dep3_ore_cloudbarge", "Ore Cloudbarge", 3, A, DEP, UR.LOGISTICS_CARRIER, 150, 50, 2900, "Metal supply - bulk ore airship", {"carrier_mode": LM.AIRSHIP_ROUTE, "carrier_capacity": 7, "logistics_specialty": "metal_supply"}),
	]
