class_name InfantryBattalion
extends UnitBase
## 24 person-sized soldiers (1.2 m) rendered with ONE MultiMesh and acting as one unit.

const SOLDIER_HEIGHT := 1.2
const SOLDIER_COUNT := 24
const COLUMNS := 6
const SPACING := 0.8

var soldier_offsets: Array[Vector3] = []
var _mm: MultiMesh
var _visor_mm: MultiMesh
var _t := 0.0


func _init() -> void:
	display_name = "Infantry Battalion"
	tier = ScaleTier.INFANTRY_BATTALION
	scale_meters = SOLDIER_HEIGHT
	max_hp = 480.0
	armor = 5.0
	move_speed = 6.0
	weapon_kind = Weapons.Kind.BALLISTIC
	attack_range = 18.0
	weapon_damage = 8.0
	weapon_cooldown = 0.7
	weapon_splash = 0.0
	sensor_range = 40.0
	reset_stats()
	var rows := ceili(float(SOLDIER_COUNT) / COLUMNS)
	for i in SOLDIER_COUNT:
		var c := i % COLUMNS
		var r := i / COLUMNS
		soldier_offsets.append(Vector3((c - (COLUMNS - 1) * 0.5) * SPACING, 0.0, (r - (rows - 1) * 0.5) * SPACING))


func formation_extent() -> float:
	return COLUMNS * SPACING


## Articulated armored trooper silhouette merged into one mesh (drawn 24x by a single MultiMesh):
## legs, pelvis, torso with chest plate, shoulder pads, helmet, backpack and rifle.
static func trooper_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: Array = []   # [mesh, transform]
	var h := SOLDIER_HEIGHT
	for sx in [-1.0, 1.0]:
		parts.append([MeshBuilder.tapered_box(Vector2(0.15, 0.17), Vector2(0.19, 0.2), h * 0.42), Transform3D(Basis.IDENTITY, Vector3(sx * 0.11, h * 0.21, 0))])
		parts.append([MeshBuilder.beveled_box(Vector3(0.17, 0.07, 0.28), 0.02), Transform3D(Basis.IDENTITY, Vector3(sx * 0.11, 0.035, -0.04))])
		# arms
		var arm_b := Basis(Vector3.RIGHT, -0.25)
		parts.append([MeshBuilder.tapered_box(Vector2(0.1, 0.1), Vector2(0.12, 0.12), h * 0.36), Transform3D(arm_b, Vector3(sx * 0.27, h * 0.62, -0.04))])
		parts.append([MeshBuilder.beveled_box(Vector3(0.14, 0.1, 0.18), 0.03), Transform3D(Basis.IDENTITY, Vector3(sx * 0.27, h * 0.8, 0))])  # shoulder pad
	parts.append([MeshBuilder.tapered_box(Vector2(0.34, 0.22), Vector2(0.36, 0.24), h * 0.1), Transform3D(Basis.IDENTITY, Vector3(0, h * 0.46, 0))])   # pelvis
	parts.append([MeshBuilder.tapered_box(Vector2(0.34, 0.22), Vector2(0.44, 0.26), h * 0.3), Transform3D(Basis.IDENTITY, Vector3(0, h * 0.66, 0))])   # torso
	parts.append([MeshBuilder.beveled_box(Vector3(0.3, 0.2, 0.06), 0.02), Transform3D(Basis.IDENTITY, Vector3(0, h * 0.68, -0.14))])                  # chest plate
	parts.append([MeshBuilder.beveled_box(Vector3(0.26, 0.3, 0.14), 0.03), Transform3D(Basis.IDENTITY, Vector3(0, h * 0.66, 0.19))])                   # backpack
	var helmet := SphereMesh.new()
	helmet.radius = 0.13
	helmet.height = 0.27
	parts.append([helmet, Transform3D(Basis.IDENTITY, Vector3(0, h * 0.9, 0))])
	parts.append([MeshBuilder.beveled_box(Vector3(0.22, 0.06, 0.2), 0.02), Transform3D(Basis.IDENTITY, Vector3(0, h * 0.95, -0.02))])                  # helmet crest
	# rifle held across the chest, pointing forward (-Z)
	var rifle_b := Basis(Vector3.RIGHT, PI / 2.0)
	parts.append([MeshBuilder.beveled_box(Vector3(0.06, 0.1, 0.62), 0.015), Transform3D(Basis.IDENTITY, Vector3(0.12, h * 0.6, -0.2))])
	for part in parts:
		st.append_from(part[0], 0, part[1])
	return st.commit()


func _ready() -> void:
	if has_custom_model():
		return
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = trooper_mesh()
	_mm.instance_count = SOLDIER_COUNT
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = make_armor_material(Color("4c5642") if team == 0 else Color("4a3434"), 0.45, 3.0)
	var visor := MultiMesh.new()
	visor.transform_format = MultiMesh.TRANSFORM_3D
	var vm := BoxMesh.new()
	vm.size = Vector3(0.17, 0.045, 0.04)
	visor.mesh = vm
	visor.instance_count = SOLDIER_COUNT
	_visor_mm = visor
	var vmi := MultiMeshInstance3D.new()
	vmi.multimesh = visor
	vmi.material_override = make_material(Palette.CYAN if team == 0 else Palette.AMBER, 2.0)
	visual_root().add_child(vmi)
	visual_root().add_child(mmi)
	_update_soldiers()


func _process(delta: float) -> void:
	if not visible:
		return   # cosmetic bob skipped in Strategic CRT mode
	_t += delta
	_update_soldiers()


func _update_soldiers() -> void:
	if _mm == null:
		return
	for i in SOLDIER_COUNT:
		var o := soldier_offsets[i]
		var bob := 0.06 * sin(_t * 5.0 + i) if move_target != null else 0.0
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, o + Vector3(0, bob, 0)))
		_visor_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, o + Vector3(0, SOLDIER_HEIGHT * 0.9 + bob, -0.125)))


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Soldiers: %d x %.1f m (formation %.0f m wide)" % [SOLDIER_COUNT, SOLDIER_HEIGHT, formation_extent()])
	return l
