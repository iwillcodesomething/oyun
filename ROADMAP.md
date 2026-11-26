# ROADMAP.md: Yol Haritası

- **Tarih:** 2026-11-26
- **Tür kararı:** 1 + 3 birleşimi. Günlük meydan okumalı beceri oyunu ile idle/prestij katmanı.
- **Bağlama modeli kararı (2026-11-26):** B + C. Günün en iyi turu idle çarpanını belirler (B). Prestij yalnızca tur hedefleriyle açılır (C). Günlük meydan okumada meta bonuslar kapalıdır.
- **Zorunlu şart:** İki katman birbirine bağlıdır. Kısa turdaki performans, idle/prestij ilerlemesini doğrudan besler.
- **Kapsam dışı:** Konsept (tema, karakter, oyun adı) sabitlenmedi. Bu doküman tür çerçevesinde konseptten bağımsızdır.
- **Hedef kitle:** 18+.
- **Motor ve platform:** Godot 4.5.1, Android.
- **Dayanak:** `ANALIZ.md` (kaynak numaraları [K…] oradadır).

---

## 1. Tür çerçevesi

### 1.1 İki katmanın mantığı
- **Kısa tur (beceri katmanı):**
  - 30–90 saniyelik, anında yeniden başlatılabilen tur
  - Mantığı lila Puzzle Storm'dan alınır: kombo bonus süresi, hata cezası
  - Yeniden başlatma mantığı 2048'den alınır
- **Kısa turun sağladığı:** Yüksek D1, "bir tur daha" hissi, günlük oturum sayısı.
- **Idle/prestij (meta katman):**
  - Oyun kapalıyken de büyüyen bir üretim yapısı
  - Prestij ile sıfırlanıp kalıcı güç kazanma
  - Mantığı Antimatter Dimensions'tan alınır
- **Meta katmanın sağladığı:** Geri dönüş nedeni, D7 ve D30, uzun vadeli hedef.
- **Bağlantının amacı:** Oyuncunun beceriyle elde ettiği sonuç, kalıcı ilerlemeye dönüşür. Tur "boşa" oynanmaz. Idle katmanı da oyuncuyu yeniden tura çağırır.

### 1.2 Bağlama modelleri (değerlendirilen seçenekler)

| Model | Tur → Meta | Meta → Tur | Güçlü yön | Zayıf yön / risk |
|---|---|---|---|---|
| **A. Kaynak modeli** | Tur skoru doğrudan idle para birimine çevrilir (ör. skor ÷ 100 = kaynak) | Kaynakla idle üreticiler alınır | En basit; oyuncu hemen anlar | Uzun vadede idle üretimi tur kazancını ezer, turun anlamı azalır |
| **B. Çarpan modeli** | Günün en iyi tur skoru, sonraki 24 saat boyunca idle üretim çarpanını belirler. Rekor kırmak kalıcı küçük çarpan ekler | Yok (tek yönlü) | Her gün yeni tur için güçlü neden; idle kazancı sürekli turla ölçeklenir | Kötü günde oyuncu cezalandırılmış hisseder; taban çarpan gerekir |
| **C. Prestij yakıtı modeli** | Prestij yalnızca tur kilometre taşlarıyla açılır (ör. "tek turda 30 kombo"). Prestij puanı tur performansıyla hesaplanır | Prestij bonusları turun kurallarını değiştirir: yeni mekanik, ek süre, yeni kombo seviyesi | İki katman da birbirine ihtiyaç duyar; en derin bağlantı | Denge en zor model; günlük meydan okuma adaletini bozabilir |
| **D. Çift yönlü donanım modeli** | Tur skoru kaynak verir (A gibi) | Idle katmanı turda kullanılacak tek seferlik "donanım" üretir: ek can, bonus süre | Sürekli döngü: tur → üretim → güçlü tur | Pay-to-win algısı; günlük liderlik tablosunda ayrım şart |

- **Karar: B + C.** A ve D uygulanmayacak.

### 1.3 Seçilen model: B + C tasarım kuralları

