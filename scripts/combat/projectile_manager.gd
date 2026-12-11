class_name ProjectileManager
extends Node3D
## Pooled 3D projectile physics + combat FX on the spherical planet.
##  * Gravity always points radially inward to the planet centre (0,0,0).
##  * BALLISTIC / ARTILLERY shells fly a solved ballistic arc (shooting-method corrected for radial
##    gravity), aligned to velocity, with a glowing tracer; detonate on target / terrain with splash,
##    flash and an expanding shockwave ring.
##  * MISSILE: boost phase, then curved homing at a limited (age-increasing) turn rate with terrain
##    clearance, exhaust plume, proximity fuse.
##  * BEAM: instant hit + fading beam cylinder; PLASMA: fast straight glowing bolt.
##  * Hits on an active shield (unit shield honouring `UnitBase.is_shield_active()` or a Shield
##    Generator dome) drain shield HP and spawn a blue ripple; hull / terrain hits spawn a hot flash + ring.

const K := Weapons.Kind
const GRAVITY := 9.81
const SUBSTEP := 1.0 / 90.0
const MAX_FX := 320
const MAX_PROJECTILES := 600
const SPEC := {
	K.BALLISTIC: {"speed": 95.0, "gravity": 1.0, "color": Color(1.0, 0.8, 0.38), "core": 0.24, "streak": 4.2, "life": 4.0},
	K.ARTILLERY: {"speed": 55.0, "gravity": 1.0, "color": Color(1.0, 0.62, 0.25), "core": 0.42, "streak": 5.5, "life": 14.0},
	K.MISSILE: {"speed": 72.0, "gravity": 0.0, "color": Color(1.0, 0.58, 0.28), "core": 0.28, "streak": 3.6, "life": 8.0,
			"turn": 3.2, "boost": 0.3, "accel": 110.0},
	K.PLASMA: {"speed": 150.0, "gravity": 0.0, "color": Color(0.35, 1.0, 0.85), "core": 0.32, "streak": 4.5, "life": 2.0},
	K.BEAM: {"color": Color(0.45, 0.9, 1.0), "life": 0.22},
}
const SHIELD_COLOR := Color(0.35, 0.7, 1.0)
const HULL_COLOR := Color(1.0, 0.62, 0.25)

var planet: Planet
var resources: ResourceManager
var auto_step := true
var active: Array = []
var _pool := {}            ## kind -> Array[Projectile]
var _fx: Array = []        ## active fx dictionaries
var _fx_pool := {}         ## shape -> Array[MeshInstance3D]
var _meshes := {}
var stats := {"fired": 0, "hits": 0, "shield_hits": 0, "hull_hits": 0, "terrain_hits": 0, "beams": 0,
		"missiles": 0, "shells": 0, "splash_hits": 0}


func setup(p: Planet, rm: ResourceManager = null) -> void:
	planet = p
	resources = rm


func _process(delta: float) -> void:
	if auto_step:
		step(delta)


# ---- launching ------------------------------------------------------------------------------

static func aim_point(u: Node) -> Vector3:
	var base: Vector3 = u.global_position if u.is_inside_tree() else u.position
	return base + base.normalized() * clampf(u.scale_meters * 0.35, 0.4, 20.0)


static func hit_radius(u: Node) -> float:
	return clampf(u.scale_meters * 0.55, 1.2, 40.0)


static func gravity_at(pos: Vector3, scale := 1.0) -> Vector3:
	return -pos.normalized() * GRAVITY * scale


## Semi-implicit Euler under radial gravity (identical integrator to the live projectile step).
static func simulate(from: Vector3, v0: Vector3, t: float, g_scale := 1.0) -> Vector3:
	var n := maxi(8, ceili(t / SUBSTEP))
	var h := t / n
	var p := from
	var v := v0
	for i in n:
		v += gravity_at(p, g_scale) * h
		p += v * h
	return p


## Launch velocity that lands exactly on `to` after `t` seconds under radial gravity.
static func solve_ballistic(from: Vector3, to: Vector3, t: float, g_scale := 1.0) -> Vector3:
	var g := gravity_at((from + to) * 0.5, g_scale)
	var v := (to - from) / t - 0.5 * g * t
	for i in 4:
		v -= (simulate(from, v, t, g_scale) - to) / t
	return v


## Flight time: flat-ish fast arcs for cannons, lofted high arcs for artillery.
static func flight_time(kind: int, dist: float) -> float:
	if kind == K.ARTILLERY:
		return clampf(1.2 + dist / 38.0, 1.4, 7.0)
	return clampf(dist / SPEC[K.BALLISTIC].speed, 0.12, 1.6)


