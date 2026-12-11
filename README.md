# Planetary Forge

> A next-generation real-time strategy prototype: **planet-scale warfare on a real sphere**, **adjacency-boosted
> fortifications**, **automated resource logistics**, **units from 1.2 m soldiers to the 60 m winged Forge Titan**,
> **host-based multiplayer with an open server browser**, a **multi-core simulation scheduler**, **4 asymmetric
> factions (T1-T5 land / air / sea)** and a **seeded procedural planet with biomes, impassable mountains and weather**.

![Base and Forge Titan](docs/screenshots/base.png)

## Vision
Build a living industrial base on a small planet, automate it, wall it in, and defend it against anything — while a
mountain-sized walker towers over your tanks. Strategy at every zoom level: from a 5 m view of an infantry
battalion to a CRT-style tactical display of the whole globe.

## Inspirations
* **Planetary Annihilation** — spherical planets and planet-scale play.
* **Supreme Commander: Forged Alliance** — strong defensive structures and adjacency bonuses (storage ➜ extractors, power ➜ factories…).
* **Dyson Sphere Program** — resource extraction, logistics belts and heavy automation.

## Engine choice
**Godot 4.3** (GL Compatibility renderer, GDScript): MIT-licensed, text-based project that diffs well on GitHub,
headless mode for tests, `WorkerThreadPool` for multi-core, ENet multiplayer built in, GDExtension (C++20) for
future hot paths. Full rationale (vs Unity / Unreal / Bevy) in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Current features
* **Spherical planet** — a **42 km²** world (radius **1828.18 m**, `Planet.surface_area_km2()`): exact great-circle distance, surface snapping onto displaced terrain, tangent bases, ray-marched picking.
* **Procedural planet generation** (`scripts/planet/planet_generator.gd`) — deterministic from one seed (host and clients rebuild the
  same world), built on all cores (6 cube faces on `WorkerThreadPool`). Terrain: **DEEP_SEA, SHALLOW_SEA, PLAINS, FOREST, HILLS,
  MOUNTAINS** (up to ~95 m ridged peaks). Biomes: ocean, frozen sea, grassland, temperate forest, rainforest, desert, mesa, tundra,
  snowfield, alpine. Climate presets **TEMPERATE / ARCTIC / DESERT / STORM**. MultiMesh forests (hidden in CRT mode). The start site is
  terraformed into a flat buildable plateau with hills, a forest grove, a sea basin and a mountain ridge nearby.
  API: `get_elevation_at`, `get_terrain_at`, `get_biome_at`, `can_unit_traverse`, `can_build_at`, `snap_to_surface`.
* **Weather** (`scripts/planet/weather_system.gd`) — CLEAR / RAIN / SNOW / SANDSTORM (camera-local particles, tint, storm lightning).
  AUTO follows the preset/biome; disabled in Strategic CRT mode.
* **4 factions** ([docs/FACTIONS.md](docs/FACTIONS.md)) — Terran Vanguard (jack of all trades, haul trucks), Helios Ascendancy
  (energy weapons & shields, all-in-one Monolith), Zephyr Collective (air supremacy + mountain-climbing spider bots, cargo airships),
  Ironclad Syndicate (automation & attrition, rail + freight trains). Each has **Land, Air and Sea units in every tier T1-T5** plus
  barracks / vehicle factory / airfield / shipyard (+ logistics depot).
* **Cumulative in-place factory upgrades + asymmetric rosters** — every production building starts at Tier 1 and upgrades in place
  to Tier 5 (metal + alloy + energy); a Tier-N building builds **all units of tiers 1..N** for its faction. Each (faction, building,
  tier) fields **5-8 purpose-built units** (assault, anti-air, flak, artillery, mobile missiles, **mobile shield generators**,
  engineers, stealth/EMP, snipers, anti-sub, gunships, bombers, transports, experimentals…, ~450 units in total). Factions unlock
  roles at different tiers: Helios has the strongest mobile shields from T1 on; the Ironclad Syndicate only at T3 and T5 (the T5
  shield works **only while stationary**); Zephyr land units all climb mountains; Terran is the balanced all-rounder.
* **Unit domains** — `LAND` (no mountains unless `can_climb_mountains`), `AIR` (everywhere, cruises above terrain), `SEA` (water only),
  `AMPHIBIOUS` (everything but mountains). Prototypes: **6-legged Zephyr Spider Bot** (articulated tripod gait, tilts to slopes),
  Wisp VTOL, Trident Frigate.
* **Unit scale hierarchy**: 24-soldier infantry battalion (1.2 m armored troopers, one `MultiMesh`), 4.5 m tank, 5–11 m
  structures, **60 m sculpted winged "Forge Titan"** (~50x a soldier, ~3 % of the planet radius) with dorsal wing-fin
  array, thruster plumes, chest reactor and dual heavy arm cannons.
* **SC:FA adjacency**: storage ➜ extractor (+12.5 % each, cap +50 %), power ➜ factory/smelter (+15 % speed, −10 % energy),
  power ➜ shield/turret, wall ➜ turret/shield (+15 % HP/armor), storage ➜ factory/smelter (−10 % mass cost). Live recalculation + glowing conduits.
