#!/usr/bin/env bash
# Runs a Godot command, shows its output, and fails if Godot exits with an error or prints a
# script error. A test that can't compile or call a script reports nothing on its own, so a
# script error must fail the run even when every check that did run passed.
#   tests/run_checked.sh <godot> <arguments...>
set -uo pipefail
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
"$@" 2>&1 | tee "$log"
code=${PIPESTATUS[0]}
if grep -q "SCRIPT ERROR" "$log"; then
	echo "run_checked: Godot printed script errors (above), so this run fails." >&2
	[[ $code == 0 ]] && code=1
fi
exit "$code"
