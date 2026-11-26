# ANALIZ.md: Bağımlılık ve Elde Tutma (Retention) Analizi

- Tarih: 2026-11-26
- Kapsam: Konseptten bağımsız analiz. Çekirdek döngü (core loop) kurulmadı, oyun fikri seçilmedi.
- Hedef kitle: 18+. Families politikası kapsam dışı.
- Kural: Kod veya asset kopyalanmadı. Yalnızca mantık raporlandı. Dosya yolları kanıt göstermek içindir.

---

## 0. Yöntem

### 0.1 REA kurulumu
- Kaynak: `https://github.com/morluto/rea` (resmi), commit `0053ad5`, sürüm 6.10.1.
- Kurulum: `npm ci` + `npm run build:cached`. `rea --help` ve `rea doctor` çalıştı.
- REA'nın MCP kaydı ve skill kurulumu yapılmadı. CLI yeterli oldu. Ajan entegrasyonu gerekirse `rea setup` ayrıca çalıştırılır.

### 0.2 REA'nın bu çalışmadaki sınırı
REA tersine mühendislik aracıdır. Açık kaynak kodda iki modu işe yaradı:

| Mod | Ne verir | Uygulandığı diller |
|---|---|---|
| `analyze-javascript-application` | Tam semantik grafik: fonksiyon, metot, olay, veri akışı, kaynak satırı | JS / TS |
| `import-reference-source` | Dosya envanteri, dil tespiti, hash. Fonksiyon düzeyi yok | Rust, Python, Scala, Java, PHP |

- REA, Java/Scala/Python/Rust kaynak kodunu fonksiyon düzeyinde ayrıştırmaz. Bu repolarda REA envanteri ile modül seçildi; mantık, seçilen dosyalar elle okunarak doğrulandı.
- Pixelfed `.vue` dosyalarını REA ayrıştıramadı. Pixelfed'in sıralama ve hikâye mantığı PHP servislerinde olduğu için elle okundu.
- Büyük repolarda yalnızca retention modülleri incelendi: akış, sıralama, ödül, bildirim, ilerleme.

### 0.3 Repo envanteri ve lisanslar

| Repo | Commit | Dil | REA modu | REA sonucu | Lisans |
|---|---|---|---|---|---|
| xai-org/x-algorithm | 52d4598 | Rust, Python | envanter + elle okuma | — | Apache-2.0 |
| bluesky-social/feed-generator | 70e172e | TS | JS analizi (`src/`) | 145 dosya, 423 fonksiyon, 0 hata | MIT |
| bluesky-social/social-app | 61f2efc | TS/React Native | JS analizi (akış, bildirim, NUX modülleri) | 32 dosya, 535 fonksiyon, 0 hata | MIT |
| reddit-archive/reddit | 753b174 | Python/Cython | envanter + elle okuma | `r2/lib/db`: 11 dosya | CPAL-1.0 |
| mastodon/mastodon | 3855840 | Ruby + TS | JS analizi (timeline, streaming, markers) | 112 eşleşme | AGPL-3.0 |
| pixelfed/pixelfed | 6dd7921 | PHP + Vue | envanter + elle okuma (Vue ayrıştırılamadı) | — | AGPL-3.0 |
| lichess-org/lila | 8dec09d | Scala + TS | JS analizi (`ui/storm`, `ui/lib/src/puz`) + Scala elle okuma | 20 dosya, 110 fonksiyon, 0 hata | AGPL-3.0 |
| gabrielecirulli/2048 | 478b6ec | JS | JS analizi (tamamı) | 10 dosya, 97 fonksiyon, 0 hata | MIT |
| 00-Evan/shattered-pixel-dungeon | 0fbf411 | Java | envanter + elle okuma | — | GPL-3.0 |
| Anuken/Mindustry | 19a0f40 | Java | envanter + elle okuma | — | GPL-3.0 |
| IvarK/AntimatterDimensionsSourceCode | 5409e32 | JS | JS analizi (`src/core` retention modülleri + `game.js`) | 31 dosya, 839 fonksiyon, 0 hata | MIT |

**Lisans uyarısı:**
- GPL-3.0, AGPL-3.0 ve CPAL lisanslı repolardan kod alınırsa oyunun kaynağını açma yükümlülüğü doğar.
- Bu çalışmada yalnızca mantık raporlandı. Uygulama aşamasında kod sıfırdan yazılmalıdır.

---

## 1. Repo bazında bulgular

### A) Sosyal akış ve öneri algoritmaları

#### A1. xai-org/x-algorithm ("For You" akışı)

**Kullanıcıyı tutan sinyaller (`home-mixer/params/param.rs`):**
- Model her gönderi için kullanıcının olası eylemlerinin olasılığını tahmin eder. Skor, bu olasılıkların ağırlıklı toplamıdır.
- Ağırlıklar ham sayılara değil, tahmin edilen olasılıklara uygulanır. Repo bunu kod yorumlarında açıkça belirtir.

| Sinyal | Ağırlık | Yorum |
|---|---|---|
| Bağlantıyı kopyalayıp paylaşma | 20.0 | En güçlü pozitif sinyal: içeriği dışarı taşıma |
| Yanıt, alıntı, DM ile paylaşma | 5.0 | Aktif katılım |
| Yazarı takip etme | 4.0 | Uzun vadeli bağ |
| Paylaşma (genel) | 2.118 | |
| Beğeni | 0.708 | Görece zayıf sinyal |
| Tıklama sonrası okuma süresi | 0.385 | Süre bazlı |
| Tıklama / bağlantı açma | 0.274 / 0.2 | |
| Kalma süresi (dwell) | 0.05 + sürekli süre 0.0075 | |
| Okumadan geçme (not dwelled) | −0.02 | |
| Bloklama / ilgilenmiyorum / sessize alma | −31.2 / −53.07 / −58.8 | Güçlü negatif |
| Şikâyet | −234.0 | En güçlü negatif |

**Sıralama mantığı:**
1. **Sorgu hazırlama** (`home-mixer/query_hydrators/`): Kullanıcının son etkileşim dizisi, görülen ve sunulan gönderiler, geçmiş istek zamanları toplanır.
2. **Aday kaynakları:**
   - Takip edilenler (`thunder/`)
   - Takip dışı keşif (`phoenix/`, `simclusters/`)
   - Popüler gönderiler
3. **Ön filtreler** (`home-mixer/filters/`):
   - 48 saatten eski gönderiler (`age_filter.rs`)
   - Daha önce görülenler (`previously_seen_posts_filter.rs`)
   - Daha önce sunulanlar (`previously_served_posts_filter.rs`)
   - **Sonuç:** Akış hiç tekrar etmez, her açılışta yeni içerik gelir.
