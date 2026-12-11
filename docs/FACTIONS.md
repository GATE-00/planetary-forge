# Planetary Forge - Factions

> Generated from `scripts/factions/faction_database.gd` by `tools/gen_factions_doc.gd` - edit the database, then regenerate.

Four factions with distinct themes. **Every faction fields Land, Air and Sea units in every tier (T1-T5)** and owns a
Barracks, Vehicle Factory, Airfield and Shipyard. Each faction moves metal with its **own logistics system**
(`FactionTypes.LogisticsMode`) - there are no conveyor belts. See [ECONOMY.md](ECONOMY.md) for the metal pipeline.

## Cumulative in-place factory upgrades

Every production building (`FactoryBuilding`: Barracks, Vehicle Factory, Airfield, Shipyard, Logistics Depot) starts at
`tech_tier = 1` and upgrades **in place** up to Tier 5 (`upgrade_to_tier()` / timed `start_upgrade()`, paying metal, alloy and
energy). A building at Tier N builds **every unit of tiers 1..N** for its faction and role; units above its tier are
rejected by `queue_unit()`. Each (faction, building, tier) offers **5-8 purpose-built units**.

| Target tier | Refined metal | Alloy | Energy (total) | Time |
|---|---|---|---|---|
| T2 | 40 | 8 | 300 | 12 s |
| T3 | 90 | 30 | 900 | 20 s |
| T4 | 200 | 90 | 2500 | 35 s |
| T5 | 400 | 200 | 7000 | 60 s |

## Asymmetry at a glance

| | **Terran Vanguard** | **Helios Ascendancy** | **Zephyr Collective** | **Ironclad Syndicate** |
|---|---|---|---|---|
| Logistics | Haul Truck Route | All-in-One Monolith | Cargo Airship Route | Rail Track + Freight Trains |
| Mobile shield tiers | T2 x1, T3 x1, T4 x1 | T1 x4, T2 x4, T3 x3, T4 x4, T5 x4 | T2 x1, T3 x3, T4 x1, T5 x2 | T3 x1, T5 x1 (stationary only) |
| Strongest mobile shield (strength / recharge s) | Bastion Shield Mobile: 11000 / 176 | Radiant Bulwark Legion: 60000 / 1008 | Zenith Flicker Bastion: 25000 / 350 | Siege Bastion Crawler: 35000 / 490 |
| Mountain climbing | none | none | every land unit (53) | none |
| Combat units | 114 | 108 | 109 | 107 |
| Roles used | 17 / 18 | 15 / 18 | 16 / 18 | 15 / 18 |
| Doctrine | Balanced combined arms; moderate shields from T2; AA, missiles, artillery, amphibious/naval versatility | Early, multi-tier, best-in-class mobile shields; laser AA, prism artillery, beams; no ballistic flak | Air supremacy; rich early Airfield; ridge artillery / AA spiders; light flicker shields from T3 + airborne projectors | Mobile shields ONLY at T3 and T5 (T5 shield works only while stationary); heavy flak, siege artillery, swarm automatons |

### Units per production building and tier

**Terran Vanguard**

| Building | T1 | T2 | T3 | T4 | T5 | Total |
|---|---|---|---|---|---|---|
| Barracks | 5 | 6 | 6 | 5 | 5 | 27 |
| Vehicle Factory | 6 | 6 | 6 | 7 | 6 | 31 |
| Airfield | 5 | 6 | 6 | 5 | 5 | 27 |
| Shipyard | 5 | 6 | 7 | 5 | 6 | 29 |
| Logistics Depot | 1 | 1 | 1 | 1 | 1 | 5 |

**Helios Ascendancy**

| Building | T1 | T2 | T3 | T4 | T5 | Total |
|---|---|---|---|---|---|---|
| Barracks | 5 | 6 | 6 | 5 | 5 | 27 |
| Vehicle Factory | 6 | 6 | 6 | 6 | 6 | 30 |
| Airfield | 5 | 5 | 5 | 5 | 5 | 25 |
| Shipyard | 5 | 5 | 6 | 5 | 5 | 26 |

**Zephyr Collective**

| Building | T1 | T2 | T3 | T4 | T5 | Total |
|---|---|---|---|---|---|---|
| Barracks | 5 | 5 | 6 | 5 | 5 | 26 |
| Vehicle Factory | 5 | 5 | 6 | 6 | 5 | 27 |
| Airfield | 6 | 6 | 7 | 6 | 6 | 31 |
| Shipyard | 5 | 5 | 5 | 5 | 5 | 25 |
| Logistics Depot | 1 | 1 | 1 | 1 | 1 | 5 |

**Ironclad Syndicate**

| Building | T1 | T2 | T3 | T4 | T5 | Total |
|---|---|---|---|---|---|---|
| Barracks | 5 | 5 | 6 | 5 | 5 | 26 |
| Vehicle Factory | 6 | 5 | 6 | 6 | 6 | 29 |
| Airfield | 5 | 5 | 5 | 5 | 5 | 25 |
| Shipyard | 5 | 6 | 6 | 5 | 5 | 27 |
| Logistics Depot | 1 | 1 | 1 | 1 | 1 | 5 |

### Role availability by tier (units across all production buildings)

Each cell lists how many units of that role the faction fields at that tier (`.` = none), showing which roles unlock when.

**Terran Vanguard**

| Role | T1 | T2 | T3 | T4 | T5 |
|---|---|---|---|---|---|
| Assault | 3 | 3 | 3 | 3 | 3 |
| Scout / Recon | 4 | 2 | . | 1 | 1 |
| Anti-Air | 2 | 4 | 3 | 3 | 3 |
| Artillery | 2 | 2 | 3 | 3 | 1 |
| Mobile Missile | 2 | 3 | 3 | 2 | 2 |
| Mobile Shield | . | 1 | 1 | 1 | . |
| Engineer | 2 | 1 | 3 | 2 | 3 |
| Amphibious | 1 | 2 | 1 | 1 | . |
| Stealth / EMP | . | . | 2 | . | . |
| Sniper / Rail | . | 1 | . | 1 | . |
| Anti-Sub | 1 | 1 | 1 | 1 | 1 |
| Gunship | 1 | 1 | 1 | 1 | 1 |
| Interceptor | 1 | 1 | 1 | 1 | 1 |
| Bomber | 1 | 1 | 1 | 1 | 1 |
| Transport | 1 | 1 | 2 | 1 | 1 |
| Experimental | . | . | . | . | 4 |
| Logistics Carrier | 1 | 1 | 1 | 1 | 1 |

**Helios Ascendancy**

| Role | T1 | T2 | T3 | T4 | T5 |
|---|---|---|---|---|---|
| Assault | 3 | 3 | 3 | 3 | 2 |
| Scout / Recon | 4 | 1 | 1 | . | . |
| Anti-Air | 3 | 3 | 3 | 3 | 3 |
| Artillery | 2 | 2 | 3 | 2 | 4 |
| Mobile Shield | 4 | 4 | 3 | 4 | 4 |
| Engineer | 1 | 1 | 4 | 2 | 2 |
| Amphibious | . | . | 1 | . | . |
| Stealth / EMP | . | 3 | 1 | . | . |
| Sniper / Rail | . | 1 | 1 | 2 | . |
| Anti-Sub | 1 | 1 | . | 1 | 1 |
| Gunship | 1 | 1 | 1 | 1 | . |
| Interceptor | 1 | 1 | 1 | 1 | 1 |
| Bomber | . | . | 1 | 1 | 1 |
| Transport | 1 | 1 | . | 1 | . |
| Experimental | . | . | . | . | 3 |

**Zephyr Collective**

| Role | T1 | T2 | T3 | T4 | T5 |
|---|---|---|---|---|---|
| Assault | 3 | 3 | 3 | 3 | 3 |
| Scout / Recon | 4 | . | 2 | 1 | . |
| Anti-Air | 4 | 3 | 3 | 4 | 3 |
| Artillery | 2 | 1 | 3 | 1 | 2 |
| Mobile Missile | 1 | 3 | 2 | 2 | 1 |
| Mobile Shield | . | 1 | 3 | 1 | 2 |
| Engineer | 2 | 1 | 3 | 2 | 1 |
| Stealth / EMP | . | 3 | . | 1 | 1 |
| Sniper / Rail | . | 1 | . | 2 | . |
| Anti-Sub | 1 | 1 | . | . | 1 |
| Gunship | 1 | 1 | 1 | 1 | 1 |
| Interceptor | 1 | 1 | 1 | 1 | 1 |
| Bomber | 1 | 1 | 1 | 1 | 1 |
| Transport | 1 | 1 | 2 | 2 | 1 |
| Experimental | . | . | . | . | 3 |
| Logistics Carrier | 1 | 1 | 1 | 1 | 1 |

**Ironclad Syndicate**

| Role | T1 | T2 | T3 | T4 | T5 |
|---|---|---|---|---|---|
| Assault | 3 | 3 | 3 | 3 | 3 |
| Scout / Recon | 3 | 2 | . | . | . |
| Artillery | 3 | 3 | 3 | 3 | 3 |
| Mobile Missile | 2 | 2 | 3 | 3 | 1 |
| Mobile Shield | . | . | 1 | . | 1 |
| Engineer | 2 | 3 | 2 | 2 | 1 |
| Flak | 4 | 4 | 4 | 4 | 4 |
| Stealth / EMP | . | . | 1 | . | . |
| Anti-Sub | 1 | 1 | 1 | . | 1 |
| Gunship | 1 | 1 | 1 | 1 | 1 |
| Interceptor | . | . | 1 | . | . |
| Bomber | 1 | 1 | 1 | 1 | 1 |
| Transport | 1 | 1 | 2 | 1 | 1 |
| Experimental | . | . | . | 3 | 4 |
| Logistics Carrier | 1 | 1 | 1 | 1 | 1 |

| Faction | Theme | Logistics | T5 signature |
|---|---|---|---|
| **Terran Vanguard** | Jack of All Trades, Master of None | Haul Truck Route | Vanguard Juggernaut Exo-Legion, Bastion Dreadnought, Aegis Sky-Fortress, Citadel Super-Carrier |
| **Helios Ascendancy** | Energy Weapons & Layered Energy Defense | All-in-One Monolith | Solaris Archon, Helion Sun-Lance, Abyssal Radiance Dreadnought |
| **Zephyr Collective** | Air Supremacy & Mountain-Climbing Spider Bots | Cargo Airship Route | Apex Ridge-Strider, Sky-Sovereign Mothership, Typhoon Sea-Carrier |
| **Ironclad Syndicate** | Hyper-Automation, Logistics & Heavy Attrition | Rail Track + Freight Trains | Iron Legion Mega-Automaton, World-Foundry Behemoth, Smog-Titan Sky-Barge, Megaforge Sea Platform |

## Tiers

