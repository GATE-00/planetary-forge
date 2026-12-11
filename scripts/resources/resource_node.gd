class_name ResourceNode
extends Node3D
## A metal deposit (land or offshore/seabed) or an energy vent embedded in the planet surface.
## Offshore deposits sit on the sea surface and can only be tapped by offshore extractor
## platforms, so naval/coastal expansion matters.

enum NodeKind { METAL_DEPOSIT, ENERGY_VENT, OFFSHORE_METAL_DEPOSIT }

var node_kind: NodeKind = NodeKind.METAL_DEPOSIT
var richness := 1.0
var claimed_by: Node = null
var planet: Planet


static func create(p: Planet, kind: NodeKind, pos: Vector3, rich := 1.0) -> ResourceNode:
	var n := ResourceNode.new()
	n.node_kind = kind
	n.richness = rich
	n.planet = p
	n.position = p.snap_to_surface(pos)
	n.transform.basis = p.get_surface_basis(n.position)
	return n


func is_metal() -> bool:
	return node_kind == NodeKind.METAL_DEPOSIT or node_kind == NodeKind.OFFSHORE_METAL_DEPOSIT


func is_offshore() -> bool:
	return node_kind == NodeKind.OFFSHORE_METAL_DEPOSIT


## Grounded mineral outcrop: a cluster of faceted dark-rock crags sunk into the terrain with thin
## muted copper-amber (land) / blue-teal (offshore) / ember (vent) ore veins and a restrained glint.
func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(position.x * 4.0), roundi(position.y * 4.0), roundi(position.z * 4.0), int(node_kind)])
	var rock_st := SurfaceTool.new()
	rock_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vein_st := SurfaceTool.new()
	vein_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vein_col := Color(0.46, 0.30, 0.16)          # muted copper-amber
	var rock_tint := Color(0.115, 0.115, 0.125)      # gunmetal / dark basalt
	var vein_emit := Color(0.55, 0.32, 0.14)
	var vein_energy := 0.12
	match node_kind:
		NodeKind.OFFSHORE_METAL_DEPOSIT:
			vein_col = Color(0.22, 0.46, 0.55)
			vein_emit = Color(0.2, 0.5, 0.6)
			rock_tint = Color(0.09, 0.11, 0.13)
		NodeKind.ENERGY_VENT:
			vein_col = Color(0.62, 0.22, 0.07)
			vein_emit = Color(0.9, 0.34, 0.08)
			vein_energy = 0.7
			rock_tint = Color(0.075, 0.07, 0.07)
	var vein_chance := 0.34 if node_kind == NodeKind.ENERGY_VENT else 0.2
	# crag layout (x, z, radius, height scale): one dominant crag, a ring of satellites, scree boulders
	var crags: Array = [[0.0, 0.0, 1.55, 1.15]]
	var sat := rng.randi_range(5, 6)
	var a0 := rng.randf() * TAU
	for k in sat:
		var a := a0 + k * TAU / float(sat) + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(1.5, 2.7)
		crags.append([cos(a) * r, sin(a) * r, rng.randf_range(0.55, 1.05), rng.randf_range(0.7, 1.3)])
	for k in 4:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.6, 3.9)
		crags.append([cos(a) * r, sin(a) * r, rng.randf_range(0.2, 0.38), rng.randf_range(0.6, 1.0)])
	var veins := 0
	for c in crags:
		veins += _add_crag(rock_st, vein_st, rng, Vector3(c[0], 0.0, c[1]), c[2], c[3], rock_tint, vein_col, vein_chance)
	if node_kind == NodeKind.ENERGY_VENT:
		_add_vent_core(vein_st, vein_col)
	elif veins == 0:
		_tri(vein_st, Vector3(0.0, 0.02, 0.0), Vector3(0.02, 0.02, 0.0), Vector3(0.0, 0.02, 0.02), Vector3.UP, vein_col)   # keeps surface 1 valid
	var mesh := ArrayMesh.new()
	rock_st.commit(mesh)
	vein_st.commit(mesh)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.vertex_color_use_as_albedo = true
	rock_mat.albedo_color = Color.WHITE
	rock_mat.roughness = 0.84
	rock_mat.metallic = 0.28
	rock_mat.metallic_specular = 0.45
	var vein_mat := StandardMaterial3D.new()
	vein_mat.vertex_color_use_as_albedo = true
	vein_mat.albedo_color = Color.WHITE
	vein_mat.roughness = 0.42
	vein_mat.metallic = 0.75
	vein_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	vein_mat.emission_enabled = true
	vein_mat.emission = vein_emit
	vein_mat.emission_energy_multiplier = vein_energy
	mesh.surface_set_material(0, rock_mat)
	mesh.surface_set_material(1, vein_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Outcrop"
	mi.mesh = mesh
	add_child(mi)


# Icosahedron once-subdivided (42 verts / 80 tris): unit sphere directions + triangle list.
static var _ico: Array = []


static func _icosphere() -> Array:
	if not _ico.is_empty():
		return _ico
	var t := (1.0 + sqrt(5.0)) * 0.5
	var v: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = (v[i] as Vector3).normalized()
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
			[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
			[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var cache := {}
	var mid := func(a: int, b: int) -> int:
		var key := Vector2i(mini(a, b), maxi(a, b))
		if not cache.has(key):
			cache[key] = v.size()
			v.append(((v[a] as Vector3) + (v[b] as Vector3)).normalized())
		return cache[key]
	var tris: Array = []
	for tr in f:
		var ab: int = mid.call(tr[0], tr[1])
		var bc: int = mid.call(tr[1], tr[2])
		var ca: int = mid.call(tr[2], tr[0])
		tris.append([tr[0], ab, ca])
		tris.append([tr[1], bc, ab])
		tris.append([tr[2], ca, bc])
		tris.append([ab, bc, ca])
	_ico = [v, tris]
	return _ico


## One faceted crag: displaced anisotropic icosphere, buried into the ground (centre below y=0).
static func _add_crag(rock_st: SurfaceTool, vein_st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3,
		size: float, height_scale: float, tint: Color, vein_col: Color, vein_chance: float) -> int:
	var veins := 0
	var ico := _icosphere()
	var dirs: Array = ico[0]
	var tris: Array = ico[1]
	var sx := size * rng.randf_range(0.85, 1.25)
	var sz := size * rng.randf_range(0.85, 1.25)
	var sy := size * height_scale
	var rot := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22)) * Basis(Vector3.FORWARD, rng.randf_range(-0.22, 0.22))
	var pts: Array[Vector3] = []
	var seed_off := Vector3(rng.randf() * 50.0, rng.randf() * 50.0, rng.randf() * 50.0)
	for d in dirs:
		var dd: Vector3 = d
		var jag := 0.78 + 0.5 * _hash3(dd * 3.1 + seed_off) + 0.12 * _hash3(dd * 7.7 + seed_off)
		var p := Vector3(dd.x * sx, dd.y * sy, dd.z * sz) * jag
		# flatten the bottom into the ground and sink the whole crag so only ~60% shows
		p.y = maxf(p.y, -sy * 0.7)
		pts.append(centre + rot * p + Vector3(0.0, sy * 0.28 - 0.1, 0.0))
	for tr in tris:
		var a: Vector3 = pts[tr[0]]
		var b: Vector3 = pts[tr[1]]
		var c: Vector3 = pts[tr[2]]
		var n := (c - a).cross(b - a).normalized()        # Godot front faces are clockwise
		if n.dot((a + b + c) / 3.0 - centre) < 0.0:
			# flip so the facet normal always faces outward from the crag centre
			var tmp := b
			b = c
			c = tmp
			n = -n
		var cen := (a + b + c) / 3.0
		if cen.y < -0.35:
			continue                      # fully buried facet
		var shade := 0.8 + 0.5 * rng.randf() + clampf(n.y, 0.0, 1.0) * 0.55
		var col := Color(tint.r * shade, tint.g * shade, tint.b * shade * 1.04)
		if rng.randf() < 0.12:
			col = col.lerp(Color(0.2, 0.15, 0.11), 0.5)      # oxidised patch
		_tri(rock_st, a, b, c, n, col)
		if n.y > 0.1 and cen.y > 0.05 and rng.randf() < vein_chance:
			# thin raised ore vein: shrunken, lightly extruded copy of the facet
			var k := rng.randf_range(0.35, 0.6)
			var lift := n * 0.03
			var va := cen.lerp(a, k) + lift
			var vb := cen.lerp(b, k) + lift
			var vc := cen.lerp(c, k) + lift
			var vcol := vein_col.lerp(Color.BLACK, rng.randf_range(0.0, 0.3))
			_tri(vein_st, va, vb, vc, n, vcol)
			veins += 1
	return veins


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	for p in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p)


## A dark crater with an ember glow for energy vents.
static func _add_vent_core(st: SurfaceTool, col: Color) -> void:
	var seg := 10
	var up := Vector3(0.0, 0.12, 0.0)
	for i in seg:
		var a0 := i * TAU / seg
		var a1 := (i + 1) * TAU / seg
		var p0 := Vector3(cos(a0), 0.0, sin(a0)) * 0.55 + up
		var p1 := Vector3(cos(a1), 0.0, sin(a1)) * 0.55 + up
		_tri(st, up, p1, p0, Vector3.UP, col.lerp(Color.BLACK, 0.25))


static func _hash3(p: Vector3) -> float:
	var f := sin(p.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return f - floorf(f)


func kind_label() -> String:
	return ["Metal Deposit", "Energy Vent", "Offshore Metal Deposit"][node_kind]
