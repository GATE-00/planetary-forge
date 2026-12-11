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

The planet is a sphere centred on the world origin with radius **1828.18 m** — a **42 km²** surface (`surface_area_km2()` = `4π r² / 1e6`). The cube-sphere mesh uses 160 segments per face for a smooth horizon; the atmosphere halo sits at `radius * 1.03`. Everything on the surface is
described by a position vector of length `radius`.

* `snap_to_surface(pos)` → `normalize(pos) * radius`
* `get_surface_basis(pos)` → basis with +Y = outward normal, +X = east, −Z = north
* `great_circle_distance(a, b)` → `R * atan2(|a×b|, a·b)` (numerically stable, exact)
* `point_from_offset(origin, east, north)` → rotate along the great circle by `dist / R`
* `ray_hit(origin, dir)` → analytic ray/sphere (no physics bodies needed for picking)
* Mesh: cube-sphere `ArrayMesh`, shaded procedurally by `shaders/planet_surface.gdshader`.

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

`1.2 < 4.5 < buildings < 60` is enforced by tests. Meshes are authored on a `visual_root` child scaled by `visual_scale`, so world sizes match `scale_meters`. Buildings/units were shrunk to ~50 % of the first prototype while the planet grew ~11x, so the world reads as truly planetary.

## 4. Adjacency graph (`scripts/buildings/adjacency_system.gd`)

Two buildings are adjacent when `great_circle_distance(a, b) <= footprint_a + footprint_b + 1.5 m`.
On every placement/removal the whole graph is recomputed (cheap at RTS building counts) from a rule table:

| Source → Target | Bonus | Per source | Cap |
|---|---|---|---|
| Mass Storage → Mass Extractor | extraction | +12.5 % | +50 % |
| Power Generator → Factory / Smelter | production speed | +15 % | +60 % |
| Power Generator → Factory / Smelter | energy cost | −10 % | −40 % |
| Power Generator → Shield Generator | shield recharge | +20 % | +60 % |
| Power Generator → Point Defense | fire rate | +15 % | +60 % |
| Fortified Wall → Point Defense / Shield Generator | max HP / armor | +15 % | +60 % |
| Mass Storage → Factory / Smelter | mass cost | −10 % | −30 % |

Each building stores itemised `adjacency_details` for the inspector. Links are drawn as glowing conduits
(amber = extraction, cyan = power/production/defense, green = fortification/cost) via one `MultiMesh`.

## 5. Resource & logistics automation (`scripts/resources/`)

`ResourceTypes`: `RAW_ORE`, `REFINED_MASS`, `COMPONENTS`, `ENERGY`.

`ResourceNode` (mass deposit / energy vent) → `MassExtractor` (ore, boosted by storages, pushes into adjacent
storages round-robin) → `MassStorage` → `LogisticsLink` (surface-hugging conveyor with visible packets) →
`ProcessorBuilding` (ore → refined mass → components) → `FactoryBuilding` (consumes components + mass + energy and
emits units). `PowerGenerator`s feed a planetary energy grid; `ResourceManager` computes
supply/demand and a satisfaction factor every step that scales all machines.

`ResourceManager.step(dt)`: energy grid → building ticks → spawn packets → **one parallel batch advances every
packet on every link** → deliver.

## 6. Defense (`scripts/defense/`)

* `PointDefenseTurret` — closest-hostile acquisition, rotating head, tracer fire, adjacency fire-rate/fortification.
* `ShieldGenerator` — dome (Fresnel shader) absorbs damage for everything inside; damage routing is installed on
  every unit by `ResourceManager.register_*`; recharges from the grid, adjacency-boosted.
* `FortifiedWall` — 5 000 HP / 60 armor segment that fortifies neighbouring turrets/shields.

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
* Current parallel workloads: spherical steering of the 1 024-drone swarm, logistics packet progression.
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
* The HUD shows a `STRATEGIC CRT MODE (3D CULLED)` badge. Zooming below ≈211 m restores full 3D.

## 10. Visual direction

See [`ART_DIRECTION.md`](ART_DIRECTION.md).

## 11. Tests

`tests/run_tests.gd` (run via `tests/run_tests.sh`) covers spherical math, scale hierarchy, adjacency (1–4 storages,
caps, removal), resource chain, defense, scheduler, networking + server browser, camera, main scene, HUD and
strategic CRT mode.
