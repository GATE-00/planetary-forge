class_name BuildingArt
extends RefCounted
## Procedural heavy sci-fi architecture for every structure (SupCom / Planetary Annihilation style):
## armored plinths, gantries, cranes, furnaces, radar and emitter rings. All hulls use the dark
## gunmetal / obsidian / olive-steel `unit_armor.gdshader` with restrained cyan + amber emissive accents.
## Coordinates are in the building's visual space (BuildingBase.visual_scale = 0.5 shrinks to world).
## Each builder returns a Dictionary of animated parts that the building spins / slides / blinks.

static var _mats := {}


static func mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"concrete": m = UnitBase.make_armor_material(Color("3b4046"), 0.78, 0.7)
		"gunmetal": m = UnitBase.make_armor_material(Palette.GUNMETAL, 0.34, 1.4)
		"obsidian": m = UnitBase.make_armor_material(Palette.OBSIDIAN, 0.4, 1.6)
		"olive": m = UnitBase.make_armor_material(Palette.OLIVE_STEEL, 0.38, 1.2)
		"steel": m = UnitBase.make_armor_material(Palette.STEEL, 0.3, 1.8)
		"hazard": m = UnitBase.make_armor_material(Color("6b5420"), 0.45, 2.2)
		"helios": m = UnitBase.make_armor_material(Color("101319"), 0.28, 1.4, Color("ffcf5a"), 0.6)
		"recess": m = Palette.armor(Color("07090c"), 0.2, 0.8)
		"glass": m = UnitBase.make_material(Color(0.25, 0.75, 0.95), 1.2)
		"tier_off": m = UnitBase.make_material(Color("20262e"))
		"tier_on": m = UnitBase.make_material(Palette.AMBER, 2.2)
		_: m = UnitBase.make_material(Palette.GUNMETAL)
	_mats[key] = m
	return m


static func box(b: UnitBase, size: Vector3, pos: Vector3, key := "gunmetal", parent: Node3D = null, bevel := 0.12) -> MeshInstance3D:
	return b.add_custom(MeshBuilder.beveled_box(size, bevel), pos, mat(key), parent)


static func wedge(b: UnitBase, bottom: Vector2, top: Vector2, h: float, pos: Vector3, key := "gunmetal",
		parent: Node3D = null, top_offset := Vector3.ZERO) -> MeshInstance3D:
	return b.add_custom(MeshBuilder.tapered_box(bottom, top, h, top_offset), pos, mat(key), parent)


static func cyl(b: UnitBase, r_bottom: float, r_top: float, h: float, pos: Vector3, key := "gunmetal",
		parent: Node3D = null, segments := 16) -> MeshInstance3D:
	return b.add_custom(MeshBuilder.tapered_cylinder(r_bottom, r_top, h, segments), pos, mat(key), parent)


static func strut(b: UnitBase, a: Vector3, c: Vector3, r: float, key := "steel", parent: Node3D = null) -> MeshInstance3D:
	return b.add_custom(MeshBuilder.limb(a, c, r, r * 0.85, 6), Vector3.ZERO, mat(key), parent)


static func glow(b: UnitBase, size: Vector3, pos: Vector3, color: Color, energy := 2.0, parent: Node3D = null) -> MeshInstance3D:
	return b.add_box(size, pos, color, parent, energy)


static func pivot(b: UnitBase, pos: Vector3, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent != null else b.visual_root()).add_child(n)
	return n


## Five tier chevrons (lit = current tech tier) mounted on a facade; returns the chevron meshes.
static func tier_chevrons(b: UnitBase, origin: Vector3, spacing := 1.5, facing_z := 1.0) -> Array:
	var out: Array = []
	for i in 5:
		var p := pivot(b, origin + Vector3((i - 2) * spacing, 0, 0))
		var l := box(b, Vector3(0.75, 0.22, 0.16), Vector3(-0.27, 0, 0), "tier_off", p, 0.03)
		l.rotation.z = 0.6
		var r := box(b, Vector3(0.75, 0.22, 0.16), Vector3(0.27, 0, 0), "tier_off", p, 0.03)
		r.rotation.z = -0.6
		p.rotation.y = 0.0 if facing_z > 0.0 else PI
		out.append([l, r])
	return out


static func set_chevrons(chevrons: Array, lit: int) -> void:
	for i in chevrons.size():
		for m in chevrons[i]:
			(m as MeshInstance3D).material_override = mat("tier_on" if i < lit else "tier_off")


