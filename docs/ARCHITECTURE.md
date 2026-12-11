# Planetary Forge — Architecture

## 1. Why Godot 4

| Option | Verdict |
|---|---|
| **Godot 4.3** | **Chosen.** MIT-licensed, tiny download, plain-text scenes/scripts that diff cleanly on GitHub, headless mode for CI tests, `WorkerThreadPool` and high-level multiplayer (ENet) built in, GDExtension (C++20) for later hot-path scaling. |
| Unity | Excellent DOTS/ECS, but proprietary licensing, binary-heavy projects, and no free headless CI story as clean as Godot's. |
| Unreal | Best fidelity, but multi-GB toolchain and C++-first iteration is overkill for a systems prototype. |
| Bevy | Superb ECS and multi-core scheduling, but no editor, no mature UI, and a young ecosystem. A future simulation core could still live in Rust/C++ behind GDExtension. |

Renderer: **GL Compatibility** (works everywhere, including software GL for CI screenshots).

## 2. Spherical planet math (`scripts/planet/planet.gd`)

The planet is a sphere centred on the world origin with radius **1828.18 m** (sea level) — a **42 km²** surface (`surface_area_km2()` = `4π r² / 1e6`). The cube-sphere mesh uses 192 segments per face, radially displaced by procedural terrain; the atmosphere halo sits at `radius * 1.03`.

* `snap_to_surface(pos, offset)` → `normalize(pos) * (get_elevation_at(pos) + offset)` — elevation is interpolated from the
  same triangle grid that is rendered, so units sit exactly on the visible surface.
* `get_surface_basis(pos)` → basis with +Y = outward normal, +X = east, −Z = north
* `great_circle_distance(a, b)` → `R * atan2(|a×b|, a·b)` (numerically stable, exact)
* `point_from_offset(origin, east, north)` → rotate along the great circle by `dist / R`
* `ray_hit(origin, dir)` → bounding-sphere entry (or the eye itself when a low RTS camera is inside the 150 m terrain bound) + ray march against the heightfield (no physics bodies)
* Mesh: cube-sphere `ArrayMesh` (padded grid → seam-free normals), shaded by `shaders/planet_surface.gdshader`
  (vertex attributes: `COLOR.rgb` biome albedo, `COLOR.a` water depth, `UV.x` snow, `UV.y` start-plateau plating).

### 2a. Procedural generation (`scripts/planet/planet_generator.gd`)

`PlanetGenerator(seed, preset)` samples `FastNoiseLite` 3D noise on unit directions: fBm continents (+ preset `sea_bias`),
ridged-multifractal mountain belts, moisture, temperature (latitude + elevation lapse + preset offset) and detail.
`classify_terrain` → `DEEP_SEA` (< −14 m), `SHALLOW_SEA`, `PLAINS`, `FOREST` (moist & warm), `HILLS` (> 16 m or rolling),
`MOUNTAINS` (ridge mask); `classify_biome` → 10 biomes. Presets `TEMPERATE / ARCTIC / DESERT / STORM` tune sea level,
temperature, moisture and mountain density (Temperate ≈ 46 % sea, 19 % plains, 18 % hills, 11 % forest, 6 % mountains —
see `tools/terrain_stats.gd`).

