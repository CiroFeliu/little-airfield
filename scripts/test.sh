#!/bin/sh
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
output=$("$GODOT" --headless --path . -s res://tests/run.gd 2>&1)
status=$?
printf '%s\n' "$output"
if [ "$status" -ne 0 ]; then
	exit 1
fi
if printf '%s\n' "$output" | grep -qE 'SCRIPT ERROR|ERROR:'; then
	echo "Engine errors were printed; counting them as failures."
	exit 1
fi