# ---- production buildings ------------------------------------------------------------------

static func plinth(b: UnitBase, w: float, d: float, h := 1.2) -> void:
	wedge(b, Vector2(w + 1.4, d + 1.4), Vector2(w, d), h, Vector3(0, h * 0.5, 0), "concrete")
	for sx in [-1.0, 1.0]:
		glow(b, Vector3(0.15, 0.12, d * 0.8), Vector3(sx * (w * 0.5 + 0.35), h * 0.55, 0), Palette.CYAN, 1.2)


static func barracks(b: UnitBase) -> Dictionary:
	plinth(b, 18.0, 15.0)
	var parts := {}
	# central armored block + sloped roof
	box(b, Vector3(16.0, 5.0, 10.0), Vector3(0, 3.7, -1.0), "olive")
	wedge(b, Vector2(16.4, 10.4), Vector2(13.0, 6.5), 2.0, Vector3(0, 7.2, -1.0), "gunmetal")
	# twin reinforced hangar bays (front) with recessed glowing entryways
	for sx in [-1.0, 1.0]:
		var x: float = sx * 4.0
		wedge(b, Vector2(6.6, 6.0), Vector2(5.2, 4.6), 6.0, Vector3(x, 4.2, 4.6), "gunmetal")
		box(b, Vector3(4.2, 3.6, 0.6), Vector3(x, 3.0, 7.55), "recess", null, 0.05)
		glow(b, Vector3(4.0, 0.16, 0.1), Vector3(x, 4.85, 7.9), Palette.CYAN, 2.2)
		glow(b, Vector3(0.14, 3.4, 0.1), Vector3(x - 2.05, 3.0, 7.9), Palette.CYAN, 1.4)
		glow(b, Vector3(0.14, 3.4, 0.1), Vector3(x + 2.05, 3.0, 7.9), Palette.CYAN, 1.4)
		box(b, Vector3(5.6, 0.7, 1.0), Vector3(x, 6.0, 7.6), "obsidian")       # armored lintel
		# side ammo bunkers with hazard trim
		wedge(b, Vector2(3.4, 7.0), Vector2(2.4, 6.0), 2.4, Vector3(sx * 9.6, 2.4, -1.0), "obsidian")
		box(b, Vector3(0.2, 0.35, 6.2), Vector3(sx * 10.9, 2.3, -1.0), "hazard", null, 0.04)
		glow(b, Vector3(0.12, 0.12, 2.0), Vector3(sx * 11.05, 2.9, -1.0), Palette.AMBER, 1.6)
	# comms mast with cross-arms and dish
	cyl(b, 0.35, 0.18, 9.0, Vector3(-5.5, 12.4, -4.0), "steel", null, 8)
	for i in 3:
		box(b, Vector3(2.4 - i * 0.6, 0.12, 0.12), Vector3(-5.5, 10.0 + i * 2.0, -4.0), "steel", null, 0.02)
	var dish := cyl(b, 0.9, 0.2, 0.4, Vector3(-5.5, 13.0, -3.3), "steel", null, 12)
	dish.rotation.x = 1.1
	parts["strobe"] = b.add_sphere(0.35, Vector3(-5.5, 17.1, -4.0), Palette.RED, null, 3.0)
	parts["chevrons"] = tier_chevrons(b, Vector3(0, 6.9, 6.2), 1.4)
	return parts