* **Determinism**: everything derives from `(seed, preset, start sites)`. The 6 cube faces are generated in parallel on
  `WorkerThreadPool`, each task with its **own generator clone** (FastNoiseLite isn't shared across threads); forest
  scatter uses 16 chunks with a per-candidate hash RNG, so output is identical regardless of scheduling. Generated
  heights/colours are cached statically per key (`Planet.clear_cache()`).
* **Start sites**: `find_start_site` picks dry non-mountain land near the requested direction; `add_start_site` stamps a
  flat 6 m plateau (95 m core, 150 m falloff) with a mountain ridge ~180 m north, a sea basin ~250 m south, a forest grove
  and a hill, so every seed has a playable showcase base.
* **Gameplay API**: `get_elevation_at`, `get_terrain_at`, `get_biome_at`, `terrain_speed_multiplier`,
  `domain_can_traverse(domain, climbs, terrain)`, `can_unit_traverse(unit, dir)`, `can_build_at(dir, offshore)`.
* `regenerate(seed, preset)` rebuilds the mesh + forests and `main.regenerate_planet` re-seats every entity and link
  (host-authoritative `planet` command; `planet_seed/planet_preset` are in the server advert).
* **Forests**: `ForestScatter` — one `MultiMeshInstance3D` of low-poly conifers tinted per biome/preset.
* **Weather**: `WeatherSystem` — camera-local `CPUParticles3D` (rain / snow / sand), screen tint, storm lightning;
  AUTO follows preset & the biome under the camera. Forests, weather and atmosphere are hidden in Strategic CRT mode.

Units move with `SimScheduler.steer_point`, which rotates the position about `pos × target` — a great-circle step
that stays on the sphere by construction.

## 3. Unit scale hierarchy (`scripts/units/`)

`UnitBase` (HP / armor / shield, great-circle movement, radial-up orientation) with a `ScaleTier` enum:

| Tier | Class | `scale_meters` |
|---|---|---|
| `INFANTRY_BATTALION` | `InfantryBattalion` — 24 armored troopers in one `MultiMesh`, one selectable unit, ~4.8 m formation | **1.2** |
| `VEHICLE` | `TankUnit` — sloped glacis hull, skirts, turret, muzzle brake | **4.5** |
| `STRUCTURE` | `BuildingBase` and all structures (footprint radius 1.5 – 4.5 m) | 5 – 11 |
| `EXPERIMENTAL` | `MountainExperimental` ("Forge Titan", sculpted winged mech) | **60.0** |

**Domains** (`UnitBase.UnitDomain`): `LAND` (plains/forest/hills; mountains only with `can_climb_mountains`), `AIR`
(everything, flies at `cruise_altitude` above terrain), `SEA` (shallow/deep sea only), `AMPHIBIOUS` (all but mountains).
`step_move` checks `Planet.can_unit_traverse` for every step, slows units on forest/hills/mountains and emits
`movement_blocked` at an impassable edge. Prototypes: `SpiderBot` (Zephyr, 3.2 m, six articulated legs from
`MeshBuilder.articulated_leg`, tripod gait, body tilts to the terrain normal, high-ground bonus), `AirUnit` (Wisp VTOL),
`NavalUnit` (Trident Frigate, 32 m). Factions: see [FACTIONS.md](FACTIONS.md).

`1.2 < 4.5 < buildings < 60` is enforced by tests. Meshes are authored on a `visual_root` child scaled by `visual_scale`, so world sizes match `scale_meters`. Buildings/units were shrunk to ~50 % of the first prototype while the planet grew ~11x, so the world reads as truly planetary.

## 4. Adjacency graph (`scripts/buildings/adjacency_system.gd`)

Two buildings are adjacent when `great_circle_distance(a, b) <= footprint_a + footprint_b + 1.5 m`.
On every placement/removal the whole graph is recomputed (cheap at RTS building counts) from a rule table:

| Source → Target | Bonus | Per source | Cap |
|---|---|---|---|
| Metal Storage → Metal Extractor | extraction | +12.5 % | +50 % |
| Power Generator → Metal Extractor | energy cost | −10 % | −30 % |
| Power Generator → Helios Monolith | production speed / energy cost | +25 % / −10 % | +100 % / −40 % |
| Power Generator → Factory / Smelter / Fabricator | production speed | +15 % | +60 % |
| Power Generator → Factory / Smelter / Fabricator | energy cost | −10 % | −40 % |
| Power Generator → Shield Generator | shield recharge | +20 % | +60 % |
| Power Generator → Point Defense | fire rate | +15 % | +60 % |
| Fortified Wall → Point Defense / Shield Generator | max HP / armor | +15 % | +60 % |
| Metal Storage → Factory / Smelter / Fabricator | metal cost | −10 % | −30 % |

Each building stores itemised `adjacency_details` for the inspector. Links are drawn as glowing conduits
(amber = extraction, cyan = power/production/defense, green = fortification/cost) via one `MultiMesh`.

## 5. Metal pipeline & faction logistics (`scripts/resources/`)

Full detail in [ECONOMY.md](ECONOMY.md). `ResourceTypes`: `RAW_METAL_ORE`, `REFINED_METAL`, `ALLOY_COMPONENTS`, `ENERGY`.

`ResourceNode` (land / offshore metal deposit, energy vent) → `MassExtractor` (T1/T2/T3, offshore platforms) →
`MassStorage` → physical carriers in the faction's `LogisticsMode` (**truck route**, **cargo airship**, **rail + freight train**)
→ `ProcessorBuilding` (Smelter: ore → refined metal) → `ComponentFabricator` (metal → alloy components) →
`FactoryBuilding` with a `FactoryRole` (BARRACKS / VEHICLE_FACTORY / AIRFIELD / SHIPYARD / LOGISTICS_DEPOT).

**Cumulative in-place tier upgrades.** `FactoryBuilding.tech_tier` (1..`max_tier` 5) upgrades in place via `upgrade_to_tier()` (instant) or
`start_upgrade()` / `request_upgrade()` (timed, draws grid energy, saves up if unaffordable). A factory at tier N builds every unit of
tiers 1..N for its `(faction_id, factory_role)`: `get_available_units()`, `get_available_units_by_tier()`, `can_produce_unit(id)`;
`queue_unit()` rejects units above `tech_tier`. Rosters are data in `scripts/factions/rosters/roster_*.gd` (one
`_u(id, name, tier, domain, factory_role, unit_role, cost_metal, cost_alloy, hp, summary, special_rules)` row per unit, `FactionTypes.UnitRole`
enum, `special_rules` such as `shield_strength`, `shield_stationary_only`, `can_climb_mountains`, `carrier_mode`) and queried through
`FactionDatabase.roster()/available_units()/units_with_role()`. 5-8 units per (faction, building, tier), deliberately asymmetric (Helios
mobile shields at T1-T5; Syndicate only T3 + a stationary-only T5; Zephyr light flicker/airborne shields; Terran moderate from T2).
`UnitBase.apply_unit_def()` configures spawned units and `is_shield_active(is_moving)` gates stationary-only shields.

Helios skips routes: `AllInOneMetalFacility` (Monolith) extracts, refines, fabricates and stores in one building and
hands off to adjacent factories. Route validity is terrain-aware (`RailNetwork.ground_path_clear`: ground modes sample
the great-circle path and reject mountains/sea; airships fly above the tallest terrain).

`ResourceManager.step(dt)`: energy grid → building ticks → dispatch carriers → **one parallel batch advances every
carrier on every route** → deliver.

## 6. Defense (`scripts/defense/`)

* `PointDefenseTurret` — closest-hostile acquisition, tracking twin-barrel housing with recoil, shells via the
  `ProjectileManager` (instant hit when none is wired, e.g. headless unit tests), adjacency fire-rate/fortification.
* `ShieldGenerator` — dome (Fresnel shader) absorbs damage for everything inside; damage routing is installed on
  every unit by `ResourceManager.register_*`; recharges from the grid, adjacency-boosted.
* `FortifiedWall` — 5 000 HP / 60 armor segment that fortifies neighbouring turrets/shields.

### 6a. Weapons, projectiles and combat FX (`scripts/combat/`)

* `Weapons.for_role(role, tier, faction)` → `{kind, range, damage, cooldown, splash, sensor}` for every roster unit
  (BALLISTIC, ARTILLERY, MISSILE, BEAM, PLASMA; Helios turns cannons into prism beams, Ironclad experimentals mount siege
  artillery). Prototype units/buildings set their own `attack_range`, `sensor_range`, `shield_range`.
* `ProjectileManager` (one per scene, pooled `Projectile` nodes + pooled FX meshes) integrates at 90 Hz substeps with gravity
  `-pos.normalized() * 9.81` (radial). `solve_ballistic` uses a uniform-gravity first guess corrected by 4 shooting iterations
  through the same integrator (lands within cm); artillery uses lofted flight times. Missiles boost, then steer at a turn
  rate that grows with age, keep 3 m terrain clearance and proximity-fuse. Beams apply instantly.
* `apply_hit` is shield-aware: a same-team Shield Generator dome covering the target, or the target's own active shield
  (`UnitBase.is_shield_active(is_moving())` — the Ironclad T5 bastion's shield is offline while moving), produces a ripple
  ring on the dome; otherwise a hull flash + ring. Splash damage falls off linearly.

### 6b. RTS orders (`UnitBase.order_tick`, `scripts/game/unit_commands.gd`, `main.gd`)

* Orders: `MOVE`, `ATTACK` (close to 90 % of weapon range, then hold and fire), `ATTACK_MOVE` (engage anything within the
  aggro radius = weapon range stretched toward sensor range, then resume), `PATROL` (swap origin/destination on arrival),
  Stop; Shift appends to `order_queue`. All units fire opportunistically at enemies in range while moving or idle.
* Main sends `{"type": "unit_order", "order", "unit_ids", "target" | "target_id", "queue"}` through `NetworkManager`; every
  peer applies it with the same deterministic `UnitCommands.formation_slots` grid (rows across the travel direction,
  spacing from the largest unit) + greedy slot assignment.
* Picking is screen-space (projected hull radius, min 16 px; mobile units beat structures on ties), box selection projects
  every friendly unit into the marquee rect, double-click matches `UnitCommands.type_key`.
* Visuals: `OrderVisuals` (selection rings, order ribbons, pulsing waypoints) and `RangeOverlay` (attack / sensor / shield
  rings, cached per unit) build surface-conforming ribbons with `SurfaceDraw` into `ImmediateMesh`es; `SelectionOverlay`
  draws the marquee; `StrategicOverlay` projects the rings in CRT mode.

## 7. Host-based multiplayer + open server browser (`scripts/net/`)

* **`NetworkManager`** — authoritative host (listen-server, `dedicated` flag ready) on `ENetMultiplayerPeer`.
  `host_server(port, name, max_players)`, `join_server(address, port)`, `disconnect_session()`.
  All gameplay input is a **command dictionary** (`build`, `link`, `order`, `spawn`, `remove`, `skirmish`).
  Clients `rpc_id(1, …)` a command to the host, the host validates it (`command_validator`), applies it and
  broadcasts it; `main.gd` reacts only to `command_applied`, so simulation is decoupled from rendering and
  from the transport. Offline play uses the same path (the local machine is its own host).
  *Current scope:* command replication on a deterministic start state; full state snapshots / late-join
  sync are the next milestone.
* **`ServerBrowser`**
  * **LAN**: hosts broadcast `PFORGE1{json}` on UDP **42424** every second with
    `{name, host, port, players, max_players, planet_radius, version, map_name}`; clients bind the port and fill
    the registry (`host` is taken from the packet source).
  * **Internet hook**: `master_server_url` — `GET` returns a JSON array of the same dictionaries; hosts can
    `POST` theirs (`publish_to_master`). Plug any tiny directory service in.
  * Registry with `search_servers(query, only_open)` and `prune_stale()`.

## 8. Full multi-core utilisation

* **`SimScheduler`** (`scripts/core/sim_scheduler.gd`) — `WorkerThreadPool.add_group_task` over
  `OS.get_processor_count() × 2` chunks, `wait_for_group_task_completion`, then the main thread concatenates and
  commits. Exposes `core_count`, `last_parallel_ms`, `total_jobs_run` (shown in the HUD).
* Worker jobs run **only on packed arrays** (`PackedVector3Array` positions/targets, `PackedFloat32Array` speeds /
  packet progress) with **zero SceneTree access**; each job writes its own result slot. Batches below
  `parallel_threshold` run inline.
* Current parallel workloads: spherical steering of the drone swarm, logistics carrier progression, planet
  face generation (6 tasks) and forest scatter (16 chunks).
* Rendering is draw-call-light: `MultiMesh` for soldiers, packets, drones and adjacency conduits.
* **Roadmap**: move steering / targeting / pathing into a C++20 GDExtension that operates on the same packed
  buffers (spatial hash for neighbour queries), and shard the sim by planet region.

## 9. Strategic CRT zoom mode (performance + readability)

`OrbitalCamera` zooms from 6 m to 4800 m (far plane 25 000). `strategic_zoom_threshold` (default **450 m**) with restore below **420 m** emits
`strategic_mode_changed(enabled)`. `main.gd` reacts:

* **Culling**: every unit/structure root, logistics link (and its packets), adjacency conduit, resource node,
  drone swarm and the atmosphere halo get `visible = false`. Cosmetic animations (soldier bob, Titan rings,
  swarm steering) early-out. **Simulation keeps running** — only rendering is removed. Entities spawned while
  in strategic mode start hidden.
* **Display**: `shaders/crt_strategic.gdshader` (full-screen `ColorRect`, phosphor scanlines + green/cyan tint +
  vignette) and `scripts/ui/strategic_overlay.gd` — a single `_draw()` Control that projects everything to
  screen space, skips far-side entities with a horizon test, and draws tactical symbols (chevron = infantry,
  diamond = tank, double hexagon = experimental, square-in-circle = extractor, ring = resource node, filled square
  = storage, amber diamond/bolt = power, trapezoid = smelter/factory, crosshair = turret, cyan circle = shield,
  bar = wall, thin glowing lines = logistics).
* Forests, weather particles/tint and the atmosphere are hidden as well; new symbols: spider (dot with six legs),
  aircraft (delta), ship (hull), Monolith (gold triangle with a cyan core).
* The HUD shows a `STRATEGIC CRT MODE (3D CULLED)` badge. Zooming below ≈211 m restores full 3D.

## 10. Visual direction

See [`ART_DIRECTION.md`](ART_DIRECTION.md). Bloom is deliberately restrained: `main.gd` sets glow intensity **0.22**,
bloom **0.04**, HDR threshold **1.35** (softlight blend) and every emissive goes through `Palette.emissive_energy`
(×0.45, max 2.2) — power generators, storage, extractors and the Titan's reactor/cannons read as lit, not blown out.

## 11. Tests

`tests/run_tests.gd` (run via `tests/run_tests.sh`, 480 checks) covers spherical math, scale hierarchy, adjacency (1–4
storages, caps, removal), the 3-stage resource chain, defense, scheduler, networking + server browser, camera, main
scene, HUD, strategic CRT mode, **bloom limits**, **4 factions × T1–T5 × land/air/sea**, **generator determinism (same
seed ⇒ same planet, incl. the threaded build)**, **all six terrain types present**, **LAND/AIR/SEA/AMPHIBIOUS
passability** (tank stopped at the ridge, spider climbs it), **can_build_at**, spider/air/naval prototypes, extractor tiers
+ offshore deposits, **all 4 logistics modes** (route validity, rail > truck > airship throughput, Monolith hand-off),
**factory roles** (each building produces its unit class; depots add carriers), **5-8 units per faction/building/tier rosters**, **cumulative factory tier upgrades**, **Helios vs Syndicate vs Zephyr vs Terran shield / climbing asymmetry** (incl. stationary-only shields) and the factory HUD panel/FACTIONS filters and **presets → weather + CRT hiding**, plus **WASD/Q-E camera**
(no NaN / altitude collapse, zoom-scaled speed), **click / box / Shift / double-click selection**, **Move (formation),
Attack, Attack-Move, Patrol, Stop + queueing**, **range-ring toggles + terrain conformity**, **building art + tier
chevrons + animation**, and **projectile physics** (radial-gravity ballistic arcs, artillery splash, homing missiles vs
moving targets, beams, shield vs hull hits incl. the Ironclad stationary-only shield and Shield Generator domes).
