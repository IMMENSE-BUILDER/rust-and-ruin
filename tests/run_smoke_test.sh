#!/usr/bin/env bash
# Usage: GODOT=/path/to/godot tests/run_smoke_test.sh
set -uo pipefail

cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

"$godot" --headless --path . --fixed-fps 60 res://tests/smoke_test.tscn 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

# The headless renderer has no real materials and reports leaks on exit; neither happens in a normal run.
errors=$(grep -E "^(SCRIPT )?ERROR:" "$log" | grep -vE 'Parameter "material" is null|still in use at exit' || true)
if [ -n "$errors" ]; then
	echo "Engine errors during the smoke test:"
	echo "$errors" | sort | uniq -c
	exit 1
fi
grep -q "SMOKE TEST PASSED" "$log" || exit 1
exit "$status"
