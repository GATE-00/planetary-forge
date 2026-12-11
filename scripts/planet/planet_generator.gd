class_name PlanetGenerator
extends RefCounted
## Deterministic, seed-based procedural planet generator.
##
## Everything is a pure function of (seed, preset, radius, start sites) evaluated on unit-sphere
## directions `dir = pos.normalized()` with 3D FastNoiseLite, so the host and every client of a
## multiplayer session rebuild the *identical* 42 km^2 planet from one `int` seed - no terrain is
## ever sent over the network.
##
## Layers:
##   * elevation fBm        -> continents, seas and rolling hills
##   * ridged noise         -> mountain ranges (only on land)
##   * moisture fBm         -> forests / deserts / rainforests
##   * temperature          -> latitude gradient + noise + altitude lapse + preset offset
##   * start-site stamps    -> a flat buildable coastal plateau for every spawn with a nearby
##                             mountain ridge, forest grove, hills and sea (fair, readable spawns)

enum TerrainType { DEEP_SEA, SHALLOW_SEA, PLAINS, FOREST, HILLS, MOUNTAINS }
enum BiomeType { OCEAN, FROZEN_SEA, GRASSLAND, TEMPERATE_FOREST, RAINFOREST, DESERT, MESA, TUNDRA, SNOWFIELD, ALPINE }
enum Preset { TEMPERATE, ARCTIC, DESERT, STORM }

const TERRAIN_NAMES := ["Deep Sea", "Shallow Sea", "Plains", "Forest", "Hills", "Mountains"]
const BIOME_NAMES := ["Ocean", "Frozen Sea", "Grassland", "Temperate Forest", "Rainforest", "Desert",
		"Red-Rock Mesa", "Tundra", "Snowfield", "Alpine Peaks"]
const PRESET_NAMES := ["Temperate", "Arctic", "Desert", "Storm"]

## Per-preset climate knobs. sea_bias raises/lowers the waterline of the elevation fBm,
## temp/moist shift the climate, mountains widens the ridged-noise band.
const PRESETS := {
	Preset.TEMPERATE: {"sea_bias": 0.0, "temp": 0.0, "moist": 0.0, "mountains": 0.0},
	Preset.ARCTIC: {"sea_bias": 0.0, "temp": -0.62, "moist": -0.05, "mountains": 0.02},
	Preset.DESERT: {"sea_bias": -0.2, "temp": 0.45, "moist": -0.5, "mountains": -0.025},
	Preset.STORM: {"sea_bias": 0.05, "temp": 0.12, "moist": 0.38, "mountains": -0.01},
}

const DEEP_SEA_DEPTH := -14.0     ## below this (m) water is DEEP_SEA
const HILL_HEIGHT := 16.0         ## land above this (m) is HILLS
const MOUNTAIN_HEIGHT := 95.0     ## peak height contributed by a full mountain mask (m)
const MAX_HEIGHT := 150.0         ## conservative upper bound used by ray marching
const PLATEAU_HEIGHT := 6.0       ## start-site plateau elevation above sea level (m)
const MOUNTAIN_MASK := 0.5        ## mountain mask at/above which terrain is MOUNTAINS
const RIDGE_LO := 0.75
const RIDGE_HI := 0.89

enum Feature { PLATEAU, PEAK, BASIN, GROVE, HILL }

var seed_value := 1337
var preset := Preset.TEMPERATE
var radius := 1828.18
var params: Dictionary
var features: Array = []          ## [{kind, dir, inner, outer, cos_reach, value}]
var sites: Array[Vector3] = []
var _elev := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _moist := FastNoiseLite.new()
var _temp := FastNoiseLite.new()
var _detail := FastNoiseLite.new()


func _init(p_seed := 1337, p_preset := Preset.TEMPERATE, p_radius := 1828.18) -> void:
	seed_value = p_seed
	preset = p_preset
	radius = p_radius
	params = PRESETS[p_preset]
	_setup_noise(_elev, p_seed, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 1.15, 5)
	_setup_noise(_ridge, p_seed + 101, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_RIDGED, 1.9, 4)
	_setup_noise(_moist, p_seed + 202, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 2.2, 4)
	_setup_noise(_temp, p_seed + 303, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 1.4, 3)
	_setup_noise(_detail, p_seed + 404, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 22.0, 3)