4. **Skorlama** (`xai-value-model/scoring.rs`): Ağırlıklı toplam, ardından:
   - Aynı yazarın tekrarına azalan çarpan (`diversity_multiplier`)
   - Takip dışı içeriğe indirim
   - Yeni yazara destek (`author_cold_start.rs`, Thompson sampling)
5. **Keşif:** `page_rl_exploration_scorer.rs` sayfayı Plackett-Luce örneklemesiyle kısmen rastgele sıralar. Bu, akışın **değişken ödül** katmanıdır: en iyi içerik her zaman aynı sırada gelmez.
6. **Yeni ve geri dönen kullanıcı koruması** (`new_user_min_engagement_filter.rs`):
   - Yeni hesaplara ve uzun aradan sonra dönen kullanıcılara (`within_resurrection_window`) yalnızca kanıtlanmış yüksek etkileşimli içerik gösterilir.
   - **Oyun karşılığı:** İlk oturum ve geri dönüş oturumu en güvenli, en tatmin edici içerikle açılmalıdır.
7. **Model hedefi:** `phoenix/xrex/models/loss_recsys.py` geçirilen süreyi tahmin eder. README'ye göre 2026-10'dan itibaren retrieval sonuna kadar okunan içeriği de hedefler.

**Aktarılabilir tür:** Prosedürel içerik sunan her tür (bölüm, bulmaca, görev sıralaması). Oyunda "içerik" = sıradaki seviye veya meydan okuma.

#### A2. bluesky-social/feed-generator
- **Mekanik:** Akış, tek bir fonksiyonun döndürdüğü gönderi ID listesidir ("skeleton").
- **Kod:**
  - `src/algos/whats-alf.ts` → `handler`: `indexedAt` sırasına göre `limit` kadar kayıt döndürür, `cursor` ile sayfalar.
  - `src/algos/index.ts`: algoritma kaydı.
- **Mantık:** Sıralama ile sunum ayrıdır. Algoritma değiştirilebilir bir eklentidir.
- **Aktarılabilir tür:** Günlük meydan okuma listesi veya seviye kuyruğu üreten her tür. A/B testi için algoritma değiştirme altyapısı sağlar.

#### A3. bluesky-social/social-app
- **Sonsuz kaydırma:** `PostFeed.tsx` → `fetchNextPage`; `feed.ts` → `useInfiniteQuery`.
- **Yeni içerik yoklama:** `PostFeed.tsx` → `pollLatest` + `pollInterval` (`setInterval`). Kullanıcı akıştayken yeni içerik olduğu bildirilir.
- **Okunmamış rozeti:** `state/queries/notifications/unread.tsx` → `UPDATE_INTERVAL = 30 sn`; `home-badge.tsx` → `useHomeBadge`. Rozet geri dönüş çağrısıdır.
- **Görüldü takibi:** `onPostSeen`, `seenPostUrisRef`. Görülen içerik tekrar sunulmaz.
- **Geri bildirim döngüsü:** `feedFeedback`, `ShowLessFollowup.tsx`. "Daha az göster" sinyali sıralamaya geri beslenir.
- **Akış sonu:** `FollowingEndOfFeed.tsx`, `DiscoverFallbackHeader.tsx`. Takip akışı bitince kullanıcı keşif akışına yönlendirilir; çıkış anı yeni bir girişe çevrilir.
- **Push bildirimleri:** `lib/notifications/notifications.ts` → `_registerPushToken`, rozet sayısı yönetimi.
- **Aktarılabilir tür:** Oyunun menü ve HUD katmanı. Örnekler: "yeni meydan okuma var" rozeti, bitiş ekranından sıradaki içeriğe otomatik yönlendirme.

#### A4. reddit-archive/reddit ("Hot" sıralaması)
- **Kod:** `r2/r2/lib/db/_sorts.pyx` → `_hot(ups, downs, date)`.
- **Formül:** `işaret × log10(max(|oy farkı|, 1)) + (saniye − 1134028003) / 45000`.
- **Mantık:**
  - Oylar logaritmik etkiler: ilk 10 oy, sonraki 100 oy kadar etkilidir.
  - Zaman doğrusal etkiler: yaklaşık 12,5 saatlik tazelik 10 kat oy farkına eşittir.
  - Sonuç: Eski içerik kendiliğinden düşer, sayfa sürekli tazelenir.
- **Aktarılabilir tür:** Topluluk içerikli oyunlar (kullanıcı seviyeleri, haftalık en iyi tasarımlar). Ayrıca "günün popüler meydan okuması" listesi.

#### A5. mastodon/mastodon (kronolojik referans)
- **Kronolojik akış:** `actions/timelines.js` → `expandHomeTimeline`, `expandTimeline`. Sıralama yoktur, en yeni en üsttedir.
- **Bekleyen öğeler:** `reducers/timelines.js` → `pendingItems`, `TIMELINE_LOAD_PENDING`. Kullanıcı aşağıdayken yeni içerik akışa eklenmez, "yeni gönderiler" düğmesinde bekler. Otomatik devam bilinçli olarak engellenir.
- **Kaldığın yer işareti:** `actions/markers.ts` → `submitMarkers`, `lastReadId`. Kullanıcı geri döndüğünde kaldığı yerden devam eder.
- **Canlı akış:** `actions/streaming.js` → `connectTimelineStream`, `fillHomeTimelineGaps`.
- **Aktarılabilir tür:** "Kaldığın yerden devam" (bölüm kaydı, oturum sürdürme). Sorumlu tasarım referansı.

### B) Instagram benzeri

#### B1. pixelfed/pixelfed
- **Keşif havuzu:** `app/Services/DiscoverService.php` → `getDailyIdPool`:
  - Son 3 aydan, yazar başına 1 gönderi, rastgele sıralı 300 kayıt
  - 6 saat önbellek (`getForYou`)
  - Sonuç: Gün içinde birkaç kez değişen, yazar tekrarı olmayan rastgele keşif.
- **Ana akış:** `HomeTimelineService.php` → `FEED_LIMIT = 400`, `scoreForStatus`, `getRankedMaxId`. Önbellekli, sayfalı akış.
- **Hikâyeler:** `StoryService.php`:
  - `expires_at > now()` filtresiyle 24 saat sonra kaybolan içerik
  - Görüldü bilgisi 86400 sn tutulur
  - `StoryViewService.php` → `record` ile kim gördü takibi
