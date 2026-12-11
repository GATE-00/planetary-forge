class_name UnitCommands
extends RefCounted
## Deterministic RTS order helpers shared by host and clients (formation spread, unit-type keys).


## Grid formation centred on `center`, facing from the group's centroid toward the destination.
## Returns `n` surface points `spacing` meters apart (rows across the travel direction).
static func formation_slots(planet: Planet, center: Vector3, centroid: Vector3, n: int, spacing: float) -> Array:
	var out: Array = []
	if n <= 0:
		return out
	var c := planet.snap_to_surface(center)
	if n == 1:
		out.append(c)
		return out
	var b := planet.get_surface_basis(c)
	var east := b.x
	var north := -b.z
	var travel := c - planet.snap_to_surface(centroid)
	travel -= c.normalized() * travel.dot(c.normalized())
	if travel.length_squared() < 1e-6:
		travel = north
	var fwd := travel.normalized()
	var lat := fwd.cross(c.normalized()).normalized()
	var cols := ceili(sqrt(float(n)))
	var rows := ceili(float(n) / cols)
	for r in rows:
		var in_row := mini(cols, n - r * cols)
		for k in in_row:
			var side := (k - (in_row - 1) * 0.5) * spacing
			var back := ((rows - 1) * 0.5 - r) * spacing
			var off := lat * side + fwd * back
			out.append(planet.snap_to_surface(planet.point_from_offset(c, off.dot(east), off.dot(north))))
	return out


## Slot spacing for a group: big units spread wider.
static func spacing_for(units: Array) -> float:
	var s := 0.0
	for u in units:
		s = maxf(s, u.scale_meters)
	return clampf(s * 1.4, 2.6, 80.0)


## Greedy nearest assignment (deterministic for a fixed unit order): returns unit -> slot.
static func assign_slots(units: Array, slots: Array) -> Dictionary:
	var out := {}
	var free := slots.duplicate()
	var order := units.duplicate()
	for u in order:
		var best := 0
		var best_d := INF
		for i in free.size():
			var d: float = (u.position as Vector3).distance_squared_to(free[i])
			if d < best_d:
				best_d = d
				best = i
		out[u] = free[best]
		free.remove_at(best)
	return out


static func centroid(units: Array) -> Vector3:
	var c := Vector3.ZERO
	for u in units:
		c += u if u is Vector3 else u.position
	return c / maxf(1.0, units.size())


## Key used by double-click "select all of this type".
static func type_key(u: UnitBase) -> String:
	if u.unit_def_id != "":
		return u.unit_def_id
	var s: Script = u.get_script()
	return "%s|%s" % [s.get_global_name() if s != null else "", u.display_name]
