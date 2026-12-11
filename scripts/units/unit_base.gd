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

# ---- weapons, sensors and RTS orders -----------------------------------------------------
enum Order { NONE, MOVE, ATTACK, ATTACK_MOVE, PATROL, ASSIST }
const ORDER_NAMES := ["Idle", "Move", "Attack", "Attack-Move", "Patrol", "Assist"]
## Unit stances: AGGRESSIVE chases enemies inside sensor range; DEFENSIVE (default) holds its guard
## anchor and only fires at enemies inside weapon range; HOLD_FIRE never auto-fires (explicit Attack only).
enum Stance { AGGRESSIVE, DEFENSIVE, HOLD_FIRE }
const STANCE_NAMES := ["AGG", "DEF", "HOLD"]
var stance: int = Stance.DEFENSIVE
var guard_anchor: Variant = null
## ASSIST target (construction site / factory / damaged friendly / escorted unit).
var assist_target = null
var in_build_range := false
## Range-ring radii (meters along the surface). 0 = none (no ring drawn).
var attack_range := 0.0
var sensor_range := 0.0
var shield_range := 0.0
var weapon_kind: int = -1                ## Weapons.Kind, -1 = unarmed
var weapon_damage := 0.0
var weapon_cooldown := 1.0
var weapon_splash := 0.0
var weapon_timer := 0.0
var shots_fired := 0
## ProjectileManager that turns shots into animated projectiles (null = instant hit, e.g. headless tests).
var projectiles: Node = null
## World-space velocity (m/s) from the last movement step (used for projectile lead).
var velocity := Vector3.ZERO
var order: int = Order.NONE
var order_point: Variant = null          ## Vector3 destination of MOVE / ATTACK_MOVE / PATROL
var attack_target = null                 ## UnitBase for ATTACK (untyped: may be freed)
var patrol_origin: Variant = null        ## PATROL loops between patrol_origin and order_point
var order_queue: Array = []              ## Shift-queued orders [{order, point, target}]
var engaged = null                       ## enemy currently engaged by ATTACK_MOVE / PATROL
## 0..1 weapon recoil impulse (decays; visuals kick barrels back with it).
var recoil := 0.0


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


## Ground units (land / amphibious, not flying) use roads: 2.5x speed + road-prioritized pathing.
func is_ground_unit() -> bool:
	return (domain == UnitDomain.LAND or domain == UnitDomain.AMPHIBIOUS) and surface_offset() <= 0.01


## 2.5x (RoadNetwork.ROAD_SPEED_MULTIPLIER) on a paved road for every ground unit, else 1.0.
func road_speed_multiplier(at: Variant = null) -> float:
	if planet == null or planet.road_network == null or not is_ground_unit():
		return 1.0
	return planet.road_network.speed_multiplier_at(position if at == null else at)


## Current movement speed (m/s) including terrain and road multipliers.
func effective_move_speed() -> float:
	var t := planet.terrain_speed_multiplier(self, position) if planet != null else 1.0
	return move_speed * t * road_speed_multiplier()


## Road-aware waypoints toward move_target (recomputed when the destination moves > REPATH_DIST).
const REPATH_DIST := 6.0
var road_path: Array[Vector3] = []
var _road_path_dest: Variant = null


func _next_waypoint(target: Vector3) -> Vector3:
	if planet == null or planet.road_network == null or not is_ground_unit() or planet.road_network.node_count() == 0:
		road_path.clear()
		_road_path_dest = null
		return target
	if _road_path_dest == null or planet.great_circle_distance(_road_path_dest, target) > REPATH_DIST:
		road_path = planet.road_network.compute_path(position, target)
		_road_path_dest = target
	while road_path.size() > 1 and planet.great_circle_distance(position, road_path[0]) < 1.0:
		road_path.pop_front()
	if road_path.is_empty():
		return target
	if road_path.size() == 1:
		return target
	return road_path[0]


