#!/usr/bin/env bash
# Headless testleri çalıştırır. Önce içe aktarma (class_name kaydı), ardından test koşucusu.
# stdin kapalı ve zaman aşımlı: bir betik hatası hata ayıklayıcı istemcisinde beklemeye düşmesin.
set -uo pipefail
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/game"
timeout 120 "$G" --headless --path "$DIR" --import < /dev/null > /dev/null 2>&1
timeout 300 "$G" --headless --path "$DIR" --script res://tests/test_runner.gd < /dev/null
