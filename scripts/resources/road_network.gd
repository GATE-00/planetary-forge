class_name RoadNetwork
extends Node3D
## Truck-built paved roads on the spherical planet surface.
##   * Haul Trucks lay a road node every SPACING m while driving over unpaved ground, paying
##     ROAD_ENERGY_COST energy per segment from the grid bank (ResourceManager.try_spend_energy).
##     No energy -> no road (the truck just keeps driving off-road).
##   * Every ground unit (any faction) on a road moves ROAD_SPEED_MULTIPLIER (2.5x) faster.
##   * compute_path() is a lightweight A* over road nodes + direct off-road hops where road edges
##     cost distance / 2.5 and off-road edges cost distance * 1.0, so units detour onto roads
##     whenever the paved corridor is faster.
## Nodes live in a 3D spatial hash (CELL m) so is_on_road() only checks a handful of segments.

const ROAD_SPEED_MULTIPLIER := 2.5
const ROAD_ENERGY_COST := 4.0
const SPACING := 5.0              ## metres between laid road nodes
const HALF_WIDTH := 2.6           ## road half width (on-road test + mesh)
const CELL := 6.0
const JOIN_DIST := SPACING * 2.6  ## max gap a laid node bridges back to the previous one
const HOP_DIST := 14.0            ## off-road hops considered between road nodes of different roads
const MAX_CANDIDATES := 700
const LIFT := 0.14

var planet: Planet
var manager: Node
var nodes: Array[Vector3] = []
var edges: Array = []             ## Array[PackedInt32Array] adjacency
var _hash := {}                   ## Vector3i -> PackedInt32Array
var segments_laid := 0
var energy_spent := 0.0
var _dirty := false
var _mesh_root: Node3D
var _rebuild_cooldown := 0.0


func setup(p: Planet, m: Node) -> void:
	planet = p
	manager = m
	p.road_network = self
	if m != null:
		m.road_network = self


func _key(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))


func node_count() -> int:
	return nodes.size()


func segment_count() -> int:
	var n := 0
	for e in edges:
		n += e.size()
	return n / 2