static func vehicle_factory(b: UnitBase) -> Dictionary:
	plinth(b, 20.0, 16.0)
	var parts := {}
	# sloped armored gantry side walls
	for sx in [-1.0, 1.0]:
		wedge(b, Vector2(3.6, 15.0), Vector2(1.6, 13.0), 8.0, Vector3(sx * 8.2, 5.2, 0), "olive", null, Vector3(-sx * 0.7, 0, 0))
		box(b, Vector3(0.3, 0.3, 13.6), Vector3(sx * 7.2, 9.2, 0), "steel", null, 0.05)        # crane rail
		glow(b, Vector3(0.1, 0.1, 13.0), Vector3(sx * 7.0, 8.95, 0), Palette.CYAN, 1.2)
		for i in 4:
			box(b, Vector3(0.5, 0.9, 0.5), Vector3(sx * 9.9, 2.0, -5.4 + i * 3.6), "hazard", null, 0.05)  # buttresses
	# roof truss frame
	for i in 4:
		box(b, Vector3(15.0, 0.45, 0.45), Vector3(0, 9.6, -6.0 + i * 4.0), "gunmetal", null, 0.06)
	# overhead bridge crane (slides along the rails)
	var crane := pivot(b, Vector3(0, 9.9, 0))
	box(b, Vector3(14.6, 0.8, 1.2), Vector3.ZERO, "hazard", crane, 0.08)
	box(b, Vector3(1.6, 1.0, 1.6), Vector3(0, -0.6, 0), "obsidian", crane)
	strut(b, Vector3(0, -1.0, 0), Vector3(0, -4.0, 0), 0.08, "steel", crane)
	glow(b, Vector3(0.9, 0.15, 0.9), Vector3(0, -4.1, 0), Palette.AMBER, 1.8, crane)
	parts["crane"] = crane
	# glowing assembly pad floor strips
	box(b, Vector3(12.0, 0.2, 13.0), Vector3(0, 1.3, 0), "obsidian", null, 0.05)
	var strips: Array = []
	for i in 6:
		strips.append(glow(b, Vector3(10.5, 0.06, 0.18), Vector3(0, 1.45, -5.0 + i * 2.0), Palette.CYAN, 1.6))
	parts["strips"] = strips
	# heavy rear block + exhaust vents
	box(b, Vector3(18.0, 6.0, 3.0), Vector3(0, 4.2, -8.4), "gunmetal")
	for i in 3:
		var x := -5.0 + i * 5.0
		cyl(b, 1.2, 1.0, 4.0, Vector3(x, 8.6, -8.6), "obsidian", null, 12)
		b.add_cylinder(0.75, 0.75, 0.2, Vector3(x, 10.65, -8.6), Palette.AMBER, null, 1.4)
	parts["chevrons"] = tier_chevrons(b, Vector3(0, 8.0, 7.9), 1.6)
	return parts


static func airfield(b: UnitBase) -> Dictionary:
	var parts := {}
	# hexagonal landing pad
	var pad := CylinderMesh.new()
	pad.top_radius = 9.0
	pad.bottom_radius = 9.8
	pad.height = 1.0
	pad.radial_segments = 6
	pad.rings = 1
	b.add_custom(pad, Vector3(0, 0.5, 0), mat("concrete"))
	var inner := CylinderMesh.new()
	inner.top_radius = 6.4
	inner.bottom_radius = 6.4
	inner.height = 0.1
	inner.radial_segments = 6
	b.add_custom(inner, Vector3(0, 1.03, 0), mat("obsidian"))
	b.add_torus(6.1, 6.35, Vector3(0, 1.1, 0), Palette.CYAN, null, 1.6).scale = Vector3(1, 0.2, 1)
	glow(b, Vector3(4.0, 0.06, 0.5), Vector3(0, 1.12, 0), Palette.AMBER, 1.4)           # H marker
	for sx in [-1.0, 1.0]:
		glow(b, Vector3(0.5, 0.06, 3.6), Vector3(sx * 1.8, 1.12, 0), Palette.AMBER, 1.4)
	# illuminated approach stripes leading in
	var stripes: Array = []
	for i in 6:
		stripes.append(glow(b, Vector3(2.4 - i * 0.2, 0.08, 0.5), Vector3(0, 0.25, 10.5 + i * 1.6), Palette.CYAN, 1.8))
	parts["stripes"] = stripes
	box(b, Vector3(4.0, 0.3, 11.0), Vector3(0, 0.12, 14.0), "obsidian", null, 0.04)
	# control tower spire with rotating radar dish
	cyl(b, 1.6, 0.9, 10.0, Vector3(-9.5, 5.0, -6.0), "gunmetal", null, 8)
	wedge(b, Vector2(3.0, 3.0), Vector2(3.8, 3.8), 1.6, Vector3(-9.5, 10.8, -6.0), "obsidian")
	glow(b, Vector3(3.9, 0.5, 3.9), Vector3(-9.5, 10.9, -6.0), Color(0.3, 0.8, 1.0), 1.0)
	cyl(b, 0.2, 0.1, 3.0, Vector3(-9.5, 13.1, -6.0), "steel", null, 6)
	var radar := pivot(b, Vector3(-9.5, 14.4, -6.0))
	var dish := cyl(b, 1.6, 0.3, 0.35, Vector3(0, 0, 0.3), "steel", radar, 14)
	dish.rotation.x = 1.25
	glow(b, Vector3(0.15, 0.15, 0.9), Vector3(0, 0.2, 0.8), Palette.CYAN, 2.0, radar)
	parts["radar"] = radar
	# fuel silos
	for i in 3:
		var p := Vector3(9.5, 0, -6.5 + i * 3.4)
		cyl(b, 1.3, 1.3, 4.2, p + Vector3(0, 2.1, 0), "olive", null, 12)
		b.add_sphere(1.3, p + Vector3(0, 4.2, 0), Palette.OLIVE_STEEL).scale = Vector3(1, 0.5, 1)
		glow(b, Vector3(0.1, 2.6, 0.1), p + Vector3(1.32, 2.1, 0), Palette.AMBER, 1.2)
	# blast deflectors behind the pad
	for i in 3:
		var d := box(b, Vector3(4.5, 3.4, 0.35), Vector3(-4.8 + i * 4.8, 2.4, -9.6), "gunmetal", null, 0.05)
		d.rotation.x = -0.45
	parts["chevrons"] = tier_chevrons(b, Vector3(0, 1.4, 9.6), 1.4)
	return parts