- **Etkileşim:** `LikeService.php`, `FollowerService.php`, `NotificationService.php`.
- **Aktarılabilir tür:**
  - 24 saatlik süreli içerik (günlük meydan okuma, süreli etkinlik)
  - "Arkadaşın bugün oynadı" bildirimi

### C) Rekabet ve rekor

#### C1. lichess-org/lila
- **Puan sistemi:** `modules/rating/src/main/Glicko.scala`, `RatingRegulator.scala`. Glicko-2 belirsizlik payıyla çalışır: yeni oyuncunun puanı hızlı oynar, sonra oturur.
- **Bulmaca serisi:** `modules/puzzle/src/main/PuzzleStreak.scala`:
  - Puzzle Streak'te her doğru çözüm bir sonraki zorluk kovasına geçirir (`buckets`: 1050→3, … 2799→21).
  - İlk hata seriyi bitirir.
- **Puzzle Storm (zamana karşı):**
  - `ui/storm/src/config.ts`: 3 dakika başlangıç süresi, hatada −10 sn ceza (`malus`). Kombo seviyeleri 5 / 12 / 20 / 30 doğruda sırasıyla +3 / +5 / +7 / +10 sn bonus.
  - REA: `ui/lib/src/puz/combo.ts` → `Combo.bonus`; `ui/storm/src/view/end.ts` → `newHigh`, `renderSummary`.
- **Çok katmanlı rekor:** `modules/storm/src/main/StormHigh.scala`:
  - Günlük / haftalık / aylık / tüm zamanlar rekoru ayrı tutulur.
  - Oyuncu tüm zamanlar rekorunu kıramasa bile "bugünün rekoru" ile sık sık yeni rekor hissi yaşar.
- **Turnuva serisi:** `modules/tournament/src/main/arena/ArenaSheet.scala` → `isOnFire`. Üst üste 2 galibiyetten sonra puanlar ikiye katlanır.
- **Rövanş:** `modules/round/src/main/Rematcher.scala`. Oyun sonunda tek tıkla yeni maç. Bu, "bir maç daha" döngüsünün kodudur.
- **Aktarılabilir tür:** Rekabetçi bulmaca, arkade, beceri oyunları.

### D) Bağımlılık yapıcı oyunlar

#### D1. gabrielecirulli/2048
- **Basit kural, sürekli ilerleme:** `js/game_manager.js` → `move`, `mergedFrom`. Her hamlede birleşme ve skor artışı.
- **Rekor:** `js/local_storage_manager.js` → `getBestScore` / `setBestScore`; `js/html_actuator.js` → `updateBestScore`.
- **Kazandıktan sonra devam:** `keepPlaying`, `isGameTerminated`. 2048'e ulaşınca oyun bitmez, "devam et" seçeneği sunulur.
- **Anında yeniden başlama:** `on:restart` dinleyicisi. Kaybettikten sonra tek tuşla yeni oyun.
- **Aktarılabilir tür:** Bulmaca, birleştirme (merge), arkade.

#### D2. 00-Evan/shattered-pixel-dungeon (roguelike)
- **Günlük tohum (seed):** `Dungeon.java` → `initSeed`:
  - `daily` modunda tohum UTC tarihinden üretilir; herkes aynı zindanı oynar.
  - `Rankings.java` → `dailyScoreHistory`: Günlük skor geçmişi tutulur.
- **Skor:** `Rankings.java` → `calculateScore`: seviye × en derin kat × 65 (üst sınır 50.000) + görev skorları.
- **Kalıcı ilerleme:** `Badges.java`:
  - Rozetler (`BadgeType`)
  - Karakter kilitleri (`UNLOCK_MAGE`, `UNLOCK_ROGUE` …): ilk yükseltme kullanımında Büyücü açılır.
- **Ölüm sonrası iz:** `Bones.java`. Ölen kahramanın eşyası bir sonraki oyunda aynı katta bulunabilir; kayıp bir sonraki koşuya umut olarak taşınır.
- **Koleksiyon:** `journal/Catalog.java` → `seen`, `useCount`: Görülen eşya kataloğu.
- **Aktarılabilir tür:** Roguelike/roguelite, kart, zindan, kısa koşulu aksiyon.

#### D3. Anuken/Mindustry (otomasyon / strateji)
- **Teknoloji ağacı:** `content/SerpuloTechTree.java` (202 düğüm); `ctype/UnlockableContent.java` → `unlock`, `unlocked`. Her açılım yeni hedef doğurur.
- **Üretim istatistiği:** `game/SectorInfo.java` → `production`, `export`, `handleProduction`. Oyuncu sayısal büyümeyi izler; optimizasyon döngüsü buradan doğar.
- **Arka planda ilerleme:** `game/Universe.java` → `runTurn`. Oyuncu başka sektördeyken ele geçirilmiş sektörler tur bazında üretmeye devam eder.
- **Hedefler:** `game/Objectives.java` → `Research`, `SectorComplete`.
- **Aktarılabilir tür:** Otomasyon, kule savunma, şehir kurma.

#### D4. IvarK/AntimatterDimensionsSourceCode (idle / incremental)
- **Katlanarak büyüme:** `game.js` → `gameLoop`. Sayılar büyük sayı kütüphanesiyle katlanarak artar.
- **Prestij katmanları:**
  - `big-crunch.js` → `bigCrunchReset`, `bigCrunchGiveRewards`
  - `eternity.js` → `giveEternityRewards`, `eternityResetRequest`
  - `reality.js`
  - Her katman ilerlemeyi sıfırlar, karşılığında kalıcı çarpan verir (`gainedInfinityPoints`, `gainedEternityPoints`).
  - "Yeniden başlamak" bir kayıp olarak değil, hızlanma olarak yaşanır.
- **Çevrimdışı ödül:**
  - `game.js` → `simulateTime`: Kapalıyken geçen süre simüle edilir (`offlineTicks: 1e5`, `player.js`).
  - `away-progress.js` → `AwayProgress`: Dönüşte "sen yokken kazandıkların" ekranı.
- **Başarım çarpanı:** `achievements/normal-achievement.js` → `_power`: Tamamlanan her satır ×1,25, her başarım ×1,03 kalıcı güç verir. Koleksiyon tamamlama doğrudan oynanışa bağlanır.
- **Otomasyon:** `applyAutoprestige`, `passivePrestigeGen`. İlerledikçe tekrar eden iş otomatikleşir.
- **Haber bandı:** `news-ticker.js` → `addSeenNews`. Görülen mesaj takibi, gizli başarımlar (`secret-achievement.js`).
- **Aktarılabilir tür:** Idle, incremental, tıklama, hibrit-casual meta katmanı.

