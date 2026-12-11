class_name RosterHelios
extends RosterBase
## Helios Ascendancy: complete Tier 1-5 roster for Barracks / Vehicle Factory / Airfield / Shipyard.
## Data table (hand-editable): one `_u(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special)` per unit.
## Shield rules: only MOBILE_SHIELD units carry `shield_strength` / `shield_recharge`.


static func units() -> Array:
	return [
	# --- BAR T1 ---
		_u("ha_bar1_beam_trooper_battalion", "Beam Trooper Battalion", 1, L, BAR, UR.ASSAULT, 50, 5, 430, "Assault - focused laser rifles", {"personal_shield": 110}),
		_u("ha_bar1_lumen_scout_squad", "Lumen Scout Squad", 1, L, BAR, UR.SCOUT_RECON, 25, 0, 170, "Scout - light-amplified recon", {"personal_shield": 40}),
		_u("ha_bar1_spark_aa_battalion", "Spark AA Battalion", 1, L, BAR, UR.ANTI_AIR, 45, 5, 350, "Anti-air - pulse-laser AA", {"personal_shield": 90}),
		_u("ha_bar1_ward_bearer_shield_battalion", "Ward-Bearer Shield Battalion", 1, L, BAR, UR.MOBILE_SHIELD, 70, 5, 390, "Mobile shield - infantry shield-projector battalion", {"shield_strength": 1200, "shield_recharge": 30, "shield_radius": 14}),
		_u("ha_bar1_prism_mortar_team", "Prism Mortar Team", 1, L, BAR, UR.ARTILLERY, 55, 5, 300, "Artillery - light prism-lance artillery", {"personal_shield": 75}),
	# --- BAR T2 ---
		_u("ha_bar2_pulse_rifle_battalion", "Pulse Rifle Battalion", 2, L, BAR, UR.ASSAULT, 140, 40, 1150, "Assault - rapid-pulse rifles", {"personal_shield": 290}),
		_u("ha_bar2_flare_lancer_aa_battalion", "Flare Lancer AA Battalion", 2, L, BAR, UR.ANTI_AIR, 130, 40, 920, "Anti-air - laser AA lances", {"personal_shield": 230}),
		_u("ha_bar2_halo_shield_battalion", "Halo Shield Battalion", 2, L, BAR, UR.MOBILE_SHIELD, 200, 60, 1050, "Mobile shield - layered ward projectors", {"shield_strength": 3500, "shield_recharge": 79, "shield_radius": 20}),
		_u("ha_bar2_mirror_sniper_cell", "Mirror Sniper Cell", 2, L, BAR, UR.SNIPER_RAIL, 130, 40, 580, "Sniper - beam snipers", {"personal_shield": 140}),
		_u("ha_bar2_photon_engineer_corps", "Photon Engineer Corps", 2, L, BAR, UR.ENGINEER, 130, 40, 920, "Engineer - energy-weave repair", {"personal_shield": 230}),
		_u("ha_bar2_glint_infiltrator_squad", "Glint Infiltrator Squad", 2, L, BAR, UR.STEALTH_EMP, 140, 40, 690, "Stealth/EMP - refraction cloaks, EMP flash", {"personal_shield": 170}),
	# --- BAR T3 ---
		_u("ha_bar3_radiant_guard_battalion", "Radiant Guard Battalion", 3, L, BAR, UR.ASSAULT, 380, 170, 3250, "Assault - plasma carbines + ward armor", {"personal_shield": 810}),
		_u("ha_bar3_solar_lance_aa_battalion", "Solar Lance AA Battalion", 3, L, BAR, UR.ANTI_AIR, 340, 150, 2600, "Anti-air - sun-lance AA", {"personal_shield": 650}),
		_u("ha_bar3_aegis_ward_battalion", "Aegis Ward Battalion", 3, L, BAR, UR.MOBILE_SHIELD, 530, 240, 2900, "Mobile shield - aegis ward projectors", {"shield_strength": 8800, "shield_recharge": 185, "shield_radius": 28}),
		_u("ha_bar3_prism_siege_battalion", "Prism Siege Battalion", 3, L, BAR, UR.ARTILLERY, 420, 190, 2250, "Artillery - prism artillery teams", {"personal_shield": 560}),
		_u("ha_bar3_arc_engineer_corps", "Arc Engineer Corps", 3, L, BAR, UR.ENGINEER, 340, 150, 2600, "Engineer - arc-welding repair", {"personal_shield": 650}),
		_u("ha_bar3_mirage_phantom_battalion", "Mirage Phantom Battalion", 3, L, BAR, UR.STEALTH_EMP, 380, 170, 1950, "Stealth/EMP - phase-cloak assassins", {"personal_shield": 490}),
	# --- BAR T4 ---
		_u("ha_bar4_plasma_exo_knight_battalion", "Plasma Exo-Knight Battalion", 4, L, BAR, UR.ASSAULT, 1000, 600, 10100, "Assault - plasma blades + shields", {"personal_shield": 2500}),
		_u("ha_bar4_sunspear_sniper_battalion", "Sunspear Sniper Battalion", 4, L, BAR, UR.SNIPER_RAIL, 900, 540, 5050, "Sniper - solar-lance snipers", {"personal_shield": 1250}),
		_u("ha_bar4_corona_shield_battalion", "Corona Shield Battalion", 4, L, BAR, UR.MOBILE_SHIELD, 1400, 840, 9050, "Mobile shield - corona ward arrays", {"shield_strength": 23000, "shield_recharge": 442, "shield_radius": 40}),
		_u("ha_bar4_zenith_aa_exo_battalion", "Zenith AA Exo-Battalion", 4, L, BAR, UR.ANTI_AIR, 900, 540, 8050, "Anti-air - zenith laser batteries", {"personal_shield": 2000}),
		_u("ha_bar4_flux_engineer_battalion", "Flux Engineer Battalion", 4, L, BAR, UR.ENGINEER, 900, 540, 8050, "Engineer - flux-forge builders", {"personal_shield": 2000}),
	# --- BAR T5 ---
		_u("ha_bar5_ascended_seraph_battalion", "Ascended Seraph Battalion", 5, L, BAR, UR.ASSAULT, 4000, 2800, 43200, "Assault - winged plasma-lance elites", {"personal_shield": 10800}),
		_u("ha_bar5_radiant_bulwark_legion", "Radiant Bulwark Legion", 5, L, BAR, UR.MOBILE_SHIELD, 5600, 3900, 38900, "Mobile shield - legion-scale ward lattice", {"shield_strength": 60000, "shield_recharge": 1008, "shield_radius": 70}),
		_u("ha_bar5_sunfire_skyguard_legion", "Sunfire Skyguard Legion", 5, L, BAR, UR.ANTI_AIR, 3600, 2500, 34550, "Anti-air - sunfire AA arrays", {"personal_shield": 8650}),
		_u("ha_bar5_dawn_prism_legion", "Dawn Prism Legion", 5, L, BAR, UR.ARTILLERY, 4400, 3100, 30250, "Artillery - prism artillery legion", {"personal_shield": 7550}),
		_u("ha_bar5_lightweaver_engineer_legion", "Lightweaver Engineer Legion", 5, L, BAR, UR.ENGINEER, 3600, 2500, 34550, "Engineer - light-forged structures", {"personal_shield": 8650}),
	# --- VEH T1 ---
		_u("ha_veh1_lumen_light_tank", "Lumen Light Tank", 1, L, VEH, UR.ASSAULT, 50, 5, 540, "Assault - beam cannon", {"personal_shield": 140}),
		_u("ha_veh1_glint_skimmer", "Glint Skimmer", 1, L, VEH, UR.SCOUT_RECON, 25, 0, 220, "Scout - hover scout", {"personal_shield": 55}),
		_u("ha_veh1_spark_mobile_aa", "Spark Mobile AA", 1, L, VEH, UR.ANTI_AIR, 45, 5, 430, "Anti-air - pulse-laser AA", {"personal_shield": 110}),
		_u("ha_veh1_prism_artillery_cart", "Prism Artillery Cart", 1, L, VEH, UR.ARTILLERY, 55, 5, 380, "Artillery - prism lance", {"personal_shield": 95}),
		_u("ha_veh1_aegis_shield_carrier", "Aegis Shield Carrier", 1, L, VEH, UR.MOBILE_SHIELD, 70, 5, 490, "Mobile shield - early shield projector", {"shield_strength": 1200, "shield_recharge": 30, "shield_radius": 14}),
		_u("ha_veh1_arc_utility_rig", "Arc Utility Rig", 1, L, VEH, UR.ENGINEER, 45, 5, 430, "Engineer - energy builder", {"personal_shield": 110}),
	# --- VEH T2 ---
		_u("ha_veh2_photon_tank", "Photon Tank", 2, L, VEH, UR.ASSAULT, 140, 40, 1450, "Assault - photon cannon", {"personal_shield": 360}),
		_u("ha_veh2_halo_mobile_shield", "Halo Mobile Shield", 2, L, VEH, UR.MOBILE_SHIELD, 200, 60, 1300, "Mobile shield - layered shield bubble", {"shield_strength": 3500, "shield_recharge": 79, "shield_radius": 20}),
		_u("ha_veh2_lance_aa_walker", "Lance AA Walker", 2, L, VEH, UR.ANTI_AIR, 130, 40, 1150, "Anti-air - laser AA lances", {"personal_shield": 290}),
		_u("ha_veh2_prism_howitzer", "Prism Howitzer", 2, L, VEH, UR.ARTILLERY, 150, 45, 1000, "Artillery - long-range prism artillery", {"personal_shield": 250}),
		_u("ha_veh2_mirage_emp_skimmer", "Mirage EMP Skimmer", 2, L, VEH, UR.STEALTH_EMP, 140, 40, 860, "Stealth/EMP - EMP pulse + cloak", {"personal_shield": 220}),
		_u("ha_veh2_beam_skirmisher", "Beam Skirmisher", 2, L, VEH, UR.SCOUT_RECON, 70, 20, 580, "Scout - fast beam raider", {"personal_shield": 140}),
	# --- VEH T3 ---
		_u("ha_veh3_radiant_siege_tank", "Radiant Siege Tank", 3, L, VEH, UR.ASSAULT, 380, 170, 4050, "Assault - plasma siege cannon", {"personal_shield": 1000}),
		_u("ha_veh3_aegis_barrier_walker", "Aegis Barrier Walker", 3, L, VEH, UR.MOBILE_SHIELD, 530, 240, 3650, "Mobile shield - large barrier projector", {"shield_strength": 8800, "shield_recharge": 185, "shield_radius": 28}),
		_u("ha_veh3_solar_lance_aa_mobile", "Solar Lance AA Mobile", 3, L, VEH, UR.ANTI_AIR, 340, 150, 3250, "Anti-air - solar AA lances", {"personal_shield": 810}),
		_u("ha_veh3_prism_siege_artillery", "Prism Siege Artillery", 3, L, VEH, UR.ARTILLERY, 420, 190, 2850, "Artillery - prism siege array", {"personal_shield": 710}),
		_u("ha_veh3_refraction_sniper_tank", "Refraction Sniper Tank", 3, L, VEH, UR.SNIPER_RAIL, 340, 150, 2000, "Sniper - refracted beam sniper", {"personal_shield": 500}),
		_u("ha_veh3_flux_engineer", "Flux Engineer", 3, L, VEH, UR.ENGINEER, 340, 150, 3250, "Engineer - flux repair + build", {"personal_shield": 810}),
	# --- VEH T4 ---
		_u("ha_veh4_corona_beam_walker", "Corona Beam Walker", 4, L, VEH, UR.ASSAULT, 1000, 600, 12600, "Assault - dual corona beams", {"personal_shield": 3150}),
		_u("ha_veh4_bastion_shield_projector", "Bastion Shield Projector", 4, L, VEH, UR.MOBILE_SHIELD, 1400, 840, 11350, "Mobile shield - heavy bubble projector", {"shield_strength": 23000, "shield_recharge": 442, "shield_radius": 40}),
		_u("ha_veh4_sunspear_aa_walker", "Sunspear AA Walker", 4, L, VEH, UR.ANTI_AIR, 900, 540, 10100, "Anti-air - sunspear AA lattice", {"personal_shield": 2500}),
		_u("ha_veh4_helios_prism_cannon", "Helios Prism Cannon", 4, L, VEH, UR.ARTILLERY, 1100, 660, 8800, "Artillery - super prism cannon", {"personal_shield": 2200}),
		_u("ha_veh4_nova_lens_sniper", "Nova Lens Sniper", 4, L, VEH, UR.SNIPER_RAIL, 900, 540, 6300, "Sniper - nova-lens sniper", {"personal_shield": 1600}),
		_u("ha_veh4_arc_command_engineer", "Arc Command Engineer", 4, L, VEH, UR.ENGINEER, 900, 540, 10100, "Engineer - command builder", {"personal_shield": 2500}),
	# --- VEH T5 ---
		_u("ha_solaris_archon", "Solaris Archon", 5, L, VEH, UR.EXPERIMENTAL, 14000, 9800, 135000, "Experimental - mountain-scale plasma colossus", {"personal_shield": 33750}),
		_u("ha_veh5_dawnbreaker_beam_colossus", "Dawnbreaker Beam Colossus", 5, L, VEH, UR.ASSAULT, 4000, 2800, 54000, "Assault - continuous beam batteries", {"personal_shield": 13500}),
		_u("ha_veh5_aegis_citadel_walker", "Aegis Citadel Walker", 5, L, VEH, UR.MOBILE_SHIELD, 5600, 3900, 48600, "Mobile shield - walking citadel shield", {"shield_strength": 60000, "shield_recharge": 1008, "shield_radius": 70}),
		_u("ha_veh5_sunburst_aa_colossus", "Sunburst AA Colossus", 5, L, VEH, UR.ANTI_AIR, 3600, 2500, 43200, "Anti-air - sunburst AA array", {"personal_shield": 10800}),
		_u("ha_veh5_prismatic_siege_engine", "Prismatic Siege Engine", 5, L, VEH, UR.ARTILLERY, 4400, 3100, 37800, "Artillery - prism planet-siege array", {"personal_shield": 9450}),
		_u("ha_veh5_lightforge_engineer_walker", "Lightforge Engineer Walker", 5, L, VEH, UR.ENGINEER, 3600, 2500, 43200, "Engineer - forges T4 structures", {"personal_shield": 10800}),
	# --- AIR T1 ---
		_u("ha_air1_lumen_scout_drone", "Lumen Scout Drone", 1, A, AIR, UR.SCOUT_RECON, 30, 5, 130, "Scout - photon recon drone", {"personal_shield": 30}),
		_u("ha_air1_spark_interceptor", "Spark Interceptor", 1, A, AIR, UR.INTERCEPTOR, 50, 5, 180, "Interceptor - pulse lasers", {"personal_shield": 45}),
		_u("ha_air1_flare_gunship", "Flare Gunship", 1, A, AIR, UR.GUNSHIP, 60, 5, 320, "Gunship - beam + plasma", {"personal_shield": 80}),
		_u("ha_air1_aegis_drone_projector", "Aegis Drone Projector", 1, A, AIR, UR.MOBILE_SHIELD, 75, 10, 290, "Mobile shield - airborne shield drone", {"shield_strength": 1200, "shield_recharge": 30, "shield_radius": 14}),
		_u("ha_air1_beam_skiff", "Beam Skiff", 1, A, AIR, UR.TRANSPORT, 45, 5, 390, "Transport - energy-hull transport", {"personal_shield": 100}),
	# --- AIR T2 ---
		_u("ha_air2_photon_interceptor", "Photon Interceptor", 2, A, AIR, UR.INTERCEPTOR, 140, 40, 480, "Interceptor - photon cannons", {"personal_shield": 120}),
		_u("ha_air2_prism_gunship", "Prism Gunship", 2, A, AIR, UR.GUNSHIP, 170, 50, 860, "Gunship - prism beams", {"personal_shield": 220}),
		_u("ha_air2_halo_escort_projector", "Halo Escort Projector", 2, A, AIR, UR.MOBILE_SHIELD, 220, 65, 780, "Mobile shield - airborne ward projector", {"shield_strength": 3500, "shield_recharge": 79, "shield_radius": 20}),
		_u("ha_air2_mirage_emp_wing", "Mirage EMP Wing", 2, A, AIR, UR.STEALTH_EMP, 150, 45, 520, "Stealth/EMP - EMP bombs + cloak", {"personal_shield": 130}),
		_u("ha_air2_spark_lifter", "Spark Lifter", 2, A, AIR, UR.TRANSPORT, 120, 35, 1050, "Transport - hover lifter", {"personal_shield": 260}),
	# --- AIR T3 ---
		_u("ha_air3_radiant_interceptor", "Radiant Interceptor", 3, A, AIR, UR.INTERCEPTOR, 380, 170, 1350, "Interceptor - plasma lance", {"personal_shield": 340}),
		_u("ha_air3_lancer_beam_gunship", "Lancer Beam Gunship", 3, A, AIR, UR.GUNSHIP, 460, 210, 2450, "Gunship - sustained beam", {"personal_shield": 610}),
		_u("ha_air3_solar_strike_bomber", "Solar Strike Bomber", 3, A, AIR, UR.BOMBER, 500, 220, 2650, "Bomber - solar-bomb payload", {"personal_shield": 660}),
		_u("ha_air3_specter_recon_wing", "Specter Recon Wing", 3, A, AIR, UR.SCOUT_RECON, 210, 95, 970, "Scout - stealth recon", {"personal_shield": 240}),
		_u("ha_air3_arc_repair_wing", "Arc Repair Wing", 3, A, AIR, UR.ENGINEER, 380, 170, 1950, "Engineer - repairs in flight", {"personal_shield": 490}),
	# --- AIR T4 ---
		_u("ha_air4_sunspear_interceptor_wing", "Sunspear Interceptor Wing", 4, A, AIR, UR.INTERCEPTOR, 990, 590, 4150, "Interceptor - sunspear lances", {"personal_shield": 1050}),
		_u("ha_air4_corona_gunship", "Corona Gunship", 4, A, AIR, UR.GUNSHIP, 1200, 720, 7550, "Gunship - corona beams", {"personal_shield": 1900}),
		_u("ha_air4_zenith_shield_carrier", "Zenith Shield Carrier", 4, A, AIR, UR.MOBILE_SHIELD, 1550, 930, 6800, "Mobile shield - airborne shield carrier", {"shield_strength": 23000, "shield_recharge": 442, "shield_radius": 40}),
		_u("ha_air4_nova_lance_bomber", "Nova Lance Bomber", 4, A, AIR, UR.BOMBER, 1300, 780, 8300, "Bomber - nova lance bombs", {"personal_shield": 2100}),
		_u("ha_air4_aegis_lifter", "Aegis Lifter", 4, A, AIR, UR.TRANSPORT, 880, 530, 9050, "Transport - shielded heavy lifter", {"personal_shield": 2250}),
	# --- AIR T5 ---
		_u("ha_helion_sun_lance", "Helion Sun-Lance", 5, A, AIR, UR.EXPERIMENTAL, 15400, 10800, 81000, "Experimental - mountain-scale orbital beam platform", {"personal_shield": 20250}),
		_u("ha_air5_seraph_escort_fighter", "Seraph Escort Fighter", 5, A, AIR, UR.INTERCEPTOR, 3950, 2750, 17800, "Interceptor - elite energy escort", {"personal_shield": 4450}),
		_u("ha_air5_dawnfall_beam_bomber", "Dawnfall Beam Bomber", 5, A, AIR, UR.BOMBER, 5300, 3700, 35650, "Bomber - beam-bomber lance", {"personal_shield": 8900}),
		_u("ha_air5_halo_sky_bastion", "Halo Sky-Bastion", 5, A, AIR, UR.MOBILE_SHIELD, 6150, 4300, 29150, "Mobile shield - airborne bastion shield", {"shield_strength": 60000, "shield_recharge": 1008, "shield_radius": 70}),
		_u("ha_air5_lens_aerial_artillery", "Lens Aerial Artillery", 5, A, AIR, UR.ARTILLERY, 4850, 3400, 22700, "Artillery - aerial prism artillery", {"personal_shield": 5700}),
	# --- YRD T1 ---
		_u("ha_yrd1_lumen_skiff", "Lumen Skiff", 1, S, YRD, UR.ASSAULT, 80, 10, 1200, "Assault - beam skiff", {"personal_shield": 300}),
		_u("ha_yrd1_spark_picket", "Spark Picket", 1, S, YRD, UR.ANTI_AIR, 70, 5, 950, "Anti-air - pulse-laser AA boat", {"personal_shield": 240}),
		_u("ha_yrd1_sonar_pulse_cutter", "Sonar Pulse Cutter", 1, S, YRD, UR.ANTI_SUB, 80, 10, 1050, "Anti-sub - pulse depth beams", {"personal_shield": 260}),
		_u("ha_yrd1_aegis_buoy_cutter", "Aegis Buoy Cutter", 1, S, YRD, UR.MOBILE_SHIELD, 110, 10, 1050, "Mobile shield - shield buoy boat", {"shield_strength": 1200, "shield_recharge": 30, "shield_radius": 14}),
		_u("ha_yrd1_glint_scout_boat", "Glint Scout Boat", 1, S, YRD, UR.SCOUT_RECON, 40, 5, 480, "Scout - coastal recon", {"personal_shield": 120}),
	# --- YRD T2 ---
		_u("ha_yrd2_photon_corvette", "Photon Corvette", 2, S, YRD, UR.ASSAULT, 220, 65, 3150, "Assault - photon cannons", {"personal_shield": 790}),
		_u("ha_yrd2_lance_frigate", "Lance Frigate", 2, S, YRD, UR.ANTI_AIR, 200, 60, 2550, "Anti-air - laser AA lances", {"personal_shield": 640}),
		_u("ha_yrd2_halo_shield_frigate", "Halo Shield Frigate", 2, S, YRD, UR.MOBILE_SHIELD, 310, 95, 2850, "Mobile shield - fleet ward bubble", {"shield_strength": 3500, "shield_recharge": 79, "shield_radius": 20}),
		_u("ha_yrd2_prism_gunboat", "Prism Gunboat", 2, S, YRD, UR.ARTILLERY, 250, 75, 2200, "Artillery - prism bombard", {"personal_shield": 550}),
		_u("ha_yrd2_pulse_sub_hunter", "Pulse Sub-Hunter", 2, S, YRD, UR.ANTI_SUB, 220, 65, 2850, "Anti-sub - sonic pulse torpedoes", {"personal_shield": 710}),
	# --- YRD T3 ---
		_u("ha_yrd3_radiant_cruiser", "Radiant Cruiser", 3, S, YRD, UR.ASSAULT, 610, 270, 8900, "Assault - plasma batteries", {"personal_shield": 2200}),
		_u("ha_yrd3_solar_aa_destroyer", "Solar AA Destroyer", 3, S, YRD, UR.ANTI_AIR, 550, 250, 7150, "Anti-air - solar AA batteries", {"personal_shield": 1800}),
		_u("ha_yrd3_aegis_barrier_cruiser", "Aegis Barrier Cruiser", 3, S, YRD, UR.MOBILE_SHIELD, 850, 380, 8000, "Mobile shield - fleet barrier", {"shield_strength": 8800, "shield_recharge": 185, "shield_radius": 28}),
		_u("ha_yrd3_prism_bombard_ship", "Prism Bombard Ship", 3, S, YRD, UR.ARTILLERY, 670, 300, 6250, "Artillery - prism bombard", {"personal_shield": 1550}),
		_u("ha_yrd3_arc_tender", "Arc Tender", 3, S, YRD, UR.ENGINEER, 550, 250, 7150, "Engineer - repairs and rearms", {"personal_shield": 1800}),
		_u("ha_yrd3_lumen_landing_hover", "Lumen Landing Hover", 3, AM, YRD, UR.AMPHIBIOUS, 670, 300, 9800, "Amphibious - energy landing craft", {"personal_shield": 2450}),
	# --- YRD T4 ---
		_u("ha_yrd4_corona_battlecruiser", "Corona Battlecruiser", 4, S, YRD, UR.ASSAULT, 1600, 960, 27700, "Assault - corona beams", {"personal_shield": 6900}),
		_u("ha_yrd4_zenith_aa_cruiser", "Zenith AA Cruiser", 4, S, YRD, UR.ANTI_AIR, 1450, 870, 22200, "Anti-air - zenith AA arrays", {"personal_shield": 5550}),
		_u("ha_yrd4_bastion_shield_flagship", "Bastion Shield Flagship", 4, S, YRD, UR.MOBILE_SHIELD, 2250, 1350, 24950, "Mobile shield - flagship shield dome", {"shield_strength": 23000, "shield_recharge": 442, "shield_radius": 40}),
		_u("ha_yrd4_sunspear_prism_monitor", "Sunspear Prism Monitor", 4, S, YRD, UR.ARTILLERY, 1750, 1050, 19400, "Artillery - prism monitor", {"personal_shield": 4850}),
		_u("ha_yrd4_deepglow_submarine", "Deepglow Submarine", 4, S, YRD, UR.ANTI_SUB, 1600, 960, 24950, "Anti-sub - plasma torpedoes", {"personal_shield": 6250}),
	# --- YRD T5 ---
		_u("ha_abyssal_radiance", "Abyssal Radiance Dreadnought", 5, S, YRD, UR.EXPERIMENTAL, 22400, 15700, 297000, "Experimental - mountain-scale beam dreadnought", {"personal_shield": 74250}),
		_u("ha_yrd5_seraph_shield_carrier", "Seraph Shield Carrier", 5, S, YRD, UR.MOBILE_SHIELD, 8950, 6250, 106900, "Mobile shield - carrier shield lattice", {"shield_strength": 60000, "shield_recharge": 1008, "shield_radius": 70}),
		_u("ha_yrd5_dawnlance_aa_battleship", "Dawnlance AA Battleship", 5, S, YRD, UR.ANTI_AIR, 5750, 4000, 95050, "Anti-air - dawnlance AA", {"personal_shield": 23750}),
		_u("ha_yrd5_prismatic_bombard_barge", "Prismatic Bombard Barge", 5, S, YRD, UR.ARTILLERY, 7050, 4950, 83150, "Artillery - planetary prism bombard", {"personal_shield": 20800}),
		_u("ha_yrd5_tidelight_hunter", "Tidelight Hunter", 5, S, YRD, UR.ANTI_SUB, 6400, 4500, 106900, "Anti-sub - deep plasma hunter", {"personal_shield": 26700}),
	# --- DEP: dedicated METAL SUPPLY hover skiffs (raw ore + refined metal only) ---
		_u("ha_dep1_metal_supply_skiff", "Metal Supply Skiff", 1, A, DEP, UR.LOGISTICS_CARRIER, 25, 5, 420, "Metal supply - ore + refined metal only", {"carrier_mode": LM.ALL_IN_ONE, "carrier_capacity": 3, "logistics_specialty": "metal_supply"}),
		_u("ha_dep3_prism_ore_skiff", "Prism Ore Skiff", 3, A, DEP, UR.LOGISTICS_CARRIER, 160, 60, 3100, "Metal supply - prism-hulled ore skiff", {"carrier_mode": LM.ALL_IN_ONE, "carrier_capacity": 9, "logistics_specialty": "metal_supply"}),
	]
