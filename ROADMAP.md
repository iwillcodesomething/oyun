# ROADMAP.md: Yol Haritası

- **Tarih:** 2026-11-26
- **2026-11-27 revizyon (onaylı yön):** Yönetim, seçim, darbe, rejim haritaları, kurumlar; önce botlu tek oyunculu, sonra bedava online oda (oyuncu barındırmalı + Firebase/Supabase lobi), sonra Oracle Always Free kalıcı şehir denemesi. Ayrıntı: `docs/KONSEPT-REVIZYON-YONETIM.md`.
- **2026-11-27 güncellemesi:** Konsept "Kural Dışı 3D" onaylandı (`docs/KONSEPT-KURAL-DISI-3D.md`). Kısa tur 60–90 sn yerine 3 dakikalık "gün" oturumu; kontrol joystick + 2 düğme; 3D. Aşağıdaki 60–90 sn ve tek başparmak ifadeleri bu kararla değişmiştir.
- **Tür kararı (kesin):** 1 + 3. Beceri/arkade tur ile idle/prestij meta katmanı. Gerekçe: `docs/TUR-ONERISI.md` bölüm 6.
- **Ana metrik:** Günlük toplam oynama süresi (oturum sayısı × oturum süresi). İkincil: D30, paylaşım oranı.
- **Tasarım ilkesi:** Günlük deterministik içerik + meta katman (İ1–İ5, `docs/TUR-ONERISI.md` 6.4).
- **Bağlama modeli kararı (2026-11-26):** B + C. Günün en iyi turu idle çarpanını belirler (B). Prestij yalnızca tur hedefleriyle açılır (C). Günlük meydan okumada meta bonuslar kapalıdır.
- **Zorunlu şart:** İki katman birbirine bağlıdır. Kısa turdaki performans, idle/prestij ilerlemesini doğrudan besler.
- **Kapsam dışı:** Oyun fikri, tur mekaniği, isim, tema ve görsel kimlik seçilmedi. Sprint 3'te belirlenecek. Bu doküman fikirden bağımsızdır; `docs/TUR-ADAYLARI.md` adaylarından hiçbiri seçilmiş sayılmaz.
- **Hedef kitle:** 18+.
- **Motor ve platform:** Godot 4.7.2 (onaylandı), Android. targetSdk 36, minSdk 24 (onaylandı). Grafik: Compatibility (OpenGL ES 3.0).
- **Test cihazları:**
  - Ön test: Samsung Galaxy S25+, Android 17. Bu cihazdaki sonuçlar "ön test" olarak işaretlenir.
  - Performans kabulü: Orta segment gerçek cihaz (bilgisi Sprint 0 bitmeden iletilecek). Performans kabulü yalnızca bu cihazda verilir.
- **Dayanak:** `ANALIZ.md` (kaynak numaraları [K…] oradadır).

---

## 1. Tür çerçevesi

### 1.1 İki katmanın mantığı
- **Kısa tur (beceri katmanı):**
  - 30–90 saniyelik, anında yeniden başlatılabilen tur
  - Mekanik henüz seçilmedi; tur modülü arayüzüne (Sprint 0) takılacak
  - Referans mantıklar (mekanik seçimi değildir): lila Puzzle Storm'daki kombo bonus süresi ve hata cezası; 2048'deki anında yeniden başlatma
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
  - Hedef: kazanma oranı yaklaşık %40–60 bandında kalsın. Bu oran ilk ayar değeridir; Sprint 3'te seçilen mekanikle ayarlanacak, Sprint 4'te A/B ile test edilecek.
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

**Sıralama ilkesi:** Fikirden bağımsız altyapı ve meta katman önce kurulur. Mekanik prototipleri bu altyapıya takılır. Oyun fikri (mekanik, isim, tema, görsel kimlik) en son, prototipler telefonda test edildikten sonra belirlenir.

**Varsayım:** 1 geliştirici (siz) + Claude. Süreler bu varsayıma göredir. Sizin test ve karar süreniz ayrıca belirtilmiştir.

### 6.0 Platform ve performans hedefleri

#### Hedef API seviyesi (targetSdk)
- **Google Play zorunluluğu:** 31 Ağustos 2026'dan itibaren yeni uygulamalar ve güncellemeler **Android 16 (API 36)** hedeflemek zorundadır [P1][P2]. Kural her yıl yenilenir: hedef, en son büyük Android sürümünden en fazla bir yıl geride olabilir.
- **Karar: targetSdk = 36, compileSdk = 36.**
- **Motor sürümüyle çakışma:**
  - Godot 4.5.1'in varsayılan değerleri: `targetSdk 35`, `compileSdk 35`, `minSdk 24` (`platform/android/java/app/config.gradle`).
  - Godot 4.7-stable'ın varsayılan değerleri: `targetSdk 36`, `compileSdk 36`, `minSdk 24`. Bu değerler repodaki resmi kaynak koddan okundu.
  - Güncel kararlı sürüm 4.7.2'dir.