**B: Günlük çarpan**
- **Kaynak:** Günün en iyi tur skoru, o günün tüm turlarından seçilir (serbest mod dahil). Günlük meydan okuma ayrı tutulur (bkz. aşağıdaki kural).
- **Çarpanın hesabı:** En iyi skor, oyuncunun kendi son 7 günlük ortalamasına göre normalize edilir. Böylece çarpan, mutlak becerinin değil o günkü kişisel performansın ölçüsü olur; yeni oyuncu ile usta oyuncu aynı ölçekte kalır.
- **Taban ve tavan:**
  - Taban çarpan ×1,0'dır; kötü gün cezalandırmaz.
  - Tavan sınırlıdır (ilk ayar ×3,0); uzaktan yapılandırmayla ayarlanır.
- **Geçerlilik süresi:**
  - Çarpan, sonraki 24 saat boyunca idle üretime ve çevrimdışı ilerlemeye uygulanır.
  - Gün içinde daha iyi tur gelirse çarpan anında yükselir; düşmez.
- **Kalıcı küçük bonus:** Tüm zamanlar rekoru kırıldığında kalıcı +%2 üretim eklenir (ilk ayar, üst sınırlı).
- **Görünürlük:** Ana ekranda "Bugünkü çarpan ×1,8 → en iyi turunu geç, artsın" bilgisi gösterilir.

**C: Prestij yakıtı**
- **Tur hedefleri:** Prestij yalnızca tur hedefleri tamamlanınca açılır. Örnekler: "tek turda 30 kombo", "hatasız 45 saniye", "skor X".
- **Hedefin zorluğu:** Hedefler her prestij katmanında zorlaşır. İdle üretimiyle satın alınamaz.
- **Prestij puanı:** Puan, tur hedefinin ne kadar aşıldığına ve idle ilerlemesine birlikte bağlıdır. Formül Sprint 1'de simülasyonla belirlenecek.
- **Prestij bonusları turu değiştirir:**
  - Yeni kural varyasyonu, ek kombo seviyesi, yeni görsel tema
  - Ham güç bonusu (ör. ek süre) yalnızca serbest modda etkilidir
- **İlk prestij:** 3–5. günde hedeflenir.

**Günlük meydan okuma kuralı (eşit koşul)**
- Günlük meydan okumada çarpan, prestij bonusları ve kural avantajları kapalıdır. Herkes aynı tohum ve aynı kurallarla oynar.
- Günlük meydan okuma skoru B çarpanını besler, ancak normalize edilmiş haliyle. Böylece günlük meydan okuma oynamak da meta katmana katkı sağlar.
- Liderlik tablosu yalnızca günlük meydan okuma skorunu gösterir.

**Denge koruması**
- Idle üretimi, çarpansız durumda tek başına prestij açamaz.
- Turda gösterilen beceri her zaman en hızlı ilerleme yoludur.
- Bu iki koşul Sprint 1 ekonomi simülasyonunun kabul kriteridir.
- **Uyarı (tüm modeller):** Idle katmanının tur becerisinden bağımsız sonsuz büyümesi engellenmelidir. Aksi halde tür, sıradan bir idle oyununa dönüşür.

---

## 2. Bağımlılık mimarisi

### 2.1 Kısa vade (saniye–dakika): tur içi kancalar

| Kanca | Mekanizma | Kaynak mantığı |
|---|---|---|
| Kombo zinciri | Ardışık başarıda süre bonusu ve görsel yoğunlaşma | lila `ui/storm/src/config.ts` |
| Hata cezası | Hata süre keser ama turu bitirmez | lila `malus` |
| Kıl payı geri bildirimi | Tur sonu "rekora 120 puan kaldı" (yalnızca gerçek sonuç) | lila `newHigh`, [K18] |
| Anında yeniden başlat | Tek dokunuş, yükleme ekranı yok | 2048 `restart` |
| Tur sonu → sıradaki | Sonuç ekranında birincil düğme "tekrar", ikincil düğme meta katman | social-app `FollowingEndOfFeed` |
| Algoritmik zorluk | Sıradaki turun zorluğu son turlara göre ayarlanır | x-algorithm skorlama mantığı |

### 2.2 Orta vade (gün): günlük kancalar

| Kanca | Mekanizma |
|---|---|
| Günlük tohum | Herkes aynı gün aynı meydan okumayı oynar (SPD `initSeed`) |
| Günlük rekor | "Bugünün rekoru" her gün sıfırlanır; sık yeni rekor hissi (lila `StormHigh`) |
| Günlük çarpan | Günün en iyi turu sonraki 24 saatin idle çarpanını belirler (Model B, bölüm 1.3) |
| Çevrimdışı ödül ekranı | Dönüşte "sen yokken üretilen" özeti (AD `AwayProgress`) |
| Seri | Günlük meydan okumayı bitirince seri +1; ücretsiz dondurucu [K7] |
| Bildirim | Günde en fazla 1–2: "seri bitmek üzere", "depo doldu" |