static func _setup_noise(n: FastNoiseLite, s: int, t: int, f: int, freq: float, octaves: int) -> void:
	n.seed = s
	n.noise_type = t
	n.fractal_type = f
	n.frequency = freq
	n.fractal_octaves = octaves


## Thread-local copy (own FastNoiseLite instances, shared read-only feature list).
func clone() -> PlanetGenerator:
	var g := PlanetGenerator.new(seed_value, preset, radius)
	g.features = features
	g.sites = sites
	return g


func cache_key(res: int) -> String:
	var s := "%d|%d|%d|%.2f" % [seed_value, preset, res, radius]
	for d in sites:
		s += "|%.5f,%.5f,%.5f" % [d.x, d.y, d.z]
	return s


# ---- tangent-frame helpers (identical convention to Planet.get_surface_basis) -----------------

static func surface_basis(up: Vector3) -> Basis:
	var ref := Vector3.UP
	if absf(up.dot(ref)) > 0.999:
		ref = Vector3.RIGHT
	var east := ref.cross(up).normalized()
	return Basis(east, up, east.cross(up))


## Direction reached by travelling (east, north) meters over the surface from `origin`.
func offset_dir(origin: Vector3, east: float, north: float) -> Vector3:
	var o := origin.normalized()
	var dist := Vector2(east, north).length()
	if dist < 1e-6:
		return o
	var b := surface_basis(o)
	var heading := (b.x * east - b.z * north).normalized()
	return o.rotated(o.cross(heading).normalized(), dist / radius).normalized()


# ---- start sites ---------------------------------------------------------------------------------

## Deterministically pick a flat, low, mountain-free land site near `preferred` (keeps spawns on
## the lit hemisphere). Returns `preferred` if nothing better is found.
func find_start_site(preferred: Vector3, max_angle := 0.42, candidates := 700) -> Vector3:
	var pref := preferred.normalized()
	var best := pref
	var best_score := -INF
	var cos_max := cos(max_angle)
	var golden := PI * (3.0 - sqrt(5.0))
	for i in candidates:
		var y := 1.0 - (i + 0.5) / candidates * 2.0
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(golden * i) * r, y, sin(golden * i) * r)
		if d.dot(pref) < cos_max:
			continue
		var s := shape(d)
		if s[0] < 2.0 or s[0] > 14.0 or s[1] > 0.02:
			continue
		var rough := 0.0
		var bad := false
		for k in 6:
			var a := k * TAU / 6.0
			var sk := shape(offset_dir(d, cos(a) * 70.0, sin(a) * 70.0))
			if sk[1] > 0.2:
				bad = true
				break
			rough += absf(sk[0] - s[0])
		if bad:
			continue
		var score := -rough - acos(clampf(d.dot(pref), -1.0, 1.0)) * radius * 0.02
		if score > best_score:
			best_score = score
			best = d
	return best


## Terraform a start site: flat plateau with industrial plating, a mountain ridge to the north
## (spider-bot country), a forest grove to the west, hills to the east and a sea basin to the south.
func add_start_site(dir: Vector3) -> void:
	var o := dir.normalized()
	sites.append(o)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, sites.size()])
	_add_feature(Feature.PLATEAU, offset_dir(o, 0, 15), 95.0, 150.0, 1.0)
	for i in 9:
		var t := i / 8.0
		var p := offset_dir(o, lerpf(-90.0, 150.0, t), lerpf(175.0, 195.0, t) + rng.randf_range(-8.0, 8.0))
		_add_feature(Feature.PEAK, p, 0.0, rng.randf_range(50.0, 62.0), rng.randf_range(0.95, 1.2))
	_add_feature(Feature.BASIN, offset_dir(o, 10, -250), 90.0, 170.0, -34.0)
	_add_feature(Feature.GROVE, offset_dir(o, -150, 40), 60.0, 115.0, 0.75)
	_add_feature(Feature.HILL, offset_dir(o, 175, -10), 25.0, 95.0, 24.0)