- **Önerim: Sprint 0'da motor Godot 4.7.2'ye yükseltilir.**
  - 4.5.1'de API 36 için özel Gradle derlemesi ve manuel ayar gerekir; uyumluluk riski bize kalır.
  - Kurulu skill'ler (`godot-*`) zaten 4.7 için yazılmış.
  - Henüz oyun kodu olmadığı için yükseltme maliyeti sıfıra yakındır.
  - Bu bir motor sürümü kararıdır; onayınıza tabidir (açık karar 2a).

#### Minimum Android sürümü (minSdk)
- **Önerim: minSdk = 24 (Android 7.0), Godot varsayılanı.**
- **Gerekçeler:**
  1. **Erişim:** Ekim 2026 itibarıyla aktif cihazların %43,6'sı Android 13 veya daha eskisinde [P3]. Orta segment ve bütçe cihazlar bu grubun içinde yoğunlaşır. Bu da performans hedefimizin hedef kitlesidir. Alt sınırı yükseltmek doğrudan bu kitleyi keser.
  2. **Sıfır ek maliyet:** API 24 Godot'nun varsayılanıdır. Daha düşük bir değer özel şablon gerektirir; daha yüksek bir değer kazanç sağlamaz, çünkü oyun Android 8+ API'lerine zorunlu bağımlı değildir.
  3. **Bildirimler:** Android 13+ cihazlarda çalışma zamanı izni istenir. Daha eski cihazlarda izin gerekmez ve oyun aynı şekilde çalışır.
- **Veri boşluğu:** Android 7–8 payı için güncel resmi veri bulunamadı. Android 9'un payı Aralık 2025'te %4,5 idi [P3].
- **Gözden geçirme koşulu:** Sprint 4 kapalı testinde Android 7–8 cihazlarında çökme veya grafik hatası çıkarsa minSdk 26 (Android 8.0) yapılır. Kayıp erişim küçük olur.

#### Performans hedefi: orta segment referans cihaz
- **İlke:** Hedefler test cihazı Galaxy S25+'a göre değil, orta segment bir Android cihaza göre belirlenir.
- **Referans profil:**
  - 4 GB RAM
  - Orta seviye 8 çekirdekli işlemci
  - Mali sınıfı GPU
  - 720p–1080p ekran
  - Android 13–14
  - Örnek sınıf: Samsung Galaxy A1x serisi (yalnızca sınıf tarifi; belirli bir model seçimi değil)

| Ölçüt | Hedef | Ölçüm |
|---|---|---|
| Kare hızı | Sabit 60 FPS. Alt sınır: 1 dakikalık turda %1'lik en düşük kare ≥ 45 FPS | Godot performans monitörü + Android GPU izleme |
| Oyun mantığı | Sabit 60 Hz adım, kare hızından bağımsız (Sprint 0 çekirdeği) | Headless test |
| Bellek (en yüksek) | ≤ 300 MB | `adb shell dumpsys meminfo` |
| Soğuk açılış → oynanış | ≤ 3 sn (bölüm 3.1 ile uyumlu) | Zamanlayıcı günlüğü |
| İndirme boyutu (AAB) | ≤ 60 MB | Play Console |
| Isınma | 15 dk kesintisiz oyunda belirgin kare düşüşü yok (ana metrik hedefi 15 dk) | 15 dk FPS kaydı |
| Pil | 15 dk oyunda tüketim ölçülür, eşik Sprint 0 ölçümünden sonra belirlenir | Android pil istatistikleri |

- **Teknik tercih:** Grafik arka ucu olarak **Compatibility (OpenGL ES 3.0)** kullanılır.
  - Gerekçe: 2D oyun için Vulkan tabanlı Mobile arka ucunun ek kazancı sınırlı.
  - Eski ve orta segment cihazlarda Vulkan sürücü sorunları raporlanıyor [P4].
  - Sprint 0'da iki arka uç S25+ üzerinde karşılaştırılarak doğrulanır.