---

## 2. Kapalı platformlar: Herkese açık bilgilerle analiz

- Doğrulama tarihi: 2026-11-26, web araması.
- Tersine mühendislik yapılmadı.
- Her iddianın yanında kaynak numarası var: [K1], [K2] … Kaynak listesi bölüm sonundadır.
- **Kaynak türü işaretleri:** (R) resmi şirket kaynağı, (A) akademik çalışma, (İ) ikincil kaynak (basın, rehber, wiki).
- Doğrulanamayan iddialar çıkarıldı. Çıkarılanlar 2.5'te listelendi.

### 2.1 TikTok
- **Öneri sinyalleri** [K1](R):
  - Her kullanıcının akışı kendine özeldir.
  - Sinyaller: beğeni, paylaşım, takip, yorum gibi etkileşimler; video bilgisi; cihaz ve hesap ayarları.
  - Videolar, kullanıcının ilgilenme olasılığına göre sıralanır.
  - Yeni kullanıcı, popüler videolardan oluşan genel bir akışla başlar.
- **Tahmin skoru ve çeşitlilik** [K2](R): Her videoya etkileşim olasılığını tahmin eden bir skor verilir. En yüksek skorlu videolar akışa girmeden önce benzerlik kontrolünden geçer, böylece art arda gelen videolar birbirinden farklı olur.
- **"Bu video neden önerildi" özelliği** [K3](R): 2022'de eklendi; izleme, beğeni, paylaşım, yorum ve aramaları gerekçe olarak gösterir.
- **Süre sınırı** [K4](İ): 2023-03-01 itibarıyla 18 yaş altındaki hesaplara varsayılan 60 dakikalık günlük sınır getirildi. Sınır dolunca devam etmek için şifre girmek gerekir.
- **Oyun karşılığı:**
  - Yeni oyuncu için kanıtlanmış genel içerikle başlangıç
  - Art arda gelen içerikte çeşitlilik kontrolü

### 2.2 Instagram
- **Kaynak** [K5](R): Adam Mosseri, "Instagram Ranking Explained", 2023-05-31.
- **Ayrı algoritmalar:** Feed, Stories, Explore, Reels ve Search ayrı algoritmalar kullanır.
- **Feed sinyalleri (önem sırasına yakın):**
  1. Kullanıcının etkinliği: beğenilen, paylaşılan, kaydedilen, yorum yapılan gönderiler
  2. Gönderi bilgisi
  3. Paylaşan kişi bilgisi
  4. Etkileşim geçmişi
- **Stories:** Takip edilen hesaplardan başlar. Bir hesabın hikâyelerini ne sıklıkla izlediğin sinyaldir.
- **Reels** [K6](İ): Ses, görsel ve popülerlik sinyalleri. Sessiz, çerçeveli veya çoğunlukla yazı içeren Reels'in sıralamada geriye düşürüldüğü yalnızca ikincil kaynakta geçer.
- **Oyun karşılığı:** Her ekran (günlük meydan okuma, serbest mod, keşif) ayrı seçim kuralına sahip olabilir.

### 2.3 Mobil oyunlar ve oyunlaştırılmış uygulamalar

#### Duolingo (seri, oyunlaştırılmış uygulama)
- **Seri ve ertesi gün devamı** [K7](R): 7 günlük seriye ulaşan öğrenenlerin ertesi gün devam etme olasılığı, serisi olmayanlara göre 2,4 kat yüksek.
- **Seri dondurucu** [K7](R):
  - Bir günlük ara verme hakkı; aynı anda en fazla 2 adet.
  - Gerekçe: Esnek hedeflerin katı kurallardan daha motive edici olduğunu gösteren akademik çalışma (Penn ve UCLA).
- **A/B test sonuçları** [K8](R, şirket içi test, hakemli değil):
  - Seri mekaniğinin iyileştirilmesi D14 retention'da +%3,3
  - Seri bahsi (streak wager) testinde D7 retention'da +%14
- **Bildirim zamanlaması** [K9](A):
  - Yancey ve Settles, KDD 2020.
  - Hatırlatıcı seçiminde "recovering bandit" algoritması kullanılır. Ödül tanımı: bildirimden sonraki 2 saat içinde ders tamamlanması.
  - Aynı mesajın sık tekrarı etkiyi düşürür.
- **Oyun karşılığı:**
  - Seri + ücretsiz dondurucu
  - Bildirim metni rotasyonu
  - Başarı tanımı: bildirim sonrası 2 saatte oturum açılması

#### Snapchat (Snapstreak)
- [K10](İ): Seri bitmek üzereyken arkadaşın adının yanında kum saati simgesi çıkar.
- **Kum saatinin ne zaman göründüğü:** Bitişten "yaklaşık 4 saat önce" bilgisi resmi değil, doğrulanamadı.

#### Candy Crush Saga (King)
- [K11](İ, fan wiki ve rehber):
  - Hamle bitince "+5 hamle" devam satın alma teklifi gelir.
  - Aynı bölümde tekrarlandıkça fiyat artar.
  - Ek hamleler reklam izleyerek veya çark çevirerek de kazanılabilir.
- **Can yenilenme süresi:** Resmi kaynakla doğrulanamadı.

#### Brawl Stars (Supercell)
- **Loot box kaldırıldı** [K12](İ): Aralık 2022'de kaldırıldı, yerine sabit ödüllü "Starr Road" geldi.
- **Rastgele ödül geri geldi** [K12](İ): Haziran 2023'te "Starr Drops" adıyla geri döndü. Supercell rastgele ödülün etkileşim açısından değerli olduğunu belirtti.
- **Gelir etkisi:** Kaynaklar çelişkili. Bir analiz kaldırma sonrası 5 ayda −%14 gelir bildiriyor; Supercell sonraki değişikliklerle gelirin 8,8 katına çıktığını söylüyor [K13](İ).
- **Oyun karşılığı:** Rastgele ödül tamamen kaldırılmamalı; yalnızca oynanışla kazanılmalı.

#### Clash Royale (Supercell)
- **Lucky Drops** [K14](R): 2024-03-18 güncellemesiyle günlük görevlerle kazanılan "Lucky Drops" geldi.
- **Sandık anahtarları** [K15](R): 2024-12-20'de kaldırılacakları duyuruldu.
- **Sandık zamanlayıcıları** [K16](İ): 2025-03'te kaldırıldı; maç sonrası anlık ödüle geçildi. Belirtilen gerekçe: sürtünme ve karmaşıklığı azaltmak.
- **Oyun karşılığı:** Bekleme zamanlayıcısı yerine anlık ödül.

