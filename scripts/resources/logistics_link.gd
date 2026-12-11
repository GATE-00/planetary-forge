class_name LogisticsLink
extends Node3D
## Conveyor/beam arc hugging the planet surface that moves resource packets between two
## buildings. Packet progress is stored in packed arrays and advanced in parallel batches
## by ResourceManager/SimScheduler; this node only spawns, delivers and renders packets.

const PACKET_SIZE := 2.0
const SPAWN_INTERVAL := 0.4
const LIFT := 0.6
const MAX_PACKETS := 64

var from_b: BuildingBase
var to_b: BuildingBase
var kind_filter := -1            ## -1 = any kind the target accepts
var planet: Planet
var speed := 14.0                ## m/s along the arc
var length := 1.0
var progress := PackedFloat32Array()
var kinds := PackedInt32Array()
var amounts := PackedFloat32Array()
var delivered_total := 0.0
var _since_spawn := 0.0
var _rr := 0
var _mm: MultiMesh
var _dir_a: Vector3
var _dir_b: Vector3


static func create(p: Planet, a: BuildingBase, b: BuildingBase, filter := -1) -> LogisticsLink:
	var l := LogisticsLink.new()
	l.planet = p
	l.from_b = a
	l.to_b = b
	l.kind_filter = filter
	l.refresh_geometry()
	return l


func refresh_geometry() -> void:
	_dir_a = from_b.position.normalized()
	_dir_b = to_b.position.normalized()
	length = maxf(1.0, planet.great_circle_distance(from_b.position, to_b.position))


func progress_rate() -> float:
	return speed / length


func arc_point(t: float) -> Vector3:
	var dir := _dir_a.slerp(_dir_b, t) if _dir_a.dot(_dir_b) < 0.9999 else _dir_a
	return dir * (planet.radius + LIFT + sin(t * PI) * 1.0)


## Pull a packet from the source if the target can take it.
func spawn_tick(dt: float) -> void:
	_since_spawn += dt
	if _since_spawn < SPAWN_INTERVAL or progress.size() >= MAX_PACKETS:
		return
	var order: Array = [ResourceTypes.Kind.COMPONENTS, ResourceTypes.Kind.REFINED_MASS, ResourceTypes.Kind.RAW_ORE]
	if kind_filter >= 0:
		order = [kind_filter]
	for oi in order.size():
		var k: int = order[(oi + _rr) % order.size()]   # round-robin so no kind starves
		if not to_b.can_accept(k):
			continue
		var queued := 0.0
		for i in kinds.size():
			if kinds[i] == k:
				queued += amounts[i]
		if to_b.input.get(k, 0.0) + queued >= to_b.input_cap and not (to_b is MassStorage):
			continue
		var taken := from_b.take_output(k, PACKET_SIZE)
		if taken > 0.001:
			progress.append(0.0)
			kinds.append(k)
			amounts.append(taken)
			_since_spawn = 0.0
			_rr = (_rr + oi + 1) % order.size()
			return


## Apply new progress values (from the parallel batch) and deliver finished packets.
func commit(new_progress: PackedFloat32Array) -> void:
	progress = new_progress
	var i := 0
	while i < progress.size():
		if progress[i] >= 1.0:
			var got := to_b.accept(kinds[i], amounts[i])
			delivered_total += got
			if got >= amounts[i] - 0.0001:
				progress.remove_at(i)
				kinds.remove_at(i)
				amounts.remove_at(i)
				continue
			amounts[i] -= got   # blocked: wait at the end of the belt
		i += 1


func _ready() -> void:
	_build_belt()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.65, 0.5, 0.65)
	_mm.mesh = box
	_mm.instance_count = MAX_PACKETS
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(1, 1, 1)
	mat.emission_energy_multiplier = 0.6
	mmi.material_override = mat
	add_child(mmi)


func _process(_dt: float) -> void:
	if _mm == null or not visible:
		return
	var n := progress.size()
	_mm.visible_instance_count = n
	for i in n:
		var t := progress[i]
		var p := arc_point(t)
		_mm.set_instance_transform(i, Transform3D(planet.get_surface_basis(p), p + p.normalized() * 0.25))
		_mm.set_instance_color(i, ResourceTypes.kind_color(kinds[i]))


func _build_belt() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := maxi(6, int(length / 3.0))
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for s in range(segs + 1):
		var t := s / float(segs)
		var p := arc_point(t)
		var p2 := arc_point(minf(1.0, t + 0.01)) if t < 0.99 else arc_point(t - 0.01)
		var tng := (p2 - p).normalized() * (1.0 if t < 0.99 else -1.0)
		var side := tng.cross(p.normalized()).normalized() * 0.25
		var l := p - side
		var r := p + side
		if s > 0:
			st.set_normal(p.normalized())
			for v in [prev_l, prev_r, l, prev_r, r, l]:
				st.add_vertex(v)
		prev_l = l
		prev_r = r
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.17, 0.2)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.5, 0.7)
	mat.emission_energy_multiplier = 0.8
	mi.material_override = mat
	add_child(mi)