- **Karar (2b):** Seçenek 1, gerçek orta segment cihaz.
  - Ana test cihazı: evdeki orta segment veya eski bir Android telefon; yoksa ikinci el Galaxy A serisi.
  - Cihaz gelene kadar S25+ sonuçları "ön test"tir; performans kabulü yalnızca orta segment cihazda verilir.
  - Firebase Test Lab, Sprint 4'te geniş uyumluluk taraması olarak kullanılır.
- **Değerlendirilen seçenekler:**
  1. Orta segment bir test cihazı edinmek (en güvenilir)
  2. Bulut cihaz çiftliğinde (ör. Firebase Test Lab) gerçek orta segment cihazlarda otomatik test (ücretli olabilir)
  3. S25+'ta yapay kısıtlarla yaklaşık test (FPS ve çözünürlük düşürme). Bu en zayıf seçenek; GPU ve bellek farkını yansıtmaz.

#### Kaynaklar
- [P1] Android Developers, "Meet Google Play's target API level requirement": https://developer.android.com/google/play/requirements/target-sdk
- [P2] Play Console Yardım, hedef API seviyesi tarihleri: https://support.google.com/googleplay/android-developer/answer/11926878
- [P3] Android Authority, Ekim 2026 Android dağılımı (Google Android Studio verisi): https://androidauthority.com/android-distribution-numbers-october-2026-3729798 ; Android Headlines: https://www.androidheadlines.com/2026/01/android-version-distribution-numbers-2025-2026-market-share.html
- [P4] Android Developers, "Godot renderer options": https://developer.android.com/games/engines/godot/godot-renderers ; Godot issue #68048: https://github.com/godotengine/godot/issues/68048

### Sprint 0: Fikirden bağımsız altyapı
- **Durum (2026-11-26):** İşlevsel olarak kabul edildi (otomatik testlerle). Performans kabulü açık.
  - 10 sistem tamamlandı (her biri ayrı commit).
  - 71 doğrulama x86_64, ARM64 ve ARM32 üzerinde geçti. Determinizm referansı üç mimaride aynı.
  - APK içeriği bağımsız çalıştırıldı.
  - Telefonda açılış kullanıcı tarafından doğrulandı.
  - Ayrıntılar: `docs/test/SPRINT0-OTOMATIK-TEST.md`
  - Açık kalanlar:
    - Grafik arka ucu karşılaştırması ve performans ölçümleri (orta segment cihaz veya Sprint 4 Firebase Test Lab)
    - Orta segment cihaz bilgisi

### Sprint 1: Fikirden bağımsız meta katman
- **Durum (2026-11-26):** Geliştirme tamamlandı. Cihaz doğrulaması gereken maddeler açık.
  - 10 sistem tamamlandı (her biri ayrı commit).
  - Ekonomi simülasyonu 5/5 ölçütle geçti.
  - 187 doğrulama üç mimaride geçti.
  - Ayrıntılar: `docs/test/SPRINT1-RAPOR.md`
  - **Sprint 2 kapısı:** Prototiplenecek 3 adayın seçimi (açık karar 5).
- **Tahmini süre:** 2 hafta
- **Görevler:**
  1. **Idle ekonomisi:**
     - Üreticiler ve kaynak
     - Büyük sayı temsili (mantis + üs)
  2. **B (günlük çarpan):**
     - Günün en iyi turunun 7 günlük kişisel ortalamaya göre normalize edilmesi
     - Taban ×1,0, tavan ×3,0
     - 24 saat geçerlilik
  3. **C (prestij):**
     - Tur hedefleri, tur modülünün `skor_üret` çıktısındaki istatistiklerden tanımlanır; mekanikten bağımsızdır.
     - Prestij açılımı, kalıcı bonuslar ve kural seti değişiklikleri
  4. **Çevrimdışı ilerleme:**
     - Kapanış zamanı ve monoton zaman kontrolü
     - Üst sınır (açık karar 4)
     - "Sen yokken" ekranı
  5. **Ekonomi simülasyonu:** Farklı oyuncu profilleri (yalnızca idle, az tur, çok tur, usta) için 30 günlük ilerleme simülasyonu.
  6. **Paylaşılabilir sonuç kartı şablonu:**
     - Godot `Viewport` → PNG
     - Mekanikten bağımsız alanlar: günlük numara, skor, rekor katmanı, kıl payı sayısı, tur zaman çizelgesi
     - Metin + emoji ızgarası seçeneği
     - Android paylaşım intent'i
  7. **Bildirim altyapısı:**
     - Yerel bildirim eklentisi
     - Android 13+ izin akışı (bağlam içinde istenir)
     - Günde en fazla 2 bildirim, sessiz saatler
  8. **Oturum ölçümü (yerel analitik):**
     - Oturum başlangıç ve bitiş zamanları, oturum sayısı, tur sayısı, günlük toplam oynama süresi
     - Veri yalnızca cihazda tutulur.
     - Test raporları için debug ekranından dışa aktarılır (JSON/CSV).
  9. **Ek: Seri ve günlük görevler** (sizin listenizde yoktu; fikirden bağımsız oldukları için buraya koydum):
     - Seri sayacı, ücretsiz dondurucu, 7 günlük döngüsel halka
     - "Bugünü tamamladın" ekranı