### 2.3 Uzun vade (hafta+): kalıcı kancalar

| Kanca | Mekanizma |
|---|---|
| Haftalık rekor ve sıralama | Hafta sonunda sıfırlanan tablo |
| Prestij katmanları | Yalnızca tur hedefleriyle açılır; her katman yeni tur mekaniği açar (Model C; AD `big-crunch.js` mantığı) |
| Koleksiyon / başarım | Başarımlar kalıcı küçük güç verir (AD `_power`) |
| 7 günlük döngüsel seri hedefi | Haftalık tamamlanan seri halkası (Pokémon GO modeli [K17]) |
| Süreli etkinlik | Gerçek takvime bağlı, sonra yeniden gelen özel kural setleri |
| Tüm zamanlar rekoru | Uzun vadeli kişisel hedef |

---

## 3. Oturum döngüsü şablonu

### 3.1 İlk 30 saniye
- Uygulama açılır, 3 saniye içinde oyuncu oynanış ekranındadır. Menü, hesap açma veya izin istenmez.
- İlk tur, öğretici olarak kurgulanır. Tek kural metinle değil, hareketle öğretilir.
- İlk tur garantili başarıyla biter: zorluk düşük, en az bir kombo yaşanır.
- Sonuç ekranı "ilk rekorun" mesajını ve tek bir "tekrar" düğmesini gösterir.

### 3.2 İlk 5 dakika
- **2.–4. turlar:** Zorluk kademeli artar. İlk kıl payı kaçırma yaşanır.
- **Yaklaşık 2. dakika:** Meta katman tanıtılır. İlk tur kazancı ilk üreticiye dönüşür, bağlantı gösterilir.
- **Yaklaşık 4. dakika:** Günlük meydan okuma tanıtılır ("bugün herkes bunu oynuyor").
- **Kapanışa doğru:** Bildirim izni yalnızca değeri gösterildikten sonra istenir ("üretim deposu dolunca haber verelim mi?") [K22].
- **İlk paylaşılabilir sonuç kartı** sunulur, zorlanmaz.

### 3.3 İlk gün
- 2–4 oturum hedeflenir.
- **Her dönüşte:**
  - Çevrimdışı ödül ekranı
  - Günün kalan meydan okuması
  - Bugünün rekoru
- Günlük meydan okuma tamamlanınca seri başlar (1. gün).
- **Gün sonu:** Bitirilebilir içerik biter. "Yarın yeni meydan okuma" mesajı verilir. Serbest mod sınırsızdır, ancak tur ödül çarpanı günlük azalan verimle sınırlıdır.

### 3.4 İlk hafta
- **Gün 2–3:** İlk prestij açılımına yaklaşma. İlerleme barı görünür.
- **Gün 3–5:** İlk tur hedefi tamamlanır, ilk prestij yapılır, yeni bir tur kural varyasyonu açılır (Model C).
- **Gün 7:** 7 günlük seri halkası tamamlanır, büyük ödül verilir, halka yeniden başlar.
- **Hafta sonu:** Haftalık sıralama kapanır, kişisel haftalık rekor özeti gelir.

---

## 4. Mutlaka dahil edilecek mekanikler

### 4.1 Günlük tohum
- Tohum, UTC tarihten türetilir. SPD `initSeed` mantığı: kullanıcının girebileceği tohum aralığının dışında tutulur.
- Godot `RandomNumberGenerator.seed` ile deterministik içerik üretilir.
- **Eşit koşul:** Günlük meydan okumada meta bonuslar (çarpan, donanım) devre dışıdır. Sıralama yalnızca beceriyi ölçer.
- **Deneme hakkı:** Sınırsız deneme mi, ilk deneme mi sayılacak → açık karar (bölüm 9).
- **Sunucu saati:** Günün değişimi sunucu saatiyle doğrulanır. Çevrimdışıyken cihaz saati kullanılır, skor "doğrulanmamış" işaretlenir.

