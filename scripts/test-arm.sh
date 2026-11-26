#!/usr/bin/env bash
# Headless testleri ARM64 ve ARM32 Godot ile qemu kullanıcı kipi emülasyonunda çalıştırır.
# Amaç: telefon işlemci mimarilerinde determinizmin (aynı skor/karma) doğrulanması.
# Gerekenler (Ubuntu): qemu-user-static, libc6-arm64-cross, libc6-armhf-cross (+ libstdc++/libgcc cross)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VER="${GODOT_VERSION:-4.7.2}"
ARM="$HOME/godot/arm"
mkdir -p "$ARM"
for a in arm64 arm32; do
  f="$ARM/Godot_v${VER}-stable_linux.$a"
  [ -x "$f" ] || { curl -sSfL -o "$ARM/g.zip" "https://github.com/godotengine/godot/releases/download/${VER}-stable/Godot_v${VER}-stable_linux.$a.zip"; unzip -o -q "$ARM/g.zip" -d "$ARM"; rm "$ARM/g.zip"; }
done
run() {  # $1 qemu, $2 sysroot, $3 ikili, $4 etiket
  local W; W="$(mktemp -d)"
  cp -r "$ROOT/game/." "$W/"; rm -rf "$W/.godot"
  timeout 900 "$1" -L "$2" "$3" --headless --path "$W" --import < /dev/null > /dev/null 2>&1 || true
  echo "== $4"
  timeout 1800 "$1" -L "$2" "$3" --headless --path "$W" --script res://tests/test_runner.gd < /dev/null 2>&1 | grep -E "Sonuç|FAIL"
  rm -rf "$W"
}
run qemu-aarch64-static /usr/aarch64-linux-gnu "$ARM/Godot_v${VER}-stable_linux.arm64" "ARM64 (arm64-v8a)"
run qemu-arm-static /usr/arm-linux-gnueabihf "$ARM/Godot_v${VER}-stable_linux.arm32" "ARM32 (armeabi-v7a)"
