#!/usr/bin/env bash
# Godot 4.7.2 + Android derleme araçlarını kurar (Linux x86_64).
# Kullanım:  scripts/setup-godot.sh            -> yalnızca Godot editörü
#            scripts/setup-godot.sh --android  -> + dışa aktarım şablonları, JDK 17, Android SDK, debug anahtarı
# Kaynaklar yalnızca resmi adreslerdir: github.com/godotengine, github.com/adoptium, dl.google.com.
set -euo pipefail

VER="${GODOT_VERSION:-4.7.2}"
ROOT="${TOOLS_DIR:-$HOME/godot}"
BIN="$ROOT/Godot_v${VER}-stable_linux.x86_64"
GH="https://github.com/godotengine/godot/releases/download/${VER}-stable"

mkdir -p "$ROOT"

# 1) Godot editörü
if [ ! -x "$BIN" ]; then
  curl -sSfL -o "$ROOT/godot.zip" "$GH/Godot_v${VER}-stable_linux.x86_64.zip"
  unzip -o -q "$ROOT/godot.zip" -d "$ROOT" && rm "$ROOT/godot.zip"
fi
"$BIN" --headless --version

if [ "${1:-}" != "--android" ]; then
  echo "export GODOT_PATH=$BIN"
  exit 0
fi

# 2) Dışa aktarım şablonları (~1 GB indirme, yalnızca Android dosyaları saklanır)
TPL="$HOME/.local/share/godot/export_templates/${VER}.stable"
if [ ! -f "$TPL/android_debug.apk" ]; then
  mkdir -p "$TPL"
  curl -sSfL -o "$ROOT/templates.tpz" "$GH/Godot_v${VER}-stable_export_templates.tpz"
  unzip -o -q -j "$ROOT/templates.tpz" 'templates/android_*' 'templates/version.txt' -d "$TPL"
  rm "$ROOT/templates.tpz"
fi

# 3) JDK: sistemde JDK 17+ varsa onu kullan; yoksa Eclipse Temurin 17 indir.
#    Godot JDK 17'yi önerir, daha yüksek sürümleri de destekler. Gradle derlemesi kullanılmadığı için
#    JDK yalnızca imzalama (apksigner) ve keytool için gerekir.
JDK=""
for c in "${JAVA_HOME:-}" /usr/lib/jvm/java-17-openjdk-amd64 /usr/lib/jvm/java-21-openjdk-amd64 "$ROOT/jdk-17"; do
  if [ -n "$c" ] && [ -x "$c/bin/java" ] && [ -x "$c/bin/keytool" ]; then
    MAJOR=$("$c/bin/java" -version 2>&1 | grep -oE 'version "[0-9]+' | grep -oE '[0-9]+$')
    if [ "${MAJOR:-0}" -ge 17 ]; then JDK="$c"; break; fi
  fi
done
if [ -z "$JDK" ]; then
  JDK="$ROOT/jdk-17"
  JURL=$(curl -sSfL "https://api.github.com/repos/adoptium/temurin17-binaries/releases/latest" \
    | grep -oE 'https[^"]*OpenJDK17U-jdk_x64_linux_hotspot_[^"]*\.tar\.gz' | head -1)
  curl -sSfL -o "$ROOT/jdk.tar.gz" "$JURL"
  mkdir -p "$JDK" && tar -xzf "$ROOT/jdk.tar.gz" -C "$JDK" --strip-components=1 && rm "$ROOT/jdk.tar.gz"
fi
echo "JDK: $JDK"

# 4) Android SDK: komut satırı araçları + platform-tools + build-tools + platform 36
SDK="$ROOT/android-sdk"
CMDLINE_ZIP="commandlinetools-linux-13114758_latest.zip"
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  mkdir -p "$SDK/cmdline-tools"
  curl -sSfL -o "$ROOT/cmdline.zip" "https://dl.google.com/android/repository/$CMDLINE_ZIP"
  unzip -o -q "$ROOT/cmdline.zip" -d "$SDK/cmdline-tools" && rm "$ROOT/cmdline.zip"
  mv "$SDK/cmdline-tools/cmdline-tools" "$SDK/cmdline-tools/latest"
fi
export JAVA_HOME="$JDK"
yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$SDK" --licenses > /dev/null || true
"$SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$SDK" \
  "platform-tools" "build-tools;36.0.0" "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865" > /dev/null
# NDK yalnızca Gradle derlemesinde yerel kütüphanelerden hata ayıklama sembollerini ayıklamak için
# (APK boyutu ~160 MB → ~55 MB). Sürüm Godot 4.7.2 şablonunun config.gradle dosyasıyla aynıdır.

# 5) Debug anahtar deposu (yalnızca geliştirme; yayın anahtarı ayrıca ve repoya girmeden üretilir)
KEY="$ROOT/debug.keystore"
if [ ! -f "$KEY" ]; then
  "$JDK/bin/keytool" -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
    -keystore "$KEY" -storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
fi

# 6) Godot editör ayarlarına SDK, JDK ve anahtar yollarını yaz
CFG="$HOME/.config/godot/editor_settings-4.7.tres"
mkdir -p "$(dirname "$CFG")"
if [ ! -f "$CFG" ]; then
  printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$CFG"
fi
python3 - "$CFG" "$SDK" "$JDK" "$KEY" <<'PY'
import sys, re
cfg, sdk, jdk, key = sys.argv[1:]
s = open(cfg).read()
vals = {
  "export/android/android_sdk_path": sdk,
  "export/android/java_sdk_path": jdk,
  "export/android/debug_keystore": key,
  "export/android/debug_keystore_user": "androiddebugkey",
  "export/android/debug_keystore_pass": "android",
}
for k, v in vals.items():
  line = f'{k} = "{v}"'
  if re.search(rf'^{re.escape(k)} = .*$', s, re.M):
    s = re.sub(rf'^{re.escape(k)} = .*$', line, s, flags=re.M)
  else:
    s = s.rstrip("\n") + "\n" + line + "\n"
open(cfg, "w").write(s)
PY

echo "export GODOT_PATH=$BIN"
echo "export ANDROID_HOME=$SDK"
echo "export JAVA_HOME=$JDK"