## Advance toward move_target along the great circle. Returns true while moving.
func step_move(dt: float) -> bool:
	if planet == null or move_target == null:
		velocity = Vector3.ZERO
		_road_path_dest = null
		return false
	var target: Vector3 = move_target
	var old := position
	var step := effective_move_speed() * dt
	var next := SimScheduler.steer_point(position, _next_waypoint(target), step, planet.radius)
	if not planet.can_unit_traverse(self, next):
		blocked = true
		move_target = null
		movement_blocked.emit(self, next.normalized())
		return false
	blocked = false
	position = planet.snap_to_surface(next, surface_offset())
	var delta := position - old
	velocity = delta / maxf(dt, 1e-4)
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
	var w := Weapons.for_role(int(d.unit_role), int(d.get("tier", 1)), int(d.get("faction_id", -1)))
	weapon_kind = w.kind
	attack_range = w.range
	weapon_damage = w.damage
	weapon_cooldown = w.cooldown
	weapon_splash = w.splash
	sensor_range = w.sensor
	shield_range = float(special_rules.get("shield_radius", 0.0))
	if shield_range <= 0.0 and max_shield > 0.0:
		shield_range = maxf(scale_meters * 0.9, 2.0)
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
	if can_attack():
		lines.append("Weapon: %s  %.0f dmg / %.1f s  range %.0f m%s" % [Weapons.kind_name(weapon_kind), weapon_damage,
				weapon_cooldown, attack_range, ("  splash %.0f m" % weapon_splash) if weapon_splash > 0.0 else ""])
	if sensor_range > 0.0 or shield_range > 0.0:
		lines.append("Sensors %.0f m%s" % [sensor_range, ("   Shield radius %.0f m" % shield_range) if shield_range > 0.0 else ""])
	if not is_structure():
		lines.append("Stance: %s" % ["Aggressive", "Defensive", "Hold Fire"][stance])
		lines.append("Order: %s%s" % [ORDER_NAMES[order], ("  (+%d queued)" % order_queue.size()) if not order_queue.is_empty() else ""])
	return lines


# ---- combat + RTS orders ---------------------------------------------------------------

func is_structure() -> bool:
	return false


func can_attack() -> bool:
	return weapon_kind >= 0 and weapon_damage > 0.0 and attack_range > 0.0


## Range used for actually firing (spider bots get a high-ground bonus).
func effective_attack_range() -> float:
	return attack_range


func damage_multiplier() -> float:
	return 1.0


## Engagement radius while attack-moving / patrolling: weapon range, stretched toward sensor range.
func aggro_range() -> float:
	return maxf(effective_attack_range(), minf(sensor_range, effective_attack_range() * 1.6))


## Surface distance to another unit's hull edge.
func distance_to_unit(u: Node) -> float:
	var d: float = planet.great_circle_distance(position, u.position) if planet != null else position.distance_to(u.position)
	return d - u.scale_meters * 0.25


func acquire_enemy(foes: Array, radius: float) -> UnitBase:
	var best: UnitBase = null
	var best_d := radius
	for e in foes:
		if not is_instance_valid(e) or e == self or not e.is_alive() or e.team == team:
			continue
		var d := distance_to_unit(e)
		if d <= best_d:
			best_d = d
			best = e
	return best


## Give an order. `queue` (Shift) appends it after the current one instead of replacing it.
func issue_order(kind: int, point: Variant = null, target = null, queue := false) -> void:
	var o := {"order": kind, "point": point, "target": target}
	if queue and order != Order.NONE:
		order_queue.append(o)
		return
	order_queue.clear()
	_begin_order(o)


