#!/usr/bin/env bash
# Ekonomi simülasyonu: docs/sim/EKONOMI-SIM.md raporunu üretir; kabul ölçütü kalırsa çıkış kodu 1.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
timeout 120 "$G" --headless --path "$ROOT/game" --import < /dev/null > /dev/null 2>&1
timeout 600 "$G" --headless --path "$ROOT/game" --script res://tests/sim_economy.gd -- "$ROOT/docs/sim/EKONOMI-SIM.md" < /dev/null 2>&1 | grep -vE "^Godot Engine|^$"