### 4.2 Çok katmanlı rekorlar
- Rekor katmanları: gün, hafta, tüm zamanlar (lila `StormHigh` mantığı, aylık katman opsiyonel).
- Kişisel rekor yerel olarak tutulur. Liderlik tablosu sunucu tarafındadır.
- Tur sonu ekranı kırılan en yüksek katmanı gösterir. Örnek: "Haftanın rekoru!"

### 4.3 Paylaşılabilir sonuç kartı
- **Gerekçe:** x-algorithm'de en yüksek pozitif ağırlık bağlantı kopyalayarak paylaşmaya (20.0), ardından DM ile paylaşmaya (5.0) aittir (`home-mixer/params/param.rs`). Paylaşım, organik edinim kanalıdır.
- **İçerik:**
  - Günlük meydan okuma numarası
  - Skor ve kırılan rekor katmanı
  - Spoiler vermeyen görsel özet (ör. tur boyunca kombo grafiği)
  - Oyun bağlantısı
- **Teknik:** Godot `Viewport` → PNG, Android paylaşım intent'i (eklenti gerekir, bkz. risk T3).
- **Metin seçeneği:** Görsel olmadan da paylaşılabilen kısa metin + emoji ızgarası.

### 4.4 Çevrimdışı ilerleme ve prestij döngüsü
- **Çevrimdışı hesap:**
  - Uygulama kapanış zamanı kaydedilir, dönüşte geçen süre hesaplanır (AD `simulateTime` mantığı).
  - Üst sınır: 8–12 saat (açık karar).
  - Saat geri alma hilesine karşı monoton zaman kontrolü yapılır.
- **Dönüş ekranı:** "Sen yokken" özeti (AD `AwayProgress`).
- **Prestij:**
  - İlerleme sıfırlanır, kalıcı prestij puanı verilir.
  - Prestij yalnızca tur hedefleriyle açılır; puan tur performansına ve idle ilerlemesine bağlıdır (bölüm 1.3).
  - İlk prestij 3–5. günde hedeflenir.

### 4.5 Karma içerik modeli
- **Oturum içi, algoritmik:**
  - Sıradaki turun parametreleri (hız, yoğunluk, kural varyasyonu) oyuncunun son 5–10 turuna göre seçilir.
  - Hedef: kazanma oranı yaklaşık %40–60 bandında kalsın. Bu oran ilk ayar değeridir, Sprint 3'te test edilecek.
  - Uzun aradan sonra dönen oyuncuya ilk tur kolay ve tatmin edici verilir (x-algorithm `within_resurrection_window` mantığı).
