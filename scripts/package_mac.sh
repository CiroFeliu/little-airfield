#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
APP="build/Little Airfield.app"
ZIP="build/Little-Airfield-macOS.zip"

rm -rf build
mkdir -p build
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release "macOS" "$APP"

if [ -z "${LITTLE_AIRFIELD_SIGN_IDENTITY:-}" ]; then
	ditto -c -k --keepParent "$APP" "$ZIP"
	echo "Built $APP and $ZIP, unsigned"
	exit 0
fi

codesign --force --deep --options runtime --timestamp --sign "$LITTLE_AIRFIELD_SIGN_IDENTITY" "$APP"
codesign --verify --deep --strict "$APP"
ditto -c -k --keepParent "$APP" "$ZIP"

if [ -n "${LITTLE_AIRFIELD_NOTARY_PROFILE:-}" ]; then
	xcrun notarytool submit "$ZIP" --keychain-profile "$LITTLE_AIRFIELD_NOTARY_PROFILE" --wait
	xcrun stapler staple "$APP"
	rm "$ZIP"
	ditto -c -k --keepParent "$APP" "$ZIP"
	spctl --assess --type execute "$APP"
fi

echo "Built $APP and $ZIP"
