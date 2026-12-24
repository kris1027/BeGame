#!/usr/bin/env bash
# Builds the plan in features/starter_blocks/plan.tres into features/starter_blocks/built/.
#   tools/make_district.sh           does nothing when the district is up to date
#   tools/make_district.sh --force   builds it anyway
# Set GODOT_BIN to use a Godot 4.8 binary other than the `godot` command.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

require_godot_48
# The import first, so Godot knows new scripts and settings files.
"$GODOT" --headless --path . --import >"$LOG_DIR/district_import.log" 2>&1 \
  || fail "Import exited with an error. Log: $LOG_DIR/district_import.log"

step "Make the district"
"$GODOT" --headless --path . --script res://tools/make_district.gd -- "$@" 2>&1 \
  | tee "$LOG_DIR/district.log" || fail "The district was not made (see above)."
scan_log "$LOG_DIR/district.log" "District tool"
# Again, so the new files are known by their ids.
"$GODOT" --headless --path . --import >"$LOG_DIR/district_import.log" 2>&1 \
  || fail "Import exited with an error. Log: $LOG_DIR/district_import.log"
