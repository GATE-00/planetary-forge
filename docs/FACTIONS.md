# Planetary Forge - Factions

> Generated from `scripts/factions/faction_database.gd` by `tools/gen_factions_doc.gd` - edit the database, then regenerate.

Four factions with distinct themes. **Every faction fields Land, Air and Sea units in every tier (T1-T5)** and owns a
Barracks, Vehicle Factory, Airfield and Shipyard. Each faction moves metal with its **own logistics system**
(`FactionTypes.LogisticsMode`) - there are no conveyor belts. See [ECONOMY.md](ECONOMY.md) for the metal pipeline.

| Faction | Theme | Logistics | T5 signature |
|---|---|---|---|
| **Terran Vanguard** | Jack of All Trades, Master of None | Haul Truck Route | Bastion Dreadnought, Aegis Sky-Fortress, Citadel Super-Carrier |
| **Helios Ascendancy** | Energy Weapons & Layered Energy Defense | All-in-One Monolith | Solaris Archon / Forge Titan, Helion Sun-Lance, Abyssal Radiance Dreadnought |
| **Zephyr Collective** | Air Supremacy & Mountain-Climbing Spider Bots | Cargo Airship Route | Apex Ridge-Strider, Sky-Sovereign Mothership, Typhoon Sea-Carrier |
| **Ironclad Syndicate** | Hyper-Automation, Logistics & Heavy Attrition | Rail Track + Freight Trains | World-Foundry Behemoth, Smog-Titan Sky-Barge, Megaforge Sea Platform |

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

| Role | Builds |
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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Rifleman Battalion** | Land | Infantry battalion (24 x 1.2 m) | 1.2 m | 480 | Assault rifles + AT rockets |
| **Warden MBT** | Land | Main battle tank | 4.5 m | 900 | 105 mm cannon |
| **Sparrow VTOL Scout** | Air | Recon VTOL | 3 m | 220 | Light autocannon |
| **Picket Corvette** | Sea | Light patrol ship | 18 m | 1100 | Twin 40 mm + depth charges |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Bulwark Heavy Tank** | Land | Heavy tank | 5.5 m | 1800 | 120 mm smoothbore |
| **Mariner Amphibious APC** | Amphibious | Amphibious transport | 5 m | 1100 | HMG |
| **Kestrel Gunship** | Air | Tilt-rotor gunship | 8 m | 900 | Rotary cannon + rockets |
| **Trident Frigate** | Sea | Multi-role frigate | 32 m | 3200 | 76 mm gun + SAM cells |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T2 Industrial Extractor** | Economy | - | 2.2x extraction. |
| **Smelter / Refinery** | Economy | - | Raw ore -> refined metal. |
| **Shield Generator** | Defense | - | Standard energy dome. |
| **Flak Battery** | Defense | - | Anti-air flak. |

### T3 Heavy / Siege

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Longbow Artillery Battery** | Land | Mobile artillery | 7 m | 1400 | 155 mm howitzer |
| **Falcon Strike Bomber** | Air | Strike bomber | 14 m | 1600 | Guided bombs |
| **Sovereign Destroyer** | Sea | Destroyer | 48 m | 6800 | Twin 127 mm + cruise missiles |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T3 Deep-Core Mantle Extractor** | Economy | - | 4.0x extraction. |
| **Component Fabricator** | Economy | - | Refined metal -> alloy components. |
| **Artillery Emplacement** | Defense | - | Long-range base defense. |
| **Heavy Shipyard** | Production | - | Builds destroyers and capital ships. |

### T4 Sub-Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Colossus Heavy Siege Mech** | Land | Sub-experimental siege walker | 24 m | 16000 | Twin rail-howitzers |
| **Thunderhead Heavy Airship** | Air | Armored gunship airship | 40 m | 12000 | Broadside autocannons |
| **Leviathan Battlecruiser** | Sea | Battlecruiser | 90 m | 24000 | Triple 305 mm turrets |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Experimental Gantry** | Production | - | Assembles sub-experimentals. |
| **Strategic Missile Defense** | Defense | - | Intercepts strategic missiles. |