func _begin_order(o: Dictionary) -> void:
	_leave_assist()
	order = o.order
	order_point = o.point
	if order_point != null and planet != null:
		order_point = planet.snap_to_surface(order_point)
	attack_target = o.target
	engaged = null
	patrol_origin = null
	blocked = false
	guard_anchor = null
	if order == Order.ASSIST:
		assist_target = o.target
		attack_target = null
	match order:
		Order.MOVE, Order.ATTACK_MOVE:
			move_target = order_point
		Order.PATROL:
			patrol_origin = planet.snap_to_surface(position) if planet != null else position
			move_target = order_point
		_:
			move_target = null


## Stop: halt and clear every queued order.
func stop_orders() -> void:
	_leave_assist()
	guard_anchor = planet.snap_to_surface(position) if planet != null else position
	order_queue.clear()
	order = Order.NONE
	order_point = null
	attack_target = null
	engaged = null
	patrol_origin = null
	move_target = null


func _complete_order() -> void:
	_leave_assist()
	if not order_queue.is_empty():
		_begin_order(order_queue.pop_front())
		return
	order = Order.NONE
	order_point = null
	attack_target = null
	engaged = null
	patrol_origin = null
	guard_anchor = planet.snap_to_surface(position) if planet != null else position


func set_stance(s: int) -> void:
	stance = clampi(s, 0, 2)
	if stance == Stance.HOLD_FIRE and order == Order.NONE:
		engaged = null
		move_target = null


func stance_name() -> String:
	return STANCE_NAMES[stance]


## Stop assisting (constructors unregister from the site / factory).
func _leave_assist() -> void:
	if assist_target != null and is_instance_valid(assist_target) and assist_target is BuildingBase:
		assist_target.builders.erase(self)
	assist_target = null
	in_build_range = false


func is_constructor() -> bool:
	return false


func is_commandable() -> bool:
	return true


## Escort / guard tick for combat units assisting a friendly unit or building.
func _assist_tick(_dt: float, foes: Array) -> UnitBase:
	if not _target_alive(assist_target) or assist_target == self:
		move_target = null
		_complete_order()
		return null
	var t: Node3D = assist_target
	var guard_r: float = (t.footprint_radius if t is BuildingBase else t.scale_meters) + maxf(scale_meters * 1.5, 4.0)
	var enemy: UnitBase = null
	if can_attack() and stance != Stance.HOLD_FIRE:
		enemy = acquire_enemy(foes, aggro_range())
		if enemy != null and planet.great_circle_distance(enemy.position, t.position) > aggro_range() + guard_r:
			enemy = null
	if enemy != null:
		engaged = enemy
		if distance_to_unit(enemy) > effective_attack_range() * 0.9:
			move_target = enemy.position
		else:
			move_target = null
		return enemy
	engaged = null
	move_target = t.position if planet.great_circle_distance(position, t.position) > guard_r else null
	return null


func _arrived(p: Vector3) -> bool:
	return planet == null or planet.great_circle_distance(position, p) < 0.6


func _target_alive(t) -> bool:
	return t != null and is_instance_valid(t) and t.is_alive()


## Per-frame order execution + movement + weapon fire. `foes` = live hostile units/structures.
func order_tick(dt: float, foes: Array) -> void:
	weapon_timer = maxf(0.0, weapon_timer - dt)
	var fire_at: UnitBase = null
	match order:
		Order.ATTACK:
			if not _target_alive(attack_target):
				move_target = null
				_complete_order()
			else:
				var reach := effective_attack_range() if can_attack() else 4.0
				if distance_to_unit(attack_target) > reach * 0.9:
					move_target = attack_target.position
				else:
					move_target = null
					if can_attack():
						fire_at = attack_target
					else:
						_complete_order()
		Order.ATTACK_MOVE, Order.PATROL:
			var enemy: UnitBase = acquire_enemy(foes, aggro_range()) if can_attack() and stance != Stance.HOLD_FIRE else null
			if enemy != null:
				engaged = enemy
				if distance_to_unit(enemy) > effective_attack_range() * 0.9:
					move_target = enemy.position
				else:
					move_target = null
					fire_at = enemy
			else:
				engaged = null
				if order_point != null:
					if _arrived(order_point) or blocked:
						blocked = false
						if order == Order.PATROL and patrol_origin != null:
							var back: Vector3 = patrol_origin
							patrol_origin = order_point
							order_point = back
							move_target = order_point
						else:
							move_target = null
							_complete_order()
					else:
						move_target = order_point
		Order.MOVE:
			if move_target == null:
				_complete_order()
		Order.ASSIST:
			fire_at = _assist_tick(dt, foes)
		Order.NONE:
			fire_at = _idle_stance_tick(foes)
	step_move(dt)
	regen_shield(dt)
	if can_attack():
		if fire_at == null and stance != Stance.HOLD_FIRE:
			fire_at = acquire_enemy(foes, effective_attack_range())   # opportunistic fire on the move / idle
		if fire_at != null:
			aim_at_world(ProjectileManager.aim_point(fire_at))
			if weapon_timer <= 0.0 and distance_to_unit(fire_at) <= effective_attack_range():
				fire_weapon(fire_at)
				weapon_timer = weapon_cooldown


