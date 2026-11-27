#!/usr/bin/env bash
# ÖFKE prototipi debug APK (gradle'sız, yalnızca arm64-v8a). Çıktı: build/ofke-arm64.apk (repo kökünde, git dışı)
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$P/../.." && pwd)"
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/godot/android-sdk}"
export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
mkdir -p "$ROOT/build"
OUT="$ROOT/build/ofke-arm64.apk"
rm -f "$OUT"
timeout 300 "$G" --headless --path "$P" --import < /dev/null > /dev/null 2>&1 || true
timeout 900 "$G" --headless --path "$P" --export-debug "Android" "$OUT" < /dev/null 2>&1 | grep -E "ERROR|FAIL" | grep -v "Parse JSON" | head -10 || true
test -f "$OUT"
BT="$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)"
echo "== $(basename "$OUT") ($(du -h "$OUT" | cut -f1))"
"${BT}aapt2" dump badging "$OUT" | grep -E "^package:|minSdkVersion|targetSdkVersion|application-label:|native-code" | sed 's/ platformBuild.*//'
