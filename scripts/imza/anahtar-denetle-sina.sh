#!/usr/bin/env bash
# anahtar-denetle.sh için sınama: yalnız geçici, atılacak anahtarlarla (her çalıştırmada yeniden üretilir, sonra silinir).
#   bash scripts/imza/anahtar-denetle-sina.sh
set -u
cd "$(dirname "$0")"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
KOD=0
uret() {  # $1 dosya, $2 parola, $3 takma ad
	openssl req -x509 -newkey rsa:2048 -keyout "$D/k.key" -out "$D/k.crt" -days 2 -nodes -subj "/CN=Atilacak" 2>/dev/null
	openssl pkcs12 -export -inkey "$D/k.key" -in "$D/k.crt" -name "$3" -out "$1" -passout "pass:$2" 2>/dev/null
	rm -f "$D/k.key" "$D/k.crt"
}
bekle() {  # $1 ad, $2 beklenen çıkış (0/1), $3 çıktıda aranan, sonra B64 ve PAROLA
	local cikti kod
	cikti="$(SURUM_ANAHTAR_B64="$4" SURUM_ANAHTAR_PAROLA="$5" bash ./anahtar-denetle.sh 2>&1)"; kod=$?
	if [ "$kod" -ne "$2" ] || ! printf '%s' "$cikti" | grep -qF "$3"; then
		echo "  BAŞARISIZ $1: çıkış $kod (beklenen $2), çıktı: $cikti"; KOD=1
	elif printf '%s' "$cikti" | grep -qF -- "$5" && [ -n "$5" ] && [ "${#5}" -gt 3 ]; then
		echo "  BAŞARISIZ $1: parola çıktıda görünüyor"; KOD=1
	else
		echo "  ok  $1"
	fi
}
uret "$D/iyi.p12" 'Deneme12 $x' meydan
uret "$D/ad.p12" 'Deneme12345' baska
uret "$D/tr.p12" 'şifreĞü123' meydan
B_IYI="$(base64 -w0 "$D/iyi.p12")"; B_AD="$(base64 -w0 "$D/ad.p12")"; B_TR="$(base64 -w0 "$D/tr.p12")"
bekle "sır yok"               0 "denetim atlandı"   ""         ""
bekle "doğru parola"          0 "denetimi geçti"     "$B_IYI"  'Deneme12 $x'
bekle "satır kırık base64"    0 "denetimi geçti"     "$(base64 -w76 "$D/iyi.p12")" 'Deneme12 $x'
bekle "yanlış parola"         1 "MEYDAN_SURUM_ANAHTAR_PAROLA bu anahtarın parolası değil" "$B_IYI" 'Yanlis999'
bekle "Türkçe harfli parola"  1 "İngilizce dışı harf" "$B_TR"   'şifreĞü123'
bekle "bozuk base64"          1 "geçerli bir base64" '%%%bozuk***' 'Deneme12 $x'
bekle "kesik anahtar"         1 "açılamadı"          "${B_IYI:0:400}" 'Deneme12 $x'
bekle "yanlış takma ad"       1 "'meydan' takma adı yok (bulunan: baska" "$B_AD" 'Deneme12345'
bekle "parola eksik"          1 "MEYDAN_SURUM_ANAHTAR_PAROLA boş" "$B_IYI" ""
bekle "anahtar eksik"         1 "MEYDAN_SURUM_ANAHTAR_B64 boş" "" 'Deneme12 $x'
echo "İMZA KONTROL $([ $KOD -eq 0 ] && echo GEÇTİ || echo BAŞARISIZ)"
exit $KOD