#### Pokémon GO (Niantic)
- **Günlük ilk yakalama bonusu ve 7 gün serisi** [K17](R): 7. günden sonra seri sıfırlanır ve yeniden başlar. Günler yerel saatle gece yarısında yenilenir.
- **Bonus miktarları:** 2016 duyurusu ile güncel yardım sayfası farklı değerler veriyor; güncel değer doğrulanamadı.
- **Oyun karşılığı:** Döngüsel 7 günlük seri. Seri sonsuz büyümez, her hafta tamamlanır. Seri kaybı baskısını azaltır.

### 2.4 Akademik ve düzenleyici dayanaklar
- **Near-miss** [K18](A): Clark ve ark., Neuron 61(3), 2009.
  - Kıl payı kaçırmalar tam kayıptan daha az hoş bulundu ama oynama isteğini artırdı.
  - Kazançla aynı ödül devrelerini (ventral striatum, insula) çalıştırdı.
  - Etki, oyuncunun kontrol hissi olduğunda daha güçlüydü.
  - Çalışma sağlıklı gönüllülerle yapıldı. Bağımlılıkla nedensel bağ doğrudan test edilmedi.
- **Google Play, loot box** [K19](İ, 2019 basını; güncel politika metni [K20](R) üzerinden kontrol edilmeli):
  - Satın almayla rastgele sanal öğe veren uygulamalar oranları satın almadan önce açıkça göstermek zorundadır.
  - Loot box yasak değildir.
- **Google Play, gerçek para kumarı** [K21](R):
  - Gerçek para veya gerçek değerli ödüllü oyunlar genel olarak yasaktır.
  - Yalnızca lisanslı ve Google onaylı uygulamalara istisna tanınır.
  - Lisanslı olmayan uygulamalar gerçek para oyunu, piyango veya turnuva işlevi sunamaz.
- **Android 13 bildirim izni** [K22](R):
  - Yeni kurulan uygulamalarda bildirimler varsayılan olarak kapalıdır.
  - `POST_NOTIFICATIONS` izni çalışma zamanında istenir.
  - Google, iznin bağlam içinde ve gerekçesiyle istenmesini önerir.
- **Belçika** [K23](İ): Oyun Komisyonu Nisan 2018 raporunda Overwatch, FIFA 18 ve CS:GO'daki ücretli loot box'ları kumar yasasına aykırı buldu. Yaptırım: 5 yıla kadar hapis ve 800.000 €'ya kadar para cezası.
- **AB CPC ağı** [K24](İ):
  - "Oyun içi sanal para birimleri temel ilkeleri" 2025-03-21'de yayımlandı. ANALIZ.md'nin ilk sürümünde yanlışlıkla 2024 yazılmıştı; düzeltildi.
  - 7 ilke: fiyatın gerçek parayla açık gösterimi, çok adımlı para dönüşümünden kaçınma, cayma hakkı vb.
  - Bağlayıcı değildir, ancak tüketici otoritelerinin yorumunu gösterir.
  - Yalnızca gerçek parayla alınabilen para birimlerini kapsar. Yalnızca oynayarak kazanılan para birimleri kapsam dışıdır.

### 2.5 Çıkarılan veya düzeltilen iddialar
- **Brawl Stars kaldırma tarihi:** İlk sürümde "2024" yazıyordu; doğrusu Aralık 2022. Düzeltildi.
- **Supercell'in gerekçesi:** İlk sürümde "düzenleyici baskı" yazıyordu. Resmi kaynakta bulunamadı; çıkarıldı.
- **"Duolingo blogu serinin ana retention aracı olduğunu yazar":** Genel ifade, ölçülebilir veriyle (K7, K8) değiştirildi.
- **Royal Match mekanikleri:** Doğrulanamadı, çıkarıldı.
- **Vampire Survivors koşu süreleri:** Doğrulanamadı, çıkarıldı.
- **Instagram:** "Okunmamış halka" ve "hepsini gördün" ifadeleri bu aramada resmi kaynakla doğrulanamadı, çıkarıldı.
- **Duolingo lig sistemi:** Bu aramada kaynakla doğrulanmadı, çıkarıldı.

### 2.6 Kaynaklar
- [K1] TikTok Newsroom, "How TikTok recommends videos #ForYou" (2020): https://newsroom.tiktok.com/how-tiktok-recommends-videos-for-you/?lang=en
- [K2] TikTok Transparency, "Introduction to the TikTok recommendation system": https://www.tiktok.com/transparency/recommendation-system/
- [K3] TikTok Newsroom, "Learn why a video is recommended For You" (2022): https://newsroom.tiktok.com/learn-why-a-video-is-recommended-for-you?lang=en
- [K4] NPR, 2023-03-01: https://www.npr.org/2023/03/01/1160317717/tiktok-teens-screen-time-limit-mental-health
- [K5] Instagram, "Instagram Ranking Explained": https://about.instagram.com/blog/announcements/instagram-ranking-explained
- [K6] Social Media Today: https://www.socialmediatoday.com/news/instagram-shares-new-explainer-on-how-its-feed-reels-and-stories-algorithm/651705/
- [K7] Duolingo Blog, "How Duolingo streak builds habit": https://blog.duolingo.com/how-duolingo-streak-builds-habit
- [K8] Duolingo Blog, "Improving the streak": https://blog.duolingo.com/improving-the-streak
- [K9] Yancey & Settles, KDD 2020: https://research.duolingo.com/papers/yancey.kdd20.pdf
- [K10] Bustle: https://www.bustle.com/articles/161015-what-does-the-snapchat-hourglass-emoji-mean-folks-on-snapstreaks-will-want-to-pay-attention-to
- [K11] Candy Crush Wiki, "Extra moves": https://candycrush.fandom.com/wiki/Extra_moves
- [K12] Game Developer: https://gamedeveloper.com/business/supercell-pulls-loot-boxes-from-brawl-stars-in-favor-of-deterministic-rewards-
- [K13] Mobilegamer.biz: https://mobilegamer.biz/supercell-explains-brawl-stars-big-comeback-from-an-all-time-low-to-8-8x-revenue/ ; Deconstructor of Fun: https://www.deconstructoroffun.com/blog/why-removing-loot-boxes-in-brawlstars-failed
- [K14] Supercell, "Game update: Lucky Drops": https://supercell.com/en/games/clashroyale/blog/release-notes/game-update-lucky-drops
- [K15] Supercell, "Chest key changes": https://supercell.com/en/games/clashroyale/blog/news/chest-key-changes
- [K16] RoyaleAPI: https://royaleapi.com/blog/rip-chests-2025-q1-update
- [K17] Niantic Yardım Merkezi, "Daily bonuses": https://niantic.helpshift.com/hc/en/6-pokemon-go/faq/105-daily-bonuses/ ; Pokémon GO: https://pokemongo.com/en/news/daily-bonus
- [K18] Clark ve ark. (2009), Neuron: https://pmc.ncbi.nlm.nih.gov/articles/PMC2658737
- [K19] Engadget (2019): https://www.engadget.com/2019/05/30/google-android-apps-odds-loot-boxes/
- [K20] Google Play, Ödemeler politikası: https://play.google.com/about/monetization-ads/payments
- [K21] Google Play, "Real-Money Gambling, Games, and Contests": https://support.google.com/googleplay/android-developer/answer/9877032
- [K22] Android Developers, "Notification runtime permission": https://developer.android.com/develop/ui/views/notifications/notification-permission
- [K23] PC Gamer (2018): https://www.pcgamer.com/belgiums-gambling-commission-rules-against-loot-boxes-in-overwatch-fifa-18-and-csgo/
- [K24] Linklaters: https://techinsights.linklaters.com/post/102k6t4/game-changer-eu-introduces-consumer-protection-guidance-for-in-game-virtual-curr ; Avrupa Komisyonu: https://commission.europa.eu/topics/consumers/consumer-rights-and-complaints/enforcement-consumer-protection/coordinated-actions/social-media-online-games-and-search-engines_en

