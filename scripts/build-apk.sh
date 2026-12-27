#!/usr/bin/env bash
# Prototip debug APK'larını üretir: her prototip ayrı uygulama (aynı anda kurulabilir).
#   build/prototip-meydan.apk           (Meydan · yıkım çekirdeği, Mobile/Vulkan + OpenGL yedeği, varsayılan)
# Seçenek: --sokak → ek olarak Kural Dışı 3D (gl_compatibility) APK'sı.
# Seçenek: --eski → Sprint 2'de reddedilen adayları da üretir (aday1-tirmanis, aday2-kosu, aday4-donus).
# Ortam: ARM64_ONLY=1 → yalnızca arm64-v8a (yaklaşık yarı boyut; S25+ gibi 64 bit telefonlarda test için).
# Ortam: MEYDAN_SURUM=1.0.0 MEYDAN_KOD=<artan tamsayı> → Meydan sürüm adı/kodu (kod her güncellemede büyümeli).
# Ortam: SURUM_IMZA=1 + GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD → Meydan sürüm (release) derlemesi,
#        kalıcı sürüm anahtarıyla imzalı. Yoksa hata ayıklama (debug) derlemesi.
# Seçenek: --vulkan → ek olarak Kural Dışı'nın Vulkan (Mobile) arka uçlu karşılaştırma APK'sı.
# Önce testler ve ekonomi simülasyonu çalışır; başarısızsa derleme yapılmaz.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
SDK="${ANDROID_HOME:-$HOME/godot/android-sdk}"
export ANDROID_HOME="$SDK"
export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
mkdir -p "$ROOT/build"

# Test çıktısı dosyaya yazılır; başarısızsa hangi denetimin tutmadığı derleme günlüğünde görünür.
TL="$ROOT/build/test-cikti.txt"
if ! "$ROOT/scripts/test.sh" > "$TL" 2>&1; then
	grep -E "BAŞARISIZ|Sonuç|KONTROL|^İHALE|tutmadı|SCRIPT ERROR" "$TL" | cut -c1-220
	exit 1
fi
tail -3 "$TL"
"$ROOT/scripts/sim-economy.sh" | tail -1
[ -f "$ROOT/game/addons/prototip-notify.aar" ] || "$ROOT/scripts/build-notify-aar.sh"

