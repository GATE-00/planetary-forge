# Planetary Forge - Economy & Metal Pipeline

Metal is the backbone of every faction. It moves through a **3-stage pipeline**
(`ResourceTypes.PIPELINE`):

```
RAW_METAL_ORE  --Smelter / Refinery-->  REFINED_METAL  --Component Fabricator-->  ALLOY_COMPONENTS
   (extractors)        2 ore : 1 metal                    2 metal : 1 alloy            (factories)
```

`ENERGY` from Power Generators feeds a planet-wide grid. `ResourceManager` works out supply and demand every
step, and the resulting satisfaction factor scales every machine.

## 1. Deposits (`scripts/resources/resource_node.gd`)

| `NodeKind` | Where | Built on it |
|---|---|---|
| `METAL_DEPOSIT` | plains / forest / hills | land extractor |
| `OFFSHORE_METAL_DEPOSIT` | shallow / deep sea floor | extractor on an **offshore platform** (`allow_offshore`; `Planet.can_build_at(dir, true)`) |
| `ENERGY_VENT` | land | power generator bonus site |

Normal structures can't be built on mountains or water (`Planet.can_build_at`). The only exceptions are
offshore extractors and coastal shipyards.

## 2. Extractors (`scripts/resources/mass_extractor.gd`)

| Tier | Name | Ore rate | Energy | HP |
|---|---|---|---|---|
| T1 | Basic Metal Extractor | 1.0x | 2 /s | 600 |
| T2 | Industrial Extractor | 2.2x | 5 /s | 1400 |
| T3 | Deep-Core Mantle Extractor | 4.0x | 10 /s | 3200 |

`upgrade()` moves an extractor up one tier (HUD: *Logistics > Upgrade Extr.*).

**Adjacency (SC:FA style):**

| Source -> Target | Bonus | Per source | Cap |
|---|---|---|---|
| Metal Storage -> Extractor | extraction | +12.5 % | **+50 %** (4 storages) |
| Power Generator -> Extractor | energy cost | -10 % | -30 % |
| Power Generator -> Smelter / Fabricator / Factory | production speed / energy cost | +15 % / -10 % | +60 % / -40 % |
| Metal Storage -> Smelter / Fabricator / Factory | metal cost | -10 % | -30 % |
| Power Generator -> Helios Monolith | production speed / energy cost | +25 % / -10 % | +100 % / -40 % |

## 3. Processing

* **Smelter / Refinery** (`processor_building.gd`): 2 RAW_METAL_ORE -> 1 REFINED_METAL at 1.0 metal/s.
* **Component Fabricator** (`component_fabricator.gd`): 2 REFINED_METAL -> 1 ALLOY_COMPONENTS at 0.5/s.
  It keeps 10 metal as working stock and passes any surplus metal on, so factories receive both metal and alloy.
* **Factories** use ALLOY_COMPONENTS + REFINED_METAL + energy (see the costs in `FactoryBuilding.UNIT_COSTS`).

## 4. Faction logistics (`FactionTypes.LogisticsMode`) - no conveyor belts

Extractors first push ore into the storages next to them. Ore then travels between buildings over a
**faction-specific route** (physical carriers (`logistics_unit.gd` / `logistics_network.gd`; the legacy `logistics_link.gd` stream routes were removed)). One parallel batch on the `SimScheduler`
advances every carrier on every route.

| Faction | Mode | Carrier | Capacity / trip | Dispatch | Speed | Max route | Terrain rule |
|---|---|---|---|---|---|---|---|
| Terran Vanguard | `TRUCK_ROUTE` | Haul Truck | 3 | 0.9 s | 12 m/s | 420 m | ground path; **blocked by mountains & seas** |
| Zephyr Collective | `AIRSHIP_ROUTE` | Cargo Airship | 1.5 | 0.8 s | 16 m/s | 1400 m | **flies over everything** at 22 m above the highest terrain crossed |
| Ironclad Syndicate | `RAIL_TRACK` | Freight Train (3 cars) | 10 | 2.0 s | 20 m/s | 700 m | laid track (ties + rails); blocked by mountains & seas |
| Helios Ascendancy | `ALL_IN_ONE` | - | - | - | - | - | **no routes**: the Monolith does everything in one building |

Measured throughput over equal routes (tests): **rail > truck > airship**. Airships trade capacity for reach,
because they're the only carrier that can supply extractors behind a ridge or out at sea.

**Logistics Depots** (`FactoryRole.LOGISTICS_DEPOT`) build the faction's carrier: Truck Depot -> Haul Truck,
Airship Dock -> Cargo Airship, Rail Yard -> Freight Train. Each carrier adds **+5 %** capacity to every route of that
mode (cap +50 %, removed: carriers are physical units now).

### Helios Monolith (`all_in_one_facility.gd`, `BuildingType.MONOLITH`)

The Monolith sits on a deposit and extracts (4 ore/s), smelts and fabricates (40 % of metal becomes alloy)
internally. It stores up to 400 units and hands metal and alloy **directly to adjacent factories or storages**.
It draws a lot of power (18 energy/s), and each adjacent Power Generator gives it **+25 % speed** (cap +100 %)
and -10 % energy cost. Helios trades logistics flexibility for compact, power-hungry fortress bases.

## 5. Production roles (`FactoryBuilding.FactoryRole`)

| Role | Builds (unit class) | Placement |
|---|---|---|
| `BARRACKS` | infantry (`InfantryBattalion`) | land |
| `VEHICLE_FACTORY` | tank (`TankUnit`), spider (`SpiderBot`, Zephyr) | land |
| `AIRFIELD` | air (`AirUnit`) | land |
| `SHIPYARD` | naval (`NavalUnit`) | coast: must be within reach of water; ships launch onto the nearest sea |
| `LOGISTICS_DEPOT` | haul_truck / cargo_airship / freight_train (`LogisticsCarrier`) | land |

`queue_unit` refuses units that don't match the role. Every faction owns all four combat roles; the three
route-based factions also own a depot.

## 6. Showcase base (`main.gd::populate_world`)

* Terran truck chain: T2 extractor + 4 storages (+50 %) + power -> Smelter -> Fabricator -> Vehicle Factory.
* Ironclad T3 Deep-Core extractor feeding the base by rail.
* Helios Monolith ringed by 3 power generators.
* A Zephyr airship route supplying an extractor **beyond the mountain ridge**, plus an offshore T2 platform
  linked by airship.
* Barracks, Airfield, Logistics Depot and a coastal Shipyard.
