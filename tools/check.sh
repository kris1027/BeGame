#!/usr/bin/env bash
# Runs every project check without opening a window. Exit 0 means all passed.
#   tools/check.sh
# Set GODOT_BIN to use a Godot 4.8 binary other than the `godot` command.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

MAX_FILE_BYTES=$((10 * 1024 * 1024))

step "1/5 Format and lint (gdtoolkit)"
command -v gdformat >/dev/null 2>&1 && command -v gdlint >/dev/null 2>&1 \
  || fail "gdformat or gdlint not found. Install them with 'pipx install gdtoolkit==4.8.0'."
gdformat --check . || fail "Some scripts need formatting. Run 'gdformat .' to fix them."
gdlint . || fail "gdlint found problems (see above)."

step "2/5 Godot version and import"
require_godot_48
# In a fresh clone Godot loads the project theme before it has imported the theme's
# font. So the first import may complain about those two files, and only those. The
# second has no excuse: a font or theme that is really broken fails there.
"$GODOT" --headless --path . --import >"$LOG_DIR/import_first.log" 2>&1 \
  || fail "First import exited with an error. Log: $LOG_DIR/import_first.log"
grep -vE '\.ttf|game_theme\.tres' "$LOG_DIR/import_first.log" >"$LOG_DIR/import_first_rest.log" || true
scan_log "$LOG_DIR/import_first_rest.log" "First import"
"$GODOT" --headless --path . --import >"$LOG_DIR/import.log" 2>&1 \
  || fail "Import exited with an error. Log: $LOG_DIR/import.log"
scan_log "$LOG_DIR/import.log" "Import"

step "3/5 Every script compiles"
"$GODOT" --headless --path . --script res://tools/check_scripts_compile.gd \
  >"$LOG_DIR/compile.log" 2>&1 || { cat "$LOG_DIR/compile.log"; fail "Some scripts do not compile."; }
grep -E '^scripts checked' "$LOG_DIR/compile.log"
scan_log "$LOG_DIR/compile.log" "Compile check"

step "4/5 File links, file sizes, debug paths"
python3 tools/check_godot_project.py . || fail "Broken file links (see above)."

# Files in git when this is a repo, otherwise every project file.
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  files="$(git ls-files --cached --others --exclude-standard)"
else
  files="$(find . -type f -not -path './.godot/*' -not -path './build/*' -not -path './.git/*' | sed 's#^\./##')"
fi

too_big=""
while IFS= read -r f; do
  [[ -f "$f" ]] || continue
  size=$(wc -c <"$f" | tr -d ' ')
  if (( size > MAX_FILE_BYTES )); then
    too_big+="  $f ($((size / 1024 / 1024)) MB)"$'\n'
  fi
done <<<"$files"
[[ -z "$too_big" ]] || fail "Files over 10 MB (compress long music as .ogg):"$'\n'"$too_big"
echo "No file over 10 MB"

# Only main/main.gd may name a res://debug path (debug/ itself and tools/ are exempt).
debug_refs="$(printf '%s\n' "$files" \
  | grep -E '\.(gd|tscn|tres|godot|cfg)$' \
  | grep -vE '^(debug/|tools/|docs/|\.claude/)' \
  | grep -vxF 'main/main.gd' \
  | while IFS= read -r f; do [[ -f "$f" ]] && grep -Hn 'res://debug' "$f" || true; done)"
[[ -z "$debug_refs" ]] || fail "Only main/main.gd may name res://debug:"$'\n'"$debug_refs"
echo "No res://debug path outside main/main.gd"

step "5/5 Main scene runs for 300 frames"
"$GODOT" --headless --path . --quit-after 300 >"$LOG_DIR/run_headless.log" 2>&1 \
  || fail "Main scene exited with an error. Log: $LOG_DIR/run_headless.log"
scan_log "$LOG_DIR/run_headless.log" "Headless run"

printf '\nAll checks passed.\n'