### 2.7 Mekanik tablosu

**Beklenen etki ölçeği:** "+" = olumlu etki, sayısı arttıkça güçlü. "0" = belirgin etki beklenmez. Bu değerler ölçüm değil, tasarım beklentisidir. Gerçek değerler Sprint 3'teki A/B testleriyle ölçülecek.

| Mekanik | Psikolojik tetikleyici | Koddaki örnek (repo + dosya) | En güçlü çalıştığı türler | Beklenen etki (D1 / D7 / D30) | Uygulama zorluğu |
|---|---|---|---|---|---|
| Değişken ödül | Değişken oranlı pekiştirme: belirsiz ödül beklentisi dopamin tepkisini artırır | x-algorithm `home-mixer/scorers/page_rl_exploration_scorer.rs` (Plackett-Luce örnekleme); SPD `items/Generator.java` (rastgele eşya) | Roguelike, kart, aksiyon, bulmaca | ++ / ++ / + | Orta |
| Sonsuz döngü | Doğal durma noktasının olmaması; tamamlanmamışlık hissi | social-app `PostFeed.tsx` → `fetchNextPage`; x-algorithm `previously_seen_posts_filter.rs` | Arkade, sonsuz koşu, prosedürel bulmaca | ++ / + / + | Düşük–Orta |
| Otomatik devam | Varsayılan etkisi: devam etmek için karar gerekmez, durmak için gerekir | social-app `pollLatest`; karşıt örnek Mastodon `reducers/timelines.js` → `pendingItems` | Arkade, kısa tur oyunları | ++ / + / 0 | Düşük |
| Seri (streak) | Kayıptan kaçınma, yatırılan emeği koruma | lila `modules/puzzle/src/main/PuzzleStreak.scala`; lila `arena/ArenaSheet.scala` → `isOnFire` | Tüm türler (günlük meta katmanı) | + / +++ / +++ | Düşük |
| Günlük ödül | Alışkanlık oluşturma; günlük tetikleyici | SPD `Dungeon.java` → `initSeed` (günlük tohum); Pixelfed `DiscoverService.php` (günlük havuz) | Tüm türler | + / ++ / ++ | Düşük |
| İlerleme barı | Hedef gradyanı etkisi: hedefe yaklaştıkça çaba artar | Mindustry `SerpuloTechTree.java`, `UnlockableContent.java`; AD `player-progress.js` | RPG, idle, otomasyon, bölüm haritası | + / ++ / ++ | Düşük |
| "Bir tur daha" | Kısa tur, düşük yeniden başlama maliyeti, "bu sefer olacak" inancı | 2048 `game_manager.js` → `restart`; lila `Rematcher.scala` | Arkade, bulmaca, roguelike, rekabet | +++ / ++ / + | Düşük |
| Sosyal karşılaştırma | Sosyal karşılaştırma kuramı: kendini başkalarıyla kıyaslama | lila `StormHigh.scala` (gün/hafta/ay rekorları); SPD `Rankings.java` | Rekabet, arkade, günlük meydan okuma | + / ++ / ++ | Orta (sunucu gerekir) |
| FOMO / sınırlı süreli etkinlik | Kıtlık ilkesi, kaçırma korkusu | Pixelfed `StoryService.php` (`expires_at`, 24 saat); x-algorithm `age_filter.rs` (48 saat) | Canlı servis oyunları, koleksiyon, gacha dışı etkinlikler | 0 / ++ / ++ | Orta |
| Near-miss (kıl payı kaçırma) | Kıl payı kaçırmak, kazanmaya yakın olunduğu hissi yaratır ve devam isteğini artırır | lila `ui/storm` → `malus` + `newHigh` (rekora yakın bitiş); SPD `Bones.java` | Arkade, beceri, bulmaca | ++ / + / 0 | Düşük |
| Koleksiyon tamamlama | Tamamlama dürtüsü (Zeigarnik etkisi) | SPD `journal/Catalog.java`, `Badges.java`; AD `normal-achievement.js` → `_power` | RPG, kart, idle, roguelike | + / ++ / +++ | Orta |
| Prestij / yeniden başlama | Hızlanma hissi, ustalık; sıfırlama sonrası güçlenme | AD `big-crunch.js`, `eternity.js`, `reality.js`; SPD `Badges.java` (karakter kilitleri) | Idle, roguelite, incremental | 0 / ++ / +++ | Orta–Yüksek (denge gerekir) |
| Kişiselleştirilmiş bildirim zamanlaması | İpucu-rutin-ödül döngüsü; kişinin olağan oyun saatinde tetik | social-app `lib/notifications/notifications.ts`, `unread.tsx` (30 sn); x-algorithm `past_request_timestamps_query_hydrator.rs` (geçmiş oturum zamanları) | Tüm türler | 0 / ++ / ++ | Orta (analitik + yerel bildirim) |
| Çevrimdışı ödül (ek) | Geri dönüş ödülü; "yokken birikti" | AD `game.js` → `simulateTime`, `away-progress.js`; Mindustry `Universe.java` → `runTurn` | Idle, otomasyon, şehir kurma | + / ++ / ++ | Orta |