- **T1 Light / Infantry**
- **T2 Armored / Air / Naval**
- **T3 Heavy / Siege**
- **T4 Sub-Experimental**
- **T5 Mountain-Scale Experimental**

## Unit domains & traversal

| Domain | Plains / Forest / Hills | Mountains | Shallow / Deep sea |
|---|---|---|---|
| LAND | yes | only `can_climb_mountains` (Zephyr spider walkers) | no |
| AIR | yes | yes | yes |
| SEA | no | no | yes |
| AMPHIBIOUS | yes | no | yes |

## Production roles (`FactoryBuilding.FactoryRole`)

Each role builds its own unit class; the exact rosters per faction and tier are listed below (the short ids are the
generic prototype classes spawned for each role).

| Role | Unit class |
|---|---|
| Barracks / Garrison | infantry |
| Vehicle Factory | tank, spider |
| Airfield / Hangar | air |
| Shipyard / Drydock | naval |
| Logistics Depot | haul_truck, cargo_airship, freight_train |

---

## Terran Vanguard - *Jack of All Trades, Master of None*

Balanced combined arms: reliable ballistic/kinetic firepower, adaptable modular bases, solid walls, turrets and shields, steady adjacency bonuses across the board.

**Logistics:** Haul Truck Route

**Faction mechanics**

- Modular Doctrine: every adjacency bonus +10% (no specialty, no weakness).
- Combined Arms: +10% damage while land, air and sea units fight within 80 m of each other.
- Field Engineering: walls, turrets and shields build 25% faster.
- Haul Truck logistics: flexible trucks drive between extractors, smelters and storage - no track needed, medium capacity, blocked by mountains and seas.

### T1 Light / Infantry

**Barracks - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Rifleman Battalion** | Land | Assault | 1.2 m | 480 | 50 / 5 | assault rifles + AT rockets  |
| **Scout Patrol** | Land | Scout / Recon | 1.2 m | 190 | 25 / 0 | marksman recon, wide sight  |
| **Stinger Team Battalion** | Land | Anti-Air | 1.2 m | 380 | 45 / 5 | shoulder-fired SAMs  |
| **Mortar Section** | Land | Artillery | 1.2 m | 340 | 55 / 5 | 60 mm mortars  |
| **Combat Engineer Platoon** | Land | Engineer | 1.2 m | 380 | 45 / 5 | repairs and builds fortifications  |

**Vehicle Factory - T1 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Warden MBT** | Land | Assault | 4 m | 600 | 50 / 5 | 105 mm cannon  |
| **Ranger Scout Buggy** | Land | Scout / Recon | 4 m | 240 | 25 / 0 | fast recon, radar ping  |
| **Hawk Mobile AA** | Land | Anti-Air | 4 m | 480 | 45 / 5 | twin 25 mm AA  |
| **Hammer Mobile Artillery** | Land | Artillery | 4 m | 420 | 55 / 5 | self-propelled 155 mm  |
| **Lancer Missile Truck** | Land | Mobile Missile | 4 m | 450 | 55 / 5 | ATGM + rocket rack  |
| **Pioneer Construction Rig** | Land | Engineer | 4 m | 480 | 45 / 5 | field builder, repairs  |

**Airfield - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Sparrow VTOL Scout** | Air | Scout / Recon | 3 m | 140 | 30 / 5 | fast recon, wide radar  |
| **Falcon Interceptor** | Air | Interceptor | 3 m | 200 | 50 / 5 | air-to-air missiles  |
| **Wasp Gunship** | Air | Gunship | 3 m | 360 | 60 / 5 | chin gun + rockets  |
| **Hornet Light Bomber** | Air | Bomber | 3 m | 400 | 65 / 5 | light bomb load  |
| **Skiff Transport** | Air | Transport | 3 m | 430 | 45 / 5 | carries a battalion  |

**Shipyard - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Picket Corvette** | Sea | Assault | 18 m | 1300 | 80 / 10 | twin 40 mm  |
| **Depthwatch Patrol Boat** | Sea | Anti-Sub | 18 m | 1200 | 80 / 10 | depth charges  |
| **Seahawk Hovercraft** | Amphibious | Amphibious | 18 m | 1450 | 90 / 10 | hovers across land and sea  |
| **Skiff Missile Boat** | Sea | Mobile Missile | 18 m | 990 | 90 / 10 | anti-ship missiles  |
| **Gull Scout Cutter** | Sea | Scout / Recon | 18 m | 530 | 40 / 5 | coastal recon  |

**Logistics Depot - T1 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Haul Truck** | Land | Logistics Carrier | 3.6 m | 430 | 20 / 0 | 3 metal per trip `[Carries 3]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T1 Basic Metal Extractor** | Economy | - | Extracts raw metal ore; +12.5% per adjacent Metal Storage (cap +50%). |
| **Power Generator** | Economy | - | Grid power; boosts adjacent factories, smelters and defenses. |
| **Metal Storage** | Economy | - | Buffers metal and boosts adjacent extractors. |
| **Truck Depot (Logistics Depot)** | Logistics | Logistics Depot | Builds Haul Trucks; each adds +5% truck-route capacity. |
| **Barracks / Garrison** | Production | Barracks / Garrison | Trains Rifleman Battalions. |
| **Vehicle Factory** | Production | Vehicle Factory | Builds MBTs, APCs and armor. |
| **Airfield / Hangar** | Production | Airfield / Hangar | Builds VTOLs, gunships and bombers. |
| **Shipyard / Drydock** | Production | Shipyard / Drydock | Coastal dry-dock for warships. |
| **Point Defense Turret** | Defense | - | Ballistic turret; fire-rate bonus from adjacent power. |
| **Fortified Wall** | Defense | - | Fortifies adjacent defenses (+15% each). |

### T2 Armored / Air / Naval

**Barracks - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Marine Assault Battalion** | Land | Assault | 1.2 m | 1300 | 140 / 40 | rifles + frag launchers  |
| **Javelin Missile Battalion** | Land | Mobile Missile | 1.2 m | 960 | 150 / 45 | man-portable guided missiles  |
| **Skyhook AA Battalion** | Land | Anti-Air | 1.2 m | 1000 | 130 / 40 | quad-tube SAM teams  |
| **Marksman Overwatch Battalion** | Land | Sniper / Rail | 1.2 m | 640 | 130 / 40 | anti-materiel rifles  |
| **Field Engineer Corps** | Land | Engineer | 1.2 m | 1000 | 130 / 40 | fast repair, mine laying  |
| **Pathfinder Recon Battalion** | Land | Scout / Recon | 1.2 m | 510 | 70 / 20 | drone-assisted scouting  |

**Vehicle Factory - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Bulwark Heavy Tank** | Land | Assault | 5.5 m | 1600 | 140 / 40 | 120 mm smoothbore  |
| **Sentinel Mobile Shield** | Land | Mobile Shield | 5.5 m | 1450 | 200 / 60 | moderate shield bubble `[Mobile Shield 1600]` |
| **Phalanx AA Tank** | Land | Anti-Air | 5.5 m | 1300 | 130 / 40 | autocannon + SAM  |
| **Thunder Howitzer** | Land | Artillery | 5.5 m | 1100 | 150 / 45 | armored 155 mm howitzer  |
| **Harpoon Missile Launcher** | Land | Mobile Missile | 5.5 m | 1200 | 150 / 45 | long-range tactical missiles  |
| **Otter Amphibious APC** | Amphibious | Amphibious | 5.5 m | 1750 | 150 / 45 | swims, carries infantry  |

**Airfield - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Kestrel Fighter** | Air | Interceptor | 4.5 m | 530 | 140 / 40 | dogfighter  |
| **Cobra Gunship** | Air | Gunship | 4.5 m | 960 | 170 / 50 | rocket pods  |
| **Lancer Strike Bomber** | Air | Bomber | 4.5 m | 1050 | 180 / 55 | precision bombs  |
| **Raven Recon Drone** | Air | Scout / Recon | 4.5 m | 380 | 75 / 20 | long-range recon drone  |
| **Mule VTOL Transport** | Air | Transport | 4.5 m | 1150 | 120 / 35 | carries vehicles  |
| **Skyguard AA Flyer** | Air | Anti-Air | 4.5 m | 770 | 140 / 40 | AA missiles vs. aircraft  |

**Shipyard - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Warden Frigate** | Sea | Assault | 30 m | 3500 | 220 / 65 | dual-purpose guns  |
| **Trident Sub-Hunter** | Sea | Anti-Sub | 30 m | 3150 | 220 / 65 | torpedoes + sonar  |
| **Longshot Missile Destroyer** | Sea | Mobile Missile | 30 m | 2650 | 250 / 75 | long-range missile cells  |
| **Skyshield Escort** | Sea | Anti-Air | 30 m | 2800 | 200 / 60 | naval SAM + flak  |
| **Marlin Landing Hovercraft** | Amphibious | Amphibious | 30 m | 3850 | 250 / 75 | assault landing craft  |
| **Bombard Gunboat** | Sea | Artillery | 30 m | 2450 | 250 / 75 | shore bombardment  |

**Logistics Depot - T2 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Heavy Hauler** | Land | Logistics Carrier | 5 m | 1150 | 50 / 15 | 6 metal per trip `[Carries 6]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T2 Industrial Extractor** | Economy | - | 2.2x extraction. |
| **Smelter / Refinery** | Economy | - | Raw ore -> refined metal. |
| **Shield Generator** | Defense | - | Standard energy dome. |
| **Flak Battery** | Defense | - | Anti-air flak. |

### T3 Heavy / Siege

**Barracks - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Powered Armor Battalion** | Land | Assault | 1.4 m | 3600 | 380 / 170 | exo-armor + heavy rifles  |
| **Hellfire Rocket Battalion** | Land | Mobile Missile | 1.4 m | 2700 | 420 / 190 | backpack rocket pods  |
| **Tracker AA Battalion** | Land | Anti-Air | 1.4 m | 2900 | 340 / 150 | radar-guided AA missiles  |
| **Siege Mortar Battalion** | Land | Artillery | 1.4 m | 2500 | 420 / 190 | 120 mm heavy mortars  |
| **Combat Medic-Engineer Corps** | Land | Engineer | 1.4 m | 2900 | 340 / 150 | field repair + heal aura  |
| **Shadow Commando Battalion** | Land | Stealth / EMP | 1.4 m | 2150 | 380 / 170 | cloaked raiders, EMP charges  |

**Vehicle Factory - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Marauder Siege Tank** | Land | Assault | 8 m | 4500 | 380 / 170 | 150 mm siege cannon  |
| **Skysweeper Mobile AA** | Land | Anti-Air | 8 m | 3600 | 340 / 150 | radar AA + missile pods  |
| **Colossus Rocket Artillery** | Land | Artillery | 8 m | 3150 | 420 / 190 | MLRS salvos  |
| **Hydra Missile Platform** | Land | Mobile Missile | 8 m | 3400 | 420 / 190 | multi-tube cruise missiles  |
| **Mule Amphibious Assault** | Amphibious | Amphibious | 8 m | 4950 | 420 / 190 | amphibious heavy gun carrier  |
| **Redoubt Command Engineer** | Land | Engineer | 8 m | 3600 | 340 / 150 | fast fortification builder  |

