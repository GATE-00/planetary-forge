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
	L.append("| Faction | Theme | Logistics | T5 signature |")
	L.append("|---|---|---|---|")
	for f in FactionDatabase.factions():
		var t5 := []
		for u in FactionDatabase.units_for(f.id, 5):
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
	L.append("| Role | Builds |")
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
			L.append("| Unit | Domain | Role | Size | HP | Weapon |")
			L.append("|---|---|---|---|---|---|")
			for u in FactionDatabase.units_for(f.id, t):
				var nm: String = u.name + (" (climbs mountains)" if u.can_climb_mountains else "")
				L.append("| **%s** | %s | %s | %s m | %d | %s |" % [nm, UnitBase.DOMAIN_NAMES[u.domain], u.role, str(u.scale_m), int(u.hp), u.weapon])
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