static func shipyard(b: UnitBase) -> Dictionary:
	var parts := {}
	# floating drydock pontoons either side of a water slipway
	for sx in [-1.0, 1.0]:
		box(b, Vector3(4.2, 2.4, 22.0), Vector3(sx * 6.2, 0.9, 0), "olive", null, 0.3)
		box(b, Vector3(4.4, 0.25, 22.2), Vector3(sx * 6.2, 2.2, 0), "hazard", null, 0.04)
		for i in 5:
			cyl(b, 0.6, 0.6, 2.0, Vector3(sx * 8.5, 0.4, -9.0 + i * 4.5), "obsidian", null, 10)  # floats
	box(b, Vector3(8.0, 0.5, 22.0), Vector3(0, -0.2, 0), "recess", null, 0.05)                 # slipway well
	for i in 6:
		glow(b, Vector3(7.6, 0.05, 0.2), Vector3(0, 0.1, -10 + i * 4.0), Palette.CYAN, 1.2)
	# keel-support trusses along the slipway
	for i in 5:
		var z := -8.0 + i * 4.0
		strut(b, Vector3(-2.2, 0.0, z), Vector3(0, 1.8, z), 0.15)
		strut(b, Vector3(2.2, 0.0, z), Vector3(0, 1.8, z), 0.15)
		box(b, Vector3(1.4, 0.3, 0.8), Vector3(0, 1.9, z), "steel", null, 0.04)
	# twin towering gantry cranes straddling the slipway
	var cranes: Array = []
	for k in 2:
		var g := pivot(b, Vector3(0, 0, -5.0 + k * 10.0))
		for sx in [-1.0, 1.0]:
			wedge(b, Vector2(1.8, 2.4), Vector2(1.0, 1.4), 15.0, Vector3(sx * 6.2, 9.7, 0), "hazard", g)
			strut(b, Vector3(sx * 6.2, 3.0, -1.0), Vector3(sx * 6.2, 14.0, 1.0), 0.12, "steel", g)
			parts["beacon%d%d" % [k, int(sx)]] = b.add_sphere(0.35, Vector3(sx * 6.2, 17.6, 0), Palette.RED, g, 3.0)
		box(b, Vector3(15.0, 1.4, 2.0), Vector3(0, 17.0, 0), "hazard", g, 0.1)
		var trolley := pivot(b, Vector3(0, 16.0, 0), g)
		box(b, Vector3(1.8, 1.2, 2.2), Vector3.ZERO, "obsidian", trolley)
		strut(b, Vector3(0, -0.6, 0), Vector3(0, -6.0, 0), 0.06, "steel", trolley)
		glow(b, Vector3(0.6, 0.15, 0.6), Vector3(0, -6.1, 0), Palette.AMBER, 1.6, trolley)
		cranes.append(trolley)
	parts["trolleys"] = cranes
	parts["beacons"] = [parts["beacon0-1"], parts["beacon01"], parts["beacon1-1"], parts["beacon11"]]
	parts["chevrons"] = tier_chevrons(b, Vector3(-6.2, 2.6, 11.2), 0.8)
	return parts


