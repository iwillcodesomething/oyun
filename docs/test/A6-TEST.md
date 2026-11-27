# A6 + Çekirdek test formu · `absurdiye-a6-arm64.apk`

A5.1 testinin bulguları (P1–P28) ve A6 (meclis, kanun, bütçe) tek sürümde. Kararlar: `docs/ISTEKLER.md` M1–M6 ve Q1–Q7.

## Ne değişti
### Sade arayüz (P19–P23)
- **MENÜ** (sağ üst): gündem, harita, inşa ve ayarlar burada. Ekrandaki küçük ayar ve bayrak düğmeleri kalktı.
- **Görev kartı** adım değişince 6 sn açık kalır, sonra tek satıra iner. Dokununca yeniden açılır.
- Mini harita küçüldü. Dünyadaki yazılar (tabelalar, isimler) yalnız yakındayken görünür. "KAPI" yazısı kalktı.
- **Kartlar** 4,5 sn'lik bir manşet bandına dönüştü ve oyunu durdurmaz. Ekranda en fazla 1 bildirim olur.

### Başkanlık ve meclis (P25, A6)
- **MECLİS binası** sarayın yanında, kapısında **MECLİS** düğmesi var.
- **8 koltuk:** nüfuzu 25 ve üstü olan herkes milletvekili.
- **Kanun kurucu (EKSTRA KANUN):** KİM (herkes, esnaf, polis, gazeteci, memur, ev sahipleri, muhalefet) → NE (dans, zıplamak, karpuz taşımak, araba kullanmak, ev kurmak, havai fişek) → SÜRE → YAPTIRIM (yasak / 10 P vergi / zorunlu). Sonra **MECLİSE GÖNDER**.
- **Oylama 20 sn sürer.** Milletvekiliysen ekranda **EVET / HAYIR** bandı çıkar. Botlar kendi eğilimlerine göre oy verir. Bot başkan da kanun teklif eder.
- **Kanun herkesi bağlar, başkan dahil:**
  - Yasaksa aranırsın.
  - Vergiyse her yapışta 10 P ödersin.
  - Zorunluysa 60 sn içinde yapmazsan aranırsın.
- Geçen kanun **şehirde sarı panolarla** görünür. Yasa bandında "+N KANUN" yazar.
- **Bütçe** (YÖNETİM → EKONOMİ · BÜTÇE): vergi gelirini polis, belediye ve TV arasında dağıt. Polis payı yoldaki devriye arabası sayısını, belediye payı yıkılan binaların yeniden yapılma hızını, TV payı başkanın dakikalık nüfuzunu belirler.

### Kaos ve his (P26, P28)
- **EYLEM** düğmesi (eski DANS) bir satır açar:
  - **DEVİR:** arabanın yanındaysan arabayı ters çevirir.
  - **DANS**
  - **MİTİNG:** 6 sn slogan atarsın, çevrendekiler toplanır, nüfuz kazanırsın.
  - **AFİŞ:** 5 P'ye "BENİ SEÇ" afişi asarsın.
  - **FİŞEK**
- **Vuruş hissi:** kamera sarsıntısı, çok kısa duraklama, parçacık ve kısa flaş. Kademeli: kırılma küçük, çarpma ve kaza orta, devirme, patlama ve yıkım büyük.

### Yaşayan şehir (P6, P10–P14)
- **Sokak olayları:** 30–45 sn'de bir yakınında kavga, protesto, kaza, seyyar karpuzcu ya da düğün konvoyu çıkar. Mini haritada sarı nokta olarak görünür; yanına gidince izlenme ve nüfuz kazanırsın.
- **Semt işleri:** semte ilk girişte duyurulur. Liman'da kaçak mal (sandığı karaborsaya taşı), Sanayi'de grev (fabrika önünde miting), Gecekondu'da yıkım direnişi (kepçenin önünde 10 sn dur).
- **Bina çeşitliliği:** çarşıda renkli apartman blokları, gökdelenlerde cam kuleler.

