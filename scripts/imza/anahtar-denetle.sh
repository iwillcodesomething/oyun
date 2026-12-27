#!/usr/bin/env bash
# Kalıcı sürüm anahtarını derlemenin ağır adımlarından önce açar ve "meydan" takma adını doğrular.
# Girdi (ortam): SURUM_ANAHTAR_B64, SURUM_ANAHTAR_PAROLA (depo sırları). İkisi de boşsa hiçbir şey yapmaz.
# Parola ve anahtar günlüğe yazılmaz; keytool parolayı ortamdan okur (-storepass:env).
# Çıkış: 0 tamam ya da sır yok; 1 sorun (açık Türkçe ::error:: iletisiyle).
set -u
hata() { echo "::error::$1"; exit 1; }

if [ -z "${SURUM_ANAHTAR_B64:-}" ] && [ -z "${SURUM_ANAHTAR_PAROLA:-}" ]; then
	echo "Sürüm anahtarı sırları yok: denetim atlandı."
	exit 0
fi
[ -n "${SURUM_ANAHTAR_B64:-}" ] || hata "MEYDAN_SURUM_ANAHTAR_PAROLA var ama MEYDAN_SURUM_ANAHTAR_B64 boş. İki sır birlikte gerekli (bkz. docs/SURUM-ANAHTARI.md)."
[ -n "${SURUM_ANAHTAR_PAROLA:-}" ] || hata "MEYDAN_SURUM_ANAHTAR_B64 var ama MEYDAN_SURUM_ANAHTAR_PAROLA boş. İki sır birlikte gerekli (bkz. docs/SURUM-ANAHTARI.md)."

if LC_ALL=C printf '%s' "$SURUM_ANAHTAR_PAROLA" | LC_ALL=C grep -q '[^ -~]'; then
	hata "MEYDAN_SURUM_ANAHTAR_PAROLA İngilizce dışı harf (ör. ş, ı, ğ, ü) ya da görünmez karakter içeriyor; Java bu parolayla anahtarı açamaz. Anahtarı yalnız İngilizce harf ve rakamlardan oluşan bir parolayla yeniden üretip iki sırrı da güncelle (bkz. docs/SURUM-ANAHTARI.md)."
fi

GECICI="$(mktemp -d)"
trap 'rm -rf "$GECICI"' EXIT
DOSYA="$GECICI/meydan-surum.keystore"
if ! printf '%s' "$SURUM_ANAHTAR_B64" | tr -d ' \r\n\t' | base64 -d > "$DOSYA" 2>/dev/null || [ ! -s "$DOSYA" ]; then
	hata "MEYDAN_SURUM_ANAHTAR_B64 geçerli bir base64 metni değil. Mac'te 'base64 -i meydan.p12 | pbcopy' çıktısının tamamını sır olarak yapıştır (bkz. docs/SURUM-ANAHTARI.md)."
fi

export MEYDAN_DENETIM_PAROLA="$SURUM_ANAHTAR_PAROLA"
if ! keytool -list -storetype PKCS12 -keystore "$DOSYA" -storepass:env MEYDAN_DENETIM_PAROLA > "$GECICI/liste.txt" 2>&1; then
	hata "Sürüm anahtarı açılamadı: MEYDAN_SURUM_ANAHTAR_PAROLA bu anahtarın parolası değil ya da MEYDAN_SURUM_ANAHTAR_B64 eksik/bozuk yapıştırılmış (.p12 dosyasının base64 hâli olmalı). İki sırrı da aynı anahtardan yeniden ekle."
fi
if ! keytool -list -storetype PKCS12 -keystore "$DOSYA" -storepass:env MEYDAN_DENETIM_PAROLA -alias meydan > "$GECICI/girdi.txt" 2>&1; then
	adlar="$(grep -E ', *(PrivateKeyEntry|trustedCertEntry|SecretKeyEntry)' "$GECICI/liste.txt" | cut -d, -f1 | tr '\n' ' ')"
	hata "Sürüm anahtarında 'meydan' takma adı yok (bulunan: ${adlar:-hiçbiri}). Anahtarı docs/SURUM-ANAHTARI.md'deki komutla (-name meydan) yeniden üret ve MEYDAN_SURUM_ANAHTAR_B64 sırrını güncelle."
fi
grep -q 'PrivateKeyEntry' "$GECICI/girdi.txt" || hata "Sürüm anahtarındaki 'meydan' girdisi özel anahtar değil (yalnız sertifika). Anahtarı docs/SURUM-ANAHTARI.md'deki komutla yeniden üret."
echo "Sürüm anahtarı denetimi geçti: anahtar açıldı, 'meydan' takma adı ve özel anahtar var."