static func logistics_depot(b: UnitBase) -> Dictionary:
	plinth(b, 18.0, 14.0)
	box(b, Vector3(16.0, 5.0, 9.0), Vector3(0, 3.7, 1.0), "olive")
	wedge(b, Vector2(16.4, 9.4), Vector2(14.0, 7.0), 1.4, Vector3(0, 6.9, 1.0), "gunmetal")
	for i in 4:
		box(b, Vector3(3.4, 3.0, 0.5), Vector3(-6.0 + i * 4.0, 2.7, -3.7), "recess", null, 0.05)   # loading bays
		glow(b, Vector3(3.2, 0.14, 0.1), Vector3(-6.0 + i * 4.0, 4.35, -4.0), Palette.AMBER, 1.6)
	# container stacks
	for i in 3:
		for j in 2:
			box(b, Vector3(2.4, 1.2, 1.1), Vector3(-7.0 + i * 2.6, 1.8 + j * 1.25, 6.4), "hazard" if (i + j) % 2 == 0 else "gunmetal", null, 0.06)
	cyl(b, 0.3, 0.15, 6.0, Vector3(7.0, 10.0, 3.0), "steel", null, 6)
	var parts := {"strobe": b.add_sphere(0.3, Vector3(7.0, 13.1, 3.0), Palette.AMBER, null, 3.0)}
	parts["chevrons"] = tier_chevrons(b, Vector3(0, 6.0, 5.6), 1.4)
	return parts


# ---- economy -------------------------------------------------------------------------------

static func power_generator(b: UnitBase) -> Dictionary:
	var parts := {}
	cyl(b, 5.0, 4.4, 1.2, Vector3(0, 0.6, 0), "concrete", null, 8)                 # base plinth
	cyl(b, 4.2, 3.4, 4.2, Vector3(0, 3.3, 0), "gunmetal", null, 8)                 # armored turbine shroud
	for i in 12:                                                                    # vertical radiator fins
		var a := i * TAU / 12.0
		var f := box(b, Vector3(0.25, 4.6, 1.4), Vector3(cos(a) * 4.3, 3.4, sin(a) * 4.3), "obsidian", null, 0.04)
		f.rotation.y = -a
	for i in 4:                                                                     # power conduit stubs
		var a := i * TAU / 4.0 + PI / 4.0
		var c := cyl(b, 0.45, 0.45, 2.4, Vector3(cos(a) * 5.4, 0.9, sin(a) * 5.4), "steel", null, 8)
		c.rotation = Vector3(0, -a, PI / 2.0)
		glow(b, Vector3(0.12, 0.12, 0.12), Vector3(cos(a) * 6.5, 0.9, sin(a) * 6.5), Palette.CYAN, 2.0)
	cyl(b, 2.6, 2.2, 1.0, Vector3(0, 5.9, 0), "obsidian", null, 12)
	parts["core"] = b.add_sphere(1.6, Vector3(0, 7.8, 0), Palette.AMBER, null, 2.4)   # fusion containment core
	var rings: Array = []
	for i in 2:
		var p := pivot(b, Vector3(0, 7.8, 0))
		b.add_torus(2.3 + i * 0.6, 2.55 + i * 0.6, Vector3.ZERO, Palette.CYAN, p, 1.6)
		p.rotation = Vector3(0.45 if i == 0 else -0.3, 0, 0.25 if i == 0 else -0.5)
		rings.append(p)
	parts["rings"] = rings
	return parts


static func extractor(b: UnitBase, offshore: bool) -> Dictionary:
	var parts := {}
	if offshore:
		cyl(b, 5.6, 5.6, 0.8, Vector3(0, 0.2, 0), "obsidian", null, 8)
		for i in 4:
			var a := i * TAU / 4.0 + PI / 4.0
			cyl(b, 0.7, 0.9, 3.0, Vector3(cos(a) * 4.6, -1.0, sin(a) * 4.6), "gunmetal", null, 10)
	cyl(b, 5.0, 4.4, 2.0, Vector3(0, 1.0, 0), "concrete", null, 8)                 # octagonal pad
	b.add_torus(3.9, 4.3, Vector3(0, 2.05, 0), Palette.AMBER, null, 1.4).scale = Vector3(1, 0.3, 1)
	# containment struts -> derrick crown
	for i in 4:
		var a := i * TAU / 4.0
		strut(b, Vector3(cos(a) * 3.8, 2.0, sin(a) * 3.8), Vector3(cos(a) * 1.0, 11.0, sin(a) * 1.0), 0.22, "hazard")
	box(b, Vector3(3.0, 0.8, 3.0), Vector3(0, 11.2, 0), "gunmetal")
	# reciprocating piston shaft + rotating drill head
	var piston := pivot(b, Vector3(0, 7.0, 0))
	cyl(b, 0.55, 0.55, 7.0, Vector3.ZERO, "steel", piston, 10)
	box(b, Vector3(1.8, 0.9, 1.8), Vector3(0, 3.2, 0), "obsidian", piston)
	parts["piston"] = piston
	var drill := pivot(b, Vector3(0, 2.5, 0))
	cyl(b, 1.6, 0.4, 1.4, Vector3.ZERO, "obsidian", drill, 6)
	for i in 3:
		var a := i * TAU / 3.0
		glow(b, Vector3(0.2, 0.9, 0.2), Vector3(cos(a) * 1.2, 0, sin(a) * 1.2), Palette.AMBER, 1.8, drill)
	parts["drill"] = drill
	# ore hopper with glowing ore
	wedge(b, Vector2(1.4, 1.4), Vector2(3.0, 3.0), 2.4, Vector3(3.6, 4.0, -2.6), "olive")
	glow(b, Vector3(2.6, 0.2, 2.6), Vector3(3.6, 5.15, -2.6), Palette.AMBER, 1.4)
	strut(b, Vector3(3.6, 2.0, -2.6), Vector3(3.6, 2.8, -2.6), 0.4, "gunmetal")
	return parts


