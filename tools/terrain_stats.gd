extends SceneTree
## Dev tool: print terrain / biome coverage for a seed + preset.
##   godot --headless --path . --script res://tools/terrain_stats.gd -- [seed] [preset]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var s := int(args[0]) if args.size() > 0 else 1337
	var presets := [int(args[1])] if args.size() > 1 else [0, 1, 2, 3]
	for p in presets:
		var g := PlanetGenerator.new(s, p)
		var tc := {}
		var bc := {}
		var n := 6000
		var golden := PI * (3.0 - sqrt(5.0))
		var ridge_vals := []
		for i in n:
			var y := 1.0 - (i + 0.5) / n * 2.0
			var r := sqrt(1.0 - y * y)
			var d := Vector3(cos(golden * i) * r, y, sin(golden * i) * r)
			var t := g.terrain_at(d)
			var b := g.biome_at(d)
			tc[t] = tc.get(t, 0) + 1
			bc[b] = bc.get(b, 0) + 1
			ridge_vals.append(g._ridge.get_noise_3dv(d) * 0.5 + 0.5)
		ridge_vals.sort()
		print("seed %d preset %s" % [s, PlanetGenerator.PRESET_NAMES[p]])
		for k in tc:
			print("  T %-12s %5.1f%%" % [PlanetGenerator.TERRAIN_NAMES[k], 100.0 * tc[k] / n])
		for k in bc:
			print("  B %-16s %5.1f%%" % [PlanetGenerator.BIOME_NAMES[k], 100.0 * bc[k] / n])
		print("  ridge p50 %.2f p80 %.2f p90 %.2f p95 %.2f" % [ridge_vals[n / 2], ridge_vals[n * 8 / 10], ridge_vals[n * 9 / 10], ridge_vals[n * 95 / 100]])
	quit()