**Airfield - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Harrier Air-Superiority Fighter** | Air | Interceptor | 8 m | 1500 | 380 / 170 | BVR missiles  |
| **Warhawk Gunship** | Air | Gunship | 8 m | 2700 | 460 / 210 | heavy cannons + rockets  |
| **Thunderbolt Bomber** | Air | Bomber | 8 m | 2950 | 500 / 220 | carpet bombs  |
| **Condor Heavy Transport** | Air | Transport | 8 m | 3250 | 330 / 150 | carries heavy vehicles  |
| **Specter EW Drone** | Air | Stealth / EMP | 8 m | 1600 | 420 / 190 | jams radar, EMP burst  |
| **Dropship Repair Wing** | Air | Engineer | 8 m | 2150 | 380 / 170 | repairs units in the field  |

**Shipyard - T3 (7 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Sentinel Cruiser** | Sea | Assault | 70 m | 9900 | 610 / 270 | heavy naval guns  |
| **Aegis Shield Cruiser** | Sea | Mobile Shield | 70 m | 8900 | 850 / 380 | fleet shield bubble `[Mobile Shield 4400]` |
| **Hammerhead Missile Cruiser** | Sea | Mobile Missile | 70 m | 7400 | 670 / 300 | VLS missile cells  |
| **Bombardier Artillery Ship** | Sea | Artillery | 70 m | 6950 | 670 / 300 | long-range shore bombardment  |
| **Seawall AA Cruiser** | Sea | Anti-Air | 70 m | 7900 | 550 / 250 | area air defense  |
| **Leviathan Landing Ship** | Sea | Transport | 70 m | 11900 | 490 / 220 | carries a vehicle company  |
| **Silent Hunter Submarine** | Sea | Anti-Sub | 70 m | 8900 | 610 / 270 | stealth torpedoes  |

**Logistics Depot - T3 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Convoy Rig** | Land | Logistics Carrier | 8 m | 3250 | 140 / 65 | 12 metal per trip `[Carries 12]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T3 Deep-Core Mantle Extractor** | Economy | - | 4.0x extraction. |
| **Component Fabricator** | Economy | - | Refined metal -> alloy components. |
| **Artillery Emplacement** | Defense | - | Long-range base defense. |
| **Heavy Shipyard** | Production | - | Builds destroyers and capital ships. |

### T4 Sub-Experimental

**Barracks - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Heavy Exo-Frame Battalion** | Land | Assault | 3.3 m | 11200 | 1000 / 600 | autocannon exo-frames  |
| **Rail Marksman Battalion** | Land | Sniper / Rail | 3.3 m | 5600 | 900 / 540 | man-portable rail rifles  |
| **Skybreaker AA Battalion** | Land | Anti-Air | 3.3 m | 8950 | 900 / 540 | burst AA missiles  |
| **Mortar Walker Battalion** | Land | Artillery | 3.3 m | 7850 | 1100 / 660 | walker-mounted siege mortars  |
| **Fortress Engineer Battalion** | Land | Engineer | 3.3 m | 8950 | 900 / 540 | rapid wall + turret deploy  |

**Vehicle Factory - T4 (7 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Goliath Assault Walker** | Land | Assault | 15.4 m | 14000 | 1000 / 600 | dual heavy autocannons  |
| **Bastion Shield Mobile** | Land | Mobile Shield | 15.4 m | 12600 | 1400 / 840 | medium shield bubble `[Mobile Shield 11000]` |
| **Ravager Mobile AA** | Land | Anti-Air | 15.4 m | 11200 | 900 / 540 | heavy SAM battery  |
| **Titan Siege Gun** | Land | Artillery | 15.4 m | 9800 | 1100 / 660 | rail-assisted howitzer  |
| **Cyclone MLRS Platform** | Land | Mobile Missile | 15.4 m | 10500 | 1100 / 660 | ballistic missile salvos  |
| **Sapper Super-Engineer** | Land | Engineer | 15.4 m | 11200 | 900 / 540 | mobile factory-grade builder  |
| **Kraken Amphibious Walker** | Amphibious | Amphibious | 15.4 m | 15400 | 1100 / 660 | swimming heavy assault walker  |

**Airfield - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Eagle Interceptor Wing** | Air | Interceptor | 13.2 m | 4600 | 990 / 590 | squadron air-to-air missiles  |
| **Reaper Gunship** | Air | Gunship | 13.2 m | 8400 | 1200 / 720 | heavy cannon + missile pods  |
| **Hammerhead Heavy Bomber** | Air | Bomber | 13.2 m | 9250 | 1300 / 780 | bunker-buster bombs  |
| **Atlas Heavy Lifter** | Air | Transport | 13.2 m | 10100 | 880 / 530 | lifts sub-experimentals  |
| **Watcher AWACS** | Air | Scout / Recon | 13.2 m | 3350 | 550 / 330 | map-wide radar  |

**Shipyard - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Dominion Battlecruiser** | Sea | Assault | 60.5 m | 30800 | 1600 / 960 | triple heavy turrets  |
| **Typhoon AA Cruiser** | Sea | Anti-Air | 60.5 m | 24650 | 1450 / 870 | layered naval AA  |
| **Trident Missile Submarine** | Sea | Mobile Missile | 60.5 m | 23100 | 1750 / 1050 | submerged missile launch  |
| **Siege Monitor** | Sea | Artillery | 60.5 m | 21550 | 1750 / 1050 | super-heavy bombard guns  |
| **Hunter-Killer Submarine** | Sea | Anti-Sub | 60.5 m | 27700 | 1600 / 960 | deep torpedoes  |

**Logistics Depot - T4 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Mega Hauler** | Land | Logistics Carrier | 14 m | 10100 | 360 / 220 | 24 metal per trip `[Carries 24]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Experimental Gantry** | Production | - | Assembles sub-experimentals. |
| **Strategic Missile Defense** | Defense | - | Intercepts strategic missiles. |

### T5 Mountain-Scale Experimental

**Barracks - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Vanguard Juggernaut Exo-Legion** | Land | Experimental | 14 m | 120000 | 14000 / 9800 | mountain-scale exo-suit host  |
| **Paladin Elite Battalion** | Land | Assault | 7.7 m | 48000 | 4000 / 2800 | elite power-armor line  |
| **Orbital Spotter Battalion** | Land | Scout / Recon | 7.7 m | 19200 | 2000 / 1400 | designates targets for artillery  |
| **Stormcaller AA Legion** | Land | Anti-Air | 7.7 m | 38400 | 3600 / 2500 | saturation SAM barrage  |
| **Siege Engineer Legion** | Land | Engineer | 7.7 m | 38400 | 3600 / 2500 | instant fortification kits  |

**Vehicle Factory - T5 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Bastion Dreadnought** | Land | Experimental | 95 m | 150000 | 14000 / 9800 | mountain-scale ballistic dreadnought  |
| **Warlord Super-Heavy Tank** | Land | Assault | 52.25 m | 60000 | 4000 / 2800 | triple heavy cannons  |
| **Siege Titan Artillery** | Land | Artillery | 52.25 m | 42000 | 4400 / 3100 | orbital-range mass cannon  |
| **Skyfall AA Fortress** | Land | Anti-Air | 52.25 m | 48000 | 3600 / 2500 | layered SAM + flak walls  |
| **Hellstorm Missile Carrier** | Land | Mobile Missile | 52.25 m | 45000 | 4400 / 3100 | strategic missile barrage  |
| **Forge Engineer Crawler** | Land | Engineer | 52.25 m | 48000 | 3600 / 2500 | builds T3 structures in the field  |

**Airfield - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Aegis Sky-Fortress** | Air | Experimental | 120 m | 90000 | 15400 / 10800 | flying fortress with AA + bombs  |
| **Valkyrie Escort Fighter** | Air | Interceptor | 66 m | 19800 | 3950 / 2750 | elite air-to-air escort  |
| **Armageddon Strategic Bomber** | Air | Bomber | 66 m | 39600 | 5300 / 3700 | planetary-range heavy bombs  |
| **Ironwing Gunship Carrier** | Air | Gunship | 66 m | 36000 | 4850 / 3400 | gunship carrier  |
| **Leviathan Troop Lifter** | Air | Transport | 66 m | 43200 | 3500 / 2450 | lifts whole battalions  |

**Shipyard - T5 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Citadel Super-Carrier** | Sea | Experimental | 230 m | 330000 | 22400 / 15700 | mountain-scale carrier  |
| **Bulwark Battleship** | Sea | Assault | 126.5 m | 132000 | 6400 / 4500 | nine heavy guns  |
| **Armada Command Cruiser** | Sea | Anti-Air | 126.5 m | 105600 | 5750 / 4000 | fleet-wide AA umbrella  |
| **Fleet Support Ship** | Sea | Engineer | 126.5 m | 105600 | 5750 / 4000 | repairs and resupplies fleets  |
| **Tidal Wave Missile Barge** | Sea | Mobile Missile | 126.5 m | 99000 | 7050 / 4950 | strategic missile salvos  |
| **Deepwatch Sub-Killer Flagship** | Sea | Anti-Sub | 126.5 m | 118800 | 6400 / 4500 | anti-submarine flagship  |

**Logistics Depot - T5 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Planet-Crawler Convoy** | Land | Logistics Carrier | 30 m | 43200 | 1450 / 1000 | 48 metal per trip `[Carries 48]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Bulwark Citadel** | Superweapon | - | Fortress-superweapon with a Hammerfall strategic railgun. |

---

## Helios Ascendancy - *Energy Weapons & Layered Energy Defense*

Directed-energy lasers, plasma and particle beams; superior overlapping Fresnel shield domes; high-efficiency solar/fusion reactors with amplified Power-to-Defense and Power-to-Factory adjacency; sleek dark-obsidian with cyan/gold glow.

**Logistics:** All-in-One Monolith

**Faction mechanics**

- Power Amplification: Power Generator adjacency bonuses x1.5 (factories, shields, beam turrets).
- Layered Shields: overlapping shield domes share 25% of incoming damage.
- Beam Weapons: no ammunition, damage scales with grid satisfaction.
- All-in-One Monolith logistics: a single sealed facility extracts, refines and stores metal with zero exposed transit lines (high power draw).

### T1 Light / Infantry

**Barracks - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Beam Trooper Battalion** | Land | Assault | 1.2 m | 430 | 50 / 5 | focused laser rifles  |
| **Lumen Scout Squad** | Land | Scout / Recon | 1.2 m | 170 | 25 / 0 | light-amplified recon  |
| **Spark AA Battalion** | Land | Anti-Air | 1.2 m | 350 | 45 / 5 | pulse-laser AA  |
| **Ward-Bearer Shield Battalion** | Land | Mobile Shield | 1.2 m | 390 | 70 / 5 | infantry shield-projector battalion `[Mobile Shield 1200]` |
| **Prism Mortar Team** | Land | Artillery | 1.2 m | 300 | 55 / 5 | light prism-lance artillery  |

**Vehicle Factory - T1 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Lumen Light Tank** | Land | Assault | 4 m | 540 | 50 / 5 | beam cannon  |
| **Glint Skimmer** | Land | Scout / Recon | 4 m | 220 | 25 / 0 | hover scout  |
| **Spark Mobile AA** | Land | Anti-Air | 4 m | 430 | 45 / 5 | pulse-laser AA  |
| **Prism Artillery Cart** | Land | Artillery | 4 m | 380 | 55 / 5 | prism lance  |
| **Aegis Shield Carrier** | Land | Mobile Shield | 4 m | 490 | 70 / 5 | early shield projector `[Mobile Shield 1200]` |
| **Arc Utility Rig** | Land | Engineer | 4 m | 430 | 45 / 5 | energy builder  |

**Airfield - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Lumen Scout Drone** | Air | Scout / Recon | 3 m | 130 | 30 / 5 | photon recon drone  |
| **Spark Interceptor** | Air | Interceptor | 3 m | 180 | 50 / 5 | pulse lasers  |
| **Flare Gunship** | Air | Gunship | 3 m | 320 | 60 / 5 | beam + plasma  |
| **Aegis Drone Projector** | Air | Mobile Shield | 3 m | 290 | 75 / 10 | airborne shield drone `[Mobile Shield 1200]` |
| **Beam Skiff** | Air | Transport | 3 m | 390 | 45 / 5 | energy-hull transport  |

**Shipyard - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Lumen Skiff** | Sea | Assault | 18 m | 1200 | 80 / 10 | beam skiff  |
| **Spark Picket** | Sea | Anti-Air | 18 m | 950 | 70 / 5 | pulse-laser AA boat  |
| **Sonar Pulse Cutter** | Sea | Anti-Sub | 18 m | 1050 | 80 / 10 | pulse depth beams  |
| **Aegis Buoy Cutter** | Sea | Mobile Shield | 18 m | 1050 | 110 / 10 | shield buoy boat `[Mobile Shield 1200]` |
| **Glint Scout Boat** | Sea | Scout / Recon | 18 m | 480 | 40 / 5 | coastal recon  |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Monolith All-in-One Metal Facility** | Economy | - | Extracts, refines and stores metal in one sealed building; 18 energy/s; +25% per adjacent Power Generator (cap +100%). |
| **Solar Array** | Economy | - | Efficient power; amplified Power-to-Defense adjacency. |
| **Capacitor Bank** | Economy | - | Stores energy; boosts adjacent beam turrets. |
| **Beam Relay Pylon** | Logistics | - | Links grid sectors (power only - metal never leaves a Monolith). |
| **Sanctum Garrison (Barracks)** | Production | Barracks / Garrison | Trains shielded Beam Trooper Cohorts. |
| **Prism Vehicle Foundry** | Production | Vehicle Factory | Builds hover-tanks and beam tanks. |
| **Aerie Airfield** | Production | Airfield / Hangar | Builds interceptors and gunships. |
| **Lagoon Shipyard** | Production | Shipyard / Drydock | Builds skimmers and cruisers. |
| **Beam Turret** | Defense | - | Laser point defense; +50% from adjacent power. |
| **Fresnel Shield Generator** | Defense | - | Overlapping shield dome. |

### T2 Armored / Air / Naval

**Barracks - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Pulse Rifle Battalion** | Land | Assault | 1.2 m | 1150 | 140 / 40 | rapid-pulse rifles  |
| **Flare Lancer AA Battalion** | Land | Anti-Air | 1.2 m | 920 | 130 / 40 | laser AA lances  |
| **Halo Shield Battalion** | Land | Mobile Shield | 1.2 m | 1050 | 200 / 60 | layered ward projectors `[Mobile Shield 3500]` |
| **Mirror Sniper Cell** | Land | Sniper / Rail | 1.2 m | 580 | 130 / 40 | beam snipers  |
| **Photon Engineer Corps** | Land | Engineer | 1.2 m | 920 | 130 / 40 | energy-weave repair  |
| **Glint Infiltrator Squad** | Land | Stealth / EMP | 1.2 m | 690 | 140 / 40 | refraction cloaks, EMP flash  |

**Vehicle Factory - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Photon Tank** | Land | Assault | 5.5 m | 1450 | 140 / 40 | photon cannon  |
| **Halo Mobile Shield** | Land | Mobile Shield | 5.5 m | 1300 | 200 / 60 | layered shield bubble `[Mobile Shield 3500]` |
| **Lance AA Walker** | Land | Anti-Air | 5.5 m | 1150 | 130 / 40 | laser AA lances  |
| **Prism Howitzer** | Land | Artillery | 5.5 m | 1000 | 150 / 45 | long-range prism artillery  |
| **Mirage EMP Skimmer** | Land | Stealth / EMP | 5.5 m | 860 | 140 / 40 | EMP pulse + cloak  |
| **Beam Skirmisher** | Land | Scout / Recon | 5.5 m | 580 | 70 / 20 | fast beam raider  |

**Airfield - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Photon Interceptor** | Air | Interceptor | 4.5 m | 480 | 140 / 40 | photon cannons  |
| **Prism Gunship** | Air | Gunship | 4.5 m | 860 | 170 / 50 | prism beams  |
| **Halo Escort Projector** | Air | Mobile Shield | 4.5 m | 780 | 220 / 65 | airborne ward projector `[Mobile Shield 3500]` |
| **Mirage EMP Wing** | Air | Stealth / EMP | 4.5 m | 520 | 150 / 45 | EMP bombs + cloak  |
| **Spark Lifter** | Air | Transport | 4.5 m | 1050 | 120 / 35 | hover lifter  |

**Shipyard - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Photon Corvette** | Sea | Assault | 30 m | 3150 | 220 / 65 | photon cannons  |
| **Lance Frigate** | Sea | Anti-Air | 30 m | 2550 | 200 / 60 | laser AA lances  |
| **Halo Shield Frigate** | Sea | Mobile Shield | 30 m | 2850 | 310 / 95 | fleet ward bubble `[Mobile Shield 3500]` |
| **Prism Gunboat** | Sea | Artillery | 30 m | 2200 | 250 / 75 | prism bombard  |
| **Pulse Sub-Hunter** | Sea | Anti-Sub | 30 m | 2850 | 220 / 65 | sonic pulse torpedoes  |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Fusion Reactor** | Economy | - | High-output power plant. |
| **Monolith Mk II** | Economy | - | Doubles monolith throughput. |
| **Prism Tower** | Defense | - | Chained beam defense. |

### T3 Heavy / Siege

**Barracks - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Radiant Guard Battalion** | Land | Assault | 1.4 m | 3250 | 380 / 170 | plasma carbines + ward armor  |
| **Solar Lance AA Battalion** | Land | Anti-Air | 1.4 m | 2600 | 340 / 150 | sun-lance AA  |
| **Aegis Ward Battalion** | Land | Mobile Shield | 1.4 m | 2900 | 530 / 240 | aegis ward projectors `[Mobile Shield 8800]` |
| **Prism Siege Battalion** | Land | Artillery | 1.4 m | 2250 | 420 / 190 | prism artillery teams  |
| **Arc Engineer Corps** | Land | Engineer | 1.4 m | 2600 | 340 / 150 | arc-welding repair  |
| **Mirage Phantom Battalion** | Land | Stealth / EMP | 1.4 m | 1950 | 380 / 170 | phase-cloak assassins  |

**Vehicle Factory - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Radiant Siege Tank** | Land | Assault | 8 m | 4050 | 380 / 170 | plasma siege cannon  |
| **Aegis Barrier Walker** | Land | Mobile Shield | 8 m | 3650 | 530 / 240 | large barrier projector `[Mobile Shield 8800]` |
| **Solar Lance AA Mobile** | Land | Anti-Air | 8 m | 3250 | 340 / 150 | solar AA lances  |
| **Prism Siege Artillery** | Land | Artillery | 8 m | 2850 | 420 / 190 | prism siege array  |
| **Refraction Sniper Tank** | Land | Sniper / Rail | 8 m | 2000 | 340 / 150 | refracted beam sniper  |
| **Flux Engineer** | Land | Engineer | 8 m | 3250 | 340 / 150 | flux repair + build  |

**Airfield - T3 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Radiant Interceptor** | Air | Interceptor | 8 m | 1350 | 380 / 170 | plasma lance  |
| **Lancer Beam Gunship** | Air | Gunship | 8 m | 2450 | 460 / 210 | sustained beam  |
| **Solar Strike Bomber** | Air | Bomber | 8 m | 2650 | 500 / 220 | solar-bomb payload  |
| **Specter Recon Wing** | Air | Scout / Recon | 8 m | 970 | 210 / 95 | stealth recon  |
| **Arc Repair Wing** | Air | Engineer | 8 m | 1950 | 380 / 170 | repairs in flight  |

**Shipyard - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Radiant Cruiser** | Sea | Assault | 70 m | 8900 | 610 / 270 | plasma batteries  |
| **Solar AA Destroyer** | Sea | Anti-Air | 70 m | 7150 | 550 / 250 | solar AA batteries  |
| **Aegis Barrier Cruiser** | Sea | Mobile Shield | 70 m | 8000 | 850 / 380 | fleet barrier `[Mobile Shield 8800]` |
| **Prism Bombard Ship** | Sea | Artillery | 70 m | 6250 | 670 / 300 | prism bombard  |
| **Arc Tender** | Sea | Engineer | 70 m | 7150 | 550 / 250 | repairs and rearms  |
| **Lumen Landing Hover** | Amphibious | Amphibious | 70 m | 9800 | 670 / 300 | energy landing craft  |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Aegis Heavy Shield** | Defense | - | Large layered dome. |
| **Particle Battery** | Defense | - | Long-range particle cannon. |
| **Stellar Forge** | Production | - | Builds T3 beam units. |

### T4 Sub-Experimental

**Barracks - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Plasma Exo-Knight Battalion** | Land | Assault | 3.3 m | 10100 | 1000 / 600 | plasma blades + shields  |
| **Sunspear Sniper Battalion** | Land | Sniper / Rail | 3.3 m | 5050 | 900 / 540 | solar-lance snipers  |
| **Corona Shield Battalion** | Land | Mobile Shield | 3.3 m | 9050 | 1400 / 840 | corona ward arrays `[Mobile Shield 23000]` |
| **Zenith AA Exo-Battalion** | Land | Anti-Air | 3.3 m | 8050 | 900 / 540 | zenith laser batteries  |
| **Flux Engineer Battalion** | Land | Engineer | 3.3 m | 8050 | 900 / 540 | flux-forge builders  |

**Vehicle Factory - T4 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Corona Beam Walker** | Land | Assault | 15.4 m | 12600 | 1000 / 600 | dual corona beams  |
| **Bastion Shield Projector** | Land | Mobile Shield | 15.4 m | 11350 | 1400 / 840 | heavy bubble projector `[Mobile Shield 23000]` |
| **Sunspear AA Walker** | Land | Anti-Air | 15.4 m | 10100 | 900 / 540 | sunspear AA lattice  |
| **Helios Prism Cannon** | Land | Artillery | 15.4 m | 8800 | 1100 / 660 | super prism cannon  |
| **Nova Lens Sniper** | Land | Sniper / Rail | 15.4 m | 6300 | 900 / 540 | nova-lens sniper  |
| **Arc Command Engineer** | Land | Engineer | 15.4 m | 10100 | 900 / 540 | command builder  |

**Airfield - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Sunspear Interceptor Wing** | Air | Interceptor | 13.2 m | 4150 | 990 / 590 | sunspear lances  |
| **Corona Gunship** | Air | Gunship | 13.2 m | 7550 | 1200 / 720 | corona beams  |
| **Zenith Shield Carrier** | Air | Mobile Shield | 13.2 m | 6800 | 1550 / 930 | airborne shield carrier `[Mobile Shield 23000]` |
| **Nova Lance Bomber** | Air | Bomber | 13.2 m | 8300 | 1300 / 780 | nova lance bombs  |
| **Aegis Lifter** | Air | Transport | 13.2 m | 9050 | 880 / 530 | shielded heavy lifter  |

**Shipyard - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Corona Battlecruiser** | Sea | Assault | 60.5 m | 27700 | 1600 / 960 | corona beams  |
| **Zenith AA Cruiser** | Sea | Anti-Air | 60.5 m | 22200 | 1450 / 870 | zenith AA arrays  |
| **Bastion Shield Flagship** | Sea | Mobile Shield | 60.5 m | 24950 | 2250 / 1350 | flagship shield dome `[Mobile Shield 23000]` |
| **Sunspear Prism Monitor** | Sea | Artillery | 60.5 m | 19400 | 1750 / 1050 | prism monitor  |
| **Deepglow Submarine** | Sea | Anti-Sub | 60.5 m | 24950 | 1600 / 960 | plasma torpedoes  |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Ascension Gantry** | Production | - | Builds sub-experimentals. |
| **Orbital Shield Mirror** | Defense | - | Projects a shield from orbit. |

### T5 Mountain-Scale Experimental

**Barracks - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ascended Seraph Battalion** | Land | Assault | 7.7 m | 43200 | 4000 / 2800 | winged plasma-lance elites  |
| **Radiant Bulwark Legion** | Land | Mobile Shield | 7.7 m | 38900 | 5600 / 3900 | legion-scale ward lattice `[Mobile Shield 60000]` |
| **Sunfire Skyguard Legion** | Land | Anti-Air | 7.7 m | 34550 | 3600 / 2500 | sunfire AA arrays  |
| **Dawn Prism Legion** | Land | Artillery | 7.7 m | 30250 | 4400 / 3100 | prism artillery legion  |
| **Lightweaver Engineer Legion** | Land | Engineer | 7.7 m | 34550 | 3600 / 2500 | light-forged structures  |

**Vehicle Factory - T5 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Solaris Archon** | Land | Experimental | 95 m | 135000 | 14000 / 9800 | mountain-scale plasma colossus  |
| **Dawnbreaker Beam Colossus** | Land | Assault | 52.25 m | 54000 | 4000 / 2800 | continuous beam batteries  |
| **Aegis Citadel Walker** | Land | Mobile Shield | 52.25 m | 48600 | 5600 / 3900 | walking citadel shield `[Mobile Shield 60000]` |
| **Sunburst AA Colossus** | Land | Anti-Air | 52.25 m | 43200 | 3600 / 2500 | sunburst AA array  |
| **Prismatic Siege Engine** | Land | Artillery | 52.25 m | 37800 | 4400 / 3100 | prism planet-siege array  |
| **Lightforge Engineer Walker** | Land | Engineer | 52.25 m | 43200 | 3600 / 2500 | forges T4 structures  |

**Airfield - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Helion Sun-Lance** | Air | Experimental | 120 m | 81000 | 15400 / 10800 | mountain-scale orbital beam platform  |
| **Seraph Escort Fighter** | Air | Interceptor | 66 m | 17800 | 3950 / 2750 | elite energy escort  |
| **Dawnfall Beam Bomber** | Air | Bomber | 66 m | 35650 | 5300 / 3700 | beam-bomber lance  |
| **Halo Sky-Bastion** | Air | Mobile Shield | 66 m | 29150 | 6150 / 4300 | airborne bastion shield `[Mobile Shield 60000]` |
| **Lens Aerial Artillery** | Air | Artillery | 66 m | 22700 | 4850 / 3400 | aerial prism artillery  |

**Shipyard - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Abyssal Radiance Dreadnought** | Sea | Experimental | 230 m | 297000 | 22400 / 15700 | mountain-scale beam dreadnought  |
| **Seraph Shield Carrier** | Sea | Mobile Shield | 126.5 m | 106900 | 8950 / 6250 | carrier shield lattice `[Mobile Shield 60000]` |
| **Dawnlance AA Battleship** | Sea | Anti-Air | 126.5 m | 95050 | 5750 / 4000 | dawnlance AA  |
| **Prismatic Bombard Barge** | Sea | Artillery | 126.5 m | 83150 | 7050 / 4950 | planetary prism bombard  |
| **Tidelight Hunter** | Sea | Anti-Sub | 126.5 m | 106900 | 6400 / 4500 | deep plasma hunter  |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Solar Crown** | Superweapon | - | Superweapon: focused solar beam from an orbital mirror ring. |

---

## Zephyr Collective - *Air Supremacy & Mountain-Climbing Spider Bots*

Dominant VTOL, interceptor, gunship and strategic bomber air wing paired with all-terrain Spider-Bot ground units - the ONLY faction whose ground units can climb and fight across impassable mountains. Ridge-top ambushes, light forward airbases, mobility over static armor.

**Logistics:** Cargo Airship Route

**Faction mechanics**

- Ridge Walkers: all Zephyr land units are spider bots with can_climb_mountains = true.
- High Ground: +20% range and +15% damage while standing on MOUNTAINS or HILLS.
- Forward Airbases: air pads build anywhere, even on hill tops; aircraft rearm 40% faster.
- Cargo Airship logistics: low-capacity airships fly straight over mountains and seas (immune to terrain, vulnerable to AA).

### T1 Light / Infantry

**Barracks - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Recon Spider-Swarm** | Land | Scout / Recon | 1.2 m | 160 | 25 / 0 | scouting spiderlings `[Mountain Climber]` |
| **Skitter Rifle Squad** | Land | Assault | 1.2 m | 410 | 50 / 5 | light rifles, climbs ridges `[Mountain Climber]` |
| **Ridge Mortar Spiders** | Land | Artillery | 1.2 m | 290 | 55 / 5 | ridge-perched mortars `[Mountain Climber]` |
| **Skylance AA Spiderlings** | Land | Anti-Air | 1.2 m | 330 | 45 / 5 | AA from high ground `[Mountain Climber]` |
| **Web-Weaver Engineers** | Land | Engineer | 1.2 m | 330 | 45 / 5 | silk-line builders `[Mountain Climber]` |

**Vehicle Factory - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Skitter Light Walker** | Land | Assault | 4 m | 510 | 50 / 5 | autocannon spider `[Mountain Climber]` |
| **Pathfinder Strider** | Land | Scout / Recon | 4 m | 200 | 25 / 0 | fast scout strider `[Mountain Climber]` |
| **Crag AA Spider** | Land | Anti-Air | 4 m | 410 | 45 / 5 | early ridge AA `[Mountain Climber]` |
| **Ridge Mortar Strider** | Land | Artillery | 4 m | 360 | 55 / 5 | mortar strider `[Mountain Climber]` |
| **Tether Engineer Spider** | Land | Engineer | 4 m | 410 | 45 / 5 | climbing builder `[Mountain Climber]` |

**Airfield - T1 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Wisp VTOL** | Air | Scout / Recon | 3 m | 110 | 30 / 5 | fast stealth recon  |
| **Zephyr Dart Interceptor** | Air | Interceptor | 3 m | 150 | 50 / 5 | dart missiles  |
| **Gale Gunship** | Air | Gunship | 3 m | 280 | 60 / 5 | light rockets  |
| **Updraft Light Bomber** | Air | Bomber | 3 m | 300 | 65 / 5 | light bombs  |
| **Breeze Skiff** | Air | Transport | 3 m | 330 | 45 / 5 | spider transport  |
| **Pinprick AA Flyer** | Air | Anti-Air | 3 m | 220 | 50 / 5 | AA missiles  |

**Shipyard - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Gull Scout** | Sea | Scout / Recon | 18 m | 450 | 40 / 5 | coastal recon  |
| **Spray Gunboat** | Sea | Assault | 18 m | 1100 | 80 / 10 | light guns  |
| **Skerry AA Boat** | Sea | Anti-Air | 18 m | 900 | 70 / 5 | AA boat  |
| **Reef Sub-Chaser** | Sea | Anti-Sub | 18 m | 1000 | 80 / 10 | depth charges  |
| **Tide Skimmer Missile Boat** | Sea | Mobile Missile | 18 m | 840 | 90 / 10 | missile boat  |

**Logistics Depot - T1 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Cargo Airship** | Air | Logistics Carrier | 3.6 m | 370 | 20 / 0 | 1.5 metal per trip `[Carries 1]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T1 Basic Metal Extractor** | Economy | - | Light extractor; can be built on hills. |
| **Wind Turbine** | Economy | - | Power; +25% output on hills/mountains. |
| **Metal Silo** | Economy | - | Storage; boosts adjacent extractors. |
| **Airship Dock (Logistics Depot)** | Logistics | Logistics Depot | Builds Cargo Airships; each adds +5% airship-route capacity. |
| **Swarm Nest (Barracks)** | Production | Barracks / Garrison | Hatches Recon Spider-Swarms. |
| **Spider Hatchery (Vehicle Factory)** | Production | Vehicle Factory | Builds Talon spider-bot walkers. |
| **Forward Air Pad (Airfield)** | Production | Airfield / Hangar | Builds and rearms aircraft. |
| **Hydrofoil Marina (Shipyard)** | Production | Shipyard / Drydock | Builds hydrofoils and frigates. |
| **AA Missile Nest** | Defense | - | Anti-air missiles. |
| **Sensor Spire** | Defense | - | Long-range radar. |

### T2 Armored / Air / Naval

**Barracks - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Crag Skirmisher Battalion** | Land | Assault | 1.2 m | 1100 | 140 / 40 | rifles + grapple lines `[Mountain Climber]` |
| **Cliff Missile Spiders** | Land | Mobile Missile | 1.2 m | 820 | 150 / 45 | cliff-top missile teams `[Mountain Climber]` |
| **Updraft AA Spiders** | Land | Anti-Air | 1.2 m | 870 | 130 / 40 | updraft SAMs `[Mountain Climber]` |
| **Silkshot Sniper Spiders** | Land | Sniper / Rail | 1.2 m | 540 | 130 / 40 | ridge snipers `[Mountain Climber]` |
| **Shadow Stalker Spiders** | Land | Stealth / EMP | 1.2 m | 650 | 140 / 40 | cloaked ambushers `[Mountain Climber]` |

**Vehicle Factory - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ridgewalker Assault Strider** | Land | Assault | 5.5 m | 1350 | 140 / 40 | dual autocannons `[Mountain Climber]` |
| **Cliffhanger Missile Strider** | Land | Mobile Missile | 5.5 m | 1000 | 150 / 45 | ridge missile launcher `[Mountain Climber]` |
| **Aloft Mobile AA** | Land | Anti-Air | 5.5 m | 1100 | 130 / 40 | AA missile strider `[Mountain Climber]` |
| **Ridge Howitzer Strider** | Land | Artillery | 5.5 m | 950 | 150 / 45 | ridge artillery `[Mountain Climber]` |
| **Stalker EMP Strider** | Land | Stealth / EMP | 5.5 m | 820 | 140 / 40 | EMP + cloak `[Mountain Climber]` |

**Airfield - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Gust Interceptor** | Air | Interceptor | 4.5 m | 400 | 140 / 40 | swift interceptors  |
| **Squall Gunship** | Air | Gunship | 4.5 m | 730 | 170 / 50 | gun + rockets  |
| **Cloudburst Bomber** | Air | Bomber | 4.5 m | 810 | 180 / 55 | bomb bays  |
| **Mistwing Stealth Raider** | Air | Stealth / EMP | 4.5 m | 440 | 150 / 45 | stealth raid, EMP  |
| **Tailwind Transport** | Air | Transport | 4.5 m | 880 | 120 / 35 | vehicle lifter  |
| **Halo Projector Drone** | Air | Mobile Shield | 4.5 m | 660 | 220 / 65 | airborne flicker projector `[Mobile Shield 1100]` |

**Shipyard - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Squall Corvette** | Sea | Assault | 30 m | 3000 | 220 / 65 | corvette guns  |
| **Mistral AA Frigate** | Sea | Anti-Air | 30 m | 2400 | 200 / 60 | AA frigate  |
| **Cutwater Missile Frigate** | Sea | Mobile Missile | 30 m | 2250 | 250 / 75 | missile frigate  |
| **Fathom Sub-Hunter** | Sea | Anti-Sub | 30 m | 2700 | 220 / 65 | torpedoes  |
| **Sailwright Tender** | Sea | Engineer | 30 m | 2400 | 200 / 60 | naval repair  |

**Logistics Depot - T2 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Skybarge Hauler** | Air | Logistics Carrier | 5 m | 980 | 50 / 15 | 3 metal per trip `[Carries 3]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T2 Industrial Extractor** | Economy | - | 2.2x extraction. |
| **Smelter / Refinery** | Economy | - | Raw ore -> refined metal. |
| **Ridge Battery** | Defense | - | Mountain-top missile emplacement. |

### T3 Heavy / Siege

**Barracks - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ridgeback Assault Battalion** | Land | Assault | 1.4 m | 3050 | 380 / 170 | armored spiders `[Mountain Climber]` |
| **Peak Mortar Battalion** | Land | Artillery | 1.4 m | 2150 | 420 / 190 | summit mortars `[Mountain Climber]` |
| **Gale AA Spiders** | Land | Anti-Air | 1.4 m | 2450 | 340 / 150 | gale AA missiles `[Mountain Climber]` |
| **Flicker-Shield Spiders** | Land | Mobile Shield | 1.4 m | 2750 | 530 / 240 | light flicker shields `[Mobile Shield 3200]` `[Mountain Climber]` |
| **Thread-Mender Engineers** | Land | Engineer | 1.4 m | 2450 | 340 / 150 | spider-silk repair `[Mountain Climber]` |
| **Pass-Runner Recon Battalion** | Land | Scout / Recon | 1.4 m | 1200 | 190 / 85 | fast pass scouts `[Mountain Climber]` |

**Vehicle Factory - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Stormcrag Heavy Strider** | Land | Assault | 8 m | 3800 | 380 / 170 | heavy cannon strider `[Mountain Climber]` |
| **Flicker-Shield Strider** | Land | Mobile Shield | 8 m | 3450 | 530 / 240 | light flicker shield `[Mobile Shield 3200]` `[Mountain Climber]` |
| **Highland Rocket Strider** | Land | Mobile Missile | 8 m | 2850 | 420 / 190 | rocket strider `[Mountain Climber]` |
| **Cloudpiercer AA Strider** | Land | Anti-Air | 8 m | 3050 | 340 / 150 | heavy AA strider `[Mountain Climber]` |
| **Skyline Siege Strider** | Land | Artillery | 8 m | 2700 | 420 / 190 | siege artillery strider `[Mountain Climber]` |
| **Silkline Engineer Strider** | Land | Engineer | 8 m | 3050 | 340 / 150 | bridge-line builder `[Mountain Climber]` |

**Airfield - T3 (7 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Cyclone Air-Superiority Fighter** | Air | Interceptor | 8 m | 1150 | 380 / 170 | elite fighters  |
| **Tempest Gunship** | Air | Gunship | 8 m | 2050 | 460 / 210 | heavy gunship  |
| **Thunderhead Heavy Bomber** | Air | Bomber | 8 m | 2250 | 500 / 220 | heavy payload  |
| **Skyline Recon Wing** | Air | Scout / Recon | 8 m | 830 | 210 / 95 | recon  |
| **Skyhook Heavy Lifter** | Air | Transport | 8 m | 2500 | 330 / 150 | heavy lifter  |
| **Weaver Repair Drones** | Air | Engineer | 8 m | 1650 | 380 / 170 | aerial repair  |
| **Auroral Shield Kite** | Air | Mobile Shield | 8 m | 1850 | 590 / 270 | kite-borne shield `[Mobile Shield 3200]` |

**Shipyard - T3 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Gale Cruiser** | Sea | Assault | 70 m | 8400 | 610 / 270 | cruiser guns  |
| **Anvil AA Cruiser** | Sea | Anti-Air | 70 m | 6750 | 550 / 250 | AA cruiser  |
| **Typhoon Missile Cruiser** | Sea | Mobile Missile | 70 m | 6300 | 670 / 300 | missile cruiser  |
| **Stormbreaker Bombard Ship** | Sea | Artillery | 70 m | 5900 | 670 / 300 | bombard  |
| **Skydeck Escort Carrier** | Sea | Transport | 70 m | 10100 | 490 / 220 | drone carrier  |

**Logistics Depot - T3 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Cloudfreighter** | Air | Logistics Carrier | 8 m | 2750 | 140 / 65 | 6 metal per trip `[Carries 6]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Component Fabricator** | Economy | - | Refined metal -> alloy components. |
| **Heavy Airfield** | Production | - | Builds strategic bombers. |
| **Flak Web** | Defense | - | Area-denial flak. |

### T4 Sub-Experimental

**Barracks - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Warden Spider Battalion** | Land | Assault | 3.3 m | 9500 | 1000 / 600 | heavy spider line `[Mountain Climber]` |
| **Spire Sniper Battalion** | Land | Sniper / Rail | 3.3 m | 4750 | 900 / 540 | long-range rail snipers `[Mountain Climber]` |
| **Stormcall AA Battalion** | Land | Anti-Air | 3.3 m | 7600 | 900 / 540 | storm AA `[Mountain Climber]` |
| **Summit Rocket Spiders** | Land | Mobile Missile | 3.3 m | 7150 | 1100 / 660 | high-ground rockets `[Mountain Climber]` |
| **Skyhook Engineer Battalion** | Land | Engineer | 3.3 m | 7600 | 900 / 540 | cliffside builders `[Mountain Climber]` |

**Vehicle Factory - T4 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Peakbreaker Assault Walker** | Land | Assault | 15.4 m | 11900 | 1000 / 600 | peak-breaking cannon `[Mountain Climber]` |
| **Aurora Flicker-Shield Walker** | Land | Mobile Shield | 15.4 m | 10700 | 1400 / 840 | flicker shield bubble `[Mobile Shield 9000]` `[Mountain Climber]` |
| **Thunderhead AA Walker** | Land | Anti-Air | 15.4 m | 9500 | 900 / 540 | thunderhead AA `[Mountain Climber]` |
| **Ridge Bombard Walker** | Land | Artillery | 15.4 m | 8350 | 1100 / 660 | ridge bombard `[Mountain Climber]` |
| **Summit Rail Sniper Walker** | Land | Sniper / Rail | 15.4 m | 5950 | 900 / 540 | rail sniper `[Mountain Climber]` |
| **Tendril Engineer Walker** | Land | Engineer | 15.4 m | 9500 | 900 / 540 | tendril builder `[Mountain Climber]` |

**Airfield - T4 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Storm Fighter Wing** | Air | Interceptor | 13.2 m | 3550 | 990 / 590 | squadron fighters  |
| **Maelstrom Gunship** | Air | Gunship | 13.2 m | 6450 | 1200 / 720 | gunship  |
| **Anvilcloud Bomber** | Air | Bomber | 13.2 m | 7050 | 1300 / 780 | bomber  |
| **Stratus AWACS** | Air | Scout / Recon | 13.2 m | 2550 | 550 / 330 | map radar  |
| **Cirrus Lifter** | Air | Transport | 13.2 m | 7700 | 880 / 530 | lifter  |
| **Typhoon AA Flyer** | Air | Anti-Air | 13.2 m | 5150 | 990 / 590 | AA flyer  |

**Shipyard - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Tempest Battlecruiser** | Sea | Assault | 60.5 m | 26200 | 1600 / 960 | battlecruiser guns  |
| **Cyclone AA Cruiser** | Sea | Anti-Air | 60.5 m | 20950 | 1450 / 870 | AA cruiser  |
| **Monsoon Missile Cruiser** | Sea | Mobile Missile | 60.5 m | 19650 | 1750 / 1050 | missile cruiser  |
| **Maelstrom Drone Carrier** | Sea | Transport | 60.5 m | 31400 | 1300 / 780 | drone carrier  |
| **Abyss Raider Submarine** | Sea | Stealth / EMP | 60.5 m | 15700 | 1600 / 960 | stealth submarine  |

**Logistics Depot - T4 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Stratus Freight Zeppelin** | Air | Logistics Carrier | 14 m | 8550 | 360 / 220 | 12 metal per trip `[Carries 12]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Skyforge Gantry** | Production | - | Builds sub-experimentals. |
| **Storm Jamming Tower** | Defense | - | Jams enemy radar and missiles. |

### T5 Mountain-Scale Experimental

**Barracks - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Elder Spider Legion** | Land | Assault | 7.7 m | 40800 | 4000 / 2800 | elder armored spiders `[Mountain Climber]` |
| **Stormweaver AA Legion** | Land | Anti-Air | 7.7 m | 32650 | 3600 / 2500 | storm AA legion `[Mountain Climber]` |
| **Highland Barrage Legion** | Land | Artillery | 7.7 m | 28550 | 4400 / 3100 | highland rocket barrage `[Mountain Climber]` |
| **Mistveil Stalker Legion** | Land | Stealth / EMP | 7.7 m | 24500 | 4000 / 2800 | mist-cloak stalkers `[Mountain Climber]` |
| **Loom-Mother Engineer Legion** | Land | Engineer | 7.7 m | 32650 | 3600 / 2500 | brood-builders `[Mountain Climber]` |

**Vehicle Factory - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Apex Ridge-Strider** | Land | Experimental | 95 m | 127500 | 14000 / 9800 | mountain-scale spider colossus `[Mountain Climber]` |
| **Mountain-Eater Walker** | Land | Assault | 52.25 m | 51000 | 4000 / 2800 | siege-cannon walker `[Mountain Climber]` |
| **Zenith Flicker Bastion** | Land | Mobile Shield | 52.25 m | 45900 | 5600 / 3900 | flicker bastion shield `[Mobile Shield 25000]` `[Mountain Climber]` |
| **Stormfront AA Spider-Fortress** | Land | Anti-Air | 52.25 m | 40800 | 3600 / 2500 | AA spider fortress `[Mountain Climber]` |
| **Highland Artillery Strider** | Land | Artillery | 52.25 m | 35700 | 4400 / 3100 | highland planetary artillery `[Mountain Climber]` |

**Airfield - T5 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Sky-Sovereign Mothership** | Air | Experimental | 120 m | 68850 | 15400 / 10800 | mountain-scale flying carrier  |
| **Tornado Strike Wing** | Air | Bomber | 66 m | 30300 | 5300 / 3700 | strike wing  |
| **Stormrider Escort Fighter** | Air | Interceptor | 66 m | 15150 | 3950 / 2750 | elite escorts  |
| **Ozone Shield Mothership** | Air | Mobile Shield | 66 m | 24800 | 6150 / 4300 | airborne shield mothership `[Mobile Shield 25000]` |
| **Hurricane Gunship Carrier** | Air | Gunship | 66 m | 27550 | 4850 / 3400 | gunship carrier  |
| **Jetstream Airlifter** | Air | Transport | 66 m | 33050 | 3500 / 2450 | mass lifter  |

**Shipyard - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Typhoon Sea-Carrier** | Sea | Experimental | 230 m | 280500 | 22400 / 15700 | mountain-scale sea carrier  |
| **Hurricane Battleship** | Sea | Assault | 126.5 m | 112200 | 6400 / 4500 | battleship guns  |
| **Whirlwind AA Dreadnought** | Sea | Anti-Air | 126.5 m | 89750 | 5750 / 4000 | AA dreadnought  |
| **Stormfront Missile Barge** | Sea | Mobile Missile | 126.5 m | 84150 | 7050 / 4950 | missile barge  |
| **Riptide Sub-Hunter** | Sea | Anti-Sub | 126.5 m | 101000 | 6400 / 4500 | sub-hunter  |

**Logistics Depot - T5 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Jetstream Mega-Airship** | Air | Logistics Carrier | 30 m | 36700 | 1450 / 1000 | 24 metal per trip `[Carries 24]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Tempest Spire** | Superweapon | - | Superweapon: weather-control spire calling lightning storms. |

---

## Ironclad Syndicate - *Hyper-Automation, Logistics & Heavy Attrition*

Dyson Sphere Program-style dense industrial automation, high-throughput rail freight, heavy physical armor and kinetic flak over shields, cheap mass-produced automaton battalions and rolling artillery.

**Logistics:** Rail Track + Freight Trains

**Faction mechanics**

- Assembly Lines: every adjacent production building +10% speed (stacking dense blocks).
- Plated Hulls: +40% armor, -50% shields on every unit.
- Attrition Doctrine: unit costs -20%, wrecks are reclaimed for 50% metal.
- Rail Track logistics: lay physical tracks, then run high-capacity armored freight trains - the highest bulk throughput.

### T1 Light / Infantry

**Barracks - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Automaton Battalion** | Land | Assault | 1.2 m | 600 | 50 / 5 | riveted autorifles  |
| **Scrap Flak Gunners** | Land | Flak | 1.2 m | 510 | 45 / 5 | flak guns  |
| **Sapper Drone Swarm** | Land | Engineer | 1.2 m | 480 | 45 / 5 | repair + demolition drones  |
| **Rivet Mortar Crew** | Land | Artillery | 1.2 m | 420 | 55 / 5 | crude mortars  |
| **Locust Rocket Squad** | Land | Mobile Missile | 1.2 m | 450 | 55 / 5 | rocket racks  |

**Vehicle Factory - T1 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Bruiser Assault Tank** | Land | Assault | 4 m | 750 | 50 / 5 | heavy cannon  |
| **Smokestack Flak Truck** | Land | Flak | 4 m | 640 | 45 / 5 | flak truck  |
| **Rivet Light Howitzer** | Land | Artillery | 4 m | 520 | 55 / 5 | light howitzer  |
| **Crawler Scout** | Land | Scout / Recon | 4 m | 300 | 25 / 0 | slow scout crawler  |
| **Scrapper Repair Crawler** | Land | Engineer | 4 m | 600 | 45 / 5 | repair crawler  |
| **Locust Rocket Rack** | Land | Mobile Missile | 4 m | 560 | 55 / 5 | rocket rack  |

**Airfield - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Locust Drone Swarm** | Air | Gunship | 3 m | 450 | 60 / 5 | swarm drones  |
| **Scrap Scout Drone** | Air | Scout / Recon | 3 m | 180 | 30 / 5 | cheap scout  |
| **Rivet Dive-Bomber** | Air | Bomber | 3 m | 500 | 65 / 5 | dive bomb  |
| **Cargo Hauler Drone** | Air | Transport | 3 m | 540 | 45 / 5 | hauler  |
| **Smokestack Flak Blimp** | Air | Flak | 3 m | 380 | 50 / 5 | blimp flak  |

**Shipyard - T1 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Gunboat** | Sea | Assault | 18 m | 1650 | 80 / 10 | deck guns  |
| **Depth Charge Tug** | Sea | Anti-Sub | 18 m | 1500 | 80 / 10 | depth charges  |
| **Flak Barge** | Sea | Flak | 18 m | 1400 | 70 / 5 | flak barge  |
| **Rivet Mortar Boat** | Sea | Artillery | 18 m | 1150 | 90 / 10 | mortar boat  |
| **Scout Tug** | Sea | Scout / Recon | 18 m | 660 | 40 / 5 | scout  |

**Logistics Depot - T1 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Armored Freight Train** | Land | Logistics Carrier | 3.6 m | 540 | 20 / 0 | 10 metal per trip `[Carries 10]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T1 Basic Metal Extractor** | Economy | - | Armored extractor. |
| **Combustion Power Plant** | Economy | - | Cheap dirty power. |
| **Ore Bunker** | Economy | - | Armored storage; boosts adjacent extractors. |
| **Rail Track** | Logistics | - | Physical track segment; freight trains run on it. |
| **Rail Yard (Logistics Depot)** | Logistics | Logistics Depot | Builds armored Freight Trains; each adds +5% rail capacity. |
| **Automaton Barracks** | Production | Barracks / Garrison | Mass-produces Automaton Battalions. |
| **Assembly Plant (Vehicle Factory)** | Production | Vehicle Factory | Builds Bruisers and crawlers. |
| **Drone Works (Airfield)** | Production | Airfield / Hangar | Builds drone swarms and gunships. |
| **Dry Dock (Shipyard)** | Production | Shipyard / Drydock | Builds gunboats and monitors. |
| **Flak Bunker** | Defense | - | Armored flak emplacement. |

### T2 Armored / Air / Naval

**Barracks - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Riveted Automaton Battalion** | Land | Assault | 1.2 m | 1600 | 140 / 40 | heavy autocannons  |
| **Flak Automaton Battalion** | Land | Flak | 1.2 m | 1350 | 130 / 40 | flak batteries  |
| **Siege Mortar Automatons** | Land | Artillery | 1.2 m | 1100 | 150 / 45 | siege mortars  |
| **Foundry Engineer Automatons** | Land | Engineer | 1.2 m | 1300 | 130 / 40 | assembly repair  |
| **Tin-Scout Automatons** | Land | Scout / Recon | 1.2 m | 640 | 70 / 20 | cheap scouts  |

**Vehicle Factory - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Heavy Bruiser** | Land | Assault | 5.5 m | 2000 | 140 / 40 | armored cannon  |
| **Flak Bruiser** | Land | Flak | 5.5 m | 1700 | 130 / 40 | armored flak  |
| **Siege Howitzer** | Land | Artillery | 5.5 m | 1400 | 150 / 45 | siege howitzer  |
| **Rocket Crawler** | Land | Mobile Missile | 5.5 m | 1500 | 150 / 45 | rocket crawler  |
| **Assembly Crawler** | Land | Engineer | 5.5 m | 1600 | 130 / 40 | mobile assembly  |

**Airfield - T2 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Locust Gunship Swarm** | Air | Gunship | 4.5 m | 1200 | 170 / 50 | gunship swarm  |
| **Anvil Bomber** | Air | Bomber | 4.5 m | 1300 | 180 / 55 | bomber  |
| **Flak Zeppelin** | Air | Flak | 4.5 m | 1000 | 140 / 40 | zeppelin flak  |
| **Spotter Drone** | Air | Scout / Recon | 4.5 m | 480 | 75 / 20 | spotter  |
| **Hauler Gunship Lifter** | Air | Transport | 4.5 m | 1450 | 120 / 35 | lifter  |

**Shipyard - T2 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ironclad Monitor** | Sea | Assault | 30 m | 4400 | 220 / 65 | monitor guns  |
| **Flak Monitor** | Sea | Flak | 30 m | 3750 | 200 / 60 | flak monitor  |
| **Siege Mortar Barge** | Sea | Artillery | 30 m | 3100 | 250 / 75 | mortar barge  |
| **Sub Chaser** | Sea | Anti-Sub | 30 m | 3950 | 220 / 65 | sub chaser  |
| **Rocket Barge** | Sea | Mobile Missile | 30 m | 3300 | 250 / 75 | rocket barge  |
| **Dock Tender** | Sea | Engineer | 30 m | 3500 | 200 / 60 | tender  |

**Logistics Depot - T2 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Heavy Freight Train** | Land | Logistics Carrier | 5 m | 1450 | 50 / 15 | 20 metal per trip `[Carries 20]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T2 Industrial Extractor** | Economy | - | 2.2x extraction. |
| **Blast Furnace Smelter** | Economy | - | Raw ore -> refined metal (+20% speed). |
| **Heavy Pillbox** | Defense | - | Thick armored bunker. |

### T3 Heavy / Siege

**Barracks - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ironhide Automaton Battalion** | Land | Assault | 1.4 m | 4500 | 380 / 170 | ironhide armor  |
| **Barrage Flak Battalion** | Land | Flak | 1.4 m | 3800 | 340 / 150 | barrage flak  |
| **Heavy Mortar Automatons** | Land | Artillery | 1.4 m | 3150 | 420 / 190 | heavy mortars  |
| **Rocket Automaton Battalion** | Land | Mobile Missile | 1.4 m | 3400 | 420 / 190 | rocket automatons  |
| **Rail-Layer Engineer Battalion** | Land | Engineer | 1.4 m | 3600 | 340 / 150 | lays rail + builds  |
| **Shock Automaton Battalion** | Land | Stealth / EMP | 1.4 m | 2700 | 380 / 170 | EMP shock troops  |

**Vehicle Factory - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ironclad Siege Tank** | Land | Assault | 8 m | 5600 | 380 / 170 | siege cannon  |
| **Bunker-Shield Crawler** | Land | Mobile Shield | 8 m | 5050 | 530 / 240 | armored bunker shield, works on the move `[Mobile Shield 4800]` |
| **Heavy Flak Crawler** | Land | Flak | 8 m | 4800 | 340 / 150 | heavy flak  |
| **Barrage Howitzer** | Land | Artillery | 8 m | 3950 | 420 / 190 | barrage howitzer  |
| **Hellrain Rocket Crawler** | Land | Mobile Missile | 8 m | 4200 | 420 / 190 | hellrain rockets  |
| **Rail-Layer Crawler** | Land | Engineer | 8 m | 4500 | 340 / 150 | lays rail tracks  |

**Airfield - T3 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Anvil Heavy Bomber** | Air | Bomber | 8 m | 3700 | 500 / 220 | bunker busters  |
| **Hornet Drone Interceptor** | Air | Interceptor | 8 m | 1850 | 380 / 170 | drone interceptors  |
| **Aerial Flak Barge** | Air | Flak | 8 m | 2850 | 380 / 170 | flying flak barge  |
| **Pitch Gunship** | Air | Gunship | 8 m | 3400 | 460 / 210 | pitch gunship  |
| **Rivet Hauler** | Air | Transport | 8 m | 4050 | 330 / 150 | heavy hauler  |

**Shipyard - T3 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Bulwark Ironclad Battleship** | Sea | Assault | 70 m | 12400 | 610 / 270 | quad heavy turrets  |
| **Flak Battleship** | Sea | Flak | 70 m | 10500 | 550 / 250 | flak battleship  |
| **Siege Bombard Ship** | Sea | Artillery | 70 m | 8650 | 670 / 300 | bombard  |
| **Hellrain Rocket Ship** | Sea | Mobile Missile | 70 m | 9300 | 670 / 300 | rocket ship  |
| **Dredger Hunter Sub** | Sea | Anti-Sub | 70 m | 11150 | 610 / 270 | hunter sub  |
| **Landing Barge** | Sea | Transport | 70 m | 14850 | 490 / 220 | landing barge  |

**Logistics Depot - T3 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Ore Express** | Land | Logistics Carrier | 8 m | 4050 | 140 / 65 | 40 metal per trip `[Carries 40]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T3 Deep-Core Mantle Extractor** | Economy | - | 4.0x extraction. |
| **Automated Fabricator Line** | Economy | - | Refined metal -> alloy components (+25% per adjacent fabricator). |
| **Artillery Bunker** | Defense | - | Long-range artillery. |

### T4 Sub-Experimental

**Barracks - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Siege Automaton Legion** | Land | Assault | 3.3 m | 14000 | 1000 / 600 | siege autocannons  |
| **Anvil Flak Legion** | Land | Flak | 3.3 m | 11900 | 900 / 540 | anvil flak  |
| **Colossus Mortar Legion** | Land | Artillery | 3.3 m | 9800 | 1100 / 660 | colossal mortars  |
| **Bulwark Engineer Legion** | Land | Engineer | 3.3 m | 11200 | 900 / 540 | bulwark builders  |
| **Hammer Rocket Legion** | Land | Mobile Missile | 3.3 m | 10500 | 1100 / 660 | hammer rockets  |

**Vehicle Factory - T4 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Mauler Heavy Tank** | Land | Assault | 15.4 m | 17500 | 1000 / 600 | heavy cannons  |
| **Hammer Flak Crawler** | Land | Flak | 15.4 m | 14900 | 900 / 540 | hammer flak  |
| **Colossus Howitzer** | Land | Artillery | 15.4 m | 12250 | 1100 / 660 | colossus howitzer  |
| **Cataclysm Rocket Crawler** | Land | Mobile Missile | 15.4 m | 13100 | 1100 / 660 | cataclysm rockets  |
| **Autoforge Engineer Crawler** | Land | Engineer | 15.4 m | 14000 | 900 / 540 | autoforge builder  |
| **Automated Siege Crawler** | Land | Experimental | 28 m | 43750 | 3500 / 2100 | sub-experimental siege platform  |

**Airfield - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Foundry Airship** | Air | Experimental | 24 m | 26250 | 3850 / 2300 | flying factory  |
| **Carpet Bomber** | Air | Bomber | 13.2 m | 11550 | 1300 / 780 | carpet bombs  |
| **Flak Dirigible** | Air | Flak | 13.2 m | 8900 | 990 / 590 | dirigible flak  |
| **Locust Mothership** | Air | Gunship | 13.2 m | 10500 | 1200 / 720 | locust carrier  |
| **Iron Lifter** | Air | Transport | 13.2 m | 12600 | 880 / 530 | iron lifter  |

**Shipyard - T4 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Dredger Submarine Factory** | Sea | Experimental | 110 m | 96250 | 5600 / 3350 | submarine factory  |
| **Ironclad Dreadnought** | Sea | Assault | 60.5 m | 38500 | 1600 / 960 | dreadnought  |
| **Flak Fortress Ship** | Sea | Flak | 60.5 m | 32750 | 1450 / 870 | flak fortress  |
| **Colossus Siege Ship** | Sea | Artillery | 60.5 m | 26950 | 1750 / 1050 | colossus siege  |
| **Rocket Cruiser** | Sea | Mobile Missile | 60.5 m | 28900 | 1750 / 1050 | rocket cruiser  |

**Logistics Depot - T4 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Mega Freight Train** | Land | Logistics Carrier | 14 m | 12600 | 360 / 220 | 80 metal per trip `[Carries 80]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Mega Assembler** | Production | - | Builds sub-experimentals. |
| **Bulwark Fortress Wall** | Defense | - | Heavy fortress segment. |

### T5 Mountain-Scale Experimental

**Barracks - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Iron Legion Mega-Automaton** | Land | Experimental | 14 m | 150000 | 14000 / 9800 | mountain-scale automaton host  |
| **Crusher Automaton Corps** | Land | Assault | 7.7 m | 60000 | 4000 / 2800 | crushing assault  |
| **Skyshredder Flak Corps** | Land | Flak | 7.7 m | 51000 | 3600 / 2500 | flak corps  |
| **Behemoth Mortar Corps** | Land | Artillery | 7.7 m | 42000 | 4400 / 3100 | behemoth mortars  |
| **Foundry-Master Engineer Corps** | Land | Engineer | 7.7 m | 48000 | 3600 / 2500 | master builders  |

**Vehicle Factory - T5 (6 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **World-Foundry Behemoth** | Land | Experimental | 95 m | 187500 | 14000 / 9800 | mountain-scale mobile factory  |
| **Siege Bastion Crawler** | Land | Mobile Shield | 52.25 m | 67500 | 5600 / 3900 | siege bastion shield - ONLY while stationary `[Stationary Shield]` |
| **Juggernaut Super-Heavy Tank** | Land | Assault | 52.25 m | 75000 | 4000 / 2800 | juggernaut cannons  |
| **Annihilator Siege Gun** | Land | Artillery | 52.25 m | 52500 | 4400 / 3100 | annihilator siege gun  |
| **Skybreaker Flak Fortress** | Land | Flak | 52.25 m | 63750 | 3600 / 2500 | flak fortress  |
| **Doomrain Rocket Fortress** | Land | Mobile Missile | 52.25 m | 56250 | 4400 / 3100 | doomrain rocket fortress  |

**Airfield - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Smog-Titan Sky-Barge** | Air | Experimental | 120 m | 112500 | 15400 / 10800 | mountain-scale flying fortress  |
| **Doomfall Carpet Fortress** | Air | Bomber | 66 m | 49500 | 5300 / 3700 | carpet fortress  |
| **Skybarge Flak Platform** | Air | Flak | 66 m | 38250 | 3950 / 2750 | flak platform  |
| **Locust Hive Carrier** | Air | Gunship | 66 m | 45000 | 4850 / 3400 | hive carrier  |
| **Iron Hauler Airlift** | Air | Transport | 66 m | 54000 | 3500 / 2450 | airlift  |

**Shipyard - T5 (5 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Megaforge Sea Platform** | Sea | Experimental | 230 m | 412500 | 22400 / 15700 | floating factory-city  |
| **Leviathan Ironclad** | Sea | Assault | 126.5 m | 165000 | 6400 / 4500 | leviathan ironclad  |
| **Skyshredder Flak Platform** | Sea | Flak | 126.5 m | 140250 | 5750 / 4000 | flak platform  |
| **Titan Siege Platform** | Sea | Artillery | 126.5 m | 115500 | 7050 / 4950 | titan siege  |
| **Deepforge Sub Carrier** | Sea | Anti-Sub | 126.5 m | 148500 | 6400 / 4500 | sub carrier  |

**Logistics Depot - T5 (1 units)**

| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |
|---|---|---|---|---|---|---|
| **Planet-Loop Rail Behemoth** | Land | Logistics Carrier | 30 m | 54000 | 1450 / 1000 | 160 metal per trip `[Carries 160]` |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Orbital Mass Driver** | Superweapon | - | Superweapon: hurls slag slugs across the planet. |

