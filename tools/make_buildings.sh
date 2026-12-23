#!/usr/bin/env bash
# Builds every file in shared/buildings/data/ into shared/buildings/built/.
#   tools/make_buildings.sh
# Set GODOT_BIN to use a Godot 4.8 binary other than the `godot` command.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

require_godot_48
# The import first, so Godot knows new scripts and settings files.
"$GODOT" --headless --path . --import >"$LOG_DIR/buildings_import.log" 2>&1 \
  || fail "Import exited with an error. Log: $LOG_DIR/buildings_import.log"

step "Make buildings"
"$GODOT" --headless --path . --script res://tools/make_buildings.gd -- "$@" \
  || fail "Some buildings were not made (see above)."
# Again, so the new files are known by their ids.
"$GODOT" --headless --path . --import >"$LOG_DIR/buildings_import.log" 2>&1 \
  || fail "Import exited with an error. Log: $LOG_DIR/buildings_import.log"
