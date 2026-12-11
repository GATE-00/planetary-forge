#!/usr/bin/env bash
# Runs the headless test suite and fails on test failures AND on any script/parse/shader error.
# Usage: GODOT=/path/to/godot tests/run_tests.sh
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1
LOG="$(mktemp)"
"$GODOT" --headless --path . --script res://tests/run_tests.gd 2>&1 | tee "$LOG"
code=${PIPESTATUS[0]}
# Godot 4.3's dummy (headless) renderer prints one harmless "mesh_get_surface_count"
# error per PrimitiveMesh at shutdown; everything else is a real error.
bad=$(grep -E "SCRIPT ERROR|Parse Error|Compile Error|^ERROR|SHADER ERROR" "$LOG" \
	| grep -v -E 'Parameter "m" is null|were leaked at exit|Pages in use exist' || true)
if [ -n "$bad" ]; then
	echo "---- unexpected engine/script errors ----"; echo "$bad"; code=1
fi
exit "$code"
