# Planetary Forge — Art Direction

Reference mood: *Supreme Commander: Forged Alliance* and *Planetary Annihilation* — industrial armor under a
golden-hour sun, glowing cores, big translucent shield bubbles and a dark slate command UI.
Everything is **procedural and lightweight**: no imported textures or meshes.

## Palette (`scripts/core/palette.gd`)

| Role | Colour |
|---|---|
| Gunmetal / Obsidian / Olive-steel armor | `#2d343d` / `#12151b` / `#4a5340` |
| Cyan energy & friendly team accent | `#38d9ff` |
| Amber / gold reactor cores & power | `#ffb830` |
| Positive / fortification | `#46e07a` |
| HUD panel / border | `#0f1620` / `#3a5570` |

Armor uses PBR `StandardMaterial3D` with `metallic ≈ 0.75`, `roughness ≈ 0.36`; cores, rings and light strips use
emissive materials that feed the WorldEnvironment glow.

## Planet & sky
* `shaders/planet_surface.gdshader` — procedural continents (rock / olive plains / snow caps), weathering noise and
  industrial plating with faint cyan seams. The mesh stays an exact sphere (gameplay math depends on it).
* `shaders/atmosphere.gdshader` — slightly larger sphere with a Fresnel limb glow (blue-white, warmed on the sun side).
* `shaders/starfield_sky.gdshader` — space skybox with nebulae and stars.
* Warm golden-hour `DirectionalLight3D` with shadows, cool ambient fill, filmic tonemap, glow/bloom.

## Units & structures
* Forge Titan: four-legged siege walker with knee armor, chassis light-strips, armored shoulder pauldrons carrying
  **twin heavy cannons**, a glowing cyan **reactor ring** around an amber core, dorsal superstructure with a rotating
  amber **halo**, and a hovering **orbital ring-ship** escort.
* Shield Generators and the Titan render `shaders/fresnel_shield.gdshader` domes: faint fill, crisp rim, scanning band;
  overlapping domes read as perimeter bubbles.
* Adjacency links are glowing conduits (`shaders/conduit.gdshader`): amber extraction, cyan power/defense, green fortification.
* Team accents: friendly = cyan, hostile = amber/red.

## HUD (`scripts/ui/hud.gd`)
Dark slate (`#0f1620`) panels with metallic `#3a5570` borders.
* Top bar: ORE / MASS / COMP stockpiles with live green/red `(+rate/s)`, power draw/supply and grid efficiency,
  unit/structure counts, multi-core stats, camera shortcuts and **MULTIPLAYER / SERVERS** drawer.
* Bottom-left: selection card (name, tier, scale in meters, health + shield bars, itemised adjacency bonuses).
* Bottom-center: build tabs **BASIC / ADVANCED / LOGISTICS / EXPERIMENTALS**.

## Strategic CRT mode
When zoomed out past 220 m the 3D scene is culled and replaced by a tinted CRT display with tactical symbols
(`shaders/crt_strategic.gdshader`, `scripts/ui/strategic_overlay.gd`) — see ARCHITECTURE.md §9.

Screenshots: `docs/screenshots/` (rendered headlessly with Mesa software GL via `tools/screenshot.gd`).
