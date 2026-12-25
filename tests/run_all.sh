#!/bin/sh
# Runs every headless test. CI calls this, so new tests only need adding here.
# Usage: sh tests/run_all.sh   (set GODOT to use a specific binary)
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
for test in tests/smoke_test.gd tests/sim_test.gd tests/duel_test.gd \
  tests/scrapyard_test.gd tests/scrapyard_match.gd; do
  echo "== $test"
  "$GODOT" --headless --path . -s "$test"
done
