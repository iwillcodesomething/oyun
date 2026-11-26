#!/usr/bin/env bash
# Aday 2: belirtilen gün sayısı boyunca (varsayılan 400) her günün parkurunun geçilebilirliğini doğrular.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
timeout 120 "$G" --headless --path "$ROOT/game" --import < /dev/null > /dev/null 2>&1
timeout 3000 "$G" --headless --path "$ROOT/game" --script res://tests/verify_runner_days.gd -- "${1:-400}" < /dev/null 2>&1 | grep -vE "^Godot Engine|^$"
exit "${PIPESTATUS[0]}"
