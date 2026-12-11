class_name InfantryBattalion
extends UnitBase
## 24 person-sized soldiers (1.8 m) rendered with ONE MultiMesh and acting as one unit.

const SOLDIER_HEIGHT := 1.8
const SOLDIER_COUNT := 24
const COLUMNS := 6
const SPACING := 2.4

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
	reset_stats()
	var rows := ceili(float(SOLDIER_COUNT) / COLUMNS)
	for i in SOLDIER_COUNT:
		var c := i % COLUMNS
		var r := i / COLUMNS
		soldier_offsets.append(Vector3((c - (COLUMNS - 1) * 0.5) * SPACING, 0.0, (r - (rows - 1) * 0.5) * SPACING))


func formation_extent() -> float:
	return COLUMNS * SPACING


func _ready() -> void:
	var body := CapsuleMesh.new()
	body.radius = 0.3
	body.height = SOLDIER_HEIGHT
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = body
	_mm.instance_count = SOLDIER_COUNT
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = make_material(Palette.OLIVE_STEEL)
	var visor := MultiMesh.new()
	visor.transform_format = MultiMesh.TRANSFORM_3D
	var vm := BoxMesh.new()
	vm.size = Vector3(0.36, 0.08, 0.1)
	visor.mesh = vm
	visor.instance_count = SOLDIER_COUNT
	_visor_mm = visor
	var vmi := MultiMeshInstance3D.new()
	vmi.multimesh = visor
	vmi.material_override = make_material(Palette.CYAN if team == 0 else Palette.AMBER, 4.0)
	add_child(vmi)
	add_child(mmi)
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
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, o + Vector3(0, SOLDIER_HEIGHT * 0.5 + bob, 0)))
		_visor_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, o + Vector3(0, SOLDIER_HEIGHT * 0.88 + bob, -0.28)))


func info_lines() -> Array[String]:
	var l := super.info_lines()
	l.append("Soldiers: %d x %.1f m (formation %.0f m wide)" % [SOLDIER_COUNT, SOLDIER_HEIGHT, formation_extent()])
	return l
