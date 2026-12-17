#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
run() {
	uv run --no-project --python 3.13 --with-requirements tools/iso_art/requirements.txt python "$@"
}
run tools/iso_art/sprites.py
if [ "$#" -gt 0 ]; then
	run tools/iso_art/preview.py "$1"
fi