### T5 Mountain-Scale Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Bastion Dreadnought** | Land | Fortress-class mobile command walker | 85 m | 90000 | Siege cannons, flak, point defense, unit bay |
| **Aegis Sky-Fortress** | Air | Flying fortress | 120 m | 60000 | Flak arrays + missile batteries |
| **Citadel Super-Carrier** | Sea | Super-carrier | 220 m | 110000 | Air wing + CIWS |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Beam Trooper Cohort** | Land | Laser infantry | 1.3 m | 520 | Pulse lasers |
| **Prism Hover-Tank** | Amphibious | Hover tank | 4.2 m | 760 | Prism laser |
| **Glint Interceptor** | Air | Interceptor | 6 m | 300 | Twin beam lances |
| **Lumen Skimmer** | Sea | Patrol skimmer | 14 m | 900 | Pulse laser |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Refractor Laser Tank** | Land | Beam tank | 5 m | 1500 | Continuous beam |
| **Halo Shield Drone** | Amphibious | Mobile shield projector | 4 m | 700 | None (shield bubble) |
| **Corona Beam Gunship** | Air | Beam gunship | 9 m | 1000 | Sweeping beam |
| **Aurora Shield Cruiser** | Sea | Shield cruiser | 34 m | 2800 | Beam batteries + fleet shield |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Fusion Reactor** | Economy | - | High-output power plant. |
| **Monolith Mk II** | Economy | - | Doubles monolith throughput. |
| **Prism Tower** | Defense | - | Chained beam defense. |

### T3 Heavy / Siege

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Lance Particle Artillery** | Land | Particle artillery | 7 m | 1300 | Particle accelerator |
| **Zenith Plasma Bomber** | Air | Plasma bomber | 15 m | 1500 | Plasma bombs |
| **Radiant Battleship** | Sea | Beam battleship | 60 m | 7200 | Heavy particle cannons |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Aegis Heavy Shield** | Defense | - | Large layered dome. |
| **Particle Battery** | Defense | - | Long-range particle cannon. |
| **Stellar Forge** | Production | - | Builds T3 beam units. |

### T4 Sub-Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Ion Strider** | Land | Sub-experimental walker | 26 m | 14000 | Ion cannon + arc lances |
| **Seraph Beam Carrier** | Air | Flying beam carrier | 45 m | 11000 | Beam drones |
| **Prism Leviathan** | Sea | Submersible beam ship | 80 m | 20000 | Refraction array |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Ascension Gantry** | Production | - | Builds sub-experimentals. |
| **Orbital Shield Mirror** | Defense | - | Projects a shield from orbit. |

### T5 Mountain-Scale Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Solaris Archon / Forge Titan** | Land | Winged plasma-beam experimental | 60 m | 60000 | Twin heavy plasma cannons |
| **Helion Sun-Lance** | Air | Orbital beam platform | 110 m | 50000 | Orbital solar lance |
| **Abyssal Radiance Dreadnought** | Sea | Shield dreadnought | 200 m | 100000 | Particle spinal cannon |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Recon Spider-Swarm (climbs mountains)** | Land | Spider scout swarm | 1 m | 360 | Micro-darts |
| **Wisp VTOL Gunship** | Air | Light VTOL gunship | 4 m | 380 | Rotary gun |
| **Skiff Hydrofoil** | Sea | Hydrofoil raider | 12 m | 700 | Rocket pods |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Talon Spider Bot (climbs mountains)** | Land | Mountain-climbing assault spider | 3.2 m | 1100 | Twin dorsal autocannons |
| **Harrier Interceptor** | Air | Interceptor | 7 m | 650 | AA missiles |
| **Petrel Hydrofoil Frigate** | Sea | AA frigate | 28 m | 2400 | SAM launchers |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T2 Industrial Extractor** | Economy | - | 2.2x extraction. |
| **Smelter / Refinery** | Economy | - | Raw ore -> refined metal. |
| **Ridge Battery** | Defense | - | Mountain-top missile emplacement. |

### T3 Heavy / Siege

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Widow Siege Spider (climbs mountains)** | Land | Artillery spider | 6 m | 2200 | Ridge mortar |
| **Tempest Strategic Bomber** | Air | Strategic bomber | 22 m | 2400 | Carpet bombs |
| **Squall Missile Cruiser** | Sea | Missile cruiser | 52 m | 5600 | Cruise missiles |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Component Fabricator** | Economy | - | Refined metal -> alloy components. |
| **Heavy Airfield** | Production | - | Builds strategic bombers. |
| **Flak Web** | Defense | - | Area-denial flak. |

