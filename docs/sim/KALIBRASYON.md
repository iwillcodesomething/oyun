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
