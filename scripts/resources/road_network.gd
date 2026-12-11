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


# ---- visuals: dark-slate armored road tiles with cyan / amber edge markings -----------------------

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
	var slate := SurfaceTool.new()
	slate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cyan := SurfaceTool.new()
	cyan.begin(Mesh.PRIMITIVE_TRIANGLES)
	var amber := SurfaceTool.new()
	amber.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads := [0, 0, 0]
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
			var mid := planet.snap_to_surface((a + b) * 0.5)
			var pts := [a, mid, b]
			for s in 2:
				var p0: Vector3 = pts[s] + (pts[s] as Vector3).normalized() * LIFT
				var p1: Vector3 = pts[s + 1] + (pts[s + 1] as Vector3).normalized() * LIFT
				var ext := fwd * 0.4
				_quad(slate, p0 - ext, p1 + ext, side, -HALF_WIDTH, HALF_WIDTH, up)
				_quad(cyan, p0 + up * 0.02, p1 + up * 0.02, side, -HALF_WIDTH, -HALF_WIDTH + 0.22, up)
				_quad(cyan, p0 + up * 0.02, p1 + up * 0.02, side, HALF_WIDTH - 0.22, HALF_WIDTH, up)
				quads[0] += 1
				if s == 0:
					_quad(amber, p0 + up * 0.03, p0.lerp(p1, 0.6) + up * 0.03, side, -0.12, 0.12, up)
	if quads[0] == 0:
		return
	_add(slate.commit(), Color(0.16, 0.18, 0.2), 0.0, 0.55)
	_add(cyan.commit(), Color(0.25, 0.85, 1.0), 1.4, 0.2)
	_add(amber.commit(), Color(1.0, 0.68, 0.2), 1.6, 0.2)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, l: float, r: float, up: Vector3) -> void:
	var v := [a + side * l, a + side * r, b + side * l, b + side * r]
	st.set_normal(up)
	for x in [v[0], v[2], v[1], v[1], v[2], v[3]]:
		st.add_vertex(x)


func _add(mesh: Mesh, color: Color, emission: float, metallic: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_root.add_child(mi)


## Re-seat every node on new terrain (planet regenerated).
func reseat() -> void:
	for i in nodes.size():
		nodes[i] = planet.snap_to_surface(nodes[i])
	_dirty = true