* **Metal pipeline** ([docs/ECONOMY.md](docs/ECONOMY.md)): land & offshore deposits ➜ T1/T2/T3 extractors (storage adjacency up to +50 %,
  power cuts their draw) ➜ faction logistics (**truck routes / cargo airships / rail + freight trains / Helios all-in-one Monolith** —
  no conveyor belts) ➜ Smelter (RAW_METAL_ORE ➜ REFINED_METAL) ➜ Component Fabricator (➜ ALLOY_COMPONENTS) ➜ role-specific factories.
* **Calm bloom**: glow intensity 0.22, bloom 0.04, HDR threshold 1.35, softlight blend; all emissives scaled by `Palette.emissive_energy`
  (×0.45, capped at 2.2) — reactors and cannons glow without blowing out.
* **Defense**: point-defense turrets, shield generator domes (damage absorption + recharge), fortified walls.
* **Host multiplayer + server browser**: ENet host-authoritative command model, LAN UDP discovery (port 42424),
  pluggable master-server HTTP directory, search/filter. *(Command replication prototype — full state sync is next.)*
* **Multi-core**: `SimScheduler` runs steering and logistics batches on `WorkerThreadPool` across all cores
  (HUD shows cores / parallel ms / jobs).
* **Strategic CRT zoom mode**: zoom out past 450 m and 3D rendering is culled (simulation continues) in favour of a
  CRT-shaded tactical-symbol display — large GPU/CPU savings at planet scale.
* **Sculpted procedural unit art**: `shaders/unit_armor.gdshader` sci-fi metallic armor PBR (panel seams, rim sheen), beveled/tapered `ArrayMesh` geometry (`scripts/core/mesh_builder.gd`), optional `custom_model_scene` slot on `UnitBase` for future Blender `.glb` models.
* **Dark-metal art direction** & slate RTS HUD — see [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md).

![Procedural terrain: plateau base, sea, snow-capped ridge](docs/screenshots/terrain_biomes.png)

![Forge Titan](docs/screenshots/forge_titan.png)

![Strategic CRT mode](docs/screenshots/strategic_crt.png)

## Controls
| Input | Action |
|---|---|
| RMB drag | Orbit camera |
| W A S D | Pan over the surface |
| Mouse wheel | Zoom 6 m ➜ 4800 m (strategic CRT mode beyond 450 m, restored below ~420 m) |
| 1 – 6 | Focus Infantry / Tank / Base / Titan / Orbital / Ridge (terrain) view |
| LMB | Select; place the chosen structure/unit; pick link source/target |
| Ctrl + LMB | Move order for the selected mobile unit |
| Esc / Del | Cancel tool / delete selected structure |
| HUD build tabs | BASIC · ADVANCED · PRODUCTION · LOGISTICS · UNITS · EXPERIMENTALS |
| HUD world panel | seed / climate preset / terrain & biome under cursor / weather — *Climate >*, *New Seed*, *Weather >*, *Auto* |
| FACTIONS | Faction inspector (theme, mechanics, shield / climbing summary) with **Factory Type** and **Tier** filters for the exact asymmetric rosters + *Play as this faction* |
| Select a production building | Factory panel: role, **Tier X / 5**, *Upgrade to Tier X+1* button and its cumulative buildable units grouped T1..TX with role + `[Stationary Shield]` / `[Mountain Climber]` tags (click a unit to queue it) |
| MULTIPLAYER / SERVERS | Host Open Server, Refresh/Search, Join Selected / Direct IP |

## Setup & running
1. Install **Godot 4.3+** (standard build, not .NET) from <https://godotengine.org/download>.
2. Clone: `git clone https://github.com/GATE-00/planetary-forge.git`
3. Open Godot ➜ **Import** ➜ select `project.godot` ➜ press **F5** (main scene `res://scenes/main.tscn`).
   Or from a terminal: `godot --path planetary-forge`.

### Headless tests
```bash
godot --headless --path . --import                       # first run: builds the class cache
godot --headless --path . --script res://tests/run_tests.gd
# or, failing on any script/parse error too:
GODOT=/path/to/godot tests/run_tests.sh
```
Godot 4.3's dummy renderer prints one harmless `mesh_get_surface_count` error per primitive mesh at shutdown;
`run_tests.sh` filters exactly that.

### Screenshots (optional, needs a GL context, e.g. Xvfb + Mesa)
```bash
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- /tmp/shots
```
Dev tools: `tools/terrain_stats.gd` (terrain/biome coverage per preset), `tools/gen_factions_doc.gd` (regenerates
`docs/FACTIONS.md` from the faction database).

## Multiplayer & multi-core design (short)
* Host (`NetworkManager.host_server`) is authoritative; clients send **commands**, the host validates and broadcasts them.
* Hosts advertise `{name, host, port, players, max_players, planet_radius, planet_seed, planet_preset, version, map_name}` on UDP 42424
  (clients regenerate the identical planet from the seed);
  `ServerBrowser` lists/filters open servers and has a `master_server_url` hook for internet directories.
* `SimScheduler` splits packed-array batches into `2 × cores` chunks on `WorkerThreadPool`; workers never touch the SceneTree.
* Roadmap: C++20 GDExtension hot paths, region-sharded simulation, state snapshots/late join.

## Repository layout
```
project.godot  scenes/main.tscn  shaders/  docs/  tests/  tools/
scripts/core (scheduler, palette, mesh builder)  planet (sphere, generator, forests, weather)  factions
        units  buildings  resources  defense  net  ui  main.gd
```

## License
MIT — see [LICENSE](LICENSE). Copyright (c) 2026 Thomas Warren Landry.
