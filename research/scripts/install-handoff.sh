#!/usr/bin/env bash
set -euo pipefail
# Run AFTER extracting the zip in a staging directory. By default copies without overwriting.
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="${1:-/home/aurthurm/Documents/Development/beakinsights/games-bible}"
mkdir -p "$TARGET"
cp -a -n "$SRC"/. "$TARGET"/
echo "Handoff copied without overwriting existing files: $TARGET"
echo "Inspect README.md, AGENTS.md, and HANDOFF/PROGRESS.md."