- **"Bitti" tanımı:**
  - **Ekonomi simülasyonu kabul kriteri:** Her profilde en hızlı ilerleme turda gösterilen beceriden geliyor. Yalnızca idle profili, çarpansız durumda prestij açamıyor.
  - Çevrimdışı ilerleme ve seri, saat ileri/geri alma testlerinde sömürülemiyor.
  - Paylaşım kartı en az 3 uygulamaya (WhatsApp, X, Instagram Stories) sorunsuz gidiyor.
  - Bildirim izni reddedildiğinde oyun sorunsuz çalışıyor.
  - Oturum ölçümü, ana metriği (günlük toplam oynama süresi) telefonda doğru kaydediyor ve dışa aktarıyor.
- **Riskler:**
  - Godot Android bildirim ve paylaşım eklentilerinin bakım durumu (T3)
  - Mekanik henüz yokken ekonomi parametrelerinin yanlış kalibre edilmesi → parametreler uzaktan yapılandırmaya veya tek bir ayar dosyasına alınır, Sprint 3'te yeniden ayarlanır

### Sprint 2: Mekanik prototipleri
- **Güncelleme (2026-11-26):** Telefon testinde üç prototip de **reddedildi** (sıkıcı, basit, özgün değil).
  - Yeni konsept önerisi: `docs/KONSEPT-KURAL-DISI.md` ("Kural Dışı"; kullanıcı beğendi, "bir şey eksik" dedi, onay bekliyor).
  - Devir notu: `docs/DEVIR-PROMPT.md`.
- **Durum (2026-11-26):** Geliştirme tamamlandı. **Telefon testi bekleniyor; test olmadan sprint tamamlanmış sayılmaz.**
  - Prototipler: Aday 1 (Tırmanış), Aday 2 (Ritim koşusu), Aday 4 (Dönerek kaçış). Üçü de tur modülü yuvasına altyapı değiştirilmeden takıldı.
  - Aday 2 parkurları 400 gün boyunca geçilebilir (`scripts/verify-runner-days.sh`).
  - 233 doğrulama üç mimaride geçti.
  - Bot raporu: `docs/test/SPRINT2-OTOMATIK.md`. Test formu: `docs/test/SPRINT2-PROTOTIP-TEST.md`.
  - Bu sprintte işlenen kararlar:
    - Günlük tur geri sayımı (karar 2)
    - Çevrimdışı sınır 4–12 sa ve `config/economy.json`; simülasyonda 6/6 ölçüt geçti (karar 3)
    - Yerel saat koruması (karar 4)
    - Sprint 4 yayın hazırlığı maddeleri (karar 5)
- **Tahmini süre:** 2 hafta geliştirme + sizin telefon testleriniz (en az 3–5 gün önerilir)
- **Ön koşul:** Hangi 3 adayın yazılacağını Sprint 1 sonunda **siz** seçeceksiniz. Adaylar `docs/TUR-ADAYLARI.md` dosyasında veya sizin önereceğiniz yeni adaylar arasından.
- **Görevler:**
  1. Seçilen 3 aday, tur modülü yuvasına takılabilen kaba prototipler olarak yazılır.
     - Görsel cila yok; yalnızca geçici şekiller.
     - Her prototip günlük tohum, kıl payı olayı, skor istatistikleri ve meta bağlantısıyla çalışır.
  2. Geçici test mekaniği kaldırılır.
  3. Prototipler arasında geçiş yapılabilen tek bir test APK'sı hazırlanır.
  4. Her prototip için test raporu:
     - **Eğlence:** Oyuncu puanı (1–5) ve "bir tur daha oynar mısın?" oranı
     - **Öğrenme süresi:** İlk başarılı tura kadar geçen süre
     - **Kıl payı kaçırma hissi:** Tur başına kıl payı olayı sayısı ve oyuncunun fark edip etmediği
     - **Ortalama oturum süresi ve oturum başına tur sayısı:** Yerel analitikten