func fire(source: Node, target: Node, kind: int, damage: float, from: Vector3, splash := 0.0) -> Projectile:
	if target == null or not is_instance_valid(target):
		return null
	stats.fired += 1
	var team: int = source.team if source != null and is_instance_valid(source) else 0
	var aim := aim_point(target)
	var tvel: Vector3 = target.velocity
	var spec: Dictionary = SPEC[kind]
	_muzzle_flash(from, aim, kind)
	if kind == K.BEAM:
		stats.beams += 1
		var col: Color = spec.color
		if source != null and is_instance_valid(source) and source.faction_id == FactionTypes.FactionId.HELIOS_ASCENDANCY:
			col = Color(1.0, 0.85, 0.45)        # Helios golden prism lasers
		_spawn_beam(from, aim, col)
		apply_hit(target, damage, aim)
		if splash > 0.0:
			_splash(aim, splash, damage, team, target)
		return null
	if active.size() >= MAX_PROJECTILES:
		_release(active.pop_front())
	var p := _acquire(kind)
	p.team = team
	p.source = source
	p.target = target
	p.damage = damage
	p.splash = splash
	p.age = 0.0
	p.life = spec.life
	p.gravity_scale = spec.gravity
	p.position = from
	p.launch_pos = from
	p.alive = true
	p.visible = true
	var dist := from.distance_to(aim)
	match kind:
		K.BALLISTIC, K.ARTILLERY:
			stats.shells += 1
			var t := flight_time(kind, dist)
			var lead := aim + tvel * t
			p.target_point = lead
			p.velocity = solve_ballistic(from, lead, t, p.gravity_scale)
			p.life = t + 3.0
		K.PLASMA:
			var t2 := dist / float(spec.speed)
			var lead2 := aim + tvel * t2
			p.target_point = lead2
			p.velocity = (lead2 - from).normalized() * float(spec.speed)
		K.MISSILE:
			stats.missiles += 1
			var up := from.normalized()
			var dir := ((aim - from).normalized() * 0.4 + up * 0.92).normalized()
			p.speed = float(spec.speed) * 0.35
			p.max_speed = spec.speed
			p.accel = spec.accel
			p.boost_time = spec.boost
			p.turn_rate = spec.turn
			p.velocity = dir * p.speed
			p.target_point = aim
	p.orient()
	active.append(p)
	return p


func _acquire(kind: int) -> Projectile:
	var pool: Array = _pool.get(kind, [])
	if not pool.is_empty():
		return pool.pop_back()
	var p := Projectile.new()
	var spec: Dictionary = SPEC[kind]
	p.build_visual(kind, spec.color, spec.core, spec.streak)
	add_child(p)
	return p


func _release(p: Projectile) -> void:
	p.alive = false
	p.visible = false
	p.target = null
	p.source = null
	if not _pool.has(p.kind):
		_pool[p.kind] = []
	_pool[p.kind].append(p)


# ---- simulation ----------------------------------------------------------------------------

func step(dt: float) -> void:
	if dt <= 0.0:
		return
	var n := maxi(1, ceili(dt / SUBSTEP))
	var h := dt / n
	for p in active:
		for i in n:
			if not p.alive:
				break
			_step_projectile(p, h)
		if p.alive:
			p.orient()
	var still: Array = []
	for p in active:
		if p.alive:
			still.append(p)
		else:
			_release(p)
	active = still
	_step_fx(dt)


func _step_projectile(p: Projectile, h: float) -> void:
	p.age += h
	var prev := p.position
	match p.kind:
		K.BALLISTIC, K.ARTILLERY:
			p.velocity += gravity_at(prev, p.gravity_scale) * h
		K.MISSILE:
			_steer_missile(p, h)
	var next := prev + p.velocity * h
	p.position = next
	if p.is_target_valid():
		var c := aim_point(p.target)
		var r := hit_radius(p.target) + (0.8 if p.kind == K.MISSILE else 0.0)
		var closest := Geometry3D.get_closest_point_to_segment(c, prev, next)
		if closest.distance_to(c) <= r:
			_detonate(p, closest, p.target)
			return
	var elev := planet.get_elevation_at(next) if planet != null else 0.0
	if next.length() <= elev:
		_detonate(p, next.normalized() * elev, null)
		return
	if p.age >= p.life:
		_detonate(p, next, null)


