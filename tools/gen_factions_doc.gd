extends SceneTree
## Regenerates docs/FACTIONS.md from FactionDatabase (single source of truth).
##   godot --headless --path . --script res://tools/gen_factions_doc.gd

const ROLE := ["Economy", "Logistics", "Production", "Defense", "Superweapon"]


func _init() -> void:
	var L := PackedStringArray()
	L.append("# Planetary Forge - Factions")
	L.append("")
	L.append("> Generated from `scripts/factions/faction_database.gd` by `tools/gen_factions_doc.gd` - edit the database, then regenerate.")
	L.append("")
	L.append("Four factions with distinct themes. **Every faction fields Land, Air and Sea units in every tier (T1-T5)** and owns a")
	L.append("Barracks, Vehicle Factory, Airfield and Shipyard. Each faction moves metal with its **own logistics system**")
	L.append("(`FactionTypes.LogisticsMode`) - there are no conveyor belts. See [ECONOMY.md](ECONOMY.md) for the metal pipeline.")
	L.append("")
	L.append("## Cumulative in-place factory upgrades")
	L.append("")
	L.append("Every production building (`FactoryBuilding`: Barracks, Vehicle Factory, Airfield, Shipyard, Logistics Depot) starts at")
	L.append("`tech_tier = 1` and upgrades **in place** up to Tier 5 (`upgrade_to_tier()` / timed `start_upgrade()`, paying metal, alloy and")
	L.append("energy). A building at Tier N builds **every unit of tiers 1..N** for its faction and role; units above its tier are")
	L.append("rejected by `queue_unit()`. Each (faction, building, tier) offers **5-8 purpose-built units**.")
	L.append("")
	L.append("| Target tier | Refined metal | Alloy | Energy (total) | Time |")
	L.append("|---|---|---|---|---|")
	for t in range(2, 6):
		var c: Dictionary = FactoryBuilding.UPGRADE_COSTS[t]
		L.append("| T%d | %d | %d | %d | %d s |" % [t, c.metal, c.alloy, c.energy, c.time])
	L.append("")
	_asymmetry_tables(L)
	L.append("| Faction | Theme | Logistics | T5 signature |")
	L.append("|---|---|---|---|")
	for f in FactionDatabase.factions():
		var t5 := []
		for u in FactionDatabase.units_with_role(f.id, FactionTypes.UnitRole.EXPERIMENTAL, 5):
			t5.append(u.name)
		L.append("| **%s** | %s | %s | %s |" % [f.name, f.tagline, FactionTypes.LOGISTICS_NAMES[f.logistics_mode], ", ".join(t5)])
	L.append("")
	L.append("## Tiers")
	L.append("")
	for t in range(1, 6):
		L.append("- **%s**" % FactionTypes.TIER_LABELS[t])
	L.append("")
	L.append("## Unit domains & traversal")
	L.append("")
	L.append("| Domain | Plains / Forest / Hills | Mountains | Shallow / Deep sea |")
	L.append("|---|---|---|---|")
	L.append("| LAND | yes | only `can_climb_mountains` (Zephyr spider walkers) | no |")
	L.append("| AIR | yes | yes | yes |")
	L.append("| SEA | no | no | yes |")
	L.append("| AMPHIBIOUS | yes | no | yes |")
	L.append("")
	L.append("## Production roles (`FactoryBuilding.FactoryRole`)")
	L.append("")
	L.append("Each role builds its own unit class; the exact rosters per faction and tier are listed below (the short ids are the")
	L.append("generic prototype classes spawned for each role).")
	L.append("")
	L.append("| Role | Unit class |")
	L.append("|---|---|")
	for r in FactoryBuilding.ROLE_NAMES.size():
		L.append("| %s | %s |" % [FactoryBuilding.ROLE_NAMES[r], ", ".join(FactoryBuilding.ROLE_UNITS[r])])
	L.append("")
	for f in FactionDatabase.factions():
		L.append("---")
		L.append("")
		L.append("## %s - *%s*" % [f.name, f.tagline])
		L.append("")
		L.append(f.theme)
		L.append("")
		L.append("**Logistics:** %s" % FactionTypes.LOGISTICS_NAMES[f.logistics_mode])
		L.append("")
		L.append("**Faction mechanics**")
		L.append("")
		for m in f.mechanics:
			L.append("- " + m)
		L.append("")
		for t in range(1, 6):
			L.append("### " + FactionTypes.TIER_LABELS[t])
			L.append("")
			for r in FactionTypes.FACTORY_NAMES.size():
				var us := FactionDatabase.roster(f.id, r, t)
				if us.is_empty():
					continue
				L.append("**%s - T%d (%d units)**" % [FactionTypes.FACTORY_NAMES[r], t, us.size()])
				L.append("")
				L.append("| Unit | Domain | Role | Size | HP | Cost (metal / alloy) | Notes |")
				L.append("|---|---|---|---|---|---|---|")
				for u in us:
					var notes: String = u.summary.split(" - ", true, 1)[-1]
					var tags := FactionTypes.special_tags(u)
					L.append("| **%s** | %s | %s | %s m | %d | %d / %d | %s %s |" % [u.name, UnitBase.DOMAIN_NAMES[u.domain], u.role, str(u.scale_m),
							int(u.hp), int(u.cost_metal), int(u.cost_alloy), notes, tags.replace("[", "`[").replace("]", "]`")])
				L.append("")
			L.append("| Building | Category | Factory role | Notes |")
			L.append("|---|---|---|---|")
			for b in FactionDatabase.buildings_for(f.id, t):
				var fr: String = FactoryBuilding.ROLE_NAMES[b.factory_role] if b.factory_role >= 0 else "-"
				L.append("| **%s** | %s | %s | %s |" % [b.name, ROLE[b.role], fr, b.description])
			L.append("")
	var fa := FileAccess.open("res://docs/FACTIONS.md", FileAccess.WRITE)
	fa.store_string("\n".join(L) + "\n")
	fa.close()
	print("wrote docs/FACTIONS.md (%d lines)" % L.size())
	quit()