- **"Bitti" tanımı:**
  - 3 prototip aynı APK'da çalışıyor; hiçbiri altyapı kodunu değiştirmeyi gerektirmedi. Bu, tur modülü arayüzünün doğrulamasıdır.
  - 3 test raporu `docs/` altında yazılı.
- **Riskler:**
  - Az sayıda test oyuncusu → raporlar niteliksel karar desteğidir, istatistiksel kanıt değildir
  - Bir adayın arayüze uymaması → arayüz yalnızca geriye uyumlu biçimde genişletilir

### Sprint 3: Fikir seçimi (son karar)
- **Tahmini süre:** 1 hafta (karar oturumu + seçilen mekaniğin ekonomiye yeniden kalibrasyonu)
- **Görevler:**
  1. Prototipleri telefonunuzda test etmeniz.
  2. Mekanik, isim, tema ve görsel kimliğin birlikte belirlenmesi. Ses modu dahil tüm fikirler bu aşamada değerlendirilir.
  3. Seçimin tasarım ilkeleri (İ1–İ5, `docs/TUR-ONERISI.md` 6.4) ile kontrolü.
  4. Seçilen mekanik için:
     - Ekonomi parametrelerinin yeniden ayarı
     - Algoritmik zorluk ayarı (karma içerik modeli, bölüm 4.5)
- **"Bitti" tanımı:**
  - Mekanik, isim, tema ve görsel yön yazılı olarak sabitlendi.
  - Ekonomi simülasyonu seçilen mekaniğin gerçek skor dağılımıyla yeniden geçti.
- **Riskler:**
  - Hiçbir prototipin yeterli olmaması → Sprint 2'ye bir tur daha (yeni 1–2 aday)
  - Seçilen temanın ses ağırlıklı olması → ses asset'i ve erişilebilirlik ek kapsamı

