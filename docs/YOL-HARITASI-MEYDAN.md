# Meydan · güncel yol haritası

- **Tarih:** 2026-12-22. Kökteki `ROADMAP.md` erken sprintlerin (tür seçimi, Kural Dışı) tarihçesi olarak kalır; Meydan için geçerli plan bu dosyadır.
- **Hedef:** Meydan'ın gerçek ve çalışan bir sürümü (ön sürüm değil). Sürüm, main'e birleştirme, depo görünürlüğü, varsayılan dal ve sır (secret) ekleme Ekrem'in onayıyla.
- **Sınırlar:** dış API/sunucu yok, internet izni yok, yeni sistem/panel/görev zinciri yok. Her adım taslak PR #1'de (`claude/oyun-roadmap`).
- **Süreler tahmindir** ve Claude çalışma süresini gösterir; Ekrem'in telefon testini beklemek dahil değildir.

| Aşama | Hedef | Çıktı | Kabul ölçütü | Tahmini süre |
|---|---|---|---|---|
| **M1.0** Cihaz kapısı | 1.0.0 test APK'sı S25+'ta çalışıyor mu? | Ekrem'in `docs/test/CIHAZ-TESTI.md` A–F yanıtı | A–F maddeleri yanıtlanmış; bozuk maddeler numarasıyla yazılmış | Ekrem: 15 dk |
| **M1.1** Bekleme dönemi | Test beklerken ölçülebilir ve daha iyi görünen sürüm | Uygulama içi ölçüm kaydı ("Ölçümü kopyala"), dinamik çözünürlük, ağaç/arka blok/tank iyileştirmesi, `v*` etiketinde kalıcı anahtarla imzalı derleme hazırlığı | Testler yeşil; çöküş sonrası ≤ 903 çizim / ≤ 840 gölge çizimi; önce/sonra görüntüleri; APK 1.0.0'ın üstüne kurulur | 4–6 saat |
| **M1.2** Telefon düzeltmeleri | M1.0'da çıkan sorunları kapatmak | Düzeltilmiş APK, güncel CIHAZ-TESTI | A–F hepsi ✓; ölçüm kaydında %1 en düşük ≥ 45 FPS | 2–8 saat (bulguya göre) |
| **K1** Karar kapısı | "Bir tur daha oynamak istedin mi?" | Ekrem'in yanıtı (MEYDAN-TEST.md 2. soru) | Evet → V2; hayır → nedeni yazılır, V2 o nedene göre değişir | Ekrem: 1 dk |
| **V2** "Bir tur daha" döngüsü | Tur sonu → yeni tur isteği | Tur sonu kartı (hasar, en iyi, manşet), tek dokunuşla yeni tur, günlük tohumlu hedef binası | Tur sonundan yeni tura ≤ 2 dokunuş; 3 tur arka arkaya hatasız | 6–10 saat |
| **V3** İkinci mekân / yıkım çeşitliliği | Tekrar hissini kırmak | İkinci meydan düzeni (ör. çarşı) veya yeni yıkım türleri (köprü, kule) | İki düzen de cihaz testinde ≥ 45 FPS %1 en düşük; yıkım görüntüleri onaylı | 8–14 saat |
| **V4** Sade kalıcı ilerleme | Oyuncuya geri dönme nedeni | En iyi hasar, toplam yıkım, açılan tank boyası gibi 2–3 kalıcı değer (yerel kayıt) | Kayıt bozulmaya dayanıklı; sıfırlama menüden | 4–6 saat |
| **V5** Cila, ses, ilk 30 saniye | İlk izlenim | Açılış anı, ses dengesi, titreşim, ilk atış rehberi | İlk 30 sn'de ilk bina yıkılıyor; sesler ayarlanabilir | 6–8 saat |
| **V6** Yayın hazırlığı | Gerçek sürüm | Kalıcı anahtarla imzalı `v1.x` derlemesi, sürüm notları, gizlilik notu (veri toplanmaz), mağaza görselleri | Ekrem'in onayıyla GitHub sürümü; Play için ayrı karar | 3–5 saat |

## M1.1 ayrıntısı
1. **Ölçüm kaydı:** kare süresi yüzdelikleri (p50/p95/p99), %1 en düşük FPS, düşük grafiğe geçiş anı, pil yüzdesi ve ısı durumu (Android, varsa). MENÜ → "Ölçümü kopyala" panoya kısa bir metin koyar; Ekrem sohbete yapıştırır. İnternet yok.
2. **Dinamik çözünürlük:** 3B çözünürlük kare süresine göre %60 ile ekranın gerçek çözünürlüğü arasında kendiliğinden ayarlanır.
3. **Görünüm:** ağaç taçları, arka sokak blokları ve tank modeli; yalnız CC0 kaynaklar ya da kodla üretim.
4. **Sürüm derlemesi:** `v*` etiketi kalıcı anahtar sırları yoksa derlemeyi reddeder; varsa sürüm (release) APK'sı üretir. Sırları Ekrem ekler.