---

## 3. Algoritmalı akış ile kronolojik akışın karşılaştırması

| Boyut | Algoritmalı (X, Bluesky özel akışlar) | Kronolojik (Mastodon) |
|---|---|---|
| Sıralama | Tahmini etkileşim ve süre (`scoring.rs`) | En yeni en üstte (`expandHomeTimeline`) |
| İçerik kaynağı | Takip edilenler + keşif (`phoenix`, `simclusters`) | Yalnızca takip edilenler |
| Akış sonu | Yok: keşif akışına geçiş (`DiscoverFallbackHeader.tsx`) | Var: içerik bitince akış biter |
| Yeni içerik | Yoklama ve bildirim (`pollLatest`, 30 sn rozet) | `pendingItems`: kullanıcı onayıyla yüklenir |
| Geri dönüş | Dönen kullanıcıya en güçlü içerik (`within_resurrection_window`) | Kaldığı yer (`markers.ts` → `lastReadId`) |
| Tekrar | Görülen içerik filtrelenir | Doğal olarak tekrar yok |
| Kısa vadeli retention (oturum süresi) | Yüksek | Düşük–orta |
| Uzun vadeli retention | Yüksek; ancak tükenmişlik ve güven kaybı riski var | Takip ağına bağlı; ağ küçükse düşük |
| Kullanıcı kontrolü | Düşük (sinyallerle dolaylı: `ShowLessFollowup`) | Yüksek |
| Düzenleyici risk | Yüksek: AB DSA, öneri sistemlerinin şeffaflığını ister | Düşük |

**Oyun tasarımı için sonuçlar:**
- **Oturum içi:** Sıradaki içerik (seviye, meydan okuma) oyuncunun becerisine ve geçmişine göre seçilmelidir. Doğru zorlukta içerik, rastgele içerikten daha uzun oturum sağlar.
- **Oturum sonu:** Mastodon modelindeki gibi doğal bir bitiş noktası verilmelidir. Örnek: günlük meydan okuma bitince "yarın yeni bölüm" mesajı. Bu yaklaşım D30 için tükenmişliği azaltır ve politika riskini düşürür.
- **Önerilen hibrit:** Oturum içinde algoritmik seçim, gün düzeyinde sınırlı ve tamamlanabilir içerik.

---

## 4. Google Play ve loot box düzenlemeleri

**Kapsam:** Hedef kitle 18+, Families politikası kapsam dışı.

**Mevzuat çerçevesi:**
- Google Play Developer Program Policies:
  - Ödemeler politikası: rastgele ücretli öğelerde oran açıklaması
  - Gerçek para kumarı politikası
  - Reklam politikası
  - Kullanıcı verileri politikası
  - Aldatıcı davranış politikası
- AB Tüketici Koruma Ağı (CPC), 2025-03-21 "oyun içi sanal para birimleri" ilkeleri [K24]
- Belçika Oyun Komisyonu (ücretli loot box yasağı)
- Türkiye: 6502 sayılı Tüketicinin Korunması Kanunu ve KVKK

**Önemli:** Bu bölüm hukuki görüş değildir. Mağazaya göndermeden önce güncel politika metni ve bir hukukçu ile doğrulanmalıdır.

| Riskli mekanik | Risk | Mağazadan reddedilmeyecek alternatif |
|---|---|---|
| ⚠️ Ücretli loot box / gacha (rastgele ödüllü satın alma) | Play: oranlar satın almadan önce açıkça gösterilmeli [K19][K20]. Belçika'da kumar yasasına aykırı bulundu [K23]. AB CPC ilkeleri gerçek parayla alınan para birimlerinde şeffaflık istiyor [K24]. | Rastgele öğe yalnızca oynanışla kazanılsın. Satın alınan her şey önceden görünür olsun ("ne görürsen onu alırsın" mağazası). |
| ⚠️ Near-miss + ücretli devam ("5 hamle daha, 0,99 $") | Kumar benzeri tasarım algısı. Yapay olarak üretilmiş near-miss aldatıcı davranış sayılabilir. | Near-miss yalnızca gerçek oyun sonucundan doğsun, oran manipülasyonu olmasın. Near-miss etkisi kumar araştırmalarında belgelenmiştir [K18]; bu nedenle ücretli rastgelelikle birleştirilmemeli. Devam hakkı oyun içi kazanılan kaynakla veya isteğe bağlı ödüllü reklamla alınsın. |
| ⚠️ Sahte geri sayım / sahte kıtlık | AB CPC ve tüketici mevzuatı yapay aciliyeti yasaklıyor. Play aldatıcı davranış politikası da kapsıyor. | Gerçek takvime bağlı etkinlik olsun. Süre sunucu saatiyle doğrulansın. Bitince içerik daha sonra yeniden gelsin. |
| ⚠️ Seriyi parayla kurtarma baskısı | Satın alma baskısı ve kayıp korkusunun ticari sömürüsü olarak görülebilir. | Ücretsiz seri dondurucu (haftada 1–2 hak, oynayarak kazanılır). Ücretli seçenek varsa sakin bir dille ve ikincil olarak sunulsun. |
| ⚠️ Gerçek para veya gerçek değerli ödül | Gerçek para kumarı politikası lisans ve Google onayı ister [K21]. Türkiye'de şans oyunları devlet tekelindedir. | Ödüller yalnızca oyun içi ve aktarılamaz olsun. Oyun içi varlıklar nakde çevrilemesin. |
| ⚠️ Yoğun / reklam içerikli bildirimler | Android 13+ bildirim izni zorunlu; bildirimler yeni kurulumda varsayılan kapalı [K22]. Play reklam politikası bildirimde reklamı kısıtlıyor. Kullanıcı bildirimi kapatırsa kanal kaybedilir. | Günde en fazla 1–2 bildirim. Yalnızca oyuncu için anlamlı olay gönderilsin (seri bitmek üzere, enerji doldu). Bildirimde reklam olmasın. İzin, değeri gösterildikten sonra istensin. |
| ⚠️ Kişiselleştirilmiş bildirim zamanlaması (davranış verisi) | Play kullanıcı verileri politikası ve Data safety formu. KVKK/GDPR açık rıza ve aydınlatma gerektiriyor. | Zamanlama cihaz içinde hesaplansın (yerel bildirim), ham veri sunucuya gönderilmesin. Gizlilik politikası ve Data safety formu doğru doldurulsun. |
| ⚠️ Gerçek isimli sosyal karşılaştırma / liderlik tablosu | Kişisel veri ve taciz riski. KVKK. | Takma ad kullanılsın. Varsayılan sıralama "benzer seviyedeki oyuncular" olsun. Profil gizlenebilsin. |
| ⚠️ Ödüllü reklamla rastgele ödül | Reklam politikası ve loot box algısı birleşir. | Ödüllü reklam sabit ve önceden gösterilen bir ödül versin. Reklam her zaman isteğe bağlı olsun. |
| ⚠️ Enerji/can sistemiyle ödeme duvarı | Politika ihlali değildir, ancak tüketici şikâyeti ve kötü puan riski taşır. | Enerji yerine "günlük tam ödül hakkı" kullanılsın: oyun sınırsız oynanır, ödül çarpanı günlük sınırlı olur. |

