# Planetary Forge

> A next-generation real-time strategy prototype: **planet-scale warfare on a real sphere**, **adjacency-boosted
> fortifications**, **automated resource logistics**, **units from 1.2 m soldiers to the 60 m winged Forge Titan**,
> **host-based multiplayer with an open server browser** and a **multi-core simulation scheduler**.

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
* **Spherical planet** — a **42 km²** world (radius **1828.18 m**, `Planet.surface_area_km2()`): exact great-circle distance, surface snapping, tangent bases, analytic picking.
* **Unit scale hierarchy**: 24-soldier infantry battalion (1.2 m armored troopers, one `MultiMesh`), 4.5 m tank, 5–11 m
  structures, **60 m sculpted winged "Forge Titan"** (~50x a soldier, ~3 % of the planet radius) with dorsal wing-fin
  array, thruster plumes, chest reactor and dual heavy arm cannons.
* **SC:FA adjacency**: storage ➜ extractor (+12.5 % each, cap +50 %), power ➜ factory/smelter (+15 % speed, −10 % energy),
  power ➜ shield/turret, wall ➜ turret/shield (+15 % HP/armor), storage ➜ factory/smelter (−10 % mass cost). Live recalculation + glowing conduits.
* **DSP-style automation**: deposits ➜ extractors ➜ storages ➜ conveyor links with visible packets ➜ smelter
  (ore ➜ mass ➜ components) ➜ factory that builds tanks, all on a shared energy grid.
* **Defense**: point-defense turrets, shield generator domes (damage absorption + recharge), fortified walls.
* **Host multiplayer + server browser**: ENet host-authoritative command model, LAN UDP discovery (port 42424),
  pluggable master-server HTTP directory, search/filter. *(Command replication prototype — full state sync is next.)*
* **Multi-core**: `SimScheduler` runs steering and logistics batches on `WorkerThreadPool` across all cores
  (HUD shows cores / parallel ms / jobs).
* **Strategic CRT zoom mode**: zoom out past 450 m and 3D rendering is culled (simulation continues) in favour of a
  CRT-shaded tactical-symbol display — large GPU/CPU savings at planet scale.
* **Sculpted procedural unit art**: `shaders/unit_armor.gdshader` sci-fi metallic armor PBR (panel seams, rim sheen), beveled/tapered `ArrayMesh` geometry (`scripts/core/mesh_builder.gd`), optional `custom_model_scene` slot on `UnitBase` for future Blender `.glb` models.
* **Dark-metal art direction** & slate RTS HUD — see [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md).

![Strategic CRT mode](docs/screenshots/strategic_crt.png)

## Controls
| Input | Action |
|---|---|
| RMB drag | Orbit camera |
| W A S D | Pan over the surface |
| Mouse wheel | Zoom 6 m ➜ 4800 m (strategic CRT mode beyond 450 m, restored below ~420 m) |
| 1 – 5 | Focus Infantry / Tank / Base / Titan / Orbital view |
| LMB | Select; place the chosen structure/unit; pick link source/target |
| Ctrl + LMB | Move order for the selected mobile unit |
| Esc / Del | Cancel tool / delete selected structure |
| HUD build tabs | BASIC · ADVANCED · LOGISTICS · EXPERIMENTALS |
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

## Multiplayer & multi-core design (short)
* Host (`NetworkManager.host_server`) is authoritative; clients send **commands**, the host validates and broadcasts them.
* Hosts advertise `{name, host, port, players, max_players, planet_radius, version, map_name}` on UDP 42424;
  `ServerBrowser` lists/filters open servers and has a `master_server_url` hook for internet directories.
* `SimScheduler` splits packed-array batches into `2 × cores` chunks on `WorkerThreadPool`; workers never touch the SceneTree.
* Roadmap: C++20 GDExtension hot paths, region-sharded simulation, state snapshots/late join.

## Repository layout
```
project.godot  scenes/main.tscn  shaders/  docs/  tests/  tools/
scripts/core (scheduler, palette)  planet  units  buildings  resources  defense  net  ui  main.gd
```

## License
MIT — see [LICENSE](LICENSE). Copyright (c) 2026 Thomas Warren Landry.
