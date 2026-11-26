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

> Kaynak türü: Şirketlerin resmi blog yazıları, yönetici açıklamaları, yardım sayfaları, yaygın olarak belgelenmiş ürün davranışı. Tersine mühendislik yapılmadı. Kesin sayısal oran içeren iddialara yer verilmedi.

### 2.1 TikTok
- **Resmi açıklama** (TikTok Newsroom, 2020, "How TikTok recommends videos #ForYou"):
  - Sinyaller: etkileşimler (beğeni, paylaşım, yorum, takip), video bilgisi (ses, hashtag), cihaz ve hesap ayarları (daha düşük ağırlık).
  - Videonun sonuna kadar izlenmesi güçlü bir ilgi göstergesidir.
- **Ürün davranışı:**
  - Tam ekran, otomatik oynatma, dikey kaydırma
  - Akış sonu yok
  - Uygulama doğrudan içerikle açılıyor; menü yok
- **Karar süresi:** Her video ilk saniyelerde kaydırılabilir. Kullanıcının "kalma" kararı sürekli ölçülüyor.
- **Sorumlu tasarım:** Ekran süresi hatırlatıcıları ve 18 yaş altı için varsayılan süre sınırı herkese açık özelliklerdir.

### 2.2 Instagram
- **Resmi açıklama** (Instagram başkanı Adam Mosseri'nin 2021 ve 2023 "Instagram ranking explained" yazıları):
  - Her bölüm (Feed, Stories, Reels, Explore) ayrı algoritma kullanır.
  - Feed tahminleri: gönderide geçirilecek süre, yorum, beğeni, paylaşma, profile dokunma olasılığı.
  - Reels: sonuna kadar izleme, beğeni, ses sayfasına gitme olasılığı.
  - Stories: izleme geçmişi ve yakınlık.
- **Ürün davranışı:**
  - 24 saatte kaybolan Stories → FOMO
  - Okunmamış halka göstergesi → tamamlama dürtüsü
  - "Hepsini gördün" işareti → akış sonu ve kronolojiye dönüş seçeneği

### 2.3 En yüksek retention'a sahip mobil oyunlarda herkese açık mekanikler
- **Duolingo (oyunlaştırılmış uygulama):**
  - Seri (streak), seri dondurucu, kaybedilen seriyi onarma
  - Lig sistemi: haftalık yükselme/düşme
  - Kişiselleştirilmiş hatırlatma saatleri
  - Şirket blogu, serinin ana retention aracı olduğunu açıkça yazar.
- **Snapchat:** Snapstreak, kum saati simgesiyle bitmek üzere olan seri uyarısı.
- **Candy Crush Saga / Royal Match:**
  - Can (lives) sistemi
  - Bölüm haritası (ilerleme barı)
  - Az farkla kaybedince "5 hamle daha" teklifi (near-miss + devam satışı)
  - Süreli etkinlikler
- **Clash Royale / Brawl Stars:**
  - Sezon kartı (battle pass), kupa yolu (trophy road)
  - Sandık zamanlayıcıları. Brawl Stars 2024'te ücretli rastgele kutuları kaldırdı; Clash Royale de ücretli rastgele sandıkları azalttı. Gerekçe herkese açık açıklamalarda düzenleyici baskı ve oyuncu tepkisi olarak geçer.
- **Pokémon GO:**
  - Günlük ilk yakalama bonusu, 7 günlük seri ödülü
  - Koleksiyon (Pokédex)
  - Konum ve zamana bağlı etkinlikler
- **Vampire Survivors (ve benzeri roguelite'lar):**
  - 15–30 dk koşu
  - Koşu sonunda kalıcı yükseltme
  - Sürekli yeni karakter ve silah açılımı

### 2.4 Mekanik tablosu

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
- AB Tüketici Koruma Ağı (CPC), 2024 "oyun içi sanal para birimleri" ilkeleri
- Belçika Oyun Komisyonu (ücretli loot box yasağı)
- Türkiye: 6502 sayılı Tüketicinin Korunması Kanunu ve KVKK

**Önemli:** Bu bölüm hukuki görüş değildir. Mağazaya göndermeden önce güncel politika metni ve bir hukukçu ile doğrulanmalıdır.

| Riskli mekanik | Risk | Mağazadan reddedilmeyecek alternatif |
|---|---|---|
| ⚠️ Ücretli loot box / gacha (rastgele ödüllü satın alma) | Play: oranlar satın almadan önce açıkça gösterilmeli. Belçika'da yasak. AB CPC ve Hollanda'da düzenleyici baskı var. | Rastgele öğe yalnızca oynanışla kazanılsın. Satın alınan her şey önceden görünür olsun ("ne görürsen onu alırsın" mağazası). |
| ⚠️ Near-miss + ücretli devam ("5 hamle daha, 0,99 $") | Kumar benzeri tasarım algısı. Yapay olarak üretilmiş near-miss aldatıcı davranış sayılabilir. | Near-miss yalnızca gerçek oyun sonucundan doğsun, oran manipülasyonu olmasın. Devam hakkı oyun içi kazanılan kaynakla veya isteğe bağlı ödüllü reklamla alınsın. |
| ⚠️ Sahte geri sayım / sahte kıtlık | AB CPC ve tüketici mevzuatı yapay aciliyeti yasaklıyor. Play aldatıcı davranış politikası da kapsıyor. | Gerçek takvime bağlı etkinlik olsun. Süre sunucu saatiyle doğrulansın. Bitince içerik daha sonra yeniden gelsin. |
| ⚠️ Seriyi parayla kurtarma baskısı | Satın alma baskısı ve kayıp korkusunun ticari sömürüsü olarak görülebilir. | Ücretsiz seri dondurucu (haftada 1–2 hak, oynayarak kazanılır). Ücretli seçenek varsa sakin bir dille ve ikincil olarak sunulsun. |
| ⚠️ Gerçek para veya gerçek değerli ödül | Gerçek para kumarı politikası onay ister. Türkiye'de şans oyunları devlet tekelindedir. | Ödüller yalnızca oyun içi ve aktarılamaz olsun. Oyun içi varlıklar nakde çevrilemesin. |
| ⚠️ Yoğun / reklam içerikli bildirimler | Android 13+ bildirim izni zorunlu. Play reklam politikası bildirimde reklamı kısıtlıyor. Kullanıcı bildirimi kapatırsa kanal kaybedilir. | Günde en fazla 1–2 bildirim. Yalnızca oyuncu için anlamlı olay gönderilsin (seri bitmek üzere, enerji doldu). Bildirimde reklam olmasın. İzin, değeri gösterildikten sonra istensin. |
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
