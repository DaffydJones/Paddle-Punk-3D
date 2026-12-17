#!/usr/bin/env bash
# Exports the playtest builds (DESIGN.md "Playtest plan") and, with --push,
# uploads them to itch.io with butler.
#
#   scripts/playtest_build.sh            export build/web and build/windows
#   scripts/playtest_build.sh --push     export, then push both to itch.io
#   scripts/playtest_build.sh --push-web export, then push only the web build
#                                        (the public page is web play only)
#
# Needs: Godot's export templates for this Godot version (Editor > Manage
# Export Templates), and for --push: butler (https://itch.io/docs/butler/),
# logged in once with `butler login`, and your itch.io project as
# yourname/paddle-punk, either in ITCH_TARGET or in a .itch_target file at the
# project root (kept out of git).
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
echo "Paddle Punk $VERSION — exporting with $GODOT"

rm -rf build/web build/windows
mkdir -p build/web build/windows
touch build/.gdignore              # keep Godot from importing its own build output
# Release exports: no God Mode (it's debug-build only).
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
"$GODOT" --headless --path . --export-release "Windows Desktop" build/windows/PaddlePunk.exe
ls -la build/web build/windows

if [[ "${1:-}" == "--push" || "${1:-}" == "--push-web" ]]; then
	if [[ -z "${ITCH_TARGET:-}" && -f .itch_target ]]; then
		ITCH_TARGET="$(tr -d '[:space:]' < .itch_target)"
	fi
	: "${ITCH_TARGET:?set ITCH_TARGET or write yourname/your-3d-page into .itch_target}"
	case "${ITCH_TARGET,,}" in      # Paddle Punk 3D: never the 2D game's page
		*/paddle-punk) echo "$ITCH_TARGET is the 2D game's page; Paddle Punk 3D needs its own" >&2; exit 1 ;;
	esac
	butler push build/web "$ITCH_TARGET:html5" --userversion "$VERSION"
	if [[ "$1" == "--push-web" ]]; then
		echo "Pushed $VERSION to $ITCH_TARGET (channel html5 only)."
	else
		butler push build/windows "$ITCH_TARGET:windows" --userversion "$VERSION"
		echo "Pushed $VERSION to $ITCH_TARGET (channels html5, windows)."
	fi
fi
