# Ekonomi simülasyonu (Sprint 1)

Üretim: `scripts/sim-economy.sh` (headless, gerçek oyun kodu: `MetaGame`). Süre: 30 gün. Değerler: `game/meta/economy_config.gd`.
Skorlar geçici test mekaniğinin aralığına göre modellenmiştir; Sprint 3'te seçilen mekaniğin gerçek dağılımıyla yeniden koşulacak.

| Profil | Oturum/gün | Tur/oturum | Ort. skor | İlk prestij (gün) | 30. gün seviye | Prestij puanı | Tur kazancı payı | Aktif dk/gün |
|---|---|---|---|---|---|---|---|---|
| Yalnızca idle | 3 | 0 | 0 | — | 0 | 0 | %0 | 6.0 |
| Gündelik (orta beceri) | 3 | 3 | 450 | 5 | 7 | 7 | %35 | 9.0 |
| Usta (aynı süre) | 3 | 3 | 900 | 4 | 10 | 10 | %51 | 9.0 |
| Tipik | 4 | 4 | 600 | 4 | 10 | 10 | %48 | 14.7 |
| Yoğun (düşük beceri) | 6 | 8 | 400 | 3 | 11 | 11 | %49 | 38.0 |

## Gün bazında üretim hızı (çarpanlar dahil, /sn)

| Profil | 1. gün | 3. gün | 5. gün | 7. gün | 14. gün | 30. gün |
|---|---|---|---|---|---|---|
| Yalnızca idle | 2,69 B (P0, Σ1,36 Mn) | 54,8 B (P0, Σ1,07 Mr) | 70,6 B (P0, Σ3,41 Mr) | 75,9 B (P0, Σ6,11 Mr) | 79,8 B (P0, Σ16,1 Mr) | 93,3 B (P0, Σ41,3 Mr) |
| Gündelik (orta beceri) | 101 B (P0, Σ671 Mn) | 140 B (P0, Σ7,98 Mr) | 230 B (P1, Σ424 Mn) | 447 B (P1, Σ21,8 Mr) | 5,96 Mn (P3, Σ139 Mr) | 407 Mn (P7, Σ26,6 Tn) |
| Usta (aynı süre) | 116 B (P0, Σ1,54 Mr) | 147 B (P0, Σ12,3 Mr) | 437 B (P1, Σ15,9 Mr) | 84,6 B (P2, Σ6,1 Mn) | 15,8 Mn (P4, Σ924 Mr) | 514 Mn (P10, Σ3,5 Mr) |
| Tipik | 134 B (P0, Σ2,18 Mr) | 169 B (P0, Σ12,9 Mr) | 444 B (P1, Σ21,7 Mr) | 984 B (P2, Σ10,7 Mr) | 26,9 Mn (P5, Σ116 Mr) | 5,13 Mr (P10, Σ225 Tn) |
| Yoğun (düşük beceri) | 137 B (P0, Σ3,38 Mr) | 234 B (P1, Σ471 Mn) | 449 B (P1, Σ35,5 Mr) | 2,08 Mn (P2, Σ72,5 Mr) | 39,8 Mn (P5, Σ3,36 Tn) | 11,6 Mr (P11, Σ452 Tn) |

## Kabul ölçütleri

✅ K1 Yalnızca idle profil prestij yapamadı (seviye 0)
✅ K2 Aynı sürede usta (seviye 10, 10 puan) ≥ gündelik (seviye 7, 7 puan)
✅ K3 Tipik profilde aktif tur dakikası başına kazanç, idle dakikası başına kazancın 5 katından fazla (128×)
✅ K4 Tipik profilde ilk prestij 4. gün (hedef 3–5)
✅ K5 İlerleme 30 gün boyunca sürer: tipik profil 30. günde seviye 10 (hedef ≥ 5)

## Kalibrasyon geçmişi (2026-11-26)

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