# $1 modül, $2 dosya eki, $3 uygulama adı, $4 paket eki, $5 arka uç (gl_compatibility|mobile)
build_variant() {
  local W="$ROOT/build/_v_$2"
  rm -rf "${W:?}"; mkdir -p "$W"
  cp -r "$ROOT/game/." "$W/"
  rm -rf "${W:?}/.godot" "${W:?}/android"
  sed -i "s/^module=.*/module=\"$1\"/; s/^config\/name=.*/config\/name=\"$3\"/" "$W/project.godot"
  if [ "$5" = "mobile" ]; then
    sed -i 's/^renderer\/rendering_method="gl_compatibility"/renderer\/rendering_method="mobile"/; s/^renderer\/rendering_method.mobile="gl_compatibility"/renderer\/rendering_method.mobile="mobile"/; s/"GL Compatibility"/"Mobile"/' "$W/project.godot"
  fi
  if [ "${ARM64_ONLY:-0}" = "1" ]; then
    sed -i 's/^architectures\/armeabi-v7a=true/architectures\/armeabi-v7a=false/' "$W/export_presets.cfg"
  fi
  sed -i "s/^package\/unique_name=.*/package\/unique_name=\"org.prototip.s2.$4\"/; s/^package\/name=.*/package\/name=\"$3\"/" "$W/export_presets.cfg"
  local KIP="--export-debug"
  if [ "$1" = "meydan" ]; then
    # Meydan ağ kullanmaz (G2: dış sunucu/API yok): internet ve ağ izinleri kapalı. Kendi simgesi ve sürümü.
    sed -i 's/^permissions\/internet=true/permissions\/internet=false/; s/^permissions\/access_network_state=true/permissions\/access_network_state=false/; s/^permissions\/access_wifi_state=true/permissions\/access_wifi_state=false/' "$W/export_presets.cfg"
    # Meydan bildirim göndermez: bildirim izni kapalı, bildirim kütüphanesi (izin + NotifyReceiver ekler) pakete girmez.
    sed -i 's/^permissions\/post_notifications=true/permissions\/post_notifications=false/' "$W/export_presets.cfg"
    rm -f "$W/addons/prototip-notify.aar"
    sed -i "s|^config/icon=.*|config/icon=\"res://assets/meydan/simge.svg\"|; s|^config/version=.*|config/version=\"${MEYDAN_SURUM:-1.0.0}\"|" "$W/project.godot"
    sed -i "s/^version\/code=.*/version\/code=${MEYDAN_KOD:-1}/; s/^version\/name=.*/version\/name=\"${MEYDAN_SURUM:-1.0.0}\"/" "$W/export_presets.cfg"
    # Simge: uyarlanabilir Android simgesi (ön + arka katman); yuvarlak ve kare maskelerde kesilmez.
    sed -i 's|^\[preset.0.options\]|[preset.0.options]\n\nlauncher_icons/main_192x192="res://assets/meydan/simge_192.png"\nlauncher_icons/adaptive_foreground_432x432="res://assets/meydan/simge_on_432.png"\nlauncher_icons/adaptive_background_432x432="res://assets/meydan/simge_arka_432.png"|' "$W/export_presets.cfg"
    # Boyut: başka modüllerin 3B varlıkları ve kullanılmayan modeller pakete girmez (155 MB → 93 MB oyun paketi).
    sed -i 's|^exclude_filter=.*|exclude_filter="tests/*, assets/kenney3d/*, assets/cc0/models/wooden_barrels_01/*, assets/cc0/models/rollershutter_window_01/*"|' "$W/export_presets.cfg"
    if [ "${SURUM_IMZA:-0}" = "1" ]; then
      [ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ] && [ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] || { echo "Sürüm anahtarı yok"; return 1; }
      KIP="--export-release"
    fi
  fi
  timeout 300 "$G" --headless --path "$W" --import < /dev/null > /dev/null 2>&1 || true
  local OUT="$ROOT/build/prototip-$2.apk"
  rm -f "$OUT"
  timeout 1500 "$G" --headless --path "$W" --install-android-build-template $KIP "Android" "$OUT" < /dev/null 2>&1 \
    | grep -E "ERROR|FAILURE|What went wrong" | grep -v "Parse JSON" | head -10 || true
  if [ ! -f "$OUT" ]; then   # Gradle ilk çalıştırmada şablon kopyalamada takılabiliyor: bir kez daha dene
    timeout 1500 "$G" --headless --path "$W" $KIP "Android" "$OUT" < /dev/null > /dev/null 2>&1 || true
  fi
  test -f "$OUT"
  if [ "$1" = "meydan" ]; then denetle_paket "$W"; fi
  rm -rf "${W:?}"
}

# Dışa aktarılan içerik denetimi: aynı ayarlarla paket (.pck) çıkarılır, içine yalnız denetim düğümü eklenir,
# ana sahneyle başsız açılır; dünya kurulmadıysa veya tank zeminde değilse derleme başarısız olur.
denetle_paket() {
  local W="$1"
  cp "$ROOT/scripts/denetim_paket.gd" "$W/_denetim_paket.gd"
  sed -i 's|^\[autoload\]|[autoload]\n\nDenetimPaket="*res://_denetim_paket.gd"|' "$W/project.godot"
  local PCK="$ROOT/build/_denetim.pck"
  rm -f "$PCK"
  timeout 600 "$G" --headless --path "$W" --export-pack "Android" "$PCK" < /dev/null > /dev/null 2>&1 || true
  test -f "$PCK" || { echo "PAKET DENETİMİ: paket çıkarılamadı"; return 1; }
  timeout 300 "$G" --headless --main-pack "$PCK" --fixed-fps 60 < /dev/null 2>&1 | grep -E "PAKET DENETİMİ|SCRIPT ERROR"
  local K=${PIPESTATUS[0]}
  rm -f "$PCK"
  [ "$K" -eq 0 ] || { echo "PAKET DENETİMİ BAŞARISIZ (çıkış $K)"; return 1; }
}

