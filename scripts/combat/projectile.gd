class_name Projectile
extends Node3D
## One pooled projectile (shell, artillery round, homing missile or plasma bolt). Physics is stepped by
## ProjectileManager; this node only carries state + its glowing visual (core, tracer streak, exhaust).

const K := Weapons.Kind

var kind: int = K.BALLISTIC
var velocity := Vector3.ZERO
var target = null                    ## UnitBase (untyped: it may be freed mid-flight)
var target_point := Vector3.ZERO     ## last known aim point (missiles keep flying here if the target dies)
var damage := 0.0
var splash := 0.0
var team := 0
var source = null
var age := 0.0
var life := 4.0
var speed := 0.0
var max_speed := 0.0
var accel := 0.0
var boost_time := 0.0
var turn_rate := 0.0
var gravity_scale := 1.0
var alive := false
var launch_pos := Vector3.ZERO
var core: MeshInstance3D
var streak: MeshInstance3D
var plume: MeshInstance3D


## Build the visual once per pooled instance (kept for reuse across shots of the same kind).
func build_visual(k: int, color: Color, core_r: float, streak_len: float) -> void:
	kind = k
	var cm := SphereMesh.new()
	cm.radius = core_r
	cm.height = core_r * 2.0
	cm.radial_segments = 10
	cm.rings = 6
	core = MeshInstance3D.new()
	core.mesh = cm
	core.material_override = Palette.glow(color, 4.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)
	# Tracer streak trails behind the core (+Z is "behind" because the node looks down -Z).
	var sm := CylinderMesh.new()
	sm.top_radius = core_r * 0.75
	sm.bottom_radius = core_r * 0.08
	sm.height = streak_len
	sm.radial_segments = 8
	sm.rings = 1
	streak = MeshInstance3D.new()
	streak.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.albedo_color = Color(color, 0.75)
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material_override = smat
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak.rotation.x = -PI / 2.0       # cylinder +Y -> +Z (behind)
	streak.position = Vector3(0, 0, streak_len * 0.5)
	add_child(streak)
	if k == K.MISSILE:
		var body := CylinderMesh.new()
		body.top_radius = core_r * 0.55
		body.bottom_radius = core_r * 0.7
		body.height = core_r * 6.0
		body.radial_segments = 8
		var b := MeshInstance3D.new()
		b.mesh = body
		b.material_override = Palette.armor(Palette.STEEL)
		b.rotation.x = -PI / 2.0
		b.position = Vector3(0, 0, -core_r * 1.5)
		add_child(b)
		var pm := CylinderMesh.new()
		pm.top_radius = core_r * 0.6
		pm.bottom_radius = 0.0
		pm.height = streak_len * 0.8
		pm.radial_segments = 8
		plume = MeshInstance3D.new()
		plume.mesh = pm
		plume.material_override = UnitBase.make_thruster_material()
		plume.rotation.x = -PI / 2.0
		plume.position = Vector3(0, 0, core_r * 1.5 + streak_len * 0.4)
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plume)


func is_target_valid() -> bool:
	return target != null and is_instance_valid(target) and target.is_alive()


## Align -Z with the velocity (tracer streak and missile body follow the flight path).
func orient() -> void:
	var v := velocity
	if v.length_squared() < 1e-6:
		return
	var d := v.normalized()
	var up := position.normalized()
	if absf(d.dot(up)) > 0.995:
		up = Vector3.RIGHT if absf(d.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	transform.basis = Basis.looking_at(d, up)
	if plume != null:
		plume.scale = Vector3.ONE * (1.4 if age < boost_time else 1.0) * (0.85 + 0.15 * sin(age * 60.0))
