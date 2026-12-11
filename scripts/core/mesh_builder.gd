class_name MeshBuilder
extends RefCounted
## Procedural sculpting helpers: beveled boxes, tapered prisms/cylinders, fins and cones,
## all built as indexed ArrayMeshes with flat or smooth normals. No imported assets.

var _st := SurfaceTool.new()
var _started := false


func _begin() -> void:
	if not _started:
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_started = true


func tri(a: Vector3, b: Vector3, c: Vector3, smooth_normals: Array = []) -> void:
	_begin()
	var n := (c - a).cross(b - a).normalized()   # Godot front faces are clockwise
	var pts := [a, b, c]
	for i in 3:
		_st.set_normal(smooth_normals[i] if smooth_normals.size() == 3 else n)
		_st.add_vertex(pts[i])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tri(a, b, c)
	tri(a, c, d)


func commit() -> ArrayMesh:
	_begin()
	_st.index()
	return _st.commit()


# ---- primitives -------------------------------------------------------------------

## Box with chamfered edges (bevel width `bv`).
static func beveled_box(size: Vector3, bv := 0.08) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var h := size * 0.5
	bv = minf(bv, minf(h.x, minf(h.y, h.z)) * 0.45)
	# For each face axis, build the inset face and the bevel strips/corners via a generic approach:
	# sample the 8 corners; each corner is replaced by 3 bevel vertices.
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	# Faces (+/- each axis)
	for ai in 3:
		for sgn in [-1.0, 1.0]:
			var n: Vector3 = axes[ai] * sgn
			var u: Vector3 = axes[(ai + 1) % 3]
			var v: Vector3 = axes[(ai + 2) % 3]
			var c := n * h[ai]
			var eu := u * (h[(ai + 1) % 3] - bv)
			var ev := v * (h[(ai + 2) % 3] - bv)
			var p0 := c - eu - ev
			var p1 := c + eu - ev
			var p2 := c + eu + ev
			var p3 := c - eu + ev
			# orient clockwise when viewed from outside
			if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
				mb.quad(p0, p1, p2, p3)
			else:
				mb.quad(p0, p3, p2, p1)
	# Edge bevels: 12 edges
	for ai in 3:
		var bi := (ai + 1) % 3
		var ci := (ai + 2) % 3
		for sb in [-1.0, 1.0]:
			for sc in [-1.0, 1.0]:
				var e0: Vector3 = axes[bi] * sb * h[bi] + axes[ci] * sc * h[ci]
				var a1: Vector3 = e0 - axes[bi] * sb * bv + axes[ai] * (h[ai] - bv)
				var a2: Vector3 = e0 - axes[ci] * sc * bv + axes[ai] * (h[ai] - bv)
				var b1: Vector3 = e0 - axes[bi] * sb * bv - axes[ai] * (h[ai] - bv)
				var b2: Vector3 = e0 - axes[ci] * sc * bv - axes[ai] * (h[ai] - bv)
				var outward: Vector3 = (axes[bi] * sb + axes[ci] * sc).normalized()
				var pts := [a1, a2, b2, b1]
				if (a2 - a1).cross(b2 - a1).dot(outward) > 0.0:
					mb.quad(a1, a2, b2, b1)
				else:
					mb.quad(a1, b1, b2, a2)
	# Corner bevels: 8 triangles
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				var px := Vector3(sx * h.x, sy * (h.y - bv), sz * (h.z - bv))
				var py := Vector3(sx * (h.x - bv), sy * h.y, sz * (h.z - bv))
				var pz := Vector3(sx * (h.x - bv), sy * (h.y - bv), sz * h.z)
				if (py - px).cross(pz - px).dot(s) > 0.0:
					mb.tri(px, py, pz)
				else:
					mb.tri(px, pz, py)
	return mb.commit()


## Tapered prism: rectangular cross-sections at y = -h/2 (bottom, size bx*bz) and y = +h/2 (top, tx*tz),
## with the top optionally shifted by `top_offset`.
static func tapered_box(bottom: Vector2, top: Vector2, h: float, top_offset := Vector3.ZERO, bottom_offset := Vector3.ZERO) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var yb := -h * 0.5
	var yt := h * 0.5
	var b := [
		bottom_offset + Vector3(-bottom.x, yb, -bottom.y) * Vector3(0.5, 1, 0.5),
		bottom_offset + Vector3(bottom.x, yb, -bottom.y) * Vector3(0.5, 1, 0.5),
		bottom_offset + Vector3(bottom.x, yb, bottom.y) * Vector3(0.5, 1, 0.5),
		bottom_offset + Vector3(-bottom.x, yb, bottom.y) * Vector3(0.5, 1, 0.5)]
	var t := [
		top_offset + Vector3(-top.x, yt, -top.y) * Vector3(0.5, 1, 0.5),
		top_offset + Vector3(top.x, yt, -top.y) * Vector3(0.5, 1, 0.5),
		top_offset + Vector3(top.x, yt, top.y) * Vector3(0.5, 1, 0.5),
		top_offset + Vector3(-top.x, yt, top.y) * Vector3(0.5, 1, 0.5)]
	for i in 4:
		var j := (i + 1) % 4
		mb.quad(b[i], t[i], t[j], b[j])
		mb.quad(b[j], t[j], t[i], b[i])   # double sided so winding never matters for the silhouette
	mb.quad(t[0], t[3], t[2], t[1])
	mb.quad(t[0], t[1], t[2], t[3])
	mb.quad(b[0], b[1], b[2], b[3])
	mb.quad(b[0], b[3], b[2], b[1])
	return mb.commit()