- **Gün düzeyi, bitirilebilir:**
  - Günlük meydan okuma + 3 günlük görev.
  - Hepsi bitince ekran "bugünü tamamladın" der (Mastodon'un akış sonu gibi).
  - Serbest mod açık kalır, ama ödül verimi azalır.
- **Tekrarsızlık:** Aynı tur varyasyonu art arda verilmez (x-algorithm `previously_seen_posts_filter` ve TikTok benzerlik kontrolü [K2]).

---

## 5. Görsel ve metin kimliği: yapay zekâ görünümünden kaçınma

### 5.1 Asset'ler
- **Kaynaklar:** Kenney.nl (CC0) ve OpenGameArt.org (insan yapımı).
- **OpenGameArt lisansı:** Yalnızca CC0 ve CC-BY kabul edilir. CC-BY-SA, GPL ve "sadece ticari olmayan" lisanslı asset'ler kullanılmaz.
- **Kayıt:** Her asset `CREDITS.md`'ye kaynak URL, yazar ve lisansla kaydedilir.
- **Tutarlılık:** Tek bir Kenney paketinin stil ailesi temel alınır, farklı stiller karıştırılmaz.
- **Üretilmiş görsel yok:** `asset-gen` skill'i (godogen) görsel üretimi için kullanılmaz. Yalnızca ses efekti eksikse açık onayla değerlendirilir (açık karar).

### 5.2 Arayüz (impeccable kuralları)
- **Yasaklı kalıplar:**
  - Mor/eflatun gradyan, koyu zemin üzerinde camgöbeği vurgu
  - Aşırı kullanılan fontlar (Inter, Roboto, Space Grotesk vb.)
  - Her yerde yuvarlak köşe ve gölge
- **Renk:** Sınırlı ve amaçlı palet. Asset paketinden türetilir, en fazla 1 vurgu rengi.
- **Tipografi:** Karakterli bir başlık fontu + okunaklı gövde fontu. Lisans: SIL OFL.
- **HUD:** Bilgi yoğunluğu düşük tutulur. Tur içinde yalnızca süre, skor ve kombo görünür. Diğer her şey tur dışındadır.
- **Denetim:** impeccable dedektörü HTML/CSS tarar, Godot sahnelerini taramaz. Bu yüzden iki adım uygulanır:
  1. Her ekranın ekran görüntüsü alınır, impeccable `critique` ve `audit` kurallarıyla elle denetlenir.
  2. `game-ui-ux` ve `godot-ui-control` skill'leri ile güvenli alan ve ölçekleme kontrol edilir.

### 5.3 Metinler
- Tüm oyun içi metinler, bildirimler ve mağaza açıklaması önce `humanizer`, sonra `stop-slop` kurallarından geçirilir.
- **Ton:** Kısa, doğrudan, abartısız. Örnek: "Rekor! 🔥🔥🔥" yerine "Haftanın en iyisi. 3.420."
- **Bildirim:** Suçlama ve baskı dili kullanılmaz ("seni özledik 😢" yok). Bilgi verilir: "Serin 3 saat sonra bitiyor."
- **Türkçe tamamlayıcı:** humanizer ve stop-slop İngilizce kalıplara göre yazılmıştır. Türkçe metinler ayrıca `docs/TURKCE-METIN-KURALLARI.md` kurallarından geçer. Sıra: humanizer → stop-slop → Türkçe kurallar.

---

## 6. Sprint planı

**Varsayım:** 1 geliştirici (siz) + Claude. Süreler bu varsayıma göredir; ekip büyüklüğü açık karardır.

### Sprint 0: Oynanabilir prototip + Android araçları
- **Tahmini süre:** 1 hafta
- **Görevler:**
  1. Android araçlarının kurulumu:
     - JDK 17, Android SDK (komut satırı araçları), Godot 4.5.1 dışa aktarım şablonları
     - Debug anahtar deposu
     - `scripts/setup-godot.sh` genişletilir
  2. Godot projesi iskeleti: ana sahne, sahne yöneticisi, kayıt (`save-systems` skill'i).
  3. Kısa tur mekaniği greybox: geçici şekiller, asset yok.
  4. Tur kuralları: süre, kombo bonus, hata cezası, skor.
  5. Anında yeniden başlatma.
  6. Debug HUD: kombo, süre, skor, tur sayısı.
  7. Headless test: tur mantığı birim testleri (`godot-gdscript-headless-testing`).
  8. Android debug APK dışa aktarımı.
- **"Bitti" tanımı:**
  - APK cihazda kurulur ve açılır. Cihaz testi sizin tarafınızdan yapılır; bu ortamda Android emülatörü yoktur.
  - Bir tur başlar, biter, yeniden başlar.
  - Tur mantığı testleri headless olarak geçer.
  - 3 kişilik hızlı oyun testi: "bir tur daha oynar mısın?" sorusuna en az 2 evet.
- **Riskler:**
  - Android araçlarının boyutu (yaklaşık 1–2 GB) ve ortam disk sınırı
  - Seçilen tur mekaniğinin eğlenceli çıkmaması → `prototype-fast` skill'iyle "devam / değiştir / bırak" kararı
  - Konsept hâlâ açık: Sprint 0 başlamadan bir tur mekaniği seçilmelidir

### Sprint 1: Dikey dilim (bir tur + idle bağlantısı, tamamen cilalı)
- **Tahmini süre:** 2 hafta
- **Görevler:**
  1. Asset seçimi (Kenney/OpenGameArt) ve `CREDITS.md`.
  2. Görsel kimlik: palet, font, HUD (impeccable kuralları).
  3. Tur cilası (`game-feel` skill'i): ekran sarsıntısı, vuruş anı duraklaması (hit-stop), kombo efektleri, ses (`audio-design`).
  4. Idle katmanı: 2–3 üretici, kaynak, satın alma.
  5. B + C bağlantısının uygulanması (bölüm 1.3): günlük çarpan, tur hedefleri, prestij açılımı.
  6. Çevrimdışı ilerleme ve dönüş ekranı.
  7. İlk prestij katmanı (1 adet).
  8. Onboarding: ilk 30 saniye ve ilk 5 dakika akışı (bölüm 3).
  9. Metinlerin humanizer + stop-slop geçişi.
- **"Bitti" tanımı:**
  - Yeni bir oyuncu, açıklama almadan ilk 5 dakikayı tamamlar (en az 5 kişiyle test).
  - Tur → meta bağlantısını test oyuncularının çoğu kendi cümlesiyle anlatabilir.
  - Ekonomi simülasyonunda 1.3'teki iki denge koşulu sağlanır.
  - Hedef cihazda sabit 60 FPS (performans profili ile ölçülür).
  - impeccable denetiminde kritik bulgu kalmaz.
- **Riskler:**
  - Idle ekonomisinin dengesi → hesap tablosuyla simülasyon ve büyüme eğrisi testi
  - Cilanın kapsamı taşırması → zaman kutusu, yalnızca tur ve dönüş ekranı cilalanır

### Sprint 2: Retention mekanikleri
- **Tahmini süre:** 2 hafta
- **Görevler:**
  1. Günlük tohum ve günlük meydan okuma (eşit koşullu).
  2. Çok katmanlı rekorlar: yerel + liderlik tablosu sunucusu (teknoloji açık karar).
  3. Paylaşılabilir sonuç kartı: görsel + metin, Android paylaşım eklentisi.
  4. Seri + ücretsiz dondurucu + 7 günlük döngüsel halka.
  5. Yerel bildirimler:
     - Android eklentisi ve izin akışı
     - Günde en fazla 2 bildirim, sessiz saatler
     - Kişiselleştirilmiş zaman cihaz içinde hesaplanır
  6. Günlük görevler + "bugünü tamamladın" ekranı.
  7. Analitik olayları (oturum, tur, seri, paylaşım) ve KVKK/GDPR rıza ekranı.
  8. Uzaktan yapılandırma (A/B testi altyapısı).
- **"Bitti" tanımı:**
  - Farklı iki cihaz aynı gün aynı tohumu üretir (otomatik test).
  - Saat ileri/geri alma testleri geçer: seri ve çevrimdışı ödül sömürülemez.
  - Paylaşım kartı en az 3 uygulamaya (WhatsApp, X, Instagram Stories) sorunsuz gider.
  - Bildirim izni reddedildiğinde oyun sorunsuz çalışır.
  - Analitik olayları panelde görünür.
- **Riskler:**
  - Godot'da Android bildirim ve paylaşım eklentilerinin bakım durumu (T3)
  - Liderlik tablosunda hile (T5)
  - Veri politikası uyumu (M3, H2)

### Sprint 3: Test, A/B denemeleri, mağaza hazırlığı
- **Tahmini süre:** 2–3 hafta (kapalı test süresi dahil)
- **Görevler:**
  1. Google Play Console: uygulama kaydı, içerik derecelendirmesi (18+ hedef), Data safety formu, gizlilik politikası.
  2. Kapalı test (closed testing). Yeni kişisel geliştirici hesaplarında üretime çıkmadan önce kapalı test şartı vardır; güncel kural Play Console'da doğrulanmalıdır.
  3. A/B testleri (en fazla 2–3 eşzamanlı):
     - Günlük çarpan tavanı ve normalizasyon penceresi
     - İlk tur zorluğu
     - Bildirim metni ve zamanı
  4. Metrik panosu: D1/D7/D30, oturum süresi, günlük oturum sayısı (bölüm 7).
  5. Hata ve çökme raporlama.
  6. Mağaza sayfası: ekran görüntüleri, kısa video, açıklama (humanizer + stop-slop).
  7. İmzalı yayın paketi (AAB), hedef API seviyesi uyumu.
  8. Sorumlu tasarım ayarları: oturum hatırlatıcısı, bildirim sessiz saatleri.
- **"Bitti" tanımı:**
  - Kapalı test grubunda D1 ve D7 ölçülmüş ve rapora geçmiş.
  - Data safety formu, gizlilik politikası ve uygulama davranışı birbiriyle tutarlı.
  - Play Console ön inceleme uyarısı yok.
  - Çökme oranı Play'in "kötü davranış" eşiğinin altında.
- **Riskler:**
  - Kapalı test için yeterli test kullanıcısı bulunamaması
  - Küçük örneklemde A/B sonuçlarının anlamsız çıkması → istatistiksel anlamlılık eşiği önceden belirlenir

**Toplam tahmini süre:** 7–8 hafta. Konsept kararı ve test kullanıcısı bulma süresi buna dahil değildir.

---

## 7. Metrikler ve hedefler

> **Önemli:** Aşağıdaki değerler **tasarım hedefidir, ölçüm değildir**. Gerçek değerler Sprint 3'teki kapalı test ve A/B denemeleriyle ölçülecektir. Hedefler tutmazsa önce onboarding ve bağlama modeli parametreleri ayarlanır.

| Metrik | Hedef | Ölçüm tanımı | İlk müdahale noktası |
|---|---|---|---|
| D1 retention | ≥ %40 | Kurulumdan sonraki takvim gününde en az 1 oturum | İlk 5 dakika akışı, ilk tur zorluğu |
| D7 retention | ≥ %20 | 7. günde en az 1 oturum | Seri, günlük çarpan, ilk prestij zamanı |
| D30 retention | ≥ %10 | 30. günde en az 1 oturum | Prestij derinliği, haftalık etkinlik |
| Ortalama oturum süresi | 5–8 dk | Ön plana gelişten arka plana gidişe | Tur uzunluğu, meta ekran yoğunluğu |
| Günlük oturum sayısı (DAU başına) | ≥ 3 | Aynı gün içindeki ayrı oturumlar (30 dk boşluk = yeni oturum) | Çevrimdışı ödül sınırı, bildirim |
| Tur / oturum | ≥ 4 | — | "Bir tur daha" akışı |
| Günlük meydan okuma tamamlama | ≥ %50 (DAU) | — | Meydan okuma görünürlüğü |
| Paylaşım oranı | ≥ %5 (günlük meydan okumayı bitirenler) | Paylaşım düğmesine basıp intent'i tamamlayan | Kart tasarımı |
| Bildirim izni kabul oranı | ≥ %50 | — | İzin isteme anı |

**Not:** Oturum süresi, günlük oturum, tur, paylaşım ve izin hedefleri benim önerimdir; dış kaynaklı sektör ortalaması değildir. Onayınıza tabidir.

---

## 8. Risk listesi

### 8.1 Teknik riskler

| # | Risk | Olasılık | Etki | Önlem |
|---|---|---|---|---|
| T1 | Godot Android dışa aktarımında SDK/JDK uyumsuzluğu | Orta | Yüksek | Sprint 0'da ilk iş APK; sürümler `setup-godot.sh`'te sabitlenir |
| T2 | Bu ortamda Android cihaz/emülatör yok | Kesin | Orta | Cihaz testleri sizin cihazınızda; mantık testleri headless |
| T3 | Bildirim ve paylaşım için Godot Android eklentisi gerekir; eklentilerin bakımı belirsiz | Orta | Orta | Sprint 2 başında eklenti doğrulaması; gerekirse küçük özel Android eklentisi |
| T4 | Saat manipülasyonu ile çevrimdışı ödül ve seri sömürüsü | Yüksek | Orta | Monoton zaman kontrolü, sunucu saati, çevrimdışı sınırı |
| T5 | Liderlik tablosunda hile | Yüksek | Orta | Sunucuda skor makul aralık kontrolü; günlük tohumda girdi kaydı (replay) doğrulaması (opsiyonel) |
| T6 | Idle büyük sayılar (float taşması) | Orta | Orta | Mantis + üs temsili; AD'nin büyük sayı mantığı referans (kod kopyalanmaz) |
| T7 | Ekonomi dengesizliği (idle turu ezer) | Yüksek | Yüksek | Simülasyon tablosu, uzaktan yapılandırma ile canlı ayar |
| T8 | Ortamın geçici olması (konteyner silinir) | Kesin | Düşük | Her adım commit + push; araçlar betikle yeniden kurulur |

### 8.2 Mağaza politikası riskleri

| # | Risk | Önlem |
|---|---|---|
| M1 | Ücretli rastgele ödül (loot box) | Ücretli rastgelelik yok. Rastgele ödüller yalnızca oynanışla kazanılır [K19][K20] |
| M2 | Gerçek değerli ödül veya kumar algısı | Ödüller oyun içi ve aktarılamaz [K21] |
| M3 | Data safety formu ile gerçek veri akışının uyumsuzluğu | Analitik SDK'larının topladığı veri listesi Sprint 2'de belgelenir, form ona göre doldurulur |
| M4 | Bildirim kötüye kullanımı / bildirimde reklam | Günde en fazla 2 bildirim, reklamsız, izin bağlam içinde istenir [K22] |
| M5 | Aldatıcı davranış: sahte sayaç, sahte kıtlık | Tüm süreler gerçek takvim ve sunucu saatine bağlı |
| M6 | Ödüllü reklamlar (kullanılırsa) | İsteğe bağlı, sabit ve önceden gösterilen ödül |
| M7 | 18+ hedefi ile içerik derecelendirmesinin uyumu | Derecelendirme anketi doğru doldurulur. İçerik 18+ değilse "hedef kitle 18+" yalnızca pazarlama tercihi olarak kalır (açık karar) |

### 8.3 Hukuki riskler

| # | Risk | Önlem |
|---|---|---|
| H1 | GPL/AGPL/CPAL lisanslı repolardan kod sızması | Kod sıfırdan yazılır; yalnızca mantık referansı (ANALIZ.md 0.3) |
| H2 | KVKK/GDPR: analitik ve kişiselleştirilmiş bildirim | Açık rıza ekranı, aydınlatma metni, veri minimizasyonu, cihaz içi kişiselleştirme |
| H3 | AB CPC sanal para ilkeleri (satış yapılırsa) | Fiyatlar gerçek parayla gösterilir, çok adımlı para dönüşümü yapılmaz, cayma hakkı belirtilir [K24] |
| H4 | Asset lisans ihlali | Yalnızca CC0/CC-BY; `CREDITS.md` zorunlu |
| H5 | Paylaşım kartında üçüncü taraf marka kullanımı | Kartta yalnızca oyunun kendi kimliği |
| H6 | "Bağımlılık" odaklı pazarlama dilinin itibar ve düzenleyici riski | Mağaza ve pazarlama metinlerinde "bağımlılık" ifadesi kullanılmaz |

**Not:** Bu bölüm hukuki görüş değildir. Mağazaya göndermeden önce bir hukukçu ile doğrulanmalıdır.

---

## 9. Açık kararlar (sizden beklenenler)

1. ~~Bağlama modeli~~ → **Karar verildi: B + C** (bölüm 1.3).
2. **Tur mekaniği:** Adaylar `docs/TUR-ADAYLARI.md` dosyasında. Seçiminiz bekleniyor.
3. **Günlük meydan okumada deneme kuralı:** sınırsız deneme + en iyi skor, ya da yalnızca ilk deneme.
4. **Çevrimdışı ilerleme üst sınırı:** 8 saat, 12 saat veya başka bir değer.
5. **Liderlik tablosu altyapısı:** Google Play Games Services leaderboards, kendi sunucu (ör. Supabase / Firebase), ya da yalnızca yerel rekor + paylaşım kartı (sunucusuz ilk sürüm).
6. **Analitik ve A/B aracı:** Firebase (Analytics + Remote Config), GameAnalytics, ya da başka bir araç.
7. **Gelir modeli:** reklamsız ücretli, ödüllü reklam, kozmetik satın alma, ya da ilk sürümde gelir yok. Bu karar M1, M6 ve H3 kapsamını belirler.
8. **Oyun dili:** yalnızca Türkçe, yalnızca İngilizce, ya da ikisi birden. Türkçe metinler `docs/TURKCE-METIN-KURALLARI.md` kurallarından geçer (bölüm 5.3).
9. **18+ hedefinin anlamı:** İçerik gerçekten 18+ mı (derecelendirme), yoksa yalnızca hedef pazarlama kitlesi mi?
10. **Ses kaynakları:** Kenney/OpenGameArt ses paketleri yeterli mi, yoksa eksikte `asset-gen` ile yerel ses üretimine izin var mı?
11. **Ekip ve süre:** Sprint sürelerindeki "1 geliştirici + Claude" varsayımı doğru mu? Hedef yayın tarihi var mı?
12. **Metrik hedefleri:** Bölüm 7'deki ek hedefler (oturum süresi 5–8 dk, günlük ≥ 3 oturum vb.) onaylanıyor mu?
13. **Test cihazı:** Sprint 0'da APK'yı hangi Android cihazda test edeceksiniz (Android sürümü)?
14. **Varsayılan branch:** GitHub'da varsayılan branch hâlâ `ccr-2005de84-r2ugcc`. `main` yapmanız önerilir (repo Settings → Default branch). Benim bu ayarı değiştirme aracım yok.
