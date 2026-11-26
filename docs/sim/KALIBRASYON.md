# Ekonomi kalibrasyon geçmişi

Güncel simülasyon raporu: `docs/sim/EKONOMI-SIM.md` (`scripts/sim-economy.sh` her çalıştırmada yeniden üretir).

## Sprint 1 (2026-11-26)

| Tur | Sorun | Değişiklik |
|---|---|---|
| 1 | İlk prestij 1. günde; düşük becerili profil hiç prestij yapamıyor (mutlak skor hedefi erişilemez) | Prestij hedefleri kişiselleştirildi: kişisel ortalama × 1,10, mutlak merdivenle sınırlı |
| 2 | Hedef çarpanı seviyeyle büyüyünce usta profil için erişilemez oldu | Hedef çarpanı sabit (1,10); zorluk artışı üretim eşiğinden gelir |
| 3 | Üretim 1. günden sonra durağanlaşıyor | Üretici başına her 25 adette ×2 kilometre taşı |
| 4 | Beceri ilerlemeyi neredeyse hiç etkilemiyor (tur kazancı payı %2–5) | Tur ödülü 120 → 1200 sn üretim karşılığı; çevrimdışı verim %50 → %25 |
| 5 | 3 prestijten sonra ilerleme duruyor | Her prestij seviyesi kalıcı ×2; eşik büyümesi ×3/seviye; eşik tabanı 1,5e10 |

**Sonuç:**
- 5 kabul ölçütü geçti.
- Tur kazancının toplam kazançtaki payı tipik profilde %48'e çıktı.
- Aktif oyun dakikası, idle dakikasından yaklaşık 128 kat verimli.

**Sınırlar:**
- Skor dağılımı, geçici test mekaniğine göre varsayılmıştır.
- Oyuncu davranışı (oturum saatleri, satın alma stratejisi) modeldir; gerçek davranış değildir.
- Sprint 3'te seçilen mekaniğin gerçek skor dağılımıyla yeniden koşulacak.

## Sprint 2 (2026-11-26)

| Değişiklik | Gerekçe | Sonuç |
|---|---|---|
| Ayarlar `game/config/economy.json` dosyasına taşındı | Kullanıcı kararı: değerler JSON'da | Kod değişmeden ayar yapılabilir; APK'ya `include_filter` ile dahil |
| Çevrimdışı sınır: 4 saat başlangıç, prestij seviyesi başına +1 saat, en fazla 12 saat | Kullanıcı kararı | K1–K5 yine geçti. Tipik profil ilk prestij 4. gün, 30. günde seviye 10 |
| Yeni ölçüt K6: günde 3+ oturum ödüllendirilmeli | Kullanıcı ek ölçütü | Aynı günlük tur sayısı ile 4 oturum → seviye 10, 2 oturum → 9, tek oturum → 7. Geçti |

**K6 yorumu:** Simülasyonda oturum sayısı bir girdidir. Ölçüt bu yüzden "ekonomi günde 3+ oturumu ödüllendiriyor mu?" sorusuna dönüştürüldü. Gerçek günlük oturum sayısı ancak cihazdaki yerel analitikle ölçülebilir.
