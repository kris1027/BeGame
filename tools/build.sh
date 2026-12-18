#!/usr/bin/env bash
# Runs the checks, then makes the macOS and Windows release builds in build/.
#   tools/build.sh
# Set GODOT_BIN to use a Godot 4.8 binary other than the `godot` command.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

"$ROOT/tools/check.sh"
require_godot_48 >/dev/null   # sets GODOT_VERSION here too

step "Open the game in a window for 300 frames"
"$GODOT" --path . --quit-after 300 >"$LOG_DIR/run_window.log" 2>&1 \
  || fail "Windowed run exited with an error. Log: $LOG_DIR/run_window.log"
scan_log "$LOG_DIR/run_window.log" "Windowed run"

step "Export templates match the editor"
# "4.8.stable.official.abc" -> "4.8.stable", "4.8.1.stable.official.abc" -> "4.8.1.stable"
TEMPLATE_VERSION="$(echo "$GODOT_VERSION" | sed -E 's/^([0-9.]+\.stable).*/\1/')"
TEMPLATE_DIR="$HOME/Library/Application Support/Godot/export_templates/$TEMPLATE_VERSION"
if [[ ! -f "$TEMPLATE_DIR/version.txt" || "$(cat "$TEMPLATE_DIR/version.txt")" != "$TEMPLATE_VERSION" \
      || ! -f "$TEMPLATE_DIR/macos.zip" || ! -f "$TEMPLATE_DIR/windows_release_x86_64.exe" ]]; then
  fail "Export templates for $TEMPLATE_VERSION are missing.
Install them one of two ways:
  * In the Godot editor: Editor > Manage Export Templates > Download and Install.
  * Or download Godot_v<version>-stable_export_templates.tpz from
    https://github.com/godotengine/godot/releases, unzip it, and copy the files
    inside its templates/ folder into:
    $TEMPLATE_DIR"
fi
echo "Templates $TEMPLATE_VERSION found"

step "Prepare build/"
rm -rf build/macos build/windows
mkdir -p build/macos build/windows
touch build/.gdignore   # keeps Godot from importing old builds

step "Export macOS"
"$GODOT" --headless --path . --export-release "macOS" build/macos/BeGame.zip \
  >"$LOG_DIR/export_macos.log" 2>&1 || { tail -20 "$LOG_DIR/export_macos.log"; fail "macOS export failed."; }
scan_log "$LOG_DIR/export_macos.log" "macOS export"

step "Export Windows"
"$GODOT" --headless --path . --export-release "Windows" build/windows/BeGame.exe \
  >"$LOG_DIR/export_windows.log" 2>&1 || { tail -20 "$LOG_DIR/export_windows.log"; fail "Windows export failed."; }
scan_log "$LOG_DIR/export_windows.log" "Windows export"
(cd build/windows && rm -f BeGame-windows.zip && zip -q BeGame-windows.zip BeGame.exe BeGame.pck)

step "Test the exported builds without a window"
SMOKE_DIR="$(mktemp -d)"
trap 'rm -rf "$SMOKE_DIR"' EXIT
unzip -q build/macos/BeGame.zip -d "$SMOKE_DIR"
"$SMOKE_DIR/BeGame.app/Contents/MacOS/BeGame" --headless --quit-after 300 \
  >"$LOG_DIR/run_export_macos.log" 2>&1 || fail "Exported macOS app exited with an error."
scan_log "$LOG_DIR/run_export_macos.log" "Exported macOS app"
# Run from an empty folder so Godot sees only the packed data, not the project files.
(cd "$SMOKE_DIR" && "$GODOT" --headless --main-pack "$ROOT/build/windows/BeGame.pck" --quit-after 300) \
  >"$LOG_DIR/run_export_windows.log" 2>&1 || fail "Exported Windows data exited with an error."
scan_log "$LOG_DIR/run_export_windows.log" "Exported Windows data"

printf '\nBuilds ready:\n  build/macos/BeGame.zip\n  build/windows/BeGame-windows.zip\n'
