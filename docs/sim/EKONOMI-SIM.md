# Ekonomi simülasyonu (Sprint 1)

Üretim: `scripts/sim-economy.sh` (headless, gerçek oyun kodu: `MetaGame`). Süre: 30 gün. Değerler: `game/meta/economy_config.gd`.
Skorlar geçici test mekaniğinin aralığına göre modellenmiştir; Sprint 3'te seçilen mekaniğin gerçek dağılımıyla yeniden koşulacak.

| Profil | Oturum/gün | Tur/oturum | Ort. skor | İlk prestij (gün) | 30. gün seviye | Prestij puanı | Tur kazancı payı | Aktif dk/gün |
|---|---|---|---|---|---|---|---|---|
| Yalnızca idle | 3 | 0 | 0 | — | 0 | 0 | %0 | 6.0 |
| Gündelik (orta beceri) | 3 | 3 | 450 | 6 | 7 | 7 | %35 | 9.0 |
| Usta (aynı süre) | 3 | 3 | 900 | 5 | 10 | 10 | %47 | 9.0 |
| Tipik | 4 | 4 | 600 | 4 | 10 | 10 | %46 | 14.7 |
| Yoğun (düşük beceri) | 6 | 8 | 400 | 4 | 11 | 11 | %48 | 38.0 |
| Tipik, 2 oturum (aynı tur sayısı) | 2 | 8 | 600 | 5 | 9 | 9 | %48 | 14.7 |
| Tipik, tek oturum (aynı tur sayısı) | 1 | 16 | 600 | 6 | 7 | 7 | %69 | 14.7 |

## Gün bazında üretim hızı (çarpanlar dahil, /sn)

| Profil | 1. gün | 3. gün | 5. gün | 7. gün | 14. gün | 30. gün |
|---|---|---|---|---|---|---|
| Yalnızca idle | 1,65 B (P0, Σ726 B) | 46,3 B (P0, Σ411 Mn) | 63,6 B (P0, Σ1,63 Mr) | 69,2 B (P0, Σ3,11 Mr) | 73,4 B (P0, Σ8,71 Mr) | 83,3 B (P0, Σ23 Mr) |
| Gündelik (orta beceri) | 96 B (P0, Σ532 Mn) | 134 B (P0, Σ5,72 Mr) | 155 B (P0, Σ12,1 Mr) | 387 B (P1, Σ5,18 Mr) | 2,39 Mn (P2, Σ82,5 Mr) | 363 Mn (P7, Σ4,42 Tn) |
| Usta (aynı süre) | 111 B (P0, Σ1,25 Mr) | 141 B (P0, Σ9,74 Mr) | 391 B (P1, Σ4,79 Mr) | 473 B (P1, Σ33,5 Mr) | 14,8 Mn (P4, Σ349 Mr) | 514 Mn (P10, Σ3,5 Mr) |
| Tipik | 132 B (P0, Σ1,96 Mr) | 165 B (P0, Σ10,9 Mr) | 422 B (P1, Σ14 Mr) |  (P2, Σ) | 15,7 Mn (P4, Σ1,08 Tn) | 5,15 Mr (P10, Σ239 Tn) |
| Yoğun (düşük beceri) | 137 B (P0, Σ3,38 Mr) | 163 B (P0, Σ14,9 Mr) | 440 B (P1, Σ27,7 Mr) | 1,08 Mn (P2, Σ36 Mr) | 38,7 Mn (P5, Σ2,3 Tn) | 11,2 Mr (P11, Σ334 Tn) |
| Tipik, 2 oturum (aynı tur sayısı) | 117 B (P0, Σ1,24 Mr) | 150 B (P0, Σ8,64 Mr) | 297 B (P1, Σ1,01 Mr) | 419 B (P1, Σ23 Mr) | 6,1 Mn (P3, Σ348 Mr) | 2,16 Mr (P9, Σ78,8 Tn) |
| Tipik, tek oturum (aynı tur sayısı) | 115 B (P0, Σ973 Mn) | 150 B (P0, Σ7,18 Mr) | 163 B (P0, Σ14,2 Mr) | 404 B (P1, Σ12,1 Mr) | 2,16 Mn (P2, Σ112 Mr) | 189 Mn (P7, Σ2,51 Tn) |

## Kabul ölçütleri

✅ K1 Yalnızca idle profil prestij yapamadı (seviye 0)
✅ K2 Aynı sürede usta (seviye 10, 10 puan) ≥ gündelik (seviye 7, 7 puan)
✅ K3 Tipik profilde aktif tur dakikası başına kazanç, idle dakikası başına kazancın 5 katından fazla (118×)
✅ K4 Tipik profilde ilk prestij 4. gün (hedef 3–5)
✅ K5 İlerleme 30 gün boyunca sürer: tipik profil 30. günde seviye 10 (hedef ≥ 5)
✅ K6 Günde 3+ oturum ödüllendirilir: 4 oturum seviye 10 > 2 oturum seviye 9 ≥ tek oturum seviye 7 (aynı tur sayısı; hedef 4 oturum ≥ tek × 1,2)

Not: K6'da oturum sayısı simülasyon girdisidir. Ekonominin günde 3+ oturumu ödüllendirdiğini gösterir; oyuncuların gerçekten günde 3+ oturum açtığı ancak cihazdaki analitikle (ölçüm ekranı / CSV) ölçülebilir.
