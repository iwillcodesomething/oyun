# Sprint 1 raporu: fikirden bağımsız meta katman (2026-11-26)

## Tamamlanan sistemler (her biri ayrı commit)
| # | Sistem | Durum |
|---|---|---|
| 1 | Idle ekonomisi ve büyük sayı (mantis × 10^üs, Türkçe kısaltma) | Tamam |
| 2 | B: günlük çarpan (kişisel 7 gün ortalamasına göre; ×1,0–×3,0; 24 saat; yalnızca yükselir) + kalıcı rekor bonusu | Tamam |
| 3 | C: prestij yalnızca tur hedefleriyle (kişiselleştirilmiş hedef + üretim eşiği); serbest mod kural açılımları | Tamam |
| 4 | Çevrimdışı ilerleme (8 saat sınır, %25 verim, saat geri alma koruması) | Tamam |
| 5 | Ekonomi simülasyonu (5 profil × 30 gün) ve kalibrasyon | Tamam; 5/5 ölçüt geçti |
| 6 | Seri (ücretsiz dondurucu, 7 günlük halka) ve günlük görevler, "Bugünü tamamladın" | Tamam |
| 7 | Oturum ölçümü (yerel analitik; ana metrik) | Tamam |
| 8 | Meta ekranı (ana ekran) ve tur → meta bağlantısı | Tamam |
| 9 | Paylaşılabilir sonuç kartı (görsel + emoji ızgarası) | Tamam; Android paylaşımı cihazda doğrulanmadı |
| 10 | Bildirim altyapısı (planlayıcı + Android alıcısı + Gradle derlemesi) | Tamam; cihazda doğrulanmadı |

## Kabul ölçütleri (ROADMAP Sprint 1 "bitti" tanımı)
| Ölçüt | Sonuç | Kanıt |
|---|---|---|
| Ekonomi: en hızlı ilerleme beceriden; yalnızca idle, prestij açamaz | ✅ | `docs/sim/EKONOMI-SIM.md` (K1–K5) |
| Çevrimdışı ilerleme ve seri saat oynamasıyla sömürülemez | ⚠️ Kısmen | Çevrimdışı: saat geri alma testi geçti. Seri ve günlük tur cihaz saatine bağlı; saat ileri alınarak başka günün turu oynanabilir (risk T4, sunucu saati Sprint 4) |
| Paylaşım kartı en az 3 uygulamaya gider | ⏳ Cihaz gerekiyor | Kart görseli ve metni masaüstünde üretildi ve incelendi. Android yolu Godot'nun resmi JavaClassWrapper örneğine dayanır; görsel ekleme başarısız olursa metin paylaşılır |
| Bildirim izni reddedilince oyun sorunsuz çalışır | ✅ (kod yolu) / ⏳ (cihaz) | İzin yoksa alıcı sessizce çıkar; oyun bildirimsiz tam çalışır |
| Oturum ölçümü ana metriği doğru kaydeder ve dışa aktarır | ✅ (birim) / ⏳ (cihaz) | 30 dk kuralı, gece yarısı bölme, çökme kurtarma testleri; ölçüm ekranından CSV panoya |

## Test özeti
- **Headless testler:** 187 doğrulama x86_64, ARM64 ve ARM32 (qemu) üzerinde geçti.
- **Arayüz duman testi:** Tam tur, tur sonu, paylaşım kartı ve meta ekranı geçti.
- **APK:** Gradle derlemesi, 61 MB.
  - minSdk 24, targetSdk 36, POST_NOTIFICATIONS izni.
  - Bildirim alıcısı manifestte ve dex içinde.
  - Debug imzalı.
  - APK içeriği bağımsız çalıştırıldı; determinizm eşleşti.

## Kod incelemesinde bulunan ve düzeltilen tasarım hataları
1. **Mutlak prestij hedefleri:** Düşük becerili oyuncu hiç prestij yapamıyordu. Hedefler kişiselleştirildi.
2. **Beceri etkisi:** Beceri ilerlemeyi neredeyse hiç etkilemiyordu. Tur ödülü ağırlığı artırıldı, çevrimdışı verim düşürüldü.
3. **İlerlemenin durması:** 3 prestijten sonra ilerleme duruyordu. Prestij seviye çarpanı ve eşik büyümesi yeniden ayarlandı.
4. **Seri hatırlatması:** Türkiye'de seri hatırlatması hiç gönderilemiyordu. Günlük tur 03.00'te kapandığı için hatırlatma sessiz saate düşüyordu. Artık öne çekiliyor.
5. **Bildirim kütüphanesi:** Kütüphane alt klasörde olduğu için APK'ya girmiyordu. `addons/` köküne taşındı.

Kalibrasyon ayrıntısı: `docs/sim/KALIBRASYON.md`

## Doğrulanamayanlar (cihaz gerekiyor)
- Android paylaşım menüsü ve görsel ekleme (MediaStore)
- Bildirim izni diyaloğu, zamanlanmış bildirimin teslimi ve bildirime dokununca oyunun açılması
- Gerçek cihazda performans ve ön plan/arka plan olaylarının oturum ölçümüne yansıması