func _steer_missile(p: Projectile, h: float) -> void:
	var up := p.position.normalized()
	if p.is_target_valid():
		var tv: Vector3 = p.target.velocity
		var c := aim_point(p.target)
		p.target_point = c + tv * clampf(p.position.distance_to(c) / maxf(p.speed, 1.0), 0.0, 1.5) * 0.6
	var cur := p.velocity.normalized() if p.velocity.length_squared() > 1e-8 else up
	if p.age > p.boost_time:
		var to := p.target_point - p.position
		var dist := to.length()
		var desired := to / maxf(dist, 0.001)
		var elev := planet.get_elevation_at(p.position) if planet != null else 0.0
		var alt := p.position.length() - elev
		const CLEARANCE := 3.0
		if dist > 12.0 and alt < CLEARANCE:
			desired = (desired + up * (CLEARANCE - alt) * 0.6).normalized()
		var ang := cur.angle_to(desired)
		var max_turn := p.turn_rate * (1.0 + p.age * 1.5) * h
		if ang > 1e-5:
			var axis := cur.cross(desired)
			if axis.length_squared() < 1e-10:
				axis = up.cross(cur)
				if axis.length_squared() < 1e-10:
					axis = Vector3.RIGHT
			cur = cur.rotated(axis.normalized(), minf(ang, max_turn))
	p.speed = minf(p.max_speed, p.speed + p.accel * h)
	p.velocity = cur * p.speed


func _detonate(p: Projectile, point: Vector3, direct: Node) -> void:
	p.alive = false
	p.visible = false
	var hit_target := false
	if direct != null and is_instance_valid(direct) and direct.is_alive():
		apply_hit(direct, p.damage, point)
		hit_target = true
	elif p.is_target_valid() and point.distance_to(aim_point(p.target)) <= hit_radius(p.target) + 1.2:
		apply_hit(p.target, p.damage, point)      # graze / near-miss fuse
		hit_target = true
	if not hit_target:
		stats.terrain_hits += 1
		_impact_fx(point, p.kind, false)
	if p.splash > 0.0:
		_splash(point, p.splash, p.damage, p.team, p.target if hit_target else null)
		_ring(point, point.normalized(), p.splash, HULL_COLOR, 0.45)


func _splash(point: Vector3, radius: float, damage: float, team: int, skip: Node) -> void:
	var pool: Array = resources.hostiles_of(team) if resources != null and resources.is_inside_tree() else \
			(get_tree().get_nodes_in_group("units") if is_inside_tree() else [])
	for u in pool:
		if u == skip or not is_instance_valid(u) or not u.is_alive() or u.team == team:
			continue
		var d := aim_point(u).distance_to(point) - hit_radius(u) * 0.5
		if d <= radius:
			stats.splash_hits += 1
			apply_hit(u, damage * 0.5 * (1.0 - clampf(d / radius, 0.0, 1.0)), point, false)


## Apply a hit with shield-aware feedback. Returns hull damage dealt.
func apply_hit(target: Node, damage: float, point: Vector3, fx := true) -> float:
	if target == null or not is_instance_valid(target) or not target.is_alive():
		return 0.0
	stats.hits += 1
	var dome: ShieldGenerator = null
	if resources != null:
		for b in resources.buildings:
			if b is ShieldGenerator and b != target and is_instance_valid(b) and b.team == target.team \
					and b.shield_hp > 0.5 and b.covers(target):
				dome = b
				break
	var personal: bool = dome == null and target.max_shield > 0.0 and target.shield > 0.5 \
			and target.is_shield_active(target.is_moving())
	var dealt: float = target.take_damage(damage)
	if personal:
		stats.shield_hits += 1
		if fx:
			var c := aim_point(target)
			var r: float = maxf(target.shield_range if target.shield_range > 0.0 else 0.0, target.scale_meters * 0.75)
			r = minf(r, maxf(target.scale_meters * 1.2, 3.0))
			_shield_ripple(c, r, point)
	elif dome != null:
		stats.shield_hits += 1
		dome.flash_hit()
		if fx:
			_shield_ripple(dome.global_position if dome.is_inside_tree() else dome.position, ShieldGenerator.DOME_RADIUS, point)
	else:
		stats.hull_hits += 1
		if fx:
			_impact_fx(point, -1, true)
	return dealt


# ---- FX (pooled unshaded additive meshes) ------------------------------------------------------

func _mesh(shape: String) -> Mesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var m: Mesh
	match shape:
		"sphere":
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = 16
			s.rings = 8
			m = s
		"ring":
			var t := TorusMesh.new()
			t.inner_radius = 0.86
			t.outer_radius = 1.0
			t.rings = 40
			t.ring_segments = 6
			m = t
		_:
			var c := CylinderMesh.new()
			c.top_radius = 1.0
			c.bottom_radius = 1.0
			c.height = 1.0
			c.radial_segments = 10
			c.rings = 1
			m = c
	_meshes[shape] = m
	return m


func _acquire_fx(shape: String) -> MeshInstance3D:
	var pool: Array = _fx_pool.get(shape, [])
	if not pool.is_empty():
		var r: MeshInstance3D = pool.pop_back()
		r.visible = true
		return r
	if _fx.size() >= MAX_FX:
		var old: Dictionary = _fx.pop_front()
		old.node.visible = false
		if old.shape == shape:
			old.node.visible = true
			return old.node
		_fx_pool[old.shape].append(old.node)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(shape)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if not _fx_pool.has(shape):
		_fx_pool[shape] = []
	return mi


