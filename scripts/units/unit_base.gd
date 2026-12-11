class_name UnitBase
extends Node3D
## Root of the unit hierarchy. Everything that lives on the planet surface (infantry
## battalions, vehicles, structures, experimentals) shares HP/armor/shield, spherical
## movement and radial-up orientation.

signal died(unit: UnitBase)
signal damaged(unit: UnitBase, amount: float)
## Emitted when a move order runs into terrain this unit's domain cannot cross.
signal movement_blocked(unit: UnitBase, dir: Vector3)

enum ScaleTier { INFANTRY_BATTALION, VEHICLE, STRUCTURE, EXPERIMENTAL }
const TIER_NAMES := ["Infantry Battalion", "Vehicle", "Structure", "Experimental"]
## Movement domain (see Planet.can_unit_traverse):
##   LAND       plains / forest / hills (mountains only with can_climb_mountains)
##   AIR        everything, at cruise altitude
##   SEA        shallow + deep sea only
##   AMPHIBIOUS land (not mountains) + shallow + deep sea
enum UnitDomain { LAND, AIR, SEA, AMPHIBIOUS }
const DOMAIN_NAMES := ["Land", "Air", "Sea", "Amphibious"]

var display_name := "Unit"
var tier: ScaleTier = ScaleTier.VEHICLE
## Characteristic size (height or length) in meters.
var scale_meters := 1.0
var team := 0
var max_hp := 100.0
var hp := 100.0
var armor := 0.0                 ## damage multiplier = 100 / (100 + armor)
var max_shield := 0.0
var shield := 0.0
var shield_recharge := 0.0       ## per second
var move_speed := 8.0
var move_target: Variant = null  ## Vector3 on planet surface, or null
var heading := 0.0
var domain: int = UnitDomain.LAND
## Only Zephyr Collective spider bots: LAND units that may cross impassable MOUNTAINS.
var can_climb_mountains := false
## Height above the terrain / sea surface (AIR units cruise; ground and sea units sit at 0).
var cruise_altitude := 0.0
var faction_id: int = FactionTypes.FactionId.TERRAN_VANGUARD
## FactionDatabase unit id this unit was built from ("" for legacy prototype units) and its data-driven rules.
var unit_def_id := ""
var unit_role: int = -1
var special_rules: Dictionary = {}
## Mobile shield generators that only project while standing still (Ironclad T5 Siege Bastion).
var shield_stationary_only := false
var blocked := false
var planet: Planet
## Optional hook: Callable(unit, amount) -> remaining damage (set by ResourceManager for shield domes).
var damage_filter: Callable = Callable()
## Visual-only scale of the procedural mesh subtree (world-size tuning). Gameplay sizes live in scale_meters.
var visual_scale := 1.0
## Optional slot for authored art: assign a Blender `.glb` (PackedScene) to replace the procedural visuals.
@export var custom_model_scene: PackedScene
var _visual_root: Node3D


## All procedural visuals are parented here so a unit's meshes can be resized without touching its transform.
func visual_root() -> Node3D:
	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "Visual"
		_visual_root.scale = Vector3.ONE * visual_scale
		add_child(_visual_root)
		if custom_model_scene != null:
			_visual_root.add_child(custom_model_scene.instantiate())
	return _visual_root


func has_custom_model() -> bool:
	return custom_model_scene != null


func _enter_tree() -> void:
	add_to_group("units")


func reset_stats() -> void:
	hp = max_hp
	shield = max_shield


func surface_offset() -> float:
	return cruise_altitude if domain == UnitDomain.AIR else 0.0


func place_on_planet(p: Planet, pos: Vector3) -> void:
	planet = p
	position = p.snap_to_surface(pos, surface_offset())
	orient_up()


func faction_name() -> String:
	return FactionTypes.faction_name(faction_id)


func domain_name() -> String:
	return DOMAIN_NAMES[domain]


func orient_up() -> void:
	if planet == null:
		return
	transform.basis = planet.get_surface_basis(position) * Basis(Vector3.UP, heading)


## Strategic CRT mode: hide the whole 3D visual subtree (simulation keeps running).
func set_strategic(on: bool) -> void:
	visible = not on


func is_alive() -> bool:
	return hp > 0.0


## Advance toward move_target along the great circle. Returns true while moving.
func step_move(dt: float) -> bool:
	if planet == null or move_target == null:
		return false
	var target: Vector3 = move_target
	var old := position
	var step := move_speed * planet.terrain_speed_multiplier(self, position) * dt
	var next := SimScheduler.steer_point(position, target, step, planet.radius)
	if not planet.can_unit_traverse(self, next):
		blocked = true
		move_target = null
		movement_blocked.emit(self, next.normalized())
		return false
	blocked = false
	position = planet.snap_to_surface(next, surface_offset())
	var delta := position - old
	if delta.length_squared() > 1e-8:
		var local := planet.get_surface_basis(position).inverse() * delta
		heading = atan2(-local.x, -local.z)
	orient_up()
	if planet.great_circle_distance(position, target) < 0.05:
		move_target = null
		return false
	return true


func take_damage(amount: float, bypass_shield := false) -> float:
	if not is_alive() or amount <= 0.0:
		return 0.0
	if not bypass_shield and damage_filter.is_valid():
		amount = damage_filter.call(self, amount)
		if amount <= 0.0:
			return 0.0
	if not bypass_shield and shield > 0.0 and is_shield_active(is_moving()):
		var absorbed := minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
	var dealt := amount * 100.0 / (100.0 + armor)
	hp = maxf(0.0, hp - dealt)
	damaged.emit(self, dealt)
	if hp <= 0.0:
		died.emit(self)
	return dealt


