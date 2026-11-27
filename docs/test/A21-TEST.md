# A2.1 · Oynanabilirlik test formu (önce telefon)

- **Dosya:** `absurdiye-a21-arm64.apk` (uygulama adı **Kural Dışı 3D**; öncekinin üstüne kurulur).
- **Amaç:** Tek soru: **Telefonda rahat oynanıyor mu?** Yeni özellik yok; kontrol, hata ve anlaşılırlık düzeltmeleri var.
- **İlk açılışta rehber başlar** (6 adım: yürü, karpuz al, fırlat, arabaya bin, sür, in). Atlayabilirsin; ayarlardan (sağ üstteki dişli) yeniden başlatılır.

## Değişenler
- **Düğmeler ekranın fiziksel boyutuna göre büyüdü.** Solda her zaman görünen büyük joystick. Sağda **tek ana düğme**: ne yapabiliyorsan onu gösterir (TUT, AT, BİN, KORNA, ATEŞ). Yanında ZIPLA (araçta İN), üstünde küçük DANS.
- **Kamera:** Yürürken sabit; sürüklemen gerekmez. Araçta arkaya geçer.
- **Radar kalktı;** gerektiğinde ekranda tek bir hedef oku çıkar.
- **POV** ayarlarda (dişli).
- **Zabıta hatası düzeltildi:** Yalnızca senin çıkardığın kaos aranma yazar; botların kaosu sana yazılmaz. **Yasal dans aranma vermez.**
- **Darbe adım adım:** DARBE'ye basınca "1/2 oku izle, saraya git"; sarayda gökyüzüne uzanan altın ışık sütunu; çemberin içindeyken ortada büyük geri sayım.
- **İlk kez gerektiğinde açıklama kartları:** aday olabilirsin, darbe yapabilirsin, başkansın.

## Sorular (önce telefonda, sonra istersen tablette)
| # | Soru | Cevap |
|---|---|---|
| K1 | Telefonda rahat oynanıyor mu? (1–5) | |
| K2 | Düğme boyutları telefonda yeterli mi? Yanlış düğmeye basıyor musun? | |
| K3 | Ana düğmenin değişmesi (TUT/AT/BİN) anlaşılır mı? | |
| R1 | Rehberi bitirebildin mi? Takıldığın adım? | |
| R2 | Araba sürebildin mi? Nasıldı? (1–5) | |
| Z1 | Zabıta artık sebepsiz geliyor mu? | |
| D1 | Darbeyi bu kez yapabildin mi? Anlaşılır mıydı? | |
| U1 | Arayüz hâlâ "dandik" mi? En çok hangi kısım? | |
| E1 | Eğlence (1–5) | |
| F1 | FPS kaç (sol altta)? Takılma? | |
| X1 | Hata, donma, çökme | |

---

## Sonuçlar: 2026-11-27 · kullanıcı testi
| Soru | Cevap |
|---|---|
| K1 Telefonda rahatlık | **3** |
| R2 Araba | Sıkıntılı: **sürekli takılma** ve **kamera** |
| D1 Darbe | **Evet, anlaşılır** ✅ |
| Takılma (yaya + araç) | **Takipçilere, vatandaşlara/botlara, binalara/ağaçlara** sürekli takılıyorum |
| Tank nişanı | "Çok kötü, aşırı zor". Tercih: **ekrana dokun, oraya ateşlesin** |
| U1 Arayüz | Hâlâ dandik |
| Karar | Kullanıcı: "Düzelttikten sonra A3'e geçeceğiz." |

**Düzeltme planı (A2.2):**
1. Yaya ve araç insanlara (takipçi, vatandaş, bot) fiziksel olarak takılmaz: içlerinden geçer, onlar kenara çekilir; araç çarptığı insanı yakınlıkla devirir.
2. Araç duvara ve ağaca yapışmaz, kayarak geçer (sürtünmesiz sürüş); ağaç çarpışması yuvarlak.
3. Araçta kamera dönmez (yürürken olduğu gibi sabit); joystick yönü = gidilecek yön.
4. Tank: ekrana dokunduğun yere ateşler (top oraya düşer); ATEŞ düğmesi en yakın hedefe.
5. Karpuz parçaları gibi küçük enkaz kimseye takılmaz.

## A2.2 düzeltmeleri (2026-11-27) · `absurdiye-a22-arm64.apk`
- **Takılma:** Oyuncu insanların (takipçi, vatandaş, bot) içinden geçer, onlar kenara çekilir. Araç insanlara takılmaz, önündekileri devirir. Sürülen araç duvara yapışmaz, kayar. Ağaçların çarpışması yuvarlak. Karpuz parçası ve moloz kimseye takılmaz.
  - Ölçüm (`tests/olc_takilma.gd`): 12 takipçi + 6 vatandaş arasında 2 sn'de 13,8 m (engelsiz 14,4 m).
- **Araç kamerası:** Dönmez; yürürken olduğu gibi sabit. Joystick yönü = gidilecek yön.
- **Tank:** Ekranda joystick dışında herhangi bir yere dokun → tank oraya ateşler (top dokunduğun noktaya düşecek şekilde hesaplanır; kırmızı X işareti). ATEŞ düğmesi en yakın hedefe kilitlenir.

| # | Soru | Cevap |
|---|---|---|
| A1 | Artık yürürken / sürerken takılıyor musun? | |
| A2 | Araba sürmek şimdi nasıl? (1–5) | |
| A3 | Tankla dokunarak ateş etmek kolay mı? (1–5) | |
| A4 | Telefonda rahatlık (1–5) | |

### A2.2 sonuçları (2026-11-27)
| Soru | Cevap |
|---|---|
| A1 Takılma | **Azaldı** (bitmedi) |
| A2 Araba | **3** · sebepler: hâlâ takılıyor, yönetim hissi, yapılacak şey yok, şehir küçük |
| A3 Tank dokunarak ateş | **4–5** ✅ |
| A4 Telefonda rahatlık | **4–5** ✅ (A2.1 öncesi 1–2, A2.1'de 3) |
| Arayüz yönü | "Örneklerle betimle, seçemedim" → Claude görsel örnekler hazırlıyor |

## A3.1 · Manşet arayüzü (2026-11-27) · `absurdiye-a31-arm64.apk`
Kullanıcı seçimi: C (Manşet), "ekranın mümkün olduğunca azını kaplasın".
- Üstte tek satırlık gazete şeridi (izlenme · başkan + seçim · süre + aranma) ve altında ince yasa bandı: dikeyde ~%9, yatayda ~%11.
- Ana düğme kırmızı mühür; ZIPLA, DANS, İN krem kâğıt + siyah çerçeve (dans yasaksa kırmızı). Siyasi düğme (ADAY OL / DARBE / YÖNETİM) eğik kırmızı damga.
- Canlı video, nüfuz ve takipçi şeridin altında küçük kupürler; gündem tek damga ("GÜNDEM 1/3"), dokununca liste açılır.
- Rehber, kartlar, oy pusulası, seçim sonuçları, başkanlık makamı: gazete sayfası/kupür görünümü.

| # | Soru | Cevap |
|---|---|---|
| M1 | Arayüz artık "dandik" mi? (1–5) | |
| M2 | Ekranın üstü çok yer kaplıyor mu? | |
| M3 | Yazılar telefonda okunuyor mu? | |
