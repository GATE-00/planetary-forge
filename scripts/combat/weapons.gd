class_name Weapons
extends RefCounted
## Weapon families + data-driven weapon / sensor profiles for every unit role and tier.
## Projectile behaviour per family lives in ProjectileManager.

enum Kind { BALLISTIC, ARTILLERY, MISSILE, BEAM, PLASMA }
const NONE := -1
const R := FactionTypes.UnitRole
const KIND_NAMES := ["Ballistic Cannon", "Artillery Shell", "Homing Missile", "Energy Beam", "Plasma Bolt"]


static func kind_name(k: int) -> String:
	return KIND_NAMES[k] if k >= 0 and k < KIND_NAMES.size() else "Unarmed"


## Weapon + sensor profile for a roster unit:
##   {kind, range, damage, cooldown, splash, sensor}
## Ranges are in meters on the 1828 m planet (attack ranges stay tactical: 14 m .. 180 m).
static func for_role(unit_role: int, tier: int, faction_id := -1) -> Dictionary:
	var t := float(clampi(tier, 1, 5))
	var kind: int = Kind.BALLISTIC
	var rng := 20.0 + t * 6.0
	var dmg := 10.0 + 8.0 * t * t
	var cd := 1.2
	var splash := 0.0
	var sensor := -1.0
	match unit_role:
		R.SCOUT_RECON:
			kind = Kind.PLASMA; rng = 14.0 + 3.0 * t; dmg *= 0.4; cd = 0.6; sensor = 70.0 + 25.0 * t
		R.ANTI_AIR, R.INTERCEPTOR, R.ANTI_SUB:
			kind = Kind.MISSILE; rng = 34.0 + 8.0 * t; dmg *= 0.9; cd = 1.6
		R.ARTILLERY:
			kind = Kind.ARTILLERY; rng = 60.0 + 22.0 * t; dmg *= 1.6; cd = 3.2; splash = 3.0 + 1.2 * t
		R.MOBILE_MISSILE:
			kind = Kind.MISSILE; rng = 50.0 + 16.0 * t; dmg *= 1.4; cd = 2.6; splash = 1.5 + 0.5 * t
		R.MOBILE_SHIELD, R.ENGINEER, R.TRANSPORT, R.LOGISTICS_CARRIER:
			kind = NONE; rng = 0.0; dmg = 0.0; sensor = 30.0 + 8.0 * t
		R.FLAK:
			rng = 26.0 + 6.0 * t; dmg *= 0.5; cd = 0.35; splash = 1.5
		R.STEALTH_EMP:
			kind = Kind.PLASMA; rng = 18.0 + 4.0 * t; dmg *= 0.8; cd = 1.0
		R.SNIPER_RAIL:
			kind = Kind.BEAM; rng = 55.0 + 14.0 * t; dmg *= 2.0; cd = 3.0; sensor = rng * 1.3
		R.GUNSHIP:
			kind = Kind.PLASMA; rng = 24.0 + 5.0 * t; dmg *= 0.6; cd = 0.5
		R.BOMBER:
			kind = Kind.ARTILLERY; rng = 12.0 + 2.0 * t; dmg *= 2.2; cd = 4.0; splash = 4.0 + t
		R.EXPERIMENTAL:
			kind = Kind.BEAM; rng = 70.0 + 15.0 * t; dmg *= 2.5; cd = 1.5; splash = 3.0
	# Faction flavour: Helios fields prism lasers, Ironclad experimentals mount siege guns.
	if faction_id == FactionTypes.FactionId.HELIOS_ASCENDANCY and kind == Kind.BALLISTIC:
		kind = Kind.BEAM
	elif faction_id == FactionTypes.FactionId.IRONCLAD_SYNDICATE and unit_role == R.EXPERIMENTAL:
		kind = Kind.ARTILLERY
		splash = 6.0
	elif faction_id == FactionTypes.FactionId.ZEPHYR_COLLECTIVE and kind == Kind.BALLISTIC and unit_role == R.ASSAULT:
		kind = Kind.PLASMA
	if sensor < 0.0:
		sensor = maxf(rng * 1.6, 30.0)
	return {"kind": kind, "range": rng, "damage": dmg, "cooldown": cd, "splash": splash, "sensor": sensor}