## Smooth tapered cylinder / cone along +Y, centred.
static func tapered_cylinder(r_bottom: float, r_top: float, h: float, segments := 16) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var slope := (r_bottom - r_top) / h
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var n0 := (d0 + Vector3.UP * slope).normalized()
		var n1 := (d1 + Vector3.UP * slope).normalized()
		var b0 := d0 * r_bottom + Vector3.DOWN * h * 0.5
		var b1 := d1 * r_bottom + Vector3.DOWN * h * 0.5
		var t0 := d0 * r_top + Vector3.UP * h * 0.5
		var t1 := d1 * r_top + Vector3.UP * h * 0.5
		mb.tri(b0, t0, t1, [n0, n0, n1])
		mb.tri(b0, t1, b1, [n0, n1, n1])
		if r_top > 0.001:
			mb.tri(t0, Vector3.UP * h * 0.5, t1)
		if r_bottom > 0.001:
			mb.tri(b0, b1, Vector3.DOWN * h * 0.5)
	return mb.commit()


## Swept wing / blade fin: a tapered, swept plate in the XY plane extruded along Z (thickness),
## root at origin, tip at (sweep, length). `taper` = tip chord / root chord.
static func fin(length: float, root_chord: float, taper: float, sweep: float, thickness: float) -> ArrayMesh:
	var tip_chord := root_chord * taper
	var mb := MeshBuilder.new()
	var hz := thickness * 0.5
	# outline (x, y): root leading, tip leading, tip trailing, root trailing
	var o := [Vector2(0, 0), Vector2(sweep, length), Vector2(sweep + tip_chord, length), Vector2(root_chord, 0)]
	var top: Array = []
	var bot: Array = []
	for p in o:
		top.append(Vector3(p.x, p.y, hz))
		bot.append(Vector3(p.x, p.y, -hz))
	mb.quad(top[0], top[1], top[2], top[3])
	mb.quad(bot[3], bot[2], bot[1], bot[0])
	for i in 4:
		var j := (i + 1) % 4
		mb.quad(top[i], bot[i], bot[j], top[j])
		mb.quad(top[j], bot[j], bot[i], top[i])
	return mb.commit()


## Tapered limb segment between two arbitrary local points (smooth normals) - used for the
## articulated spider-bot legs, struts and antennae.
static func limb(a: Vector3, b: Vector3, r_a: float, r_b: float, segments := 8) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var axis := b - a
	var len := axis.length()
	if len < 1e-5:
		return mb.commit()
	var dir := axis / len
	var ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var u := dir.cross(ref).normalized()
	var v := dir.cross(u).normalized()
	var slope := (r_a - r_b) / len
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var n0 := (d0 + dir * slope).normalized()
		var n1 := (d1 + dir * slope).normalized()
		var p0 := a + d0 * r_a
		var p1 := a + d1 * r_a
		var q0 := b + d0 * r_b
		var q1 := b + d1 * r_b
		mb.tri(p0, q0, q1, [n0, n0, n1])
		mb.tri(p0, q1, p1, [n0, n1, n1])
		mb.tri(q0, b, q1)
		mb.tri(p0, p1, a)
	return mb.commit()


## Articulated multi-segment leg: hip -> knee -> ankle -> foot claw, merged into one mesh.
static func articulated_leg(hip: Vector3, knee: Vector3, ankle: Vector3, foot: Vector3, thickness := 0.18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(limb(hip, knee, thickness * 1.3, thickness), 0, Transform3D.IDENTITY)
	st.append_from(limb(knee, ankle, thickness, thickness * 0.7), 0, Transform3D.IDENTITY)
	st.append_from(limb(ankle, foot, thickness * 0.7, thickness * 0.15), 0, Transform3D.IDENTITY)
	for j in [knee, ankle]:
		st.append_from(beveled_box(Vector3.ONE * thickness * 2.4, thickness * 0.4), 0, Transform3D(Basis.IDENTITY, j))
	return st.commit()
