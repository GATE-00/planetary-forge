class_name ForestScatter
extends MultiMeshInstance3D
## Deterministic procedural forests: candidate points on a Fibonacci sphere are classified in
## parallel (WorkerThreadPool chunks, each with its own generator clone and a per-index hash RNG so
## the result is identical regardless of thread scheduling); every FOREST candidate spawns a small
## cluster of trees, all drawn by ONE MultiMesh. Hidden in Strategic CRT mode.

const CANDIDATES := 36000
const TREES_PER_CLUSTER := 7
const CLUSTER_SPREAD := 15.0
const MAX_TREES := 60000
const CHUNKS := 16


## Builds (or reuses cached) forest data. Returns the MultiMesh so Planet can cache it.
func build(planet: Planet, cached: Variant) -> MultiMesh:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm: MultiMesh = cached if cached is MultiMesh else _generate(planet)
	multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	material_override = mat
	return mm


static func tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := MeshBuilder.tapered_cylinder(0.35, 0.25, 3.0, 6)
	var tst := SurfaceTool.new()
	tst.create_from(trunk, 0)
	var arrays := tst.commit_to_arrays()
	# Trunk vertices get a dark brown multiplier, foliage stays white (tinted per instance).
	var cols := PackedColorArray()
	cols.resize(arrays[Mesh.ARRAY_VERTEX].size())
	cols.fill(Color(0.35, 0.25, 0.18))
	arrays[Mesh.ARRAY_COLOR] = cols
	var trunk_mesh := ArrayMesh.new()
	trunk_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	st.append_from(trunk_mesh, 0, Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)))
	for i in 3:
		var cone := MeshBuilder.tapered_cylinder(2.6 - i * 0.65, 0.0, 4.2 - i * 0.6, 8)
		var cst := SurfaceTool.new()
		cst.create_from(cone, 0)
		var ca := cst.commit_to_arrays()
		var cc := PackedColorArray()
		cc.resize(ca[Mesh.ARRAY_VERTEX].size())
		cc.fill(Color.WHITE)
		ca[Mesh.ARRAY_COLOR] = cc
		var cm := ArrayMesh.new()
		cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ca)
		st.append_from(cm, 0, Transform3D(Basis.IDENTITY, Vector3(0, 4.2 + i * 2.3, 0)))
	return st.commit()


static func foliage_color(biome: int, preset: int, rnd: float) -> Color:
	var c := Color(0.13, 0.24, 0.11)
	match biome:
		PlanetGenerator.BiomeType.RAINFOREST: c = Color(0.07, 0.2, 0.08)
		PlanetGenerator.BiomeType.TUNDRA, PlanetGenerator.BiomeType.SNOWFIELD: c = Color(0.55, 0.62, 0.6)
		PlanetGenerator.BiomeType.DESERT, PlanetGenerator.BiomeType.MESA: c = Color(0.32, 0.34, 0.16)
	if preset == PlanetGenerator.Preset.ARCTIC:
		c = c.lerp(Color(0.85, 0.9, 0.95), 0.55)
	return c * (0.8 + 0.4 * rnd)


static func _generate(planet: Planet) -> MultiMesh:
	var gen := planet.get_generator()
	var chunk_out := []
	chunk_out.resize(CHUNKS)
	var per := ceili(float(CANDIDATES) / CHUNKS)
	var task := func(ci: int) -> void:
		var g := gen.clone()
		var out := []
		var golden := PI * (3.0 - sqrt(5.0))
		var rng := RandomNumberGenerator.new()
		for i in range(ci * per, mini(CANDIDATES, (ci + 1) * per)):
			var y := 1.0 - (i + 0.5) / CANDIDATES * 2.0
			var r := sqrt(maxf(0.0, 1.0 - y * y))
			var d := Vector3(cos(golden * i) * r, y, sin(golden * i) * r)
			if g.terrain_at(d) != PlanetGenerator.TerrainType.FOREST:
				continue
			rng.seed = hash([gen.seed_value, gen.preset, i])
			var biome := g.biome_at(d)
			for k in TREES_PER_CLUSTER:
				var td := g.offset_dir(d, rng.randf_range(-CLUSTER_SPREAD, CLUSTER_SPREAD), rng.randf_range(-CLUSTER_SPREAD, CLUSTER_SPREAD))
				if g.terrain_at(td) != PlanetGenerator.TerrainType.FOREST:
					continue
				out.append([td, rng.randf_range(0.75, 1.35), rng.randf() * TAU, foliage_color(biome, gen.preset, rng.randf())])
		chunk_out[ci] = out
	var gid := WorkerThreadPool.add_group_task(task, CHUNKS, -1, true, "forest scatter")
	WorkerThreadPool.wait_for_group_task_completion(gid)
	var trees := []
	for c in chunk_out:
		trees.append_array(c)
	if trees.size() > MAX_TREES:
		trees.resize(MAX_TREES)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tree_mesh()
	mm.instance_count = trees.size()
	for i in trees.size():
		var t: Array = trees[i]
		var d: Vector3 = t[0]
		var basis := planet.get_surface_basis(d) * Basis(Vector3.UP, t[2])
		mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * t[1]), d * (planet.get_elevation_at(d) - 0.3)))
		mm.set_instance_color(i, t[3])
	return mm


func tree_count() -> int:
	return multimesh.instance_count if multimesh != null else 0
