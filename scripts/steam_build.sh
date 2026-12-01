#!/usr/bin/env bash
# Exports the Steam release builds (see STEAM.md): no "playtest" feature tag,
# so design info is always hidden and God Mode is off.
#
#   scripts/steam_build.sh        export build/steam/windows and build/steam/linux
#
# Needs Godot's export templates for this Godot version and, for
# achievements, the GodotSteam GDExtension in addons/godotsteam (the
# builds run without it, just with no Steam features). Uploading to Steam
# is done with SteamPipe (steamcmd) once the app's depots exist; see STEAM.md.
#
# GODOT can point at the Godot binary; otherwise `godot` on the PATH is used,
# then ~/Godot/Godot_v*_linux.x86_64.
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-$(command -v godot || ls "$HOME"/Godot/Godot_v*_linux.x86_64 2>/dev/null | tail -n 1)}"
if [[ -z "$GODOT" ]]; then
	echo "Godot not found: set GODOT=/path/to/godot" >&2
	exit 1
fi
VERSION="$(grep -oP 'config/version="\K[^"]+' project.godot)"
APP_ID="$(awk -F= '/^\[steam\]/{s=1} s && /^app_id=/{print $2; exit}' project.godot)"
echo "Paddle Punk $VERSION — Steam export with $GODOT"
if [[ "${APP_ID:-0}" == "0" ]]; then
	echo "Note: steam/app_id is 0 in project.godot (fine for builds launched from Steam)."
fi
if [[ ! -d addons/godotsteam ]]; then
	echo "Note: addons/godotsteam is missing, so these builds have no achievements."
fi

rm -rf build/steam
mkdir -p build/steam/windows build/steam/linux
touch build/.gdignore              # keep Godot from importing its own build output
"$GODOT" --headless --path . --export-release "Windows Desktop (Steam)" build/steam/windows/PaddlePunk.exe
"$GODOT" --headless --path . --export-release "Linux (Steam)" build/steam/linux/PaddlePunk.x86_64
ls -la build/steam/windows build/steam/linux
