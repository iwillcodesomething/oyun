#!/usr/bin/env bash
# Headless testleri çalıştırır. Önce içe aktarma (class_name kaydı), ardından test koşucusu.
# stdin kapalı ve zaman aşımlı: bir betik hatası hata ayıklayıcı istemcisinde beklemeye düşmesin.
set -uo pipefail
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/game"
timeout 120 "$G" --headless --path "$DIR" --import < /dev/null > /dev/null 2>&1
timeout 300 "$G" --headless --path "$DIR" --script res://tests/test_runner.gd < /dev/null
KOD=$?
# Fizik kontrolü: Jolt çok iş parçacıklı çalıştığı için çöküş kareden kareye birebir aynı olmayabilir.
# Tutmazsa bir kez daha denenir; iki deneme de tutmazsa kontrol başarısız sayılır.
# $1 değişken adı, $2 çıktı süzgeci, $3 başarısızlık etiketi, kalanı betik ve argümanları.
fizik() {
	local ad="$1" suz="$2" etiket="$3"; shift 3
	local k
	timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script "$@" < /dev/null 2>&1 | grep -E "$suz"
	k=${PIPESTATUS[0]}
	if [ "$k" -ne 0 ]; then
		echo "$etiket ilk denemede tutmadı, bir kez daha deneniyor"
		timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script "$@" < /dev/null 2>&1 | grep -E "$suz"
		k=${PIPESTATUS[0]}
	fi
	[ "$k" -eq 0 ] || echo "$etiket BAŞARISIZ (çıkış $k)"
	printf -v "$ad" '%s' "$k"
}
# Gerçek fizik kontrolü: tank enkaza ve harita kenarına sürülür; zeminde ve sınırda kalmalı.
fizik TK "TANK KONTROL|SCRIPT ERROR" "TANK KONTROL" res://tests/kontrol_tank.gd
# V2: üç tur arka arkaya, tur sonu kartı ve tek dokunuşla yeni tur.
fizik TR "TUR KONTROL|SCRIPT ERROR" "TUR KONTROL" res://tests/kontrol_tur.gd
# V3: su kulesi devrilir, üst geçit çöker.
fizik TY "YAPI KONTROL|SCRIPT ERROR" "YAPI KONTROL" res://tests/kontrol_yapi.gd
# V3b: çarşı mekânı (kurulum, ilk atış, saat kulesi, tank).
fizik TC "ÇARŞI KONTROL|SCRIPT ERROR" "ÇARŞI KONTROL" res://tests/kontrol_carsi.gd
# Denge botu: bir tur otomatik oynanır; günün hedefi yıkılmalı, her şey çökerse tur ödülle erken bitmeli.
fizik TD "DENGE (MEYDAN|KONTROL)|DENGE  çöküş|SCRIPT ERROR" "DENGE KONTROL" res://tests/denge_bot.gd -- MEYDAN 30001
# Sürüş botu: bütün binalar çöktükten sonra tank meydanın 11 noktasına takılmadan gidebilmeli.
fizik TS "^SÜRÜŞ MEYDAN|SÜRÜŞ .*TAKILDI|SCRIPT ERROR" "SÜRÜŞ KONTROL" res://tests/surus_bot.gd -- MEYDAN enkaz
# Yıkım İhalesi: dikkatli ve usta bot en az 2 yıldız almalı; korunana devrilen bina ceza yazdırmalı;
# durmadan ateş eden bot 3 yıldız alamamalı.
for IH in "3 iyi" "2 usta" "6 usta" "1 devir" "g20815 usta" "12 usta" "s42 usta" "11 usta+" "g20836 merkez+"; do
	timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_ihale.gd -- $IH < /dev/null 2>&1 | grep -E "^İHALE|SCRIPT ERROR"
	TI=${PIPESTATUS[0]}
	if [ "$TI" -ne 0 ]; then
		# Fizik (Jolt, çok iş parçacıklı) kareden kareye birebir aynı olmayabilir: bot bir kez daha oynar.
		echo "İHALE $IH ilk denemede tutmadı, bot bir kez daha oynuyor"
		timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_ihale.gd -- $IH < /dev/null 2>&1 | grep -E "^İHALE|SCRIPT ERROR"
		TI=${PIPESTATUS[0]}
	fi
	[ "$TI" -eq 0 ] || { echo "İHALE KONTROL BAŞARISIZ (ihale $IH, çıkış $TI)"; KOD=1; }
done
SV=$(timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_ihale.gd -- 4 savurgan < /dev/null 2>&1 | grep -E "^İHALE|SCRIPT ERROR")
echo "$SV"
echo "$SV" | grep -qE "yıldız [012] " || { echo "İHALE KONTROL BAŞARISIZ (savurgan bot 3 yıldız aldı)"; KOD=1; }
# Çöküş sürerken dünya yeniden kurulur: silinmiş nesneye geri çağrı hatası olmamalı.
YO=$(timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_yeniden.gd < /dev/null 2>&1)
YH=$(echo "$YO" | grep -cE "was freed|freed object|SCRIPT ERROR")
echo "$YO" | grep -E "YENİDEN KONTROL"
if [ "$YH" -eq 0 ]; then echo "YENİDEN KONTROL GEÇTİ"; else echo "YENİDEN KONTROL BAŞARISIZ ($YH hata satırı)"; fi
# Android geri tuşu: tur silinmez, eski prototip ekranları açılmaz, kart açıkken sonuç kaybolmaz.
timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_geri.gd < /dev/null 2>&1 | grep -E "GERİ KONTROL|SCRIPT ERROR"
[ "${PIPESTATUS[0]}" -eq 0 ] || KOD=1
# Taşeron Sezonu kaydı: madde kartında kapanan uygulama sonucu kaybetmez; YENİDEN KUR ile batış görünür.
timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_sezon.gd < /dev/null 2>&1 | grep -E "SEZON KONTROL|SCRIPT ERROR"
[ "${PIPESTATUS[0]}" -eq 0 ] || KOD=1
# Ayarlar turdan tura kalır (ses kapalı, sarsıntı); ihale değişince eski not çıkmaz, büyük harf Türkçe.
for K in ayar:AYAR manset:MANŞET acilis:AÇILIŞ liste:LİSTE rekor:REKOR; do
	timeout 300 "$G" --headless --path "$DIR" --fixed-fps 60 --script res://tests/kontrol_${K%%:*}.gd < /dev/null 2>&1 | grep -E "${K#*:} KONTROL|SCRIPT ERROR"
	[ "${PIPESTATUS[0]}" -eq 0 ] || KOD=1
done
# Sürüm anahtarı denetimi: atılacak geçici anahtarlarla (doğru/yanlış/Türkçe harfli parola, bozuk base64, yanlış takma ad).
if command -v keytool > /dev/null && command -v openssl > /dev/null; then
	bash "$(dirname "$0")/imza/anahtar-denetle-sina.sh" 2>&1 | grep -E "İMZA KONTROL|BAŞARISIZ"
	[ "${PIPESTATUS[0]}" -eq 0 ] || KOD=1
else
	echo "İMZA KONTROL atlandı (keytool ya da openssl yok)"
fi
exit $(( KOD != 0 || TK != 0 || TR != 0 || TY != 0 || TC != 0 || TD != 0 || TS != 0 || YH != 0 ))