func regen_shield(dt: float) -> void:
	if max_shield > 0.0 and is_alive() and is_shield_active(is_moving()):
		shield = minf(max_shield, shield + shield_recharge * dt)


func is_moving() -> bool:
	return move_target != null


## Shields are normally always online; `shield_stationary_only` units (Ironclad Siege Bastion) project
## their shield only while NOT moving.
func is_shield_active(moving: bool) -> bool:
	if max_shield <= 0.0:
		return false
	return not (shield_stationary_only and moving)


## Configure this unit from a FactionDatabase unit definition (stats, shield rules, mountain climbing).
func apply_unit_def(d: Dictionary) -> void:
	unit_def_id = d.id
	display_name = d.name
	unit_role = d.unit_role
	special_rules = d.special_rules
	domain = d.domain
	scale_meters = d.scale_m
	max_hp = d.hp
	armor = d.armor
	move_speed = d.speed
	can_climb_mountains = d.can_climb_mountains
	shield_stationary_only = bool(special_rules.get("shield_stationary_only", false))
	max_shield = float(special_rules.get("shield_strength", special_rules.get("personal_shield", 0.0)))
	shield_recharge = float(special_rules.get("shield_recharge", max_shield * 0.02))
	reset_stats()


func tier_name() -> String:
	return TIER_NAMES[tier]


## Lines for the HUD inspector.
func info_lines() -> Array[String]:
	var lines: Array[String] = []
	lines.append("%s  [%s]" % [display_name, tier_name()])
	lines.append("Scale: %.1f m" % scale_meters)
	lines.append("HP: %d / %d   Armor: %d" % [roundi(hp), roundi(max_hp), roundi(armor)])
	lines.append("Faction: %s   Domain: %s%s" % [faction_name(), domain_name(),
			"  (mountain climber)" if can_climb_mountains else ""])
	if max_shield > 0.0:
		lines.append("Shield: %d / %d%s" % [roundi(shield), roundi(max_shield),
				"  (stationary only)" if shield_stationary_only else ""])
	return lines


# ---- procedural visual helpers -------------------------------------------------

const SHIELD_SHADER := preload("res://shaders/fresnel_shield.gdshader")
const ARMOR_SHADER := preload("res://shaders/unit_armor.gdshader")
const THRUSTER_SHADER := preload("res://shaders/thruster_plume.gdshader")


## Procedural sci-fi armor PBR shader material (panel seams, rim sheen, optional glowing accents).
static func make_armor_material(color: Color, roughness := 0.34, panel_scale := 1.6,
		accent := Color(0, 0, 0), accent_energy := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ARMOR_SHADER
	m.set_shader_parameter("armor_color", color)
	m.set_shader_parameter("roughness_value", roughness)
	m.set_shader_parameter("panel_scale", panel_scale)
	m.set_shader_parameter("accent_color", accent)
	m.set_shader_parameter("accent_energy", accent_energy)
	return m


static func make_thruster_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = THRUSTER_SHADER
	return m


## Add an arbitrary mesh with a material.
func add_custom(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else visual_root()).add_child(mi)
	return mi


func armor_box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null, bevel := 0.08) -> MeshInstance3D:
	return add_custom(MeshBuilder.beveled_box(size, bevel), pos, mat, parent)


## Dark metallic PBR armor by default; `emissive > 0` gives a crisp glowing core instead.
static func make_material(color: Color, emissive := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = Palette.glow(color, emissive) if emissive > 0.0 else Palette.armor(color)
	if alpha < 1.0:
		m.albedo_color.a = alpha
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Translucent energy dome with a Fresnel rim (see shaders/fresnel_shield.gdshader).
static func make_shield_material(color: Color = Palette.CYAN, strength := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHIELD_SHADER
	m.set_shader_parameter("shield_color", color)
	m.set_shader_parameter("strength", strength)
	return m


func add_mesh(mesh: Mesh, pos: Vector3, color: Color, parent: Node3D = null,
		emissive := 0.0, alpha := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = make_material(color, emissive, alpha)
	mi.position = pos
	(parent if parent != null else visual_root()).add_child(mi)
	return mi


func add_box(size: Vector3, pos: Vector3, color: Color, parent: Node3D = null, emissive := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add_mesh(m, pos, color, parent, emissive)


func add_cylinder(r_top: float, r_bottom: float, h: float, pos: Vector3, color: Color,
		parent: Node3D = null, emissive := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	m.radial_segments = 16
	m.rings = 1
	return add_mesh(m, pos, color, parent, emissive)


func add_sphere(r: float, pos: Vector3, color: Color, parent: Node3D = null, emissive := 0.0, alpha := 1.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	return add_mesh(m, pos, color, parent, emissive, alpha)


func add_torus(inner: float, outer: float, pos: Vector3, color: Color, parent: Node3D = null, emissive := 0.0) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 8
	return add_mesh(m, pos, color, parent, emissive)


## Cylinder strut between two local points (legs, cannons, conduits).
func add_strut(a: Vector3, b: Vector3, radius: float, color: Color, parent: Node3D = null, emissive := 0.0) -> MeshInstance3D:
	var d := b - a
	var mi := add_cylinder(radius, radius, d.length(), (a + b) * 0.5, color, parent, emissive)
	mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	return mi


func add_shield_dome(radius: float, pos: Vector3, color: Color = Palette.CYAN) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 48
	m.rings = 24
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = make_shield_material(color)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root().add_child(mi)
	return mi
