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
* **Defense**: point-defense turrets (octagonal bunker, tracking twin-barrel housing with recoil), shield generator domes
  (damage absorption + recharge + impact flash), fortified walls.
* **RTS controls** — smooth zoom-scaled **WASD / arrow** planetary panning, **Q/E** yaw, screen-space click picking with a
  generous radius, **drag-box selection** (combat units win over buildings), **Shift** add/toggle, **double-click** = all
  visible units of that type. Orders: **right-click** Move (grid formation spread) / Attack target, **A** Attack-Move,
  **P** Patrol, **X** Stop, **Shift** queues. Surface-conforming order lines + pulsing waypoints (green move, red attack,
  cyan patrol) and selection rings. Orders go through the host-authoritative `NetworkManager` (`unit_order` command).
* **Range rings** — independent **attack (F1)**, **sensor (F2)**, **shield (F3)** toggles + **ALL / selected (F4)** mode; every
  unit and building carries `attack_range` / `sensor_range` / `shield_range` (roster units derive them from their role, tier and
  faction via `Weapons.for_role`). Rings sample the terrain so they never clip into hills; 2D-projected in Strategic CRT mode.
* **Projectile physics & combat FX** (`scripts/combat/`) — pooled projectiles under **radial planet gravity**: solved
  ballistic cannon arcs, lofted artillery with splash + shockwave rings, boost-then-homing missiles with terrain clearance and
  exhaust plumes, instant energy beams (golden Helios prism lasers), plasma bolts. Shield-aware hits: active shields (incl. the
  Ironclad T5 stationary-only shield) drain shield HP and ripple; hull/terrain hits flash + ring; muzzle flash + barrel recoil.
* **Heavy sci-fi structures** (`scripts/buildings/building_art.gd`) — barracks with twin hangar bays + comms mast, vehicle
  factory with sliding bridge crane + glowing assembly pad + **tier chevrons (1→5)**, hex-pad airfield with rotating radar,
  drydock shipyard with twin gantry cranes, fusion power generator with radiator fins + spinning containment rings, drilling
  extractor with reciprocating piston, twin blast-furnace smelter, dual-bay fabricator with articulated arms, Helios Monolith
  with floating golden rings + spire crystal.
* **Host multiplayer + server browser**: ENet host-authoritative command model, LAN UDP discovery (port 42424),
  pluggable master-server HTTP directory, search/filter. *(Command replication prototype — full state sync is next.)*
* **Multi-core**: `SimScheduler` runs steering and logistics batches on `WorkerThreadPool` across all cores
  (HUD shows cores / parallel ms / jobs).
* **Strategic CRT zoom mode**: zoom out past 450 m and 3D rendering is culled (simulation continues) in favour of a
  CRT-shaded tactical-symbol display — large GPU/CPU savings at planet scale.
* **Sculpted procedural unit art**: `shaders/unit_armor.gdshader` sci-fi metallic armor PBR (panel seams, rim sheen), beveled/tapered `ArrayMesh` geometry (`scripts/core/mesh_builder.gd`), optional `custom_model_scene` slot on `UnitBase` for future Blender `.glb` models.
* **Dark-metal art direction** & slate RTS HUD — see [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md).

![RTS combat: attack-move, range rings, shield dome, projectile fire](docs/screenshots/rts_combat.png)

![Vehicle factory, power generators and turrets](docs/screenshots/buildings_closeup.png)

![Smelter, fabricator and power cluster](docs/screenshots/industry_closeup.png)

![Procedural terrain: plateau base, sea, snow-capped ridge](docs/screenshots/terrain_biomes.png)

![Forge Titan](docs/screenshots/forge_titan.png)

![Strategic CRT mode](docs/screenshots/strategic_crt.png)

## Playable core loop: Commander, construction, stances, Assist & physical logistics

![6.75 m Commander beside a 4.5 m tank nano-beaming a factory mid wireframe -> solid fill; Engineer raising a wireframe power generator; haul truck carrying metal](docs/screenshots/construction_wireframe.png)
![Command panel with stances + Assist; selected producing barracks with internal storage bars, URGENT badges and an assisting Commander](docs/screenshots/playable_hud.png)

* **Commander** (`scripts/units/commander_unit.gd`) — every match spawns the player's **6.75 m** command mech (exactly **1.5x a 4.5 m
  tank**) at the starting base, with **12 metal/s** build power, **120 metal / 40 alloy** internal storage, a shoulder cannon and an amber
  nano construction beam. **Engineer bots** (`constructor_unit.gd`, 6 metal/s, 60 metal / 20 alloy) are built from Engineer roster
  entries. The **60 m Forge Titan** is only a T5 Experimental showcase, parked away from the base.
* **Building placement** — pick a structure in the build bar: a surface-conforming ghost shows **green / red** validity and cyan
  adjacency preview links. Left-click places a **construction site** (0%, 10% HP, inactive) and assigns the selected constructors (or the
  nearest idle one). Right-click / Esc cancels; Shift places several.
