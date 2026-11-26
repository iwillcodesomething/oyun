#!/usr/bin/env bash
# Bildirim alıcısı AAR'ını derler ve Godot projesinin addons/ klasörüne kopyalar.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GV=8.11.1
GD="$HOME/godot/gradle-$GV"
if [ ! -x "$GD/bin/gradle" ]; then
  curl -sSfL -o "$HOME/godot/gradle.zip" "https://services.gradle.org/distributions/gradle-$GV-bin.zip"
  unzip -o -q "$HOME/godot/gradle.zip" -d "$HOME/godot" && rm "$HOME/godot/gradle.zip"
fi
export ANDROID_HOME="${ANDROID_HOME:-$HOME/godot/android-sdk}"
export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
cd "$ROOT/android/notify-lib"
"$GD/bin/gradle" --no-daemon -q assembleRelease
# Godot'nun Gradle şablonu yalnızca addons/ klasörünün KÖKÜNDEKİ .aar dosyalarını ekler (alt klasörler değil).
mkdir -p "$ROOT/game/addons"
cp build/outputs/aar/*-release.aar "$ROOT/game/addons/prototip-notify.aar"
ls -la "$ROOT/game/addons/prototip-notify.aar"
