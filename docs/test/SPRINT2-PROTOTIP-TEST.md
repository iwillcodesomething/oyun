# Sprint 2 prototip test formu (telefon)

**Kural:** Sprint 2 prototip değerlendirmesi telefon testi olmadan tamamlanmış sayılmaz (kullanıcı kararı 6).

| Cihaz | Rol |
|---|---|
| Samsung Galaxy S25+ (Android 17) | Ön test |
| Orta segment cihaz (bekleniyor) | Performans kabulü |

## Kurulum
- Üç APK ayrı uygulamadır; aynı anda kurulabilir. Kurulum adımları: `docs/test/APK-KURULUM.md`.

| Dosya | Uygulama adı | Kontrol |
|---|---|---|
| `prototip-aday1-tirmanis.apk` | P2 Aday 1 Tırmanış | Dokun: üstteki platform altına gelince zıpla |
| `prototip-aday2-kosu.apk` | P2 Aday 2 Koşu | Dokun: zıpla |
| `prototip-aday4-donus.apk` | P2 Aday 4 Dönüş | Ekranın sol / sağ yarısına basılı tut: dön |

- Uygulamalar meta (üretim) ekranında açılır. **Serbest tur** veya **Günün turu** ile oynanır.
- Ayarlar: üretim ekranında en alttaki "Menü".
- Gerekirse: Ölçüm ekranı → **Analitiği panoya kopyala (CSV)**.

## Her prototip için (en az 10 tur oynadıktan sonra)

| Soru | Aday 1 | Aday 2 | Aday 4 |
|---|---|---|---|
| E1. Eğlence (1–5) | | | |
| E2. 10. turdan sonra "bir tur daha" oynamak istedin mi? (evet/hayır) | | | |
| Ö1. İlk başarılı tura kadar geçen süre (yaklaşık sn veya tur sayısı) | | | |
| Ö2. Kuralı açıklama okumadan anladın mı? (evet/kısmen/hayır) | | | |
| K1. Kıl payı anı (ağır çekim + yüzde / "Sıyırdın" / "Kenar") fark ediliyor mu? (1–5) | | | |
| K2. Kıl payı "neredeyse oluyordu, bir daha" hissi veriyor mu? (1–5) | | | |
| K3. Kıl payı ağır çekimi rahatsız edici mi? (evet/hayır) | | | |
| D1. Dokunuşta gecikme hissi var mı? (evet/hayır) | | | |
| O1. Ortalama oturum süresi (dk). Ölçüm ekranında "Bugün: … dk oyun" ÷ oturum sayısı | | | |
| O2. Oturum başına tur sayısı (ölçüm ekranından) | | | |
| H1. Hata, donma, çökme (varsa kısaca) | | | |

## Karşılaştırma
| Soru | Cevap |
|---|---|
| En çok hangisine geri dönmek istersin? | |
| Hangisi arkadaşına sonuç kartı göndermeye en uygun? | |
| Hangisini 5 dakikadan fazla oynadın? | |

## Sistem kontrolleri (bir prototipte yapılması yeterli)
| # | Kontrol | Sonuç |
|---|---|---|
| S1 | Ölçüm ekranı → Determinizm kontrolü: **"EŞLEŞTİ · skor 2080 · karma 1362036409"** | |
| S2 | Günün turu bitince **Paylaş**: sistem paylaşım menüsü açılıyor mu, görsel ekli mi? | |
| S3 | Tur sonunda "Seri bitmeden haber ver" → izin diyaloğu çıkıyor mu? | |
| S4 | Ayarlar → **Bildirim testi**: bildirim geliyor mu, dokununca oyun açılıyor mu? | |
| S5 | Üretim ekranındaki "Yeni günlük tur … sonra · 03.00" geri sayımı doğru mu? | |
| S6 | Uygulamayı kapatıp 10 dk sonra açınca "Sen yokken: +…" mesajı geliyor mu? | |

## Otomatik raporla birlikte okunmalı
`docs/test/SPRINT2-OTOMATIK.md`: Bot skor dağılımları ve iki tasarım bulgusu (Aday 1'de hız/isabet dengesi, Aday 4'te sıyırma ödülünün ağırlığı).

---

## Sonuçlar: 2026-11-26 · S25+ (Android 17) · kullanıcı testi

| Soru | Aday 1 Tırmanış | Aday 2 Koşu | Aday 4 Dönüş |
|---|---|---|---|
| E1 Eğlence | 1–2 (sıkıcı) | Sıkıcı. Kullanıcı: "aşırı sıkıcı, aşırı basit görünüyor, Chrome Dino'nun aynısı" | Sorulmadı (kullanıcı: "her bir prototip aşırı sıkıcı") |
| E2 Bir tur daha | Hayır | "Asla, 1 tur bile fazla geldi" | — |
| Ö2 Anlaşılırlık | Birkaç denemede | Anlaşılır ama özgün değil | — |
| K1–K3 Kıl payı | Rahatsız edici | Rahatsız edici | — |

**Karar etkisi:**
- Üç prototip de Sprint 2'nin temel sorusunda ("bu mekanik eğlenceli mi?") başarısız.
- Hiçbiri cilalanmaya aday değil.
- Kıl payı ağır çekimi her iki test edilen prototipte rahatsız edici bulundu.

**Kök neden değerlendirmesi (Claude):**
1. **Hiç oyun hissi yok:** Prototipler "görsel cila yok" kuralıyla çıplak greybox olarak yazıldı. Ses, animasyon, parçacık, ekran sarsıntısı ve vuruş hissi yok. Bu hâlde her mekanik ölü görünür ve "eğlenceli mi?" sorusu adil test edilemez.
2. **Mekanikler özgün değil:** Adaylar teknik kısıtlara (tek başparmak, determinizm, kıl payı) göre seçildi. Eğlence ve özgünlük ilk ölçüt olmadı. Sonuç tanıdık tek dokunuş türleri oldu; Aday 2 açıkça Chrome Dino'ya benziyor.
3. **Ağır çekim akışı bozuyor:** Kıl payını vurgulamak için her olayda 0,6 sn ağır çekim kullanıldı. Kısa turlarda akışı kesiyor.