* **Planetary Annihilation-style build animation** (`shaders/build_wire.gdshader`, `shaders/build_fill.gdshader`) — **0-45%** a glowing
  wireframe hologram (real triangle-edge line meshes) rises from the base; **45-100%** the solid armor fills in bottom-to-top behind a
  glowing seam while the wireframe above it remains; at **100%** the real materials snap back with a completion pulse and the building's
  economy / production / turret / shield logic switches on.
* **Construction rules** — buildings need a constructor (no builder = no progress). Units come out of production facilities without one.
  Construction and factory production both **consume metal / alloy continuously** as progress is made, drawing first from the building's
  internal storage and then from the constructors' storage, plus grid energy. If materials or power run out, the work **stalls**
  (`STALLED: LOW METAL / LOW ALLOY / NO POWER`) and picks up again when a delivery arrives or power comes back.
* **Assist** (`G` + click, `ASSIST [G]` button, or smart right-click) — constructors build sites, **boost factories** (+build power ->
  faster production; the assisted share of the work costs **+30% materials**) and repair damaged friendlies. Combat units **escort / guard**
  their Assist target. Assist order lines are **gold**.
* **Stances** (`T` cycles, `AGG / DEF / HOLD` buttons): **Aggressive** chases enemies within sensor range (leashed), **Defensive** (default)
  holds its guard anchor and fires only inside weapon range, **Hold Fire** fires only on an explicit Attack order.
* **Physical logistics units** (`scripts/resources/logistics_unit.gd`, `logistics_network.gd`) — dedicated carriers are owned by a Logistics
  Depot: Terran **Haul Trucks**, Zephyr **Cargo Airships**, Ironclad **Freight Trains**, Helios **Hover Supply Skiffs**. Each runs
  `IDLE -> TO_PICKUP -> LOADING -> TO_DROPOFF -> UNLOADING` and shows a glowing crate while loaded. Chain: Extractor ore -> Smelter ->
  **Refined Metal Storage Depot** -> construction sites / factories / fabricators / constructor bots. Every building and constructor has
  a modest **internal storage** (storage depots hold 500). A producing or under-construction building below **25%** posts an
  **URGENT** request; the dispatcher always serves URGENT first (lowest fill, then oldest), then normal top-ups (<75%), then haul jobs.
  The HUD inspector shows storage bars, `URGENT` / `STALLED` badges, assisting constructors and assigned logistics units.
  **There are no automatic stream routes any more** — 100% of ore / metal / alloy movement is physical carriers.
* **Truck-built roads** (`scripts/resources/road_network.gd`) — Haul Trucks pave a dark-slate armored road (cyan edge lines, amber
  centre dashes) behind themselves wherever the ground is unpaved, paying **4 energy per 5 m segment** from the grid's surplus energy
  bank (no energy → no road; the truck keeps driving off-road). **Every ground unit of every faction moves 2.5× faster on roads**, and
  ground units / trucks follow a road-aware A* (road edges cost distance / 2.5) so they detour onto a paved corridor whenever it is faster.
* **Ironclad rail + station bay trains** (`scripts/resources/rail_network.gd`) — rail tracks are laid between facilities (LOGISTICS tab →
  **Lay Rail (Ore)**) and cost **unrefined metal (raw ore)**, 2 ore per 8 m — never refined metal; without enough ore the track is refused.
  Trains are **not buildable units**: each Ironclad **Logistics Station** has **Train Bays (1–6, strictly 1 train per bay)** and
  **Train Cars (1–6)**; each train renders 1 locomotive + N articulated freight cars and carries 15 × N cargo. Trains route along the
  laid track graph and flag `NO RAIL LINK` (direct fallback) when a target is not connected. Select a station for
  `+ Add Train Bay` / `+ Add Train Car`.
* **2× constructor storage** — Ironclad (train faction) and Helios (Monolith faction) Commanders carry 240 metal / 80 alloy and
  Engineers 120 / 40 (Terran / Zephyr: 120 / 40 and 60 / 20). The selection panel shows `Cargo: X/Y Metal, A/B Alloy`.
* **Dedicated METAL SUPPLY carriers** — `LogisticsUnit.LogisticsSpecialty.METAL_SUPPLY` units (Metal Supply Truck / Airship / Skiff,
  even-numbered Ironclad bay trains) only take raw-ore and refined-metal jobs (never alloy) and still obey the `<25%` URGENT rule.
  Starting depots field 2 GENERAL + 2 METAL SUPPLY carriers; the inspector tags each `[GENERAL]` / `[METAL SUPPLY]`.

![Truck-laid roads with tanks on them + Ironclad Logistics Station bay train on rail](docs/screenshots/roads_and_trains.png)

## Start Menu, Pause Menu & Loading Screens
The game boots (F5) into the **Start Menu** over a live, slowly orbiting 42 km² planet (starfield + atmosphere, no HUD, no
simulation running). App flow is a small state machine, `GameFlow` (`scripts/ui/game_flow.gd`):
`START_MENU → LOADING → IN_GAME ⇄ PAUSED → LOADING → …`.

![Start Menu over the orbiting planet with the Skirmish setup card](docs/screenshots/start_menu.png)