**Ek koruma önlemleri:**
- Oturum süresi hatırlatıcısı
- Gece sessiz saatleri (bildirim)
- Harcama limiti ayarı

Bunlar politika zorunluluğu değildir. Ancak mağaza incelemesi ve hukuki risk açısından düşük maliyetli sigortadır.

---

## 5. Önerilen oyun türleri (seçim sizindir)

Her tür, yukarıdaki mekaniklerin güçlü bir kombinasyonuna dayanır. Konsept belirlenmedi.

### Tür 1: Günlük meydan okumalı beceri / arkade (zamana karşı)
- **Model:**
  - lila Puzzle Storm: kombo süresi, hata cezası, çok katmanlı rekor
  - 2048: anında yeniden başlama
- **Mekanikler:**
  - "Bir tur daha", near-miss (rekora yakın bitiş)
  - Seri, günlük meydan okuma (ortak tohum)
  - Gün/hafta/ay rekoru, liderlik tablosu
- **Güçlü yönler:**
  - D1 en yüksek tür
  - 30–90 sn tur, mobil için ideal
  - Az asset, Godot'da hızlı prototip
- **Zayıf yönler:**
  - İçerik derinliği sığ; D30 için meta katman şart
  - Kopyalanması kolay
- **Geliştirme zorluğu:** Düşük. Liderlik tablosu sunucusu orta.
- **Not:** "Tutturamazsan Düşersin" bu türe uyan aday fikirlerden biridir. Sabitlenmedi.

### Tür 2: Roguelite (kısa koşulu)
- **Model:** Shattered Pixel Dungeon: günlük tohum, rozet, karakter kilidi, ölüm izi (`Bones`).
- **Mekanikler:**
  - Değişken ödül, "bu sefer olacak"
  - Koleksiyon kataloğu
  - Prestij (kalıcı yükseltme), günlük koşu + skor geçmişi
- **Güçlü yönler:**
  - D7–D30 güçlü
  - Yüksek oturum süresi
  - Yeniden oynanabilirlik prosedürel üretimden gelir
- **Zayıf yönler:**
  - Denge ve içerik üretimi zahmetli
  - İlk 5 dakikada öğretme zor
  - D1 orta
- **Geliştirme zorluğu:** Orta–Yüksek.

### Tür 3: Idle / incremental + prestij
- **Model:** Antimatter Dimensions: katlanarak büyüme, çok katmanlı prestij, çevrimdışı simülasyon, başarım çarpanı.
- **Mekanikler:**
  - İlerleme barı, prestij
  - Çevrimdışı ödül, koleksiyon
  - Bildirim ("depo doldu")
- **Güçlü yönler:**
  - D30 ve günlük oturum sayısı en yüksek tür
  - Düşük asset ihtiyacı
  - Kısa ama sık oturum
- **Zayıf yönler:**
  - Ortalama oturum süresi kısa
  - Matematik dengesi kritik
  - Pazar kalabalık
  - Erken oyun sıkıcı olabilir
- **Geliştirme zorluğu:** Orta (ekonomi dengesi ve büyük sayı desteği).

### Tür 4: Birleştirme (merge) bulmacası + koleksiyon
- **Model:** 2048: basit kural, rekor, kazandıktan sonra devam.
- **Mekanikler:**
  - "Bir tur daha", koleksiyon tamamlama (yeni nesneleri keşfetme)
  - İlerleme haritası, günlük hedef, seri
- **Güçlü yönler:**
  - Geniş 18+ casual kitle
  - Öğrenmesi 10 saniye
  - Uzun oturum
- **Zayıf yönler:**
  - Tür doymuş
  - Farklılaşma görsel kimliğe ve meta katmana bağlı
- **Geliştirme zorluğu:** Düşük–Orta.

### Tür 5: Hafif otomasyon / üretim zinciri
- **Model:** Mindustry: teknoloji ağacı, üretim istatistiği, arka planda sektör üretimi.
- **Mekanikler:**
  - İlerleme barı (teknoloji ağacı), optimizasyon döngüsü
  - Çevrimdışı ödül, koleksiyon
  - Süreli etkinlik (özel harita)
- **Güçlü yönler:**
  - Çok yüksek oturum süresi
  - Sadık çekirdek kitle, güçlü D30
- **Zayıf yönler:**
  - Mobil dokunmatik arayüz zor
  - İlk 5 dakika karmaşık
  - D1 düşük riski
- **Geliştirme zorluğu:** Yüksek.

### Karşılaştırma özeti

| Tür | D1 | D7 | D30 | Oturum süresi | Günlük oturum | Zorluk |
|---|---|---|---|---|---|---|
| 1. Beceri / arkade + günlük | Yüksek | Orta | Düşük–Orta | Kısa | Yüksek | Düşük |
| 2. Roguelite | Orta | Yüksek | Yüksek | Uzun | Orta | Orta–Yüksek |
| 3. Idle + prestij | Orta | Yüksek | Çok yüksek | Kısa | Çok yüksek | Orta |
| 4. Merge + koleksiyon | Yüksek | Orta–Yüksek | Orta | Orta–Uzun | Orta | Düşük–Orta |
| 5. Hafif otomasyon | Düşük–Orta | Yüksek | Yüksek | Çok uzun | Düşük–Orta | Yüksek |

> Tablodaki değerler herkese açık tür karşılaştırmalarına ve yukarıdaki mekanik analizine dayanan niteliksel beklentilerdir. Ölçüm değildir.

**Not:** Türler birleştirilebilir. Örneğin Tür 1'in kısa turu ile Tür 3'ün meta katmanı (prestij, çevrimdışı ödül) birlikte kullanılabilir. Bu tür hibritler mobilde yaygındır. Seçim ve olası birleşim kararı sizindir.
