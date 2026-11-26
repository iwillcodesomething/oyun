# Sprint 0 ön test formu (Samsung Galaxy S25+, Android 17)

> **ÖN TEST:** Bu cihazda alınan performans değerleri kabul için kullanılmaz. Performans kabulü orta segment cihazda verilecek (ROADMAP 6.0).

**Hazırlık:**
- Kurulum adımları: `docs/test/APK-KURULUM.md`.
- Ana menüde **Ölçüm ekranı: açık** yapın. Ölçüm paneli ekranın altında görünür.

## A. İşlev (Prototip uygulaması)
| # | Kontrol | Sonuç (evet/hayır + not) |
|---|---|---|
| A1 | Uygulama açılıyor, menü görünüyor | |
| A2 | "Günün turu" 30 sn sürüyor ve tur sonu ekranı geliyor | |
| A3 | Dokunuş anında karşılık veriyor (gecikme hissi var mı?) | |
| A4 | Bölgenin hemen dışında durdurunca ağır çekim ve turuncu yüzde (ör. "%87") görünüyor | |
| A5 | Tur sonu ekranında skor, rekor satırı ve kıl payı özeti doğru | |
| A6 | "Tekrar" yeni tur başlatıyor; "Menü" ve telefonun geri hareketi menüye dönüyor | |
| A7 | Uygulamayı kapatıp açınca rekorlar korunuyor | |
| A8 | "Modül: Sahte modül" seçip tur oynayınca 5 sn'lik sahte modül çalışıyor (modül değiştirme testi) | |
| A9 | Ölçüm panelinde **Determinizm kontrolü** → **"EŞLEŞTİ · skor 740 · karma 1389940746"** yazıyor | |

## B. Ölçümler (ölçüm ekranından, 1 tam turdan sonra okuyun)
| Ölçüt | Prototip (Compatibility) | Prototip Vulkan (Mobile) |
|---|---|---|
| FPS | | |
| %1 en düşük | | |
| Kare süresi (ms) | | |
| Bellek / en yüksek (MB) | | |
| Video belleği (MB) | | |
| Açılış → ilk sahne (ms) | | |
| Arka uç satırı (aynen) | | |
| Cihaz satırı (aynen) | | |

En kolay yol: Her iki uygulamada tur sonunda ölçüm panelinin ekran görüntüsünü almak.

## C. İzlenim (1–5)
| Soru | Puan / not |
|---|---|
| İki uygulama arasında görsel veya akıcılık farkı fark ettiniz mi? | |
| Kıl payı ağır çekimi anlaşılır mı, rahatsız edici mi? | |
| Yazı boyutları okunaklı mı? | |
| Gördüğünüz hata, donma veya çökme | |

---

## Sonuçlar

### 2026-11-26 · S25+ (Android 17) · ön test
- **Kullanıcı bildirimi:** "çalışıyor". Uygulama telefonda açılıyor ve çalışıyor (A1).
- **Henüz bildirilmeyenler:**
  - A2–A9 maddelerinin ayrı ayrı sonucu
  - Determinizm kontrolü sonucu (A9)
  - B tablosu ölçümleri (iki arka uç)
  - C izlenimleri