static func smelter(b: UnitBase) -> Dictionary:
	var parts := {}
	box(b, Vector3(13.0, 1.2, 10.0), Vector3(0, 0.6, 0), "concrete")
	box(b, Vector3(11.0, 3.0, 8.0), Vector3(0, 2.7, 0), "olive")
	var vents: Array = []
	for sx in [-1.0, 1.0]:                               # twin industrial blast furnaces
		var x: float = sx * 3.0
		cyl(b, 2.4, 1.6, 7.0, Vector3(x, 7.7, 0.5), "gunmetal", null, 14)
		for k in 3:
			b.add_torus(1.75 + 0.25 * (2 - k), 2.05 + 0.25 * (2 - k), Vector3(x, 5.2 + k * 2.2, 0.5), Palette.STEEL).scale = Vector3(1, 0.6, 1)
		vents.append(b.add_cylinder(1.3, 1.3, 0.25, Vector3(x, 11.3, 0.5), Palette.AMBER, null, 2.4))   # molten crucible mouth
		vents.append(glow(b, Vector3(1.6, 0.9, 0.12), Vector3(x, 3.4, 4.06), Palette.AMBER, 2.2))      # tap-hole glow
	parts["vents"] = vents
	# smokestack scrubbers
	for i in 2:
		var p := Vector3(-4.6 + i * 9.2, 0, -3.2)
		cyl(b, 0.8, 0.65, 13.0, p + Vector3(0, 9.0, 0), "obsidian", null, 10)
		for k in 3:
			b.add_torus(0.7, 0.95, p + Vector3(0, 6.0 + k * 3.6, 0), Palette.GUNMETAL)
		glow(b, Vector3(0.25, 0.25, 0.25), p + Vector3(0, 15.6, 0), Palette.RED, 2.4)
	# ore conveyor into the furnaces
	var c := box(b, Vector3(1.2, 0.5, 7.0), Vector3(0, 4.6, 2.5), "steel", null, 0.05)
	c.rotation.x = -0.25
	glow(b, Vector3(11.2, 0.18, 0.2), Vector3(0, 2.0, 4.1), Palette.CYAN, 1.2)
	return parts


static func fabricator(b: UnitBase) -> Dictionary:
	var parts := {}
	box(b, Vector3(13.0, 1.2, 10.0), Vector3(0, 0.6, 0), "concrete")
	var arms: Array = []
	for sx in [-1.0, 1.0]:                               # precision dual-bay assembler
		var x: float = sx * 3.2
		box(b, Vector3(5.6, 4.6, 8.0), Vector3(x, 3.5, 0), "gunmetal")
		box(b, Vector3(4.2, 3.0, 0.5), Vector3(x, 3.0, 4.0), "recess", null, 0.05)
		glow(b, Vector3(4.0, 0.12, 0.1), Vector3(x, 4.6, 4.3), Palette.CYAN, 2.0)               # calibration strips
		glow(b, Vector3(0.1, 2.8, 0.1), Vector3(x - 2.1, 3.0, 4.3), Palette.CYAN, 1.4)
		glow(b, Vector3(0.1, 2.8, 0.1), Vector3(x + 2.1, 3.0, 4.3), Palette.CYAN, 1.4)
		wedge(b, Vector2(5.6, 8.0), Vector2(4.0, 6.0), 1.0, Vector3(x, 6.3, 0), "olive")
		# articulated gantry arm (shoulder pivot -> elbow pivot)
		var shoulder := pivot(b, Vector3(x, 7.0, 1.0))
		cyl(b, 0.6, 0.6, 0.6, Vector3.ZERO, "obsidian", shoulder, 10)
		strut(b, Vector3.ZERO, Vector3(0, 2.6, 1.6), 0.22, "hazard", shoulder)
		var elbow := pivot(b, Vector3(0, 2.6, 1.6), shoulder)
		strut(b, Vector3.ZERO, Vector3(0, -1.2, 2.2), 0.16, "steel", elbow)
		glow(b, Vector3(0.3, 0.3, 0.3), Vector3(0, -1.3, 2.3), Palette.CYAN, 2.4, elbow)
		arms.append([shoulder, elbow])
	parts["arms"] = arms
	cyl(b, 0.5, 0.35, 5.0, Vector3(0, 8.5, -3.5), "steel", null, 8)
	return parts