func _spawn_fx(shape: String, kind: String, pos: Vector3, basis: Basis, color: Color, life: float, size: float,
		extra := {}) -> Dictionary:
	var mi := _acquire_fx(shape)
	(mi.material_override as StandardMaterial3D).albedo_color = color
	var fx := {"node": mi, "shape": shape, "kind": kind, "pos": pos, "basis": basis, "color": color,
			"age": 0.0, "life": life, "size": size}
	fx.merge(extra)
	_fx.append(fx)
	_apply_fx(fx, 0.0)
	return fx


static func _surface_basis(n: Vector3) -> Basis:
	var up := n.normalized()
	var ref := Vector3.UP if absf(up.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x := ref.cross(up).normalized()
	return Basis(x, up, x.cross(up))


func _flash(pos: Vector3, color: Color, size: float, life := 0.12) -> void:
	_spawn_fx("sphere", "flash", pos, Basis.IDENTITY, color, life, size)


func _ring(pos: Vector3, normal: Vector3, size: float, color: Color, life := 0.4) -> void:
	_spawn_fx("ring", "ring", pos + normal.normalized() * 0.15, _surface_basis(normal), color, life, size)


func _muzzle_flash(from: Vector3, _aim: Vector3, kind: int) -> void:
	var col: Color = SPEC[kind].color
	var size := 0.9 if kind != K.ARTILLERY else 1.6
	_flash(from, col, size, 0.1)
	if kind == K.MISSILE:
		_flash(from, Color(0.8, 0.75, 0.7), 0.9, 0.35)   # launch smoke puff


func _impact_fx(point: Vector3, kind: int, hull: bool) -> void:
	var big := kind == K.ARTILLERY
	var size := 2.2 if big else (1.2 if hull else 1.0)
	_flash(point, HULL_COLOR if hull or kind != K.PLASMA else SPEC[K.PLASMA].color, size, 0.18 if big else 0.12)
	_ring(point, point.normalized(), size * 2.2, HULL_COLOR, 0.35 if big else 0.25)


func _shield_ripple(center: Vector3, radius: float, point: Vector3) -> void:
	var n := (point - center)
	if n.length_squared() < 1e-6:
		n = center.normalized()
	n = n.normalized()
	var on_dome := center + n * radius
	_spawn_fx("ring", "ripple", on_dome, _surface_basis(n), SHIELD_COLOR, 0.45, radius * 0.45)
	_flash(on_dome, Color(0.55, 0.85, 1.0), clampf(radius * 0.12, 0.5, 3.0), 0.14)


func _spawn_beam(from: Vector3, to: Vector3, color: Color) -> void:
	_spawn_fx("beam", "beam", (from + to) * 0.5, Basis.IDENTITY, color, SPEC[K.BEAM].life, 0.28,
			{"from": from, "to": to})
	_flash(to, color, 0.9, 0.14)


func _apply_fx(fx: Dictionary, t: float) -> void:
	var mi: MeshInstance3D = fx.node
	var col: Color = fx.color
	var mat := mi.material_override as StandardMaterial3D
	var s: float = fx.size
	match fx.kind:
		"flash":
			mat.albedo_color = Color(col, (1.0 - t) * (1.0 - t))
			mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * s * (0.5 + t)), fx.pos)
		"ring", "ripple":
			mat.albedo_color = Color(col, 1.0 - t)
			var r := s * (0.15 + t)
			mi.transform = Transform3D(fx.basis * Basis.from_scale(Vector3(r, r * 0.6, r)), fx.pos)
		"beam":
			mat.albedo_color = Color(col, 1.0 - t)
			var a: Vector3 = fx.from
			var b: Vector3 = fx.to
			var y := b - a
			var w := s * (1.0 - 0.7 * t)
			var yn := y.normalized()
			var x := yn.cross(Vector3.UP if absf(yn.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT).normalized() * w
			var z := yn.cross(x).normalized() * w
			mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


func _step_fx(dt: float) -> void:
	var keep: Array = []
	for fx in _fx:
		fx.age += dt
		var t: float = fx.age / fx.life
		if t >= 1.0:
			fx.node.visible = false
			_fx_pool[fx.shape].append(fx.node)
			continue
		_apply_fx(fx, t)
		keep.append(fx)
	_fx = keep


func active_fx_count() -> int:
	return _fx.size()


func fx_kinds() -> Array:
	var out: Array = []
	for fx in _fx:
		out.append(fx.kind)
	return out