## Idle behaviour per stance. AGGRESSIVE pursues enemies within sensor range (leashed to its guard
## anchor), DEFENSIVE never chases and walks back to its anchor if displaced, HOLD_FIRE does nothing.
func _idle_stance_tick(foes: Array) -> UnitBase:
	if is_structure() or planet == null:
		return null
	if guard_anchor == null:
		guard_anchor = planet.snap_to_surface(position)
	if move_target != null and engaged == null:
		guard_anchor = move_target          # externally steered: guard wherever it is headed
	var anchor: Vector3 = guard_anchor
	match stance:
		Stance.AGGRESSIVE:
			if not can_attack():
				return null
			var e := acquire_enemy(foes, maxf(sensor_range, effective_attack_range()))
			if e != null and planet.great_circle_distance(anchor, e.position) < maxf(sensor_range, effective_attack_range()) * 1.5:
				engaged = e
				move_target = e.position if distance_to_unit(e) > effective_attack_range() * 0.9 else null
				return e
			engaged = null
			if move_target == null and planet.great_circle_distance(position, anchor) > 2.0:
				move_target = anchor
		Stance.DEFENSIVE:
			engaged = null
			var near := acquire_enemy(foes, effective_attack_range()) if can_attack() else null
			if near != null:
				move_target = null
				return near
			if move_target == null and planet.great_circle_distance(position, anchor) > 2.0:
				move_target = anchor
		Stance.HOLD_FIRE:
			engaged = null
	return null


## Legacy helper: shoot the nearest enemy in range without moving (skirmish raiders / tests).
func auto_combat(dt: float, enemies: Array) -> UnitBase:
	weapon_timer = maxf(0.0, weapon_timer - dt)
	var best := acquire_enemy(enemies, effective_attack_range())
	if best != null:
		aim_at_world(best.global_position if best.is_inside_tree() else best.position)
		if weapon_timer <= 0.0:
			weapon_timer = weapon_cooldown
			fire_weapon(best)
	return best


## Fire one shot: an animated projectile when a ProjectileManager is wired, otherwise an instant hit.
func fire_weapon(target: UnitBase) -> void:
	shots_fired += 1
	recoil = 1.0
	var dmg := weapon_damage * damage_multiplier()
	if projectiles != null and is_instance_valid(projectiles):
		projectiles.fire(self, target, weapon_kind, dmg, muzzle_point(), weapon_splash)
	else:
		target.take_damage(dmg)
	_on_weapon_fired(target)


## World-space muzzle position (overridden by turreted units for barrel tips).
func muzzle_point() -> Vector3:
	var base := global_position if is_inside_tree() else position
	return base + base.normalized() * maxf(scale_meters * 0.5, 0.8)


func aim_at_world(_point: Vector3) -> void:
	pass


func _on_weapon_fired(_target: UnitBase) -> void:
	pass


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