static func monolith(b: UnitBase) -> Dictionary:
	var parts := {}
	wedge(b, Vector2(13, 13), Vector2(10, 10), 2.0, Vector3(0, 1.0, 0), "obsidian")     # stepped obelisk
	wedge(b, Vector2(9, 9), Vector2(7, 7), 3.0, Vector3(0, 3.5, 0), "helios")
	wedge(b, Vector2(6.5, 6.5), Vector2(2.4, 2.4), 15.0, Vector3(0, 12.5, 0), "helios")
	b.add_torus(4.4, 4.8, Vector3(0, 2.1, 0), Palette.CYAN, null, 1.4).scale = Vector3(1, 0.3, 1)
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		glow(b, Vector3(0.18, 10.0, 0.18), Vector3(cos(a) * 1.85, 12.0, sin(a) * 1.85), Color("ffcf5a"), 1.6)
	var rings: Array = []
	for i in 3:                                          # floating golden / cyan energy rings
		var p := pivot(b, Vector3(0, 9.0 + i * 4.0, 0))
		b.add_torus(3.2 - i * 0.7, 3.45 - i * 0.7, Vector3.ZERO, Color("ffcf5a") if i != 1 else Palette.CYAN, p, 1.8)
		p.rotation.x = 0.25 * (i - 1)
		rings.append(p)
	parts["rings"] = rings
	var crystal := SphereMesh.new()                      # luminous spire crystal (octahedron)
	crystal.radius = 1.0
	crystal.height = 3.2
	crystal.radial_segments = 4
	crystal.rings = 2
	var cp := pivot(b, Vector3(0, 22.2, 0))
	b.add_mesh(crystal, Vector3.ZERO, Color("ffe7a0"), cp, 2.2)
	parts["crystal"] = cp
	return parts


# ---- defense -------------------------------------------------------------------------------

static func turret(b: UnitBase) -> Dictionary:
	var parts := {}
	cyl(b, 3.6, 3.0, 1.0, Vector3(0, 0.5, 0), "concrete", null, 8)                 # octagonal bunker base
	cyl(b, 3.0, 2.5, 2.4, Vector3(0, 2.2, 0), "gunmetal", null, 8)
	for i in 8:
		var a := i * TAU / 8.0 + PI / 8.0
		var p := box(b, Vector3(1.6, 1.8, 0.3), Vector3(cos(a) * 2.95, 2.0, sin(a) * 2.95), "obsidian", null, 0.04)
		p.rotation = Vector3(0.25, -a + PI / 2.0, 0)
	b.add_torus(2.3, 2.6, Vector3(0, 3.45, 0), Palette.CYAN, null, 1.4).scale = Vector3(1, 0.3, 1)
	var head := pivot(b, Vector3(0, 4.3, 0))                                       # rotating turret housing
	wedge(b, Vector2(3.4, 3.8), Vector2(2.6, 2.6), 1.8, Vector3(0, 0.2, 0.3), "olive", head, Vector3(0, 0, 0.3))
	box(b, Vector3(2.4, 1.3, 1.0), Vector3(0, 0.2, -1.6), "obsidian", head)         # mantlet
	glow(b, Vector3(0.9, 0.12, 0.1), Vector3(0.6, 0.85, -1.6), Palette.AMBER, 2.0, head)
	var barrels: Array = []
	for sx in [-1.0, 1.0]:                                                         # twin recoiling barrels
		var bp := pivot(b, Vector3(sx * 0.55, 0.2, -2.0), head)
		var br := cyl(b, 0.22, 0.17, 3.6, Vector3(0, 0, -1.8), "obsidian", bp, 10)
		br.rotation.x = PI / 2.0
		var brake := cyl(b, 0.3, 0.3, 0.5, Vector3(0, 0, -3.6), "steel", bp, 10)
		brake.rotation.x = PI / 2.0
		barrels.append(bp)
	parts["head"] = head
	parts["barrels"] = barrels
	return parts