build_variant meydan meydan "Meydan" meydan mobile
if [ "${1:-}" = "--sokak" ]; then
  build_variant sokak kural-disi-3d "Kural Dışı 3D" sokak gl_compatibility
fi
if [ "${1:-}" = "--eski" ]; then
  build_variant kural kural-disi "Kural Dışı" kural gl_compatibility
fi
if [ "${1:-}" = "--eski" ]; then
  build_variant climb  aday1-tirmanis "P2 Aday 1 Tırmanış" aday1 gl_compatibility
  build_variant runner aday2-kosu     "P2 Aday 2 Koşu"     aday2 gl_compatibility
  build_variant orbit  aday4-donus    "P2 Aday 4 Dönüş"    aday4 gl_compatibility
fi
if [ "${1:-}" = "--vulkan" ]; then
  build_variant sokak kural-3d-vulkan "Kural Dışı 3D Vulkan" sokakv mobile
fi

# Doğrulama: hedef/minimum API, izin, bildirim alıcısı, imza
BT="$(ls -d "$SDK"/build-tools/*/ | sort -V | tail -1)"
# Meydan paketi kuralları: imzasız olamaz, titreşim dışında izin ve bildirim alıcısı olamaz;
# sürüm (release) derlemesi hata ayıklanabilir olamaz. Biri tutmazsa derleme başarısız olur.
denetle_meydan_apk() {
  local f="$1" hata=0
  local izinler; izinler="$("${BT}aapt2" dump badging "$f" | grep -E "^uses-permission:" | grep -oE "name='[^']*'" | cut -d"'" -f2 | sort -u)"
  local fazla; fazla="$(echo "$izinler" | grep -vxE "android.permission.VIBRATE|" || true)"
  [ -z "$fazla" ] || { echo "MEYDAN PAKETİ: beklenmeyen izin: $(echo $fazla)"; hata=1; }
  [ "$("${BT}aapt2" dump xmltree "$f" --file AndroidManifest.xml | grep -c NotifyReceiver)" -eq 0 ] || { echo "MEYDAN PAKETİ: bildirim alıcısı pakette"; hata=1; }
  "${BT}apksigner" verify "$f" > /dev/null 2>&1 || { echo "MEYDAN PAKETİ: imzasız ya da imza doğrulanmıyor"; hata=1; }
  if [ "${SURUM_IMZA:-0}" = "1" ] && "${BT}aapt2" dump badging "$f" | grep -q "application-debuggable"; then
    echo "MEYDAN PAKETİ: sürüm derlemesi hata ayıklanabilir"; hata=1
  fi
  echo "meydan paketi: sürüm $("${BT}aapt2" dump badging "$f" | grep -oE "versionName='[^']*'" | cut -d"'" -f2) · izinler: $(echo $izinler) · hata ayıklanabilir: $("${BT}aapt2" dump badging "$f" | grep -q application-debuggable && echo evet || echo hayır) · derleme: $([ "${SURUM_IMZA:-0}" = "1" ] && echo sürüm || echo hata ayıklama)"
  return $hata
}
for f in "$ROOT"/build/prototip-*.apk; do
  echo "== $(basename "$f") ($(du -h "$f" | cut -f1))"
  "${BT}aapt2" dump badging "$f" | grep -E "^package:|minSdkVersion|targetSdkVersion|application-label:" | sed 's/ platformBuild.*//'
  "${BT}aapt2" dump badging "$f" | grep -E "^uses-permission:" | sed "s/uses-permission: name=/izin: /"
  echo "simge: $(unzip -l "$f" 2>/dev/null | grep -cE 'res/mipmap[^ ]*(foreground|background)') uyarlanabilir katman dosyası"
  echo "bildirim alıcısı: $("${BT}aapt2" dump xmltree "$f" --file AndroidManifest.xml | grep -c NotifyReceiver) · imza: $("${BT}apksigner" verify --print-certs "$f" 2>/dev/null | grep -m1 -o 'CN=[^,]*' || echo YOK)"
  case "$(basename "$f")" in prototip-meydan.apk) denetle_meydan_apk "$f" ;; esac
done
