class_name Planet
extends Node3D
## Spherical world centred on the origin. All surface math is exact (great circles).

## 42 km^2 sphere: r = sqrt(A / 4pi) = 1828.18 m
@export var radius: float = 1828.18
@export var mesh_resolution: int = 160
@export var planet_seed: int = 1337
const SURFACE_SHADER := preload("res://shaders/planet_surface.gdshader")
const ATMOSPHERE_SHADER := preload("res://shaders/atmosphere.gdshader")
const SUN_DIRECTION := Vector3(0.45, 0.55, 0.7)   ## direction *toward* the sun
var _mesh_built := false
var atmosphere: MeshInstance3D


func _ready() -> void:
	build_mesh()


## Surface area of the sphere in km^2 (42.0 for the default 1828.18 m radius).
func surface_area_km2() -> float:
	return 4.0 * PI * radius * radius / 1_000_000.0


func surface_normal(pos: Vector3) -> Vector3:
	return pos.normalized() if pos.length_squared() > 1e-8 else Vector3.UP


## Basis at `pos`: +Y = up (surface normal), -Z = north, +X = east.
func get_surface_basis(pos: Vector3) -> Basis:
	var up := surface_normal(pos)
	var ref := Vector3.UP
	if absf(up.dot(ref)) > 0.999:
		ref = Vector3.RIGHT
	var east := ref.cross(up).normalized()
	var z := east.cross(up)
	return Basis(east, up, z)


func snap_to_surface(pos: Vector3, height: float = 0.0) -> Vector3:
	return surface_normal(pos) * (radius + height)


## Exact great-circle (surface) distance in meters.
func great_circle_distance(a: Vector3, b: Vector3) -> float:
	var na := surface_normal(a)
	var nb := surface_normal(b)
	return radius * atan2(na.cross(nb).length(), na.dot(nb))


## Point reached by travelling `dist` meters from `origin` along compass-like heading
## given as tangent-plane vector components (east, north).
func point_from_offset(origin: Vector3, east: float, north: float) -> Vector3:
	var dist := Vector2(east, north).length()
	var o := surface_normal(origin)
	if dist < 1e-6:
		return o * radius
	var b := get_surface_basis(o)
	var dir := (b.x * east + (-b.z) * north).normalized()
	var axis := o.cross(dir)
	return o.rotated(axis.normalized(), dist / radius) * radius


## Analytic ray/sphere hit. Returns Vector3 hit point or null.
func ray_hit(origin: Vector3, direction: Vector3) -> Variant:
	var d := direction.normalized()
	var b := origin.dot(d)
	var c := origin.dot(origin) - radius * radius
	var disc := b * b - c
	if disc < 0.0:
		return null
	var t := -b - sqrt(disc)
	if t < 0.0:
		return null
	return origin + d * t


func build_mesh() -> void:
	if _mesh_built:
		return
	_mesh_built = true
	var noise := FastNoiseLite.new()
	noise.seed = planet_seed
	noise.frequency = 1.6
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var res := maxi(4, mesh_resolution)
	for up in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var a: Vector3 = Vector3(up.y, up.z, up.x)
		var b: Vector3 = up.cross(a)
		var base := verts.size()
		for y in range(res + 1):
			for x in range(res + 1):
				var cube: Vector3 = up + (x / float(res) - 0.5) * 2.0 * a + (y / float(res) - 0.5) * 2.0 * b
				var dir := cube.normalized()
				verts.append(dir * radius)
				norms.append(dir)
				var n := noise.get_noise_3d(dir.x, dir.y, dir.z) * 0.5 + 0.5
				var c := Color(0.20, 0.34, 0.20).lerp(Color(0.46, 0.40, 0.30), smoothstep(0.35, 0.7, n))
				cols.append(c.lerp(Color(0.62, 0.64, 0.66), smoothstep(0.72, 0.9, n)))
		for y in range(res):
			for x in range(res):
				var i0 := base + y * (res + 1) + x
				var i1 := i0 + 1
				var i2 := i0 + res + 1
				var i3 := i2 + 1
				_add_tri(idx, verts, i0, i1, i2)
				_add_tri(idx, verts, i1, i3, i2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE_SHADER
	mat.set_shader_parameter("radius", radius)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Surface"
	mi.mesh = mesh
	add_child(mi)
	_build_atmosphere()


## Fresnel-glow atmosphere halo: slightly larger transparent sphere.
func _build_atmosphere() -> void:
	var sm := SphereMesh.new()
	sm.radius = radius * 1.03
	sm.height = radius * 2.06
	sm.radial_segments = 96
	sm.rings = 48
	atmosphere = MeshInstance3D.new()
	atmosphere.name = "Atmosphere"
	atmosphere.mesh = sm
	atmosphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = ATMOSPHERE_SHADER
	mat.set_shader_parameter("sun_dir_world", SUN_DIRECTION.normalized())
	atmosphere.material_override = mat
	add_child(atmosphere)


func _add_tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int) -> void:
	# Godot front faces are clockwise: make the geometric normal point inward-from-viewer.
	var n := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if n.dot(verts[a]) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])