func _add_feature(kind: int, dir: Vector3, inner: float, outer: float, value: float) -> void:
	features.append({"kind": kind, "dir": dir.normalized(), "inner": inner, "outer": outer,
			"cos_reach": cos(minf(PI, (outer + 5.0) / radius)), "value": value})


# ---- core fields ---------------------------------------------------------------------------------

## [height_m (raw, below 0 = water depth), mountain_mask 0..1, plate_mask 0..1, moisture_add, flatten]
func shape(dir: Vector3) -> PackedFloat32Array:
	var e := _elev.get_noise_3dv(dir)
	var c := e - float(params.sea_bias)
	var h := c * (95.0 if c < 0.0 else 55.0)
	var r := _ridge.get_noise_3dv(dir) * 0.5 + 0.5
	var mlo := RIDGE_LO - float(params.mountains)
	var m := smoothstep(mlo, RIDGE_HI - float(params.mountains), r) * smoothstep(0.03, 0.14, c)
	var det := _detail.get_noise_3dv(dir)
	var moist_add := 0.0
	var flat := 0.0
	for f in features:
		var cd: float = dir.dot(f.dir)
		if cd < f.cos_reach:
			continue
		var d := acos(clampf(cd, -1.0, 1.0)) * radius
		var w := 1.0 - smoothstep(f.inner, f.outer, d)
		if w <= 0.0:
			continue
		match int(f.kind):
			Feature.PEAK: m = maxf(m, minf(1.0, w * float(f.value)))
			Feature.BASIN: h = lerpf(h, f.value, w)
			Feature.HILL: h += float(f.value) * w
			Feature.GROVE: moist_add = maxf(moist_add, w * float(f.value))
			Feature.PLATEAU: flat = maxf(flat, w)
	h += det * 2.0 + m * MOUNTAIN_HEIGHT * (0.9 + 0.25 * det) + m * det * 10.0
	if flat > 0.0:
		h = lerpf(h, PLATEAU_HEIGHT, flat)
		m *= 1.0 - flat
	var plate := smoothstep(0.55, 0.85, flat)
	return PackedFloat32Array([h, m, plate, moist_add, flat])


## Vector2(temperature, moisture), roughly 0..1.
func climate(dir: Vector3, s: PackedFloat32Array) -> Vector2:
	var lat := absf(dir.y)
	var t := 1.15 - lat * 1.1 + _temp.get_noise_3dv(dir) * 0.3 + float(params.temp) - maxf(s[0], 0.0) / 260.0
	var mo := _moist.get_noise_3dv(dir) * 0.85 + 0.5 + float(params.moist) + s[3]
	return Vector2(t, mo)


static func classify_terrain(s: PackedFloat32Array, cl: Vector2) -> int:
	var h := s[0]
	if h < DEEP_SEA_DEPTH:
		return TerrainType.DEEP_SEA
	if h < 0.0:
		return TerrainType.SHALLOW_SEA
	if s[1] >= MOUNTAIN_MASK:
		return TerrainType.MOUNTAINS
	if h >= HILL_HEIGHT:
		return TerrainType.HILLS
	if s[4] < 0.5 and cl.y > 0.54 and cl.x > 0.12:
		return TerrainType.FOREST
	return TerrainType.PLAINS


static func classify_biome(terrain: int, s: PackedFloat32Array, cl: Vector2) -> int:
	var t := cl.x
	var mo := cl.y
	if terrain == TerrainType.DEEP_SEA or terrain == TerrainType.SHALLOW_SEA:
		return BiomeType.FROZEN_SEA if t < 0.12 else BiomeType.OCEAN
	if terrain == TerrainType.MOUNTAINS:
		return BiomeType.ALPINE
	if t < 0.16:
		return BiomeType.SNOWFIELD
	if t < 0.3:
		return BiomeType.TUNDRA
	if mo < 0.36 and t > 0.45:
		return BiomeType.MESA if terrain == TerrainType.HILLS else BiomeType.DESERT
	if mo > 0.66 and t > 0.52:
		return BiomeType.RAINFOREST
	if terrain == TerrainType.FOREST or mo > 0.56:
		return BiomeType.TEMPERATE_FOREST
	return BiomeType.GRASSLAND