### Sprint 4: Cila ve yayın
- **Tahmini süre:** 4 hafta (Google Play kapalı test süresi dahil)
- **Görevler:**
  1. **Görsel kimlik:**
     - Kenney/OpenGameArt asset'leri, `CREDITS.md`
     - impeccable kuralları ve ekran görüntüsü denetimi
     - Tur cilası (`game-feel`), ses (`audio-design`)
  2. **Metinler:** humanizer → stop-slop → `docs/TURKCE-METIN-KURALLARI.md`.
  3. **Onboarding:** İlk 30 saniye ve ilk 5 dakika akışı (bölüm 3).
  4. **Ek: Liderlik tablosu sunucusu ve analitik/A/B aracı** (sizin listenizde yoktu; açık karar 5 ve 6'ya bağlı):
     - Sunucu tarafı rekorlar ve replay doğrulaması
     - Uzaktan yapılandırma
     - KVKK/GDPR rıza ekranı
  5. **A/B testleri** (en fazla 2–3 eşzamanlı):
     - Günlük çarpan tavanı
     - İlk tur zorluğu
     - Bildirim metni ve zamanı
  6. **Mağaza hazırlığı:**
     - Play Console kaydı, içerik derecelendirmesi
     - Data safety formu, gizlilik politikası
     - Mağaza sayfası
     - İmzalı AAB, hedef API seviyesi (ayrıntı: aşağıdaki "Yayın derlemesi ve imzalama")
  7. **Kapalı test:** Yeni kişisel geliştirici hesaplarında üretime çıkmadan önce kapalı test şartı vardır; güncel kural Play Console'da doğrulanmalıdır.
  8. **Sorumlu tasarım ayarları:** Oturum hatırlatıcısı, bildirim sessiz saatleri.
  9. **Firebase Test Lab uyumluluk taraması:** Farklı üretici, Android sürümü (API 24–37) ve GPU ailelerinde gerçek cihazlarda otomatik açılış ve tur testi.
- **"Bitti" tanımı:**
  - Kapalı test grubunda ana metrik (günlük toplam oynama süresi), D1/D7 ve paylaşım oranı ölçüldü.
  - Data safety formu, gizlilik politikası ve uygulama davranışı tutarlı.
  - impeccable denetiminde kritik bulgu yok.
  - Tüm metinler üç aşamalı metin kontrolünden geçti.
  - Play Console ön inceleme uyarısı yok.
- **Riskler:**
  - Kapalı test için yeterli test kullanıcısı bulunamaması
  - Küçük örneklemde A/B sonuçlarının anlamsız çıkması → istatistiksel anlamlılık eşiği önceden belirlenir
  - D30, kapalı test süresinde ölçülemez → yayın sonrası izlenir

#### Sprint 4 ek: Yayın derlemesi ve imzalama (karar 5)

**1. AAB üretimi**
- Export ön ayarı: `gradle_build/export_format = AAB`, `--export-release`.
- Play'e yalnızca AAB yüklenir; APK yalnızca test dağıtımı içindir.
- `scripts/build-aab.sh` yazılır. Sıra:
  1. Testler
  2. Ekonomi simülasyonu
  3. Release AAB
  4. `bundletool` ile cihaz APK setine dönüştürüp boyut ölçümü (hedef ≤ 60 MB indirme)
- Sürüm numaraları: her yüklemede `version/code` artar, `version/name` anlamsal sürümdür; ikisi de betikte doğrulanır.
- **16 KB bellek sayfası uyumu:** Play, Android 15+ hedefleyen uygulamaların yerel kütüphanelerinde 16 KB sayfa desteği istiyor (2025 sonu itibarıyla). Godot 4.7.2 kütüphanelerinin uyumu AAB üzerinde kontrol edilecek. **Doğrulanmalı.**

**2. JDK sürüm uyumu**
- Godot 4.7.2 Android şablonu JDK 17 öneriyor. Android Gradle eklentisi 8.6.1 JDK 17+ istiyor.
- Bu ortamda OpenJDK 21 kullanıldı (Gradle 8.11.1 ile çalıştı).
- Yayın derlemesi için JDK sürümü sabitlenir: CI ve yerel makinede aynı JDK (öneri: Temurin 17).
- `scripts/setup-godot.sh` sürümü yazdırır; `build-aab.sh` farklı majör sürümde uyarı verir.

**3. Yayın imza anahtarı (upload key) oluşturma**
- `keytool -genkeypair -v -keystore upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000` (kullanıcının kendi bilgisayarında).
- Şifreler güçlü ve benzersiz olmalı; anahtar deposu ve anahtar şifresi ayrıdır.
- CLI dışa aktarımı ortam değişkenleriyle yapılır; şifreler dosyaya ve repoya yazılmaz:
  - `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`
  - `GODOT_ANDROID_KEYSTORE_RELEASE_USER`
  - `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`
- `.gitignore`: `*.keystore`, `*.jks` (mevcut).

**4. Güvenli yedekleme planı**
- **Anahtar deposu dosyası:** En az iki ayrı fiziksel konum:
  - Şifreli harici disk
  - Şifreli bulut kasası veya parola yöneticisinin dosya eki
- **Şifreler:** Parola yöneticisinde, anahtar dosyasından ayrı saklanır.
- **Sertifika parmak izi** (SHA-256) ROADMAP dışı özel bir notta kaydedilir; kayıp durumunda Play desteğine kanıt olarak kullanılır.
- **Erişim:** Yalnızca proje sahibi. Claude anahtarı görmez ve saklamaz; yayın derlemesi kullanıcının makinesinde veya gizli değişkenli bir CI'da yapılır.
- **Yıllık kontrol:** Yedekten anahtarın açılabildiği test edilir.

**5. Play App Signing kurulumu**
- Play Console'da uygulama oluşturulurken Play App Signing etkin bırakılır (yeni uygulamalarda varsayılan).
- Google uygulama imza anahtarını saklar; geliştirici yalnızca yükleme anahtarını (upload key) tutar.
- Yükleme anahtarı kaybolursa Play Console üzerinden sıfırlama talep edilebilir. Uygulama imza anahtarı kaybolmaz.
- Play App Signing sertifikasının SHA-256 parmak izi kaydedilir. İleride Google girişi veya API anahtarı kısıtlaması kullanılırsa gerekir.
- İlk yükleme kapalı test kanalına yapılır (Sprint 4 kapalı test görevi).

### Süre özeti

| Sprint | Geliştirme | Sizin süreniz | Not |
|---|---|---|---|
| 0: Altyapı | 2 hafta | APK testi (1 gün) | Android araçları dahil |
| 1: Meta katman | 2 hafta | Aday seçimi (Sprint sonunda) | |
| 2: Prototipler | 2 hafta | Telefon testi (3–5 gün) | 3 prototip |
| 3: Fikir seçimi | 1 hafta | Karar oturumu | |
| 4: Cila ve yayın | 4 hafta | Kapalı test koordinasyonu | Kapalı test süresi dahil |
| **Toplam** | **11 hafta** | **+ yaklaşık 1–2 hafta** | Önceki plan: 7–8 hafta |

**Artışın nedenleri:**
- Mekaniklerin takılabileceği modüler altyapı (+1 hafta)
- 3 prototip (+2 hafta)
- Ayrı fikir seçim sprinti (+1 hafta)

---

## 7. Metrikler ve hedefler

> **Önemli:** Aşağıdaki değerler **tasarım hedefidir, ölçüm değildir**. Gerçek değerler Sprint 2'deki prototip testleri (yerel analitik) ve Sprint 4'teki kapalı testle ölçülecektir.

### 7.1 Ana metrik
| Metrik | Hedef | Ölçüm tanımı |
|---|---|---|
| **Günlük toplam oynama süresi (DAU başına)** | **≥ 15 dk** | Günlük oturum sayısı × ortalama oturum süresi. Oturum: ön plandan arka plana; 30 dk'dan uzun boşluk yeni oturum sayılır |

- 15 dakikalık hedef, aşağıdaki iki bileşen hedefinin alt sınırlarının çarpımından türetildi: 3 oturum × 5 dk.
- Bu hedef benim önerimdir; onayınıza tabidir (açık karar 12).

**Bileşenler:**
| Bileşen | Hedef | İlk müdahale noktası |
|---|---|---|
| Günlük oturum sayısı (DAU başına) | ≥ 3 | Çevrimdışı ödül sınırı, bildirim, günlük çarpan |
| Ortalama oturum süresi | 5–8 dk | Tur uzunluğu, "bir tur daha" akışı, meta ekran yoğunluğu |
| Oturum başına tur sayısı | ≥ 4 | Anında yeniden başlatma, kıl payı geri bildirimi |

### 7.2 İkincil metrikler
| Metrik | Hedef | Ölçüm tanımı |
|---|---|---|
| D30 retention | ≥ %10 | 30. günde en az 1 oturum |
| Paylaşım oranı | ≥ %5 | Günlük meydan okumayı bitirenler içinde paylaşım akışını tamamlayanlar |

### 7.3 İzleme metrikleri
| Metrik | Hedef |
|---|---|
| D1 retention | ≥ %40 |
| D7 retention | ≥ %20 |
| Günlük meydan okuma tamamlama | ≥ %50 (DAU) |
| Bildirim izni kabul oranı | ≥ %50 |

**Sorumlu tasarım notu:** Ana metrik oynama süresidir. Ancak oturum hatırlatıcısı ve bildirim sessiz saatleri kapsam dışı bırakılmaz. Bu ayarlar mağaza ve itibar riskine karşı sigortadır (H6).

---

## 8. Risk listesi

### 8.1 Teknik riskler

| # | Risk | Olasılık | Etki | Önlem |
|---|---|---|---|---|
| T1 | Godot Android dışa aktarımında SDK/JDK uyumsuzluğu; Godot 4.5.1 varsayılanı API 35, Play API 36 istiyor | Yüksek | Yüksek | Godot 4.7.2'ye yükseltme (varsayılan API 36); Sprint 0'ın ilk görevi APK; sürümler `setup-godot.sh`'te sabitlenir |
| T12 | Test cihazı (S25+) orta segmenti temsil etmiyor; performans sorunları geç fark edilir | Yüksek | Yüksek | Orta segment test cihazı veya bulut cihaz testi (açık karar 2b); Sprint 0'dan itibaren bellek ve kare süresi bütçesi |
| T2 | Bu ortamda Android cihaz/emülatör yok | Kesin | Orta | Cihaz testleri sizin cihazınızda; mantık testleri headless |
| T3 | Bildirim ve paylaşım için Godot Android eklentisi gerekir; eklentilerin bakımı belirsiz | Orta | Orta | Sprint 1 başında eklenti doğrulaması; gerekirse küçük özel Android eklentisi |
| T4 | Saat manipülasyonu ile çevrimdışı ödül ve seri sömürüsü | Yüksek | Orta | Monoton zaman kontrolü, sunucu saati, çevrimdışı sınırı |
| T5 | Liderlik tablosunda hile | Yüksek | Orta | Sunucuda skor makul aralık kontrolü; günlük tohumda girdi kaydı (replay) doğrulaması (opsiyonel) |
| T6 | Idle büyük sayılar (float taşması) | Orta | Orta | Mantis + üs temsili; AD'nin büyük sayı mantığı referans (kod kopyalanmaz) |
| T7 | Ekonomi dengesizliği (idle turu ezer) | Yüksek | Yüksek | Simülasyon tablosu, uzaktan yapılandırma ile canlı ayar |
| T8 | Ortamın geçici olması (konteyner silinir) | Kesin | Düşük | Her adım commit + push; araçlar betikle yeniden kurulur |
| T9 | Cihazlar arası determinizm (kayan nokta farkı) | Orta | Yüksek | Sabit adımlı, tamsayı/sabit noktalı çekirdek; masaüstü ve Android'de replay karşılaştırma testi (Sprint 0) |
| T10 | Tur modülü arayüzünün bazı mekaniklere uymaması | Orta | Orta | Sözleşme dar tutulur; Sprint 2'de 3 farklı prototiple doğrulanır |
| T11 | Mekanik seçilmeden kalibre edilen ekonominin yanlış çıkması | Yüksek | Orta | Parametreler tek ayar dosyasında; Sprint 3'te gerçek skor dağılımıyla yeniden ayarlanır |

### 8.2 Mağaza politikası riskleri

| # | Risk | Önlem |
|---|---|---|
| M1 | Ücretli rastgele ödül (loot box) | Ücretli rastgelelik yok. Rastgele ödüller yalnızca oynanışla kazanılır [K19][K20] |
| M2 | Gerçek değerli ödül veya kumar algısı | Ödüller oyun içi ve aktarılamaz [K21] |
| M3 | Data safety formu ile gerçek veri akışının uyumsuzluğu | Sprint 1'deki yerel analitik cihaz dışına veri göndermez. Sprint 4'te eklenecek analitik SDK'larının topladığı veri listesi belgelenir, form ona göre doldurulur |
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

**Karar verilenler:**
- ~~Tür~~ → 1 + 3 (kesin)
- ~~Bağlama modeli~~ → B + C
- ~~Ana metrik~~ → Günlük toplam oynama süresi

**Sprint 0'dan önce:**
1. ~~Sprint 0'a başlama onayı~~ → Onaylandı (2026-11-26).
2. ~~Test cihazı~~ → Samsung Galaxy S25+, Android 17 (ön test).
   - ~~2a. Motor sürümü~~ → Godot 4.7.2 (onaylandı)
   - ~~2b. Orta segment test yöntemi~~ → Gerçek cihaz (onaylandı). **Bekleniyor:** cihaz modeli ve Android sürümü (Sprint 0 bitmeden).
   - ~~2c. Performans hedefleri~~ → Onaylandı

**Sprint 1 sırasında:**
3. ~~Çevrimdışı ilerleme üst sınırı~~ → 4 saat, prestij seviyesi başına +1 saat, en fazla 12 saat (karar).
4. **Metrik hedefleri:** Bölüm 7'deki hedefler onaylanıyor mu (ana metrik ≥ 15 dk, günlük ≥ 3 oturum, oturum 5–8 dk)?

**Sprint 1 sonunda:**
5. ~~Prototiplenecek 3 aday~~ → Aday 1, 2, 4 (karar).

**Sprint 3'te (fikir seçimi):**
6. **Mekanik, isim, tema, görsel kimlik:** Ses modu dahil.
7. **Oyun dili:** yalnızca Türkçe, yalnızca İngilizce, ya da ikisi birden.
8. **Ses kaynakları:** Kenney/OpenGameArt ses paketleri yeterli mi, yoksa `asset-gen` ile yerel ses üretimine izin var mı?

**Sprint 4'ten önce:**
9. **Günlük meydan okumada deneme kuralı:** sınırsız deneme + en iyi skor, ya da yalnızca ilk deneme.
10. **Liderlik tablosu altyapısı:** Google Play Games Services, kendi sunucu, ya da yalnızca yerel rekor + paylaşım kartı.
11. **Analitik ve A/B aracı:** Firebase, GameAnalytics veya başka bir araç.
12. **Gelir modeli:** reklamsız ücretli, ödüllü reklam, kozmetik satın alma, ya da ilk sürümde gelir yok. M1, M6 ve H3 kapsamını belirler.
13. **18+ hedefinin anlamı:** İçerik derecelendirmesi mi, yoksa yalnızca pazarlama kitlesi mi?

**Ürün kararı (Sprint 1 sırasında):**
16. ~~Günlük turun değişme saati~~ → **UTC** (karar). Kalan süre yerel saatle gösterilir.

**Genel:**
14. **Ekip ve süre:** "1 geliştirici + Claude" varsayımı doğru mu? Hedef yayın tarihi var mı?
15. **Varsayılan branch:** GitHub'da varsayılan branch hâlâ `ccr-2005de84-r2ugcc`. `main` yapmanız önerilir (repo Settings → Default branch). Benim bu ayarı değiştirme aracım yok.
