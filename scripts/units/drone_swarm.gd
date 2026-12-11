class_name DroneSwarm
extends Node3D
## Ambient orbital drone swarm: 1000+ agents steered each frame through SimScheduler
## (WorkerThreadPool) on packed arrays and rendered with one MultiMesh.

var planet: Planet
var scheduler: SimScheduler
var altitude := 32.0   ## above the datum; clears the 6 m start plateau
var count := 0
var positions := PackedVector3Array()
var targets := PackedVector3Array()
var speeds := PackedFloat32Array()
var _mm: MultiMesh
var _rng := RandomNumberGenerator.new()


func setup(p: Planet, sched: SimScheduler, n: int, around: Vector3) -> void:
	planet = p
	scheduler = sched
	count = n
	_rng.seed = 42
	positions.resize(n)
	targets.resize(n)
	speeds.resize(n)
	for i in n:
		positions[i] = _random_near(around, 170.0)
		targets[i] = _random_near(around, 170.0)
		speeds[i] = _rng.randf_range(10.0, 30.0)
	_build_mesh()


func _random_near(center: Vector3, spread: float) -> Vector3:
	var o := planet.point_from_offset(center, _rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread))
	return o.normalized() * (planet.radius + altitude)


func _build_mesh() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var m := BoxMesh.new()
	m.size = Vector3(0.6, 0.25, 1.0)
	_mm.mesh = m
	_mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	# Dark gunmetal airframes with a faint amber running glow (no bright floating bricks).
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.16, 0.18, 0.21)
	dm.metallic = 0.6
	dm.roughness = 0.5
	dm.emission_enabled = true
	dm.emission = Color(0.9, 0.55, 0.15)
	dm.emission_energy_multiplier = 0.12
	mmi.material_override = dm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_commit()


func step(dt: float) -> void:
	positions = scheduler.steer_batch(positions, targets, speeds, dt, planet.radius + altitude)
	for i in count:
		if (positions[i] - targets[i]).length_squared() < 4.0:
			targets[i] = _random_near(positions[i], 170.0)
	_commit()


func _process(delta: float) -> void:
	if planet != null and visible:   # purely cosmetic: idle in Strategic CRT mode
		step(delta)


func _commit() -> void:
	if _mm == null:
		return
	for i in count:
		var p := positions[i]
		var b := planet.get_surface_basis(p)
		_mm.set_instance_transform(i, Transform3D(b, p))