### T4 Sub-Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Tarantula Heavy Siege Arachnid (climbs mountains)** | Land | Sub-experimental siege spider | 22 m | 13000 | Siege lance + mortars |
| **Stormcrow Wing-Leader** | Air | Heavy gunship command | 30 m | 9000 | Rotary cannons + EMP |
| **Kraken Sub-Carrier** | Sea | Submarine carrier | 75 m | 16000 | Launches Wisps from underwater |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Skyforge Gantry** | Production | - | Builds sub-experimentals. |
| **Storm Jamming Tower** | Defense | - | Jams enemy radar and missiles. |

### T5 Mountain-Scale Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Apex Ridge-Strider (climbs mountains)** | Land | Mountain-scaling colossal spider experimental | 70 m | 70000 | Ridge-splitter beam + spider hatchery |
| **Sky-Sovereign Mothership** | Air | Hovering orbital carrier | 150 m | 65000 | Fighter swarms + orbital bombs |
| **Typhoon Sea-Carrier** | Sea | Fleet carrier | 210 m | 95000 | Air wing |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Automaton Battalion** | Land | Robot infantry battalion | 1.4 m | 600 | Rivet guns |
| **Bruiser Heavy Tracked** | Land | Heavy tracked tank | 5 m | 1200 | Short-barrel cannon |
| **Locust Drone Swarm** | Air | Drone swarm | 1.5 m | 300 | Kamikaze drones |
| **Barge Gunboat** | Sea | Armored gunboat | 16 m | 1400 | Twin cannons |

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

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Rolling Mortar Train** | Land | Rolling artillery | 9 m | 1800 | Mortar battery |
| **Hornet Flak Gunship** | Air | Armored gunship | 9 m | 1300 | Flak cannons |
| **Ironside Monitor** | Sea | Monitor | 30 m | 4200 | Heavy turret |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T2 Industrial Extractor** | Economy | - | 2.2x extraction. |
| **Blast Furnace Smelter** | Economy | - | Raw ore -> refined metal (+20% speed). |
| **Heavy Pillbox** | Defense | - | Thick armored bunker. |

### T3 Heavy / Siege

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Grinder Assault Crawler** | Land | Assault crawler | 9 m | 3600 | Flame + saw |
| **Anvil Heavy Bomber** | Air | Heavy bomber | 20 m | 3000 | Bunker-busters |
| **Bulwark Ironclad Battleship** | Sea | Battleship | 70 m | 9500 | Quad heavy turrets |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **T3 Deep-Core Mantle Extractor** | Economy | - | 4.0x extraction. |
| **Automated Fabricator Line** | Economy | - | Refined metal -> alloy components (+25% per adjacent fabricator). |
| **Artillery Bunker** | Defense | - | Long-range artillery. |

### T4 Sub-Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **Automated Siege Crawler** | Land | Sub-experimental crawler | 28 m | 20000 | Siege howitzers + flak |
| **Foundry Airship** | Air | Flying factory | 48 m | 14000 | Flak + drone bays |
| **Dredger Submarine Factory** | Sea | Submarine factory | 85 m | 18000 | Torpedoes |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Mega Assembler** | Production | - | Builds sub-experimentals. |
| **Bulwark Fortress Wall** | Defense | - | Heavy fortress segment. |

### T5 Mountain-Scale Experimental

| Unit | Domain | Role | Size | HP | Weapon |
|---|---|---|---|---|---|
| **World-Foundry Behemoth** | Land | Mountain-scale mobile factory/dreadnought | 95 m | 120000 | Mass drivers + flak + assembly bays |
| **Smog-Titan Sky-Barge** | Air | Armored sky-barge | 130 m | 70000 | Flak walls + bomb bays |
| **Megaforge Sea Platform** | Sea | Mobile sea factory | 230 m | 130000 | Coastal guns + shipyard |

| Building | Category | Factory role | Notes |
|---|---|---|---|
| **Orbital Mass Driver** | Superweapon | - | Superweapon: hurls slag slugs across the planet. |