func terrain_at(dir: Vector3) -> int:
	var d := dir.normalized()
	var s := shape(d)
	return classify_terrain(s, climate(d, s))


func biome_at(dir: Vector3) -> int:
	var d := dir.normalized()
	var s := shape(d)
	var cl := climate(d, s)
	return classify_biome(classify_terrain(s, cl), s, cl)


## Raw terrain height in meters relative to sea level (negative under water).
func height_at(dir: Vector3) -> float:
	return shape(dir.normalized())[0]


# ---- surface colour ------------------------------------------------------------------------------

const BIOME_COLORS := {
	BiomeType.OCEAN: Color(0.03, 0.10, 0.15), BiomeType.FROZEN_SEA: Color(0.60, 0.71, 0.82),
	BiomeType.GRASSLAND: Color(0.25, 0.31, 0.13), BiomeType.TEMPERATE_FOREST: Color(0.15, 0.22, 0.09),
	BiomeType.RAINFOREST: Color(0.07, 0.18, 0.08), BiomeType.DESERT: Color(0.64, 0.50, 0.30),
	BiomeType.MESA: Color(0.52, 0.28, 0.16), BiomeType.TUNDRA: Color(0.36, 0.40, 0.38),
	BiomeType.SNOWFIELD: Color(0.80, 0.85, 0.92), BiomeType.ALPINE: Color(0.28, 0.27, 0.26),
}


## Vertex colour (rgb = albedo, a = water depth 0..1), UV (x = snow, y = start-plateau mask) and
## UV2 (x = temperature, y = moisture; continuous so the terrain shader can blend biomes smoothly).
func surface_color(dir: Vector3, s: PackedFloat32Array, cl: Vector2, terrain: int, biome: int) -> Array:
	var h := s[0]
	var col: Color = BIOME_COLORS[biome]
	var water := 0.0
	var snow := 0.0
	if h < 0.0:
		if biome == BiomeType.FROZEN_SEA:
			col = col.lerp(Color(0.48, 0.58, 0.68), clampf(-h / 40.0, 0.0, 1.0))
		else:
			water = clampf(0.08 + (-h) / 40.0, 0.08, 1.0)
			var shallow := Color(0.06, 0.20, 0.24) if preset != Preset.STORM else Color(0.05, 0.12, 0.15)
			var deep := Color(0.015, 0.05, 0.09) if preset != Preset.STORM else Color(0.01, 0.03, 0.05)
			col = shallow.lerp(deep, clampf(-h / 30.0, 0.0, 1.0))
	else:
		if terrain == TerrainType.HILLS:
			col = col.lerp(Color(0.33, 0.29, 0.22) if biome != BiomeType.SNOWFIELD else Color(0.7, 0.73, 0.77), 0.35)
		if s[1] > 0.05:
			var rock := Color(0.25, 0.24, 0.23) if preset != Preset.DESERT else Color(0.45, 0.24, 0.14)
			col = col.lerp(rock, smoothstep(0.05, 0.45, s[1]))
			snow = smoothstep(0.42, 0.22, cl.x - s[1] * 0.25) * smoothstep(0.3, 0.7, s[1])
			col = col.lerp(Color(0.86, 0.89, 0.93), snow)
		if h < 2.2 and s[4] < 0.3 and biome != BiomeType.SNOWFIELD and biome != BiomeType.TUNDRA:
			col = col.lerp(Color(0.62, 0.55, 0.40), 0.75 * (1.0 - h / 2.2))   # beaches
		if biome == BiomeType.SNOWFIELD:
			snow = maxf(snow, 0.8)
	return [Color(col.r, col.g, col.b, water), Vector2(snow, s[2]), Vector2(clampf(cl.x, 0.0, 1.0), clampf(cl.y, 0.0, 1.0))]
