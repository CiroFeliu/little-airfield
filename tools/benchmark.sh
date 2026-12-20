#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
AIRFIELD="${1:-demo}"
RUNS="${RUNS:-3}"
SECONDS_PER_RUN="${SECONDS_PER_RUN:-6}"
RESOLUTION="${RESOLUTION:-2560x1440}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
results=""
run=0
while [ "$run" -lt "$RUNS" ]; do
	line=$("$GODOT" --path . --resolution "$RESOLUTION" ${SCREEN:+--screen "$SCREEN"} ${RENDERING_METHOD:+--rendering-method "$RENDERING_METHOD"} -s res://tools/benchmark.gd -- --airfield "$AIRFIELD" --ambience "${AMBIENCE:-on}" --seconds "$SECONDS_PER_RUN" 2>&1 | grep '^airfield=')
	printf '%s load=%s\n' "$line" "$(sysctl -n vm.loadavg | awk '{print $2}')"
	results="$results$line
"
	run=$((run + 1))
done
printf '%s' "$results" | LC_ALL=C sed -E 's/.*cpu=([0-9.]+)%.*/\1/' | LC_ALL=C sort -n | LC_ALL=C awk '{a[NR]=$1} END {print "median cpu=" a[int((NR+1)/2)] "%"}'
