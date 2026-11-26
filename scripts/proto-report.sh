#!/usr/bin/env bash
# Sprint 2 bot raporu: docs/test/SPRINT2-OTOMATIK.md
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
timeout 120 "$G" --headless --path "$ROOT/game" --import < /dev/null > /dev/null 2>&1
timeout 1800 "$G" --headless --path "$ROOT/game" --script res://tests/proto_report.gd -- "$ROOT/docs/test/SPRINT2-OTOMATIK.md" < /dev/null 2>&1 | grep -vE "^Godot Engine|^$"
