# Sprint 2 otomatik prototip raporu (botlar)

Üretim: `scripts/proto-report.sh`. Her hücre 30 tohumun ortalamasıdır. Bot becerisi 0–1: 1 = kusursuz zamanlama.
**Bu rapor eğlenceyi ölçmez.** Eğlence, öğrenme süresi ve kıl payı hissi telefon testiyle ölçülür (`docs/test/SPRINT2-PROTOTIP-TEST.md`).

## Aday 1 · Tırmanış

| Bot becerisi | Ort. skor | Ort. tur süresi (sn) | Bitirme oranı | Kıl payı / tur |
|---|---|---|---|---|
| 0.2 | 5 | 1.1 | %0 | 1.2 |
| 0.5 | 1668 | 37.5 | %26 | 2.8 |
| 0.8 | 2604 | 59.3 | %90 | 1.9 |
| 1.0 | 1955 | 60.0 | %100 | 0.0 |

## Aday 2 · Ritim koşusu

| Bot becerisi | Ort. skor | Ort. tur süresi (sn) | Bitirme oranı | Kıl payı / tur |
|---|---|---|---|---|
| 0.2 | 524 | 29.0 | %6 | 2.9 |
| 0.5 | 879 | 41.5 | %33 | 4.6 |
| 0.8 | 1173 | 50.2 | %60 | 6.1 |
| 1.0 | 1672 | 66.7 | %100 | 8.6 |

## Aday 4 · Dönerek kaçış

| Bot becerisi | Ort. skor | Ort. tur süresi (sn) | Bitirme oranı | Kıl payı / tur |
|---|---|---|---|---|
| 0.2 | 73 | 4.8 | %0 | 1.1 |
| 0.5 | 761 | 39.3 | %6 | 14.3 |
| 0.8 | 573 | 47.5 | %50 | 0.0 |
| 1.0 | 799 | 60.0 | %100 | 0.0 |

## Ekonomi için not

- Tur ödülü skorla doğrusal ölçeklenir (referans skor 500, `config/economy.json`).
- Adayların skor ölçekleri farklıdır.
- Sprint 3'te seçilen mekaniğin gerçek dağılımına göre referans skor ve prestij hedefleri yeniden ayarlanacak.

## Botlarla bulunan tasarım bulguları

1. **Aday 1: Kusursuz zamanlama, iyi zamanlamadan daha az puan getiriyor** (beceri 1,0: 1955; beceri 0,8: 2604).
   - Neden: Puan kat sayısından gelir. Tam isabeti bekleyen oyuncu daha az kat çıkar.
   - Sonuç: Hız ile isabet arasında bir denge (strateji) var. Bu iyi bir tasarım özelliği olabilir, ama beceri–skor ilişkisi tek yönlü değil.
   - Sprint 3'te karar: tam isabet bonusu artırılabilir.
2. **Aday 4: Orta beceri, iyi beceriden fazla puan alıyor** (0,5: 761; 0,8: 573).
   - Neden: Geç tepki veren bot boşluk kenarlarını sık sıyırıyor (tur başına 14) ve her sıyırma 25 puan.
   - Sonuç: Sıyırma ödülü hayatta kalmaya göre fazla ağır.
   - Sprint 3'te karar: sıyırma puanı düşürülmeli veya sınırlanmalı.
3. **Aday 2: Beceriyle skor düzenli artıyor.** Düşük beceride bile turlar ortalama 29 sn sürüyor. Kıl payı ("Sıyırdın" ve düşüş yüzdesi) tüm beceri düzeylerinde sık.
4. **Skor ölçekleri farklı:** Ortalama skorlar 500–2600 arasında değişiyor; ekonominin referans skoru 500. Seçilen mekaniğe göre yeniden ayar gerekecek (`config/economy.json`).

## Diğer otomatik doğrulamalar
- **Headless testler:** 233 doğrulama x86_64, ARM64 ve ARM32'de geçti. Yeni determinizm referansı (Aday 1, 60 sn, skor 2080) üç mimaride aynı.
- **Aday 2 günlük parkurları:** 400 gün (2026-11-26 → 2027-12-30) geçilebilir. Çözücünün planı oyunda parkuru bitiriyor (`scripts/verify-runner-days.sh`).
- **Aday 4 erişilebilirlik:** Kusursuz bot 40 tohumun hepsinde 60 sn hayatta kaldı.
- **APK içerikleri:** Her APK doğru modülle açılıyor; ekonomi JSON'u dahil; determinizm eşleşiyor.
