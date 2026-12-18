#!/usr/bin/env bash
# Points git at the hooks in tools/hooks/, so the pre-commit format and lint
# check runs on every commit. Run once per clone:
#   tools/install_hooks.sh
set -euo pipefail
cd "$(dirname "$0")/.."
git config core.hooksPath tools/hooks
echo "Git hooks enabled from tools/hooks/"
