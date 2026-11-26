#!/usr/bin/env bash
# Debug APK üretir. Önce testler çalışır; başarısızsa derleme yapılmaz.
#   build/prototip-debug.apk          Compatibility (OpenGL ES 3.0) — varsayılan arka uç
#   build/prototip-debug-mobile.apk   Mobile (Vulkan) — yalnızca Sprint 0 arka uç karşılaştırması için
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
SDK="${ANDROID_HOME:-$HOME/godot/android-sdk}"
mkdir -p "$ROOT/build"

"$ROOT/scripts/test.sh"

# Gradle derlemesi (bildirim AAR'ı addons/ altından eklenir). Şablon yoksa kurulur.
export ANDROID_HOME="$SDK"
export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
[ -f "$ROOT/game/addons/prototip-notify.aar" ] || "$ROOT/scripts/build-notify-aar.sh"

export_apk() {  # $1 proje klasörü, $2 çıktı
  rm -f "$2"
  timeout 1500 "$G" --headless --path "$1" --install-android-build-template --export-debug "Android" "$2" < /dev/null 2>&1 \
    | grep -E "ERROR|FAILURE|What went wrong|BUILD" | head -20 || true
  test -f "$2"
}

# 1) Compatibility
export_apk "$ROOT/game" "$ROOT/build/prototip-debug.apk"

# 2) Mobile (Vulkan) varyantı: projenin geçici kopyasında arka uç değiştirilir
TMP="$ROOT/build/_mobile_variant"
rm -rf "${TMP:?}"
mkdir -p "$TMP"
cp -r "$ROOT/game/." "$TMP/"
rm -rf "${TMP:?}/.godot"
sed -i 's/^renderer\/rendering_method="gl_compatibility"/renderer\/rendering_method="mobile"/; s/^renderer\/rendering_method.mobile="gl_compatibility"/renderer\/rendering_method.mobile="mobile"/; s/"GL Compatibility"/"Mobile"/; s/^config\/name="Prototip"/config\/name="Prototip Vulkan"/; s/^config\/name=.*/&/' "$TMP/project.godot"
sed -i 's/^package\/unique_name="org.prototip.sprint0"/package\/unique_name="org.prototip.sprint0.vulkan"/; s/^package\/name="Prototip"/package\/name="Prototip Vulkan"/' "$TMP/export_presets.cfg"
timeout 120 "$G" --headless --path "$TMP" --import < /dev/null > /dev/null 2>&1 || true
export_apk "$TMP" "$ROOT/build/prototip-debug-mobile.apk"
rm -rf "${TMP:?}"

# 3) Doğrulama: hedef/minimum API ve imza
AAPT="$(ls -d "$SDK"/build-tools/*/ | sort -V | tail -1)aapt2"
for f in "$ROOT"/build/prototip-debug*.apk; do
  echo "== $(basename "$f") ($(du -h "$f" | cut -f1))"
  "$AAPT" dump badging "$f" | grep -E "^package:|minSdkVersion|targetSdkVersion|application-label:|native-code|uses-permission: name='android.permission.POST"
  unzip -l "$f" | grep -q "classes.dex" && "$SDK/build-tools/36.0.0/dexdump" "$f" 2>/dev/null | grep -c "Lorg/prototip/notify/" | xargs -I{} echo "bildirim sınıfları (dex): {}"
done
