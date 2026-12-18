#!/usr/bin/env bash
# Shared helpers for tools/check.sh and tools/build.sh. Sourced, not run.

# Run from the repository root no matter where the script was called from.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GODOT="${GODOT_BIN:-godot}"
LOG_DIR="$ROOT/.godot/tool-logs"
mkdir -p "$LOG_DIR"

step() { printf '\n==> %s\n' "$*"; }
fail() { printf '\nFAILED: %s\n' "$*" >&2; exit 1; }

# Stop unless the Godot binary is a stable 4.8 or 4.8.x. Sets GODOT_VERSION.
require_godot_48() {
  command -v "$GODOT" >/dev/null 2>&1 \
    || fail "Godot not found. Install it with 'brew install --cask godot', or set GODOT_BIN to your 4.8 binary."
  GODOT_VERSION="$("$GODOT" --version 2>/dev/null | tail -n 1)"
  if [[ ! "$GODOT_VERSION" =~ ^4\.8(\.[0-9]+)?\.stable\. ]]; then
    fail "Godot $GODOT_VERSION is not a stable 4.8 release. Set GODOT_BIN to a Godot 4.8.x stable binary."
  fi
  echo "Godot $GODOT_VERSION"
}

# Fail when a log has error lines that tools/allowed_errors.txt does not allow.
# Godot can exit 0 after script errors, so the log is the real result.
scan_log() {
  local log="$1" label="$2"
  local errors
  errors="$(grep -E '^[[:space:]]*(USER )?(SCRIPT )?ERROR:|Parse Error' "$log" || true)"
  if [[ -n "$errors" && -f tools/allowed_errors.txt ]]; then
    local pattern
    while IFS= read -r line; do
      [[ -z "${line// }" || "$line" == \#* ]] && continue
      pattern="${line%% # *}"
      errors="$(printf '%s\n' "$errors" | grep -vF -- "$pattern" || true)"
    done < tools/allowed_errors.txt
  fi
  local warnings
  warnings="$(grep -E '^[[:space:]]*(USER )?WARNING:' "$log" || true)"
  if [[ -n "$warnings" ]]; then
    printf 'Warnings in %s (shown, not failing):\n%s\n' "$label" "$warnings"
  fi
  if [[ -n "$errors" ]]; then
    printf 'Errors in %s:\n%s\n' "$label" "$errors" >&2
    fail "$label printed errors. Full log: $log"
  fi
  echo "$label: no errors"
}