### Ulaşım ve akıcılık (P7–P9, P24)
- **Bekleme kısaldı:** her hatta 6 araç var, duraklarda ortalama bekleme 13,5 sn (önce 40 sn'nin üstüne çıkabiliyordu).
- **Yolculukta ×4 düğmesi:** araç 4 kat hızlı gider. Yine yol üzerinden; ışınlanma yok.
- Şoför, dolmuşçu ve tramvay anonsu yorumları.
- **Semt geçişi:** açılışta gölgelendirici (shader) ısınması yapılır, chunk'lar 300 m'den önceden yüklenir, ağır karede yükleme ertelenir.

## Sorular
| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5)  | 1–2 (önceki 3) |
| E2 | "Bir dönem daha" oynamak istedin mi? Neden?  | Dönemi bitirmedim |
| U1 | Arayüz (1–5): artık sade mi? MENÜ ve tek satır görev anlaşılır mı?  | 4–5, sade |
| B1 | Başkanlık artık dolu mu? (kanun, meclis, bütçe)  | Başkan olmadım (denemedi) |
| B2 | Kanun kurucu (KİM → NE → SÜRE → YAPTIRIM) kolay mı, komik mi?  | Denenmedi |
| B3 | Kanun seni de bağladı mı? Panolar ve aranma fark edildi mi?  | Denenmedi |
| K1 | EYLEM satırı (devir, miting, afiş): kaos çeşitlendi mi?  | Kullandım, sıkıcı |
| K2 | Vuruş hissi (sarsıntı, duraklama): tatmin edici mi, fazla mı?  | Fazla (sarsıntı/duraklama yordu) |
| Ş1 | Sokak olayları ve semt işleri şehri canlandırdı mı?  | Gördüm, ilgisiz kaldım |
| Ş2 | Ulaşım: bekleme ve ×4 hızlanma yeterli mi?  | Hâlâ yavaş |
| D1 | FPS / semt geçişinde takılma  | Takılıyor |
| X1 | Hata, donma, çökme  | Hata belirtilmedi |

---

## Telefon doğrulaması (APK'dan önce, 1080×2340, dpi 505; yatay 2340×1080)
- **Görev zinciri botu** (`tests/shot_zincir.gd`): yeni arayüzle de takılmadan bitirdi. Adım süreleri (oyun saniyesi):
  - kaos 2, video 4, takipçi 1
  - arsa 7, ev 1, iş 11
  - aday 0, başkan 57, yasa 3
- **Meclis** (`tests/shot_meclis.gd`): teklif → oylama → kabul → sokak panosu → yasak dansta aranma; EKSTRA KANUN ve bütçe sekmeleri. Dikey ve yatayda TAMAM.
- **Eylemler** (`tests/shot_his.gd`): DEVİR arabayı ters çevirdi; miting ve afiş çalıştı. Üst üste iki duraklamadan sonra zaman ölçeği 1,0'a döndü. TAMAM.
- **Sokak olayları** (`tests/shot_yasam.gd`): protesto, kaza, düğün ve kavga ödül verdi; Gecekondu işi açıldı. TAMAM.
- **Ulaşım** (`tests/shot_ulasim.gd`): TAMAM. Duraklarda tahmini bekleme ortalama 13,5 sn, en kötü 22 sn.
- **Otomatik testler:** 483 doğrulama geçti.
- **CPU kare süresi** (masaüstü, ekransız; semtler arası ışınlamada en kötü durum): ortalama 1,8 ms, p99 8,3 ms, en kötü 20 ms. Telefondaki grafik performansı senin FPS notuna kalıyor.
- **Ekran görüntüleri:** `docs/test/ekran/a6-*.png`.

## Bilinen sınırlar
- Online yok; sıradaki aşama B (gerçek oyuncu, P27).
- Botlar kanunlara uymaz ve uymadıkları için cezalandırılmaz; kanunlar yalnızca seni bağlar ve şehirde görünür.
- Bütçede yalnızca üç kalem var (polis, belediye, TV).
- Görsel his kutu modellerle sınırlı; yeni asset üretimi yapılmadı.

## Sonuçlar
Test tarihi: 2026-11-27 (soru-cevap). Bulgular `docs/ISTEKLER.md` → "A6 testi" (S1–S14).

**Teşhis:** Arayüz düzeldi (4–5), ama eğlence 3'ten 1–2'ye düştü ve dönem yarıda bırakıldı. Kullanıcının sözleri: "çok sıkıcı geldi, sadece dönüyorlar, tam istediğim kaotiklikte değil". Amaç hissedilmiyor, konsept uymuyor, sarsıntı ve takılma yordu, gerçek oyuncu yok. Kullanıcı kararı: **yeni sistem eklemeyi durdur, çekirdeği yeniden düşün.**