* **Start Menu** (`scripts/ui/start_menu.gd`): *Skirmish / New Match* (faction with 1-line logistics + signature-mechanic summary, climate
  Temperate / Arctic / Desert / Storm, editable seed + Randomize, **Launch Match**), *Multiplayer / Servers* (the existing server browser;
  hosting / joining launches the match), *Factions Codex* (the existing faction inspector, T1–T5 rosters), *Settings & Controls*, *Quit*.
* **Pause Menu** (`Esc` or the `MENU [Esc]` pill in the top bar): Resume, Restart Match (same faction / climate / seed), Settings & Controls,
  Return to Start Menu, Quit. `Esc` priority: cancel an armed order / placement → close an open drawer (Factions / Multiplayer / Settings) →
  toggle pause. Single-player pauses the tree (`get_tree().paused`; menu / settings / loading UI are `PROCESS_MODE_ALWAYS`); with an active
  multiplayer session the simulation keeps running and the overlay says *MULTIPLAYER ACTIVE — SIMULATION RUNNING*.
* **Loading Screens** (`scripts/ui/loading_screen.gd`): used for New Match, Restart, Return to Start Menu and planet seed / climate
  regeneration. Five real stages (planet init → terrain & biomes → forests / ore / weather → faction rosters & economy grid → command base &
  camera) with frames yielded in between, an eased 0 → 100 % bar, a rotating orbital reticle, fade in / out and 14 rotating tactical tips.
  Headless runs and `--skip-menu` skip fades and frame waits.
* **Settings & Controls** (`scripts/ui/settings_panel.gd`, persisted to `user://settings.cfg` via `ConfigFile`, applied live): camera pan speed,
  zoom sensitivity, Strategic-CRT scanlines, bloom / glow, plus the full hotkey reference.

![Loading screen mid-progress](docs/screenshots/loading_screen.png)
![Pause menu over a match at 1280x720](docs/screenshots/pause_menu.png)
![Settings and controls](docs/screenshots/settings.png)
![HUD at 1280x720: card, build bar and command panel side by side](docs/screenshots/hud_720p.png)

**Skipping the menu** (tests, tools, quick iteration): `godot --path . -- --skip-menu`, or in code `Main.boot_mode = Main.BootMode.MATCH`
before adding the scene to the tree, or `main.flow.skip_to_match({"faction": 1, "preset": 2, "seed": 99})` (synchronous). The real
loading sequence is `await main.flow.start_match(config)`; `flow.restart_match()` and `flow.return_to_menu()` use it too. Scenes added
under a test `SceneTree` script (no `current_scene`) go straight into a match, so headless tests need no changes.

## Controls
| Input | Action |
|---|---|
| RMB drag | Orbit camera |
| W A S D / arrow keys | Smooth pan over the surface (speed scales with zoom altitude; ignored while typing in a text field) |
| Q / E | Rotate (yaw) around the surface normal |
| Mouse wheel | Zoom 6 m ➜ 4800 m (strategic CRT mode beyond 450 m, restored below ~420 m) |
| 1 – 6 | Focus Infantry / Tank / Base / Titan / Orbital / Ridge (terrain) view |
| LMB | Select unit / structure; place the chosen structure/unit; pick link source/target |
| LMB drag | Box select (combat units preferred over buildings) |
| Shift + LMB / drag | Toggle / add to the selection |
| Double-click | Select all visible friendly units of that type |
| RMB (click) | Move with formation spread · on an enemy: Attack · on a friendly site/factory: Assist · cancels build/arm tools |
| A then LMB | Attack-Move (A arms the order when units are selected; arrows still pan sideways) |
| P then LMB | Patrol between the current position and the clicked point |
| X | Stop (halt + clear queued orders) |
| G then LMB (or ASSIST [G]) | Assist: constructors build a site / boost a factory / repair; combat units escort. Smart RMB on a friendly site/factory (constructors) or on a constructor (combat units) does the same |
| T (or AGG / DEF / HOLD) | Cycle / set unit stance: Aggressive · Defensive · Hold Fire |
| Build bar + LMB | Place a construction-site blueprint (green/red ghost); selected or nearest idle constructor builds it · RMB / Esc cancels · Shift places more |
| Shift + any order | Queue it after the current order |
| F1 / F2 / F3 / F4 | Attack / sensor / shield range rings · ALL friendly vs selection (also HUD pills ATK / SEN / SHD / ALL) |
| Ctrl + LMB | Move order for the selection |
| Esc | Cancel armed order / placement ➜ close open drawer ➜ Pause Menu (toggle) |
| Del | Delete selected structure |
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
# only some shots, e.g. the RTS combat + building close-ups:
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- /tmp/shots rts_combat buildings_closeup industry_closeup
# Start Menu / Loading Screen / Pause Menu / Settings / 720p HUD:
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/screenshot_ui.gd -- docs/screenshots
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
        units  buildings (adjacency, building_art)  combat (weapons, projectiles)  game (unit commands)
        resources  defense  net  ui (hud, game_flow, start/pause menus, settings, loading screen, range rings, order lines)  main.gd
assets/fonts (Rajdhani, SIL OFL)
```

## License
MIT — see [LICENSE](LICENSE). Copyright (c) 2026 Thomas Warren Landry.