## Asymmetry comparison: mobile shields, mountain climbing, logistics and unit counts per building / tier.
func _asymmetry_tables(L: PackedStringArray) -> void:
	L.append("## Asymmetry at a glance")
	L.append("")
	L.append("| | " + " | ".join(FactionTypes.FACTION_NAMES.map(func(n): return "**%s**" % n)) + " |")
	L.append("|---|---|---|---|---|")
	var rows := {"Logistics": [], "Mobile shield tiers": [], "Strongest mobile shield (strength / recharge s)": [],
			"Mountain climbing": [], "Combat units": [], "Roles used": [], "Doctrine": []}
	var doctrine := ["Balanced combined arms; moderate shields from T2; AA, missiles, artillery, amphibious/naval versatility",
			"Early, multi-tier, best-in-class mobile shields; laser AA, prism artillery, beams; no ballistic flak",
			"Air supremacy; rich early Airfield; ridge artillery / AA spiders; light flicker shields from T3 + airborne projectors",
			"Mobile shields ONLY at T3 and T5 (T5 shield works only while stationary); heavy flak, siege artillery, swarm automatons"]
	for f in FactionDatabase.factions():
		rows["Logistics"].append(FactionTypes.LOGISTICS_NAMES[f.logistics_mode])
		var tiers: Array[String] = []
		var best: Dictionary = {}
		for t in range(1, 6):
			var ms := FactionDatabase.units_with_role(f.id, FactionTypes.UnitRole.MOBILE_SHIELD, t)
			if ms.is_empty():
				continue
			var stat := ms.any(func(x): return x.special_rules.get("shield_stationary_only", false))
			tiers.append("T%d x%d%s" % [t, ms.size(), " (stationary only)" if stat else ""])
			for x in ms:
				if best.is_empty() or x.special_rules.shield_strength > best.special_rules.shield_strength:
					best = x
		rows["Mobile shield tiers"].append(", ".join(tiers) if not tiers.is_empty() else "none")
		rows["Strongest mobile shield (strength / recharge s)"].append("%s: %d / %d" % [best.name, int(best.special_rules.shield_strength), int(best.special_rules.shield_recharge)] if not best.is_empty() else "-")
		var climb: int = f.units.filter(func(x): return x.can_climb_mountains).size()
		rows["Mountain climbing"].append("every land unit (%d)" % climb if climb > 0 else "none")
		var combat: int = f.units.filter(func(x): return x.factory_role < 4).size()
		rows["Combat units"].append(str(combat))
		var roles := {}
		for x in f.units:
			roles[x.unit_role] = true
		rows["Roles used"].append("%d / %d" % [roles.size(), FactionTypes.ROLE_LABELS.size()])
		rows["Doctrine"].append(doctrine[f.id])
	for k in rows:
		L.append("| %s | %s |" % [k, " | ".join(rows[k])])
	L.append("")
	L.append("### Units per production building and tier")
	L.append("")
	for f in FactionDatabase.factions():
		L.append("**%s**" % f.name)
		L.append("")
		L.append("| Building | T1 | T2 | T3 | T4 | T5 | Total |")
		L.append("|---|---|---|---|---|---|---|")
		for r in FactionTypes.FACTORY_NAMES.size():
			var cells: Array[String] = []
			var tot := 0
			for t in range(1, 6):
				var n := FactionDatabase.roster(f.id, r, t).size()
				tot += n
				cells.append(str(n))
			if tot > 0:
				L.append("| %s | %s | %d |" % [FactionTypes.FACTORY_NAMES[r], " | ".join(cells), tot])
		L.append("")
	L.append("### Role availability by tier (units across all production buildings)")
	L.append("")
	L.append("Each cell lists how many units of that role the faction fields at that tier (`.` = none), showing which roles unlock when.")
	L.append("")
	for f in FactionDatabase.factions():
		L.append("**%s**" % f.name)
		L.append("")
		L.append("| Role | T1 | T2 | T3 | T4 | T5 |")
		L.append("|---|---|---|---|---|---|")
		for ri in FactionTypes.ROLE_LABELS.size():
			var cells: Array[String] = []
			var any := false
			for t in range(1, 6):
				var n := FactionDatabase.units_with_role(f.id, ri, t).size()
				any = any or n > 0
				cells.append(str(n) if n > 0 else ".")
			if any:
				L.append("| %s | %s |" % [FactionTypes.ROLE_LABELS[ri], " | ".join(cells)])
		L.append("")