static func shield_generator(b: UnitBase) -> Dictionary:
	var parts := {}
	cyl(b, 4.2, 3.8, 1.2, Vector3(0, 0.6, 0), "concrete", null, 8)                  # stepped armored pedestal
	cyl(b, 3.4, 3.0, 1.2, Vector3(0, 1.8, 0), "gunmetal", null, 8)
	cyl(b, 2.6, 2.2, 1.2, Vector3(0, 3.0, 0), "obsidian", null, 8)
	for i in 8:
		var a := i * TAU / 8.0
		glow(b, Vector3(0.12, 0.12, 0.8), Vector3(cos(a) * 3.3, 1.9, sin(a) * 3.3), Palette.CYAN, 1.2).rotation.y = -a
	cyl(b, 0.9, 0.5, 6.0, Vector3(0, 6.6, 0), "steel", null, 10)                     # focus pylon
	parts["focus"] = b.add_sphere(0.9, Vector3(0, 10.0, 0), Palette.CYAN, null, 3.0)
	var rings: Array = []
	for i in 2:                                                                     # spinning tilted emitter rings
		var p := pivot(b, Vector3(0, 6.0 + i * 2.2, 0))
		b.add_torus(1.9 - i * 0.4, 2.2 - i * 0.4, Vector3.ZERO, Palette.CYAN, p, 1.8)
		p.rotation = Vector3(0.5 if i == 0 else -0.4, 0, 0)
		rings.append(p)
	parts["rings"] = rings
	return parts


# ---- animation -----------------------------------------------------------------------------

## Drive every animated part a builder returned (cheap: a few transforms per building per frame).
static func animate(b: BuildingBase, parts: Dictionary, t: float, delta: float) -> void:
	var active := b.energy_sat > 0.05
	var spin := delta * (1.0 if active else 0.15)
	if parts.has("crane"):
		parts.crane.position.z = sin(t * 0.35) * 4.5
	if parts.has("trolleys"):
		for i in parts.trolleys.size():
			parts.trolleys[i].position.x = sin(t * 0.3 + i * 1.7) * 4.0
	if parts.has("radar"):
		parts.radar.rotation.y += spin * 1.6
	if parts.has("rings"):
		for i in parts.rings.size():
			parts.rings[i].rotate_object_local(Vector3.UP, spin * (1.4 - 0.5 * i) * (1.0 if i % 2 == 0 else -1.0))
			if b.building_type == BuildingBase.BuildingType.MONOLITH:
				parts.rings[i].position.y = 9.0 + i * 4.0 + sin(t * 1.2 + i * 1.3) * 0.5
	if parts.has("drill"):
		parts.drill.rotation.y += spin * 5.0
	if parts.has("piston"):
		parts.piston.position.y = 7.0 + sin(t * 3.2) * (0.9 if active else 0.1)
	if parts.has("crystal"):
		parts.crystal.rotation.y += delta * 0.8
		parts.crystal.position.y = 22.2 + sin(t * 1.5) * 0.35
	if parts.has("arms"):
		for i in parts.arms.size():
			var a: Array = parts.arms[i]
			a[0].rotation.y = sin(t * 0.9 + i * PI) * 0.7
			a[1].rotation.x = -0.3 + sin(t * 1.7 + i) * 0.35
	if parts.has("vents"):
		for i in parts.vents.size():
			var v: Node3D = parts.vents[i]
			var f := 1.0 + 0.06 * sin(t * 13.0 + i * 2.1) + 0.04 * sin(t * 29.0 + i)
			v.scale = Vector3(f, 1.0, f)
	if parts.has("core"):
		parts.core.scale = Vector3.ONE * (1.0 + 0.05 * sin(t * 4.0))
	if parts.has("focus"):
		parts.focus.scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 5.0))
	if parts.has("strobe"):
		parts.strobe.visible = fmod(t, 1.4) < 0.18
	if parts.has("beacons"):
		for i in parts.beacons.size():
			parts.beacons[i].visible = fmod(t + i * 0.35, 1.2) < 0.25
	if parts.has("barrels"):
		for bp in parts.barrels:
			bp.position.z = -2.0 + 0.7 * b.recoil * b.recoil
