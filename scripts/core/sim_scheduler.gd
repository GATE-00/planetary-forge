class_name SimScheduler
extends RefCounted
## Multi-core simulation scheduler.
##
## Heavy per-entity math runs on data-oriented packed arrays inside
## WorkerThreadPool group tasks. Worker jobs NEVER touch the SceneTree: they read
## shared (read-only) packed arrays and write only to their own chunk result slot.
## The main thread then concatenates/commits the results.

var core_count: int = maxi(1, OS.get_processor_count())
var last_parallel_ms: float = 0.0
var total_jobs_run: int = 0
var serial_batches: int = 0
var parallel_batches: int = 0
var last_chunk_count: int = 0
var last_distinct_threads: int = 0
## Batches smaller than this run inline (thread hand-off would cost more than it saves).
var parallel_threshold: int = 256
var chunks_per_core: int = 2


## Move each position along the great circle toward its target. Zero target = idle.
func steer_batch(positions: PackedVector3Array, targets: PackedVector3Array,
		speeds: PackedFloat32Array, dt: float, radius: float) -> PackedVector3Array:
	var n := positions.size()
	if n < parallel_threshold:
		serial_batches += 1
		return _steer_range(positions, targets, speeds, dt, radius, 0, n)
	var chunk_count := _chunk_count(n)
	var chunk_size := ceili(float(n) / chunk_count)
	var results: Array = []
	results.resize(chunk_count)
	var threads: Array = []
	threads.resize(chunk_count)
	var job := func(ci: int) -> void:
		var s := ci * chunk_size
		var e := mini(n, s + chunk_size)
		results[ci] = SimScheduler._steer_range(positions, targets, speeds, dt, radius, s, e)
		threads[ci] = OS.get_thread_caller_id()
	_run_group(job, chunk_count, threads)
	var out := PackedVector3Array()
	for r in results:
		out.append_array(r)
	return out


## Advance logistics packet progress (0..1). rates are progress-units per second.
func progress_batch(progress: PackedFloat32Array, rates: PackedFloat32Array,
		dt: float) -> PackedFloat32Array:
	var n := progress.size()
	if n < parallel_threshold:
		serial_batches += 1
		return _progress_range(progress, rates, dt, 0, n)
	var chunk_count := _chunk_count(n)
	var chunk_size := ceili(float(n) / chunk_count)
	var results: Array = []
	results.resize(chunk_count)
	var threads: Array = []
	threads.resize(chunk_count)
	var job := func(ci: int) -> void:
		var s := ci * chunk_size
		var e := mini(n, s + chunk_size)
		results[ci] = SimScheduler._progress_range(progress, rates, dt, s, e)
		threads[ci] = OS.get_thread_caller_id()
	_run_group(job, chunk_count, threads)
	var out := PackedFloat32Array()
	for r in results:
		out.append_array(r)
	return out


func _chunk_count(n: int) -> int:
	return clampi(core_count * chunks_per_core, 1, maxi(1, n))


func _run_group(job: Callable, chunk_count: int, threads: Array) -> void:
	var t0 := Time.get_ticks_usec()
	var gid := WorkerThreadPool.add_group_task(job, chunk_count, -1, true, "planetary_forge_sim")
	WorkerThreadPool.wait_for_group_task_completion(gid)
	last_parallel_ms = (Time.get_ticks_usec() - t0) / 1000.0
	total_jobs_run += chunk_count
	parallel_batches += 1
	last_chunk_count = chunk_count
	var seen := {}
	for t in threads:
		seen[t] = true
	last_distinct_threads = seen.size()


static func _steer_range(positions: PackedVector3Array, targets: PackedVector3Array,
		speeds: PackedFloat32Array, dt: float, radius: float, start: int, end: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(end - start)
	for i in range(start, end):
		out[i - start] = steer_point(positions[i], targets[i], speeds[i] * dt, radius)
	return out


static func _progress_range(progress: PackedFloat32Array, rates: PackedFloat32Array,
		dt: float, start: int, end: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(end - start)
	for i in range(start, end):
		out[i - start] = minf(1.0, progress[i] + rates[i] * dt)
	return out


## Pure function: advance `pos` toward `target` along the great circle by step_dist meters.
static func steer_point(pos: Vector3, target: Vector3, step_dist: float, radius: float) -> Vector3:
	if target.length_squared() < 0.0001 or pos.length_squared() < 0.0001:
		return pos
	var p := pos.normalized()
	var t := target.normalized()
	var axis := p.cross(t)
	var omega := atan2(axis.length(), p.dot(t))
	var step := step_dist / radius
	if omega <= step or omega < 1e-6:
		return t * radius
	if axis.length_squared() < 1e-12:
		axis = p.cross(Vector3.RIGHT if absf(p.x) < 0.9 else Vector3.UP)
	return p.rotated(axis.normalized(), step) * radius
