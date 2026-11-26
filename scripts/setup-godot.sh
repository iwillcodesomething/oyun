#!/usr/bin/env bash
# Godot 4 motorunu resmi godotengine/godot sürümünden kurar (Linux x86_64).
set -euo pipefail
VER="${GODOT_VERSION:-4.5.1}"
DIR="${GODOT_DIR:-$HOME/godot}"
BIN="$DIR/Godot_v${VER}-stable_linux.x86_64"
if [ ! -x "$BIN" ]; then
  mkdir -p "$DIR"
  curl -sSfL -o "$DIR/godot.zip" "https://github.com/godotengine/godot/releases/download/${VER}-stable/Godot_v${VER}-stable_linux.x86_64.zip"
  unzip -o -q "$DIR/godot.zip" -d "$DIR" && rm "$DIR/godot.zip"
fi
"$BIN" --headless --version
echo "export GODOT_PATH=$BIN"
