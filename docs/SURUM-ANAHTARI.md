# Meydan · kalıcı sürüm anahtarı (V6 için, Ekrem'in onayıyla)

Test APK'ları depodaki herkese açık test anahtarıyla imzalanır. Gerçek sürüm (`v*` etiketi, ör. `v1.0.1`)
kalıcı ve gizli bir anahtar ister; anahtar depoda **asla** durmaz, yalnız GitHub sırlarında durur.
Bu sunucu sırları yazamaz; sırları depo sahibi ekler. Sırlar yoksa `v*` derlemesi bilerek başarısız olur.

## 1. Anahtarı üret (Mac Terminal, Java gerekmez)
```
openssl req -x509 -newkey rsa:2048 -keyout meydan.key -out meydan.crt -days 10000 -nodes -subj "/CN=Meydan"
openssl pkcs12 -export -inkey meydan.key -in meydan.crt -name meydan -out meydan.p12
base64 -i meydan.p12 | pbcopy
```
İkinci komut bir parola sorar; bu parolayı bir yere yaz. Parola yalnız İngilizce harf ve rakamlardan oluşsun, en az 8 karakter
(ş, ı, ğ, ü, ö, ç gibi Türkçe harf kullanma): openssl Türkçe harfli parolayı uyarısız kabul eder, ama derlemedeki Java anahtarı bu parolayla açamaz. Üçüncü komut anahtarı panoya kopyalar.
`meydan.p12` dosyasını ve parolayı güvenli bir yerde sakla: kaybolursa sonraki sürümler eski kurulumun üstüne kurulamaz.
`meydan.key` dosyasını sil.

## 2. GitHub'a iki sır ekle
Depo → Settings → Secrets and variables → Actions → New repository secret:
- `MEYDAN_SURUM_ANAHTAR_B64`: panodaki metin
- `MEYDAN_SURUM_ANAHTAR_PAROLA`: parolan

Takma ad (alias) `meydan` olmalı; yukarıdaki komut bunu ayarlar.
Sırlar eklendikten sonraki ilk derleme, ağır adımlardan önce anahtarı açıp denetler; parola yanlışsa, Türkçe harf içeriyorsa,
base64 metni eksik ya da takma ad farklıysa hangi sırrın sorunlu olabileceğini yazıp birkaç saniyede durur.

## 3. Sürüm etiketi
`v1.0.1` gibi bir etiket gönderilince derleme sürüm APK'sını kalıcı anahtarla imzalar ve Actions ekine koyar.
Etiket GitHub'da "Releases → Draft a new release" sayfasından sürümle birlikte açılırsa, derleme bitince APK
"Meydan-<sürüm>.apk" adıyla o sürüme kendiliğinden eklenir (test anahtarıyla imzalıysa eklenmez, derleme durur).
GitHub sürümünü yayınlamak Ekrem'in onayını ister.

Not: Kalıcı anahtarla imzalı sürüm, test anahtarlı APK'nın üstüne kurulamaz (imza farklı); ilk sürümde test sürümünü kaldırmak gerekir.