func _nearby(p: Vector3, r: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var k := _key(p)
	var span := int(ceil(r / CELL))
	for x in range(-span, span + 1):
		for y in range(-span, span + 1):
			for z in range(-span, span + 1):
				var c = _hash.get(k + Vector3i(x, y, z))
				if c != null:
					out.append_array(c)
	return out


func add_node(p: Vector3) -> int:
	var s := planet.snap_to_surface(p) if planet != null else p
	var id := nodes.size()
	nodes.append(s)
	edges.append(PackedInt32Array())
	var k := _key(s)
	if not _hash.has(k):
		_hash[k] = PackedInt32Array()
	_hash[k].append(id)
	_dirty = true
	return id


func connect_nodes(a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or edges[a].has(b):
		return
	edges[a].append(b)
	edges[b].append(a)
	_dirty = true


## Lay a straight road from a to b (host tools / tests / starter base). Free unless `pay`.
func lay_road(a: Vector3, b: Vector3, pay := false) -> int:
	var dist := _dist(a, b)
	var steps := maxi(1, int(ceil(dist / SPACING)))
	var prev := -1
	var na := planet.surface_normal(a)
	var nb := planet.surface_normal(b)
	for i in steps + 1:
		var d := na.slerp(nb, i / float(steps)) if na.dot(nb) < 0.99999 else na
		if pay and not _pay():
			return prev
		var id := add_node(d * planet.radius)
		segments_laid += 1
		connect_nodes(prev, id)
		prev = id
	return prev


func _pay() -> bool:
	if manager == null or not is_instance_valid(manager) or not manager.has_method("try_spend_energy"):
		return false
	if manager.try_spend_energy(ROAD_ENERGY_COST):
		energy_spent += ROAD_ENERGY_COST
		return true
	return false


## A truck at `p` (off-road) lays one paid segment linked back to `from_id`. Returns the new node id or -1.
func try_lay(p: Vector3, from_id: int) -> int:
	if not _pay():
		return -1
	var id := add_node(p)
	segments_laid += 1
	if from_id >= 0 and from_id < nodes.size() and _dist(nodes[from_id], nodes[id]) <= JOIN_DIST:
		connect_nodes(from_id, id)
	return id


func _dist(a: Vector3, b: Vector3) -> float:
	return planet.great_circle_distance(a, b) if planet != null else a.distance_to(b)


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 < 1e-8 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Nearest road node within r (or -1).
func nearest_node(p: Vector3, r: float = HALF_WIDTH * 2.0) -> int:
	if nodes.is_empty():
		return -1
	var s := planet.snap_to_surface(p) if planet != null else p
	var best := -1
	var bd := r
	for i in _nearby(s, r):
		var d := s.distance_to(nodes[i])
		if d <= bd:
			bd = d
			best = i
	return best


## True when world position `p` lies on a paved segment (or on a road node pad).
func is_on_road(p: Vector3) -> bool:
	if nodes.is_empty():
		return false
	var s := planet.snap_to_surface(p) if planet != null else p
	for i in _nearby(s, HALF_WIDTH + SPACING * 1.5):
		var a: Vector3 = nodes[i]
		if s.distance_to(a) <= HALF_WIDTH:
			return true
		for j in edges[i]:
			if j > i and _seg_dist(s, a, nodes[j]) <= HALF_WIDTH:
				return true
	return false


func speed_multiplier_at(p: Vector3) -> float:
	return ROAD_SPEED_MULTIPLIER if is_on_road(p) else 1.0


# ---- road-prioritized pathfinding -----------------------------------------------------------------

## Waypoints from `from_pos` to `to_pos` (always ends with to_pos). Uses roads when faster.
func compute_path(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var direct := _dist(from_pos, to_pos)
	if nodes.is_empty() or direct < SPACING:
		out.append(to_pos)
		return out
	# candidates: nodes that could possibly beat the direct off-road route
	var cand := PackedInt32Array()
	for i in nodes.size():
		var lb := (_dist(from_pos, nodes[i]) + _dist(nodes[i], to_pos)) / ROAD_SPEED_MULTIPLIER
		if lb < direct:
			cand.append(i)
	if cand.is_empty():
		out.append(to_pos)
		return out
	if cand.size() > MAX_CANDIDATES:
		cand = cand.slice(0, MAX_CANDIDATES)
	# graph: 0 = start, 1 = goal, 2.. = candidates
	var n := cand.size() + 2
	var local := {}
	for ci in cand.size():
		local[cand[ci]] = ci + 2
	var pos: Array[Vector3] = [from_pos, to_pos]
	for c in cand:
		pos.append(nodes[c])
	var g := PackedFloat32Array()
	g.resize(n)
	g.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var closed := PackedByteArray()
	closed.resize(n)
	g[0] = 0.0
	var heap: Array = [[_dist(from_pos, to_pos) / ROAD_SPEED_MULTIPLIER, 0]]
	while not heap.is_empty():
		var top: Array = _heap_pop(heap)
		var u: int = top[1]
		if closed[u] == 1:
			continue
		closed[u] = 1
		if u == 1:
			break
		var nbrs: Array = []    # [v, cost]
		nbrs.append([1, _dist(pos[u], to_pos)])
		if u == 0:
			for v in range(2, n):
				nbrs.append([v, _dist(from_pos, pos[v])])
		else:
			var gid: int = cand[u - 2]
			for j in edges[gid]:
				if local.has(j):
					nbrs.append([local[j], _dist(pos[u], nodes[j]) / ROAD_SPEED_MULTIPLIER])
			for j in _nearby(pos[u], HOP_DIST):
				if local.has(j) and j != gid and not edges[gid].has(j):
					var dd := _dist(pos[u], nodes[j])
					if dd <= HOP_DIST:
						nbrs.append([local[j], dd])
		for e in nbrs:
			var v: int = e[0]
			if closed[v] == 1:
				continue
			var ng: float = g[u] + float(e[1])
			if ng < g[v] - 1e-5:
				g[v] = ng
				prev[v] = u
				_heap_push(heap, [ng + _dist(pos[v], to_pos) / ROAD_SPEED_MULTIPLIER, v])
	if prev[1] == 0 or prev[1] < 0 or g[1] >= direct * 0.98:
		out.append(to_pos)
		return out
	var chain: Array[Vector3] = []
	var c := 1
	while c > 0:
		chain.push_front(pos[c])
		c = prev[c]
	return chain


## Cost of a waypoint path under the road-aware metric (used by tests / HUD).
func path_cost(from_pos: Vector3, path: Array) -> float:
	var cost := 0.0
	var p := from_pos
	for w in path:
		var mid := (planet.surface_normal(p) + planet.surface_normal(w)).normalized() * planet.radius
		var d := _dist(p, w)
		cost += d / ROAD_SPEED_MULTIPLIER if is_on_road(p) and is_on_road(w) and is_on_road(mid) else d
		p = w
	return cost


static func _heap_push(h: Array, item: Array) -> void:
	h.append(item)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if h[p][0] <= h[i][0]:
			break
		var t = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


static func _heap_pop(h: Array) -> Array:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and h[l][0] < h[m][0]: m = l
			if r < h.size() and h[r][0] < h[m][0]: m = r
			if m == i:
				break
			var t = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top


# ---- visuals: weathered asphalt strip, worn-concrete edge band and graded gravel shoulders -------------
#
# Cross-section (offset from the centre line, metres): a very low crown (+0.08 m) falls to the asphalt
# edge, a flat worn-concrete band, then a gravel shoulder that tapers to ground level and fades to zero
# opacity so the road melts into the terrain. Degree-2 nodes share one mitered ring (smooth bends), road
# ends get half-disc caps and forks / stray nodes get round junction pads - no poking corners.
# Gameplay (HALF_WIDTH on-road test, speeds, costs, pathing) does not depend on any of this.

const ASPHALT_COL := Color(0.18, 0.19, 0.21)
const BAND_COL := Color(0.33, 0.33, 0.32)
const GRAVEL_COL := Color(0.25, 0.235, 0.205)
const ROAD_SHADER := preload("res://shaders/road_surface.gdshader")
const GROUND_BIAS := 0.02
## [lateral offset, height above terrain, colour, alpha] for the +side half; mirrored for the -side.
const PROFILE_HALF := [
	[0.0, 0.080, 0, 1.0], [0.9, 0.074, 0, 1.0], [1.7, 0.056, 0, 1.0], [1.95, 0.050, 1, 1.0],
	[2.25, 0.040, 1, 1.0], [2.65, 0.014, 2, 0.8], [3.1, 0.0, 2, 0.0],
]
const OUTER := 3.1
const CAP_SEGMENTS := 12
const SECTIONS := 2              ## ring sections per road edge (keeps the strip glued to rolling terrain)
const JUNCTION_R := 2.35

var _vt: SurfaceTool
var _tri_count := 0


func _process(dt: float) -> void:
	_rebuild_cooldown -= dt
	if _dirty and _rebuild_cooldown <= 0.0:
		rebuild_mesh()


func rebuild_mesh() -> void:
	_dirty = false
	_rebuild_cooldown = 0.5
	if planet == null:
		return
	if _mesh_root != null:
		_mesh_root.free()
	_mesh_root = Node3D.new()
	_mesh_root.name = "RoadMesh"
	add_child(_mesh_root)
	_vt = SurfaceTool.new()
	_vt.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tri_count = 0
	var ring_cache := {}             # degree-2 node id -> [ring, side]
	for i in nodes.size():
		var a: Vector3 = nodes[i]
		for j in edges[i]:
			if j <= i:
				continue
			var b: Vector3 = nodes[j]
			var up := ((a + b) * 0.5).normalized()
			var fwd := (b - a)
			fwd = (fwd - up * fwd.dot(up))
			if fwd.length_squared() < 1e-6:
				continue
			fwd = fwd.normalized()
			var side := fwd.cross(up).normalized()
			var elen := a.distance_to(b)
			var prev_ring := _node_ring(i, j, side, ring_cache)
			for sct in SECTIONS:
				var t1 := (sct + 1) / float(SECTIONS)
				var ring: Array
				if sct == SECTIONS - 1:
					ring = _node_ring(j, i, side, ring_cache)
				else:
					ring = _make_ring(a.lerp(b, t1).normalized() * planet.radius, side, 1.0)
				_strip(prev_ring, ring, elen * sct / float(SECTIONS), elen * t1)
				prev_ring = ring
	for i in nodes.size():
		var deg: int = edges[i].size()
		if deg == 1:
			_end_cap(i)
		elif deg != 2:
			_junction_cap(i)
	if _tri_count == 0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = ROAD_SHADER
	var mi := MeshInstance3D.new()
	mi.mesh = _vt.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_root.add_child(mi)
	_vt = null


## Unit tangent-plane direction from node `a` toward node index `b_id`.
func _dir_to(a: Vector3, b_id: int) -> Vector3:
	var up := a.normalized()
	var d: Vector3 = nodes[b_id] - a
	d -= up * d.dot(up)
	return d.normalized() if d.length_squared() > 1e-8 else Vector3.ZERO


## Ring of cross-section points for node `n` as seen from edge (n -> other). Degree-2 nodes use a
## mitered ring shared by both edges so bends have no gaps or poking corners.
func _node_ring(n: int, _other: int, edge_side: Vector3, cache: Dictionary) -> Array:
	var c: Vector3 = nodes[n]
	if edges[n].size() != 2:
		return _make_ring(c, edge_side, 1.0)
	if not cache.has(n):
		var up := c.normalized()
		var d0 := _dir_to(c, edges[n][0])
		var d1 := _dir_to(c, edges[n][1])
		var tangent := d1 - d0
		var side := edge_side
		var miter := 1.0
		if tangent.length_squared() > 1e-6 and d0 != Vector3.ZERO and d1 != Vector3.ZERO:
			tangent = tangent.normalized()
			side = tangent.cross(up).normalized()
			miter = 1.0 / clampf(absf(tangent.dot(d1)), 0.55, 1.0)
		cache[n] = [_make_ring(c, side, miter), side]
	var entry: Array = cache[n]
	var ring: Array = entry[0]
	if (entry[1] as Vector3).dot(edge_side) < 0.0:
		var flipped := ring.duplicate()
		flipped.reverse()
		return flipped
	return ring


## Terrain-hugging cross-section points (full profile, ordered along `side`): every point is seated
## on the real terrain height at its own position, then raised by the low crown profile.
func _make_ring(c: Vector3, side: Vector3, miter: float) -> Array:
	var cs := planet.snap_to_surface(c)
	var ring: Array = []
	var n := PROFILE_HALF.size()
	for k in range(n - 1, -1, -1):          # -side half, outermost first
		ring.append(_profile_point(cs, side, miter, -1.0, PROFILE_HALF[k]))
	for k in range(1, n):                   # +side half
		ring.append(_profile_point(cs, side, miter, 1.0, PROFILE_HALF[k]))
	return ring


func _profile_point(cs: Vector3, side: Vector3, miter: float, sgn: float, pr: Array) -> Vector3:
	var o: float = pr[0]
	var lateral := cs + side * (sgn * o * miter)
	var ground := planet.snap_to_surface(lateral) if o > 0.0 else cs
	var bias := GROUND_BIAS if o < OUTER - 0.01 else 0.0
	return ground.normalized() * (ground.length() + float(pr[1]) + bias)


## Profile attributes for ring index k (0 .. 2*(n-1)).
func _prof(k: int) -> Array:
	var n := PROFILE_HALF.size()
	var half: int = absi(k - (n - 1))
	var pr: Array = PROFILE_HALF[half]
	var o: float = pr[0] * (1.0 if k >= n - 1 else -1.0)
	var col: Color = [ASPHALT_COL, BAND_COL, GRAVEL_COL][int(pr[2])]
	return [o, col, float(pr[3])]


func _vert(p: Vector3, o: float, along: float, col: Color, alpha: float, mark: float) -> void:
	_vt.set_normal(p.normalized())
	_vt.set_color(Color(col.r, col.g, col.b, alpha))
	_vt.set_uv(Vector2(o, along))
	_vt.set_uv2(Vector2(mark, 0.0))
	_vt.add_vertex(p)


func _strip(r0: Array, r1: Array, along0: float, along1: float) -> void:
	for k in r0.size() - 1:
		var p0 := _prof(k)
		var p1 := _prof(k + 1)
		var a: Vector3 = r0[k]
		var b: Vector3 = r0[k + 1]
		var c: Vector3 = r1[k]
		var d: Vector3 = r1[k + 1]
		var mk := 1.0
		_vert(a, p0[0], along0, p0[1], p0[2], mk)
		_vert(c, p0[0], along1, p0[1], p0[2], mk)
		_vert(b, p1[0], along0, p1[1], p1[2], mk)
		_vert(b, p1[0], along0, p1[1], p1[2], mk)
		_vert(c, p0[0], along1, p0[1], p0[2], mk)
		_vert(d, p1[0], along1, p1[1], p1[2], mk)
		_tri_count += 2


## Fan of concentric profile rings around `centre` between angles a0..a1 (about `axis_x`/`axis_z`).
func _fan(centre: Vector3, up: Vector3, ax: Vector3, az: Vector3, a0: float, a1: float, segs: int, radii: Array, heights: Array, cols: Array, alphas: Array) -> void:
	var cs := planet.snap_to_surface(centre)
	var rings: Array = []
	for s in segs + 1:
		var ang := lerpf(a0, a1, s / float(segs))
		var dir := ax * cos(ang) + az * sin(ang)
		var pts: Array = []
		for k in radii.size():
			var q := planet.snap_to_surface(cs + dir * float(radii[k])) if k > 0 else cs
			var h := q.length()
			var bias := GROUND_BIAS if float(radii[k]) < OUTER - 0.01 else 0.0
			pts.append((cs + dir * float(radii[k])).normalized() * (h + float(heights[k]) + bias + 0.004))
		rings.append(pts)
	for s in segs:
		for k in radii.size() - 1:
			var a: Vector3 = rings[s][k]
			var b: Vector3 = rings[s][k + 1]
			var c: Vector3 = rings[s + 1][k]
			var d: Vector3 = rings[s + 1][k + 1]
			# orientation so normals face up regardless of fan direction
			var flip := (b - a).cross(d - a).dot(up) > 0.0
			var tris := [[a, c, b], [b, c, d]] if flip else [[a, b, c], [b, d, c]]
			for tr in tris:
				for v in tr:
					var kk: int = k + (1 if (v == b or v == d) else 0)
					_vert(v, float(radii[kk]), 0.0, cols[kk], float(alphas[kk]), 0.0)
			_tri_count += 2


func _half_arrays() -> Array:
	var radii := []
	var heights := []
	var cols := []
	var alphas := []
	for pr in PROFILE_HALF:
		radii.append(float(pr[0]))
		heights.append(float(pr[1]))
		cols.append([ASPHALT_COL, BAND_COL, GRAVEL_COL][int(pr[2])])
		alphas.append(float(pr[3]))
	return [radii, heights, cols, alphas]


## Half-disc cap closing a dead-end road (continues the cross-section profile around the tip).
func _end_cap(i: int) -> void:
	var c: Vector3 = nodes[i]
	var up := c.normalized()
	var toward := _dir_to(c, edges[i][0])
	if toward == Vector3.ZERO:
		_junction_cap(i)
		return
	var out := -toward
	var side := out.cross(up).normalized()
	var arr := _half_arrays()
	# sweep from -side, through `out`, to +side
	_fan(c, up, side * -1.0, out, 0.0, PI, 6, arr[0], arr[1], arr[2], arr[3])


## Round asphalt pad where roads fork / a stray node sits: smooth merge, no stacked rectangles.
func _junction_cap(i: int) -> void:
	var c: Vector3 = nodes[i]
	var up := c.normalized()
	var ref := Vector3.UP if absf(up.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var ax := ref.cross(up).normalized()
	var az := up.cross(ax).normalized()
	var radii := [0.0, JUNCTION_R, OUTER]
	var heights := [0.080, 0.052, 0.0]
	var cols := [ASPHALT_COL, ASPHALT_COL, GRAVEL_COL]
	var alphas := [1.0, 1.0, 0.0]
	_fan(c, up, ax, az, 0.0, TAU, CAP_SEGMENTS, radii, heights, cols, alphas)


## Re-seat every node on new terrain (planet regenerated).
func reseat() -> void:
	for i in nodes.size():
		nodes[i] = planet.snap_to_surface(nodes[i])
	_dirty = true
