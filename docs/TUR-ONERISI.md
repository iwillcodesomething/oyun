# TUR-ONERISI.md: Veriye dayalı tür önerisi (Aşama 2.5)

- **Tarih:** 2026-11-26
- **Durum:** KARAR VERİLDİ (bölüm 6). Tür 1 + 3 olarak kesinleşti. Bu doküman yalnızca türü belirler. Oyun fikri, isim, tema veya mekanik seçmez.
- **Kaynak numaraları:**
  - [K…]: `ANALIZ.md` bölüm 2.6
  - [V…]: bu dosyanın sonundaki yeni kaynaklar
- **Hesaplama:** Puanlama ve duyarlılık testi, oturum not alanında bir Python betiğiyle yapıldı. Betik repoya eklenmedi (kod yazma kısıtı). Tüm girdi ve çıktılar aşağıdaki tablolardadır; sonuç elle yeniden hesaplanabilir.

---

## 1. Veri envanteri

**Kanıt düzeyleri:**
- **KOD:** Repoda doğrudan okunan kod
- **RESMİ:** Şirket blogu, politika veya dokümantasyon sayfası
- **AKAD:** Hakemli akademik çalışma
- **İKİNCİL:** Basın, analiz firması özeti, wiki, rehber
- **TAHMİN:** Benim çıkarımım veya puanım

### 1.1 Kod bulguları (11 repo, ANALIZ.md bölüm 1)

| # | Bulgu | Kaynak | Düzey |
|---|---|---|---|
| D1 | Paylaşım (bağlantı kopyalama 20.0, DM 5.0) beğeniden (0.708) çok daha yüksek ağırlıklı | x-algorithm `home-mixer/params/param.rs` | KOD |
| D2 | Negatif sinyaller (şikâyet −234, sessize alma −58.8) çok güçlü | x-algorithm `param.rs` | KOD |
| D3 | Görülen ve sunulan içerik filtrelenir, akış tekrar etmez | x-algorithm `previously_seen_posts_filter.rs` | KOD |
| D4 | Kısmi rastgele sıralama (değişken ödül) | x-algorithm `page_rl_exploration_scorer.rs` | KOD |
| D5 | Geri dönen kullanıcıya yalnızca kanıtlanmış içerik | x-algorithm `new_user_min_engagement_filter.rs` | KOD |
| D6 | Model geçirilen süreyi ve sonuna kadar okumayı hedefler | x-algorithm `loss_recsys.py`, README | KOD + RESMİ |
| D7 | Sıralama algoritması değiştirilebilir eklentidir | feed-generator `algos/` | KOD |
| D8 | Sonsuz kaydırma, 30 sn rozet yoklaması, akış sonunda keşfe yönlendirme | social-app `PostFeed.tsx`, `unread.tsx` | KOD |
| D9 | Hot sıralaması: oylar logaritmik, zaman doğrusal etkiler | reddit `_sorts.pyx` | KOD |
| D10 | Yeni içerik otomatik eklenmez; kaldığın yer işareti | mastodon `pendingItems`, `markers.ts` | KOD |
| D11 | 24 saatlik süreli içerik; 6 saatlik rastgele keşif havuzu | pixelfed `StoryService.php`, `DiscoverService.php` | KOD |
| D12 | Kombo bonus süresi, hata cezası, gün/hafta/ay/tüm zaman rekoru | lila `ui/storm/src/config.ts`, `StormHigh.scala` | KOD |
| D13 | Seri ilerledikçe zorlaşır; ilk hata seriyi bitirir | lila `PuzzleStreak.scala` | KOD |
| D14 | Rövanş ile tek tıkla yeni maç; üst üste galibiyette puan katlanır | lila `Rematcher.scala`, `ArenaSheet.scala` | KOD |
| D15 | Rekor, kazandıktan sonra devam, anında yeniden başlama | 2048 `game_manager.js`, `local_storage_manager.js` | KOD |
| D16 | Günlük tohum (UTC tarih), günlük skor geçmişi | SPD `Dungeon.java`, `Rankings.java` | KOD |
| D17 | Rozet, karakter kilidi, ölüm izi, katalog | SPD `Badges.java`, `Bones.java`, `Catalog.java` | KOD |
| D18 | Teknoloji ağacı (202 düğüm), arka planda sektör üretimi | Mindustry `SerpuloTechTree.java`, `Universe.java` | KOD |
| D19 | Çok katmanlı prestij, çevrimdışı simülasyon, başarım çarpanı | AD `big-crunch.js`, `game.js`, `normal-achievement.js` | KOD |

### 1.2 Web bulguları

| # | Bulgu | Kaynak | Düzey |
|---|---|---|---|
| W1 | TikTok: sinyaller etkileşim, video ve cihaz bilgisi; yeni kullanıcı popüler genel akışla başlar | [K1] | RESMİ |
| W2 | TikTok: ardışık videolar için benzerlik (çeşitlilik) kontrolü | [K2] | RESMİ |
| W3 | Instagram: her yüzey ayrı algoritma; Feed'de en önemli sinyal kullanıcının etkinliği | [K5] | RESMİ |
| W4 | Duolingo: 7 günlük seriye ulaşanların ertesi gün devamı 2,4 kat | [K7] | RESMİ |
| W5 | Duolingo: seri bahsi testinde D7 +%14; seri iyileştirmesinde D14 +%3,3 | [K8] | RESMİ (şirket içi A/B) |
| W6 | Duolingo bildirim bandit algoritması; aynı mesajın tekrarı etkiyi düşürür | [K9] | AKAD |
| W7 | Near-miss oynama isteğini artırır, kazanç devrelerini çalıştırır | [K18] | AKAD |
| W8 | Brawl Stars loot box'ı 2022'de kaldırdı, 2023'te oynanışla kazanılan rastgele ödülü geri getirdi | [K12][K13] | İKİNCİL |
| W9 | Clash Royale sandık zamanlayıcısından anlık ödüle geçti | [K14][K15][K16] | RESMİ + İKİNCİL |
| W10 | Pokémon GO 7 günlük döngüsel seri | [K17] | RESMİ |
| W11 | Play: loot box oran açıklaması zorunlu; gerçek para kumarı lisans ister; Android 13 bildirim izni | [K19–K22] | RESMİ |
| W12 | AB CPC sanal para ilkeleri (2025), Belçika loot box kararı (2018) | [K23][K24] | İKİNCİL |
| W13 | Tüm mobil oyunlarda medyan D1 yaklaşık %21–22, D7 yaklaşık %4, D30 yaklaşık %0,7–0,9; ilk %1 D30 %13–15 | [V1][V2] | İKİNCİL (GameAnalytics özetleri) |
| W14 | Bulmaca D30: Android %4,14, iOS %6,7 (türler arası 3.); masa oyunları ve match daha yüksek | [V3] | İKİNCİL |
| W15 | Idle/tycoon: D1 ≥ %40, D30 yaklaşık %6 (ABD trafiği); idle "stickiness" %18, hyper-casual %10,5 | [V4][V5] | İKİNCİL |
| W16 | Mid-core D1 %44–45, D7 %20–21, D30 %11–12 | [V6] | İKİNCİL (Sensor Tower, AppAgent üzerinden) |
| W17 | Arkade en güçlü D1 türü (GameAnalytics 2025) | [V6] | İKİNCİL, doğrulanamadı |
| W18 | 2025'te IAP geliri yalnızca hybrid-casual'da büyüdü; hyper-casual indirmede lider | [V7] | İKİNCİL |
| W19 | Merge geliri 2025'te %50+ büyüdü; bulmaca IAP 10 milyar $ (+%14); "sort" +%176 | [V8][V9] | İKİNCİL |
| W20 | Roguelite mobil: Tier-1 CPI +%184; aksiyon roguelike ortalama kazancı düşük | [V10] | İKİNCİL, düşük güven |
| W21 | Wordle: paylaşım ızgarası Aralık 2021'de eklendi; 1 Kasım'da 90 oyuncudan 2 ayda 300.000'e çıktı; NYT "düşük yedi haneli" bedelle aldı | [V11][V12] | İKİNCİL (NYT açıklamasına dayanır) |
| W22 | NYT Games bir abonelik edinim kanalı; Q1 2025'te yaklaşık 250 bin yeni abonenin yaklaşık 110 bini Games kaynaklı | [V13] | İKİNCİL, düşük güven |
| W23 | Sağlık/fitness (alışkanlık proxy'si) D30 %3–8 | [V14] | İKİNCİL |
| W24 | Karma (IAP + reklam) gelir modeli piyasa dalgalanmalarına daha dayanıklı | [V15] | İKİNCİL |

### 1.3 Tahminler

| # | Bulgu | Düzey |
|---|---|---|
| T1 | ANALIZ.md'deki D1/D7/D30 "+/++/+++" etki beklentileri | TAHMİN |
| T2 | Bu dosyadaki tüm 1–5 puanlar | TAHMİN (gerekçeli) |

**Kanıt dengesi:**
- Mekanik düzeyinde güçlü kod kanıtı var (19 bulgu).
- Tür düzeyindeki retention ve pazar verisi neredeyse tamamen ikincildir ve kaynaklar birbiriyle çelişebilir (W13–W20).
- Bu nedenle "retention kanıtı" puanları en zayıf halkadır.

---

## 2. Aday türler

**Tekil türler (ANALIZ.md):**
- **T1:** Beceri / arkade + günlük meydan okuma
- **T2:** Roguelite
- **T3:** Idle + prestij
- **T4:** Merge + koleksiyon
- **T5:** Hafif otomasyon

**Anlamlı ikili birleşimler:**
- **1+3:** Beceri + idle (askıya alınan karar)
- **1+2:** Arkade roguelite (kısa koşu, kalıcı yükseltme)
- **2+3:** Idle roguelite / AFK
- **3+4:** Merge-idle
- 1+4, 2+4, 4+5 ve 1+5 birleşimleri anlamlı bir mekanik sinerji oluşturmadığı ya da 3+4 ile örtüştüğü için elendi.

**Verinin işaret ettiği yeni tür:**
- **T6: Günlük deterministik bulmaca.** Herkes aynı gün tek bir bulmacayı çözer. Sonuç paylaşılabilir bir ızgaraya dönüşür. Seri ve rekor tutulur.
  - **Dayanak:** D1 (paylaşım ağırlığı), D16 (günlük tohum), D12–D13 (rekor ve seri), W4–W5 (seri etkisi), W21–W22 (Wordle ve NYT Games).
  - Listede yoktu; ama verideki en güçlü sinyallerin (paylaşım, günlük tohum, seri, bitirilebilir gün) kesişimi bu türü gösteriyor.
- **6+3: Günlük bulmaca + meta/prestij katmanı.**
  - Tek günlük bulmacaya ek olarak sınırsız alıştırma bulmacaları ve kalıcı ilerleme katmanı.
  - Günlük bulmaca performansı meta ilerlemeyi besler (B + C mantığıyla uyumlu).

**Oyun dışı karşılaştırma formatları:**
- **N1:** Kısa içerik akışı (TikTok/Reels tipi)
- **N2:** Alışkanlık / seri uygulaması (Duolingo tipi, oyunlaştırılmış)

---

## 3. Puanlama matrisi

### 3.1 Kriterler ve ağırlıklar

| Kriter | Ağırlık | Gerekçe |
|---|---|---|
| Retention kanıtı (D1/D7/D30) | **%25** | Projenin ana hedefi retention; en yüksek ağırlık |
| Mekanik uyumu | %15 | ANALIZ'deki kod kanıtlı mekaniklerin doğal çalışması, tasarım riskini düşürür |
| Geliştirme maliyeti (1 geliştirici + YZ) | %15 | Kapasite gerçekçi sınırdır; yapılamayan tür puanı anlamsızdır |
| Mağaza ve hukuk riski | %10 | Reddedilme projeyi durdurur; ancak çoğu risk tasarımla yönetilebilir |
| Paylaşılabilirlik | %10 | En güçlü pozitif sinyal paylaşımdır (D1); organik edinimin tek ucuz kanalı |
| Pazar doygunluğu | %10 | Farklılaşma alanı; kullanıcı edinim maliyetini etkiler |
| Gelir potansiyeli | %10 | Sürdürülebilirlik için gerekli, ama hedef retention olduğu için ikincil |
| Deterministik adalet | %5 | Günlük meydan okuma ve sıralama için gerekli; ama bir tasarım kısıtı, tür seçici değil |

**Puan yönü:** 5 = en iyi. Maliyet için 5 = en ucuz; risk için 5 = en düşük risk; doygunluk için 5 = en az doygun.

### 3.2 Matris

| Tür | Ret. | Mek. | Mal. | Risk | Pay. | Doy. | Gel. | Ada. | **Toplam** |
|---|---|---|---|---|---|---|---|---|---|
| **6+3 Günlük bulmaca + meta** | 4 | 4 | 4 | 5 | 5 | 3 | 3 | 5 | **4,05** |
| 1+3 Beceri + idle | 4 | 5 | 3 | 4 | 4 | 3 | 4 | 4 | 3,90 |
| T6 Günlük bulmaca | 4 | 3 | 4 | 5 | 5 | 2 | 2 | 5 | 3,70 |
| T1 Beceri/arkade + günlük | 3 | 4 | 5 | 5 | 4 | 2 | 2 | 5 | 3,65 |
| T4 Merge + koleksiyon | 4 | 3 | 3 | 4 | 2 | 3 | 5 | 3 | 3,45 |
| 3+4 Merge-idle | 4 | 4 | 3 | 4 | 2 | 2 | 5 | 2 | 3,45 |
| T3 Idle + prestij | 4 | 4 | 4 | 4 | 1 | 2 | 4 | 1 | 3,35 |
| 1+2 Arkade roguelite | 3 | 5 | 2 | 4 | 3 | 2 | 4 | 4 | 3,30 |
| 2+3 Idle roguelite | 4 | 4 | 2 | 3 | 2 | 2 | 4 | 2 | 3,10 |
| T2 Roguelite | 3 | 4 | 2 | 4 | 3 | 2 | 3 | 4 | 3,05 |
| N2 Alışkanlık uygulaması | 3 | 3 | 4 | 4 | 3 | 2 | 3 | 1 | 3,05 |
| N1 Kısa içerik akışı | 5 | 4 | 1 | 1 | 4 | 1 | 2 | 1 | 2,85 |
| T5 Hafif otomasyon | 2 | 3 | 1 | 5 | 2 | 4 | 2 | 2 | 2,50 |

### 3.3 Puan gerekçeleri (özet)

**6+3 Günlük bulmaca + meta**
- **Ret 4:** Bulmaca D30 %4–7 (W14), seri etkisi resmi veriyle destekli (W4–W5), idle D30 yaklaşık %6 (W15).
- **Mek 4:** Günlük tohum, seri, çok katmanlı rekor, paylaşım ve bitirilebilir gün doğal olarak çalışır. "Bir tur daha" yalnızca alıştırma modunda var.
- **Mal 4:** Mantık bulmacası üretimi ve çözücü doğrulaması gerekir; asset ihtiyacı düşük.
- **Risk 5:** Şans yok, loot box gereksiz.
- **Pay 5:** Wordle ızgarası bu kriterin bilinen en güçlü örneği (W21).
- **Doy 3:** Kelime tabanlı günlük bulmaca doygun (NYT ağırlığı, W21–W22). Kelime dışı günlük bulmaca ile meta katmanının birleşimi daha az yaygın (TAHMİN).
- **Gel 3:** Tek başına günlük bulmacanın geliri zayıf; meta katmanı IAP/reklam alanı açar (W24).

**1+3 Beceri + idle**
- **Ret 4:** Arkade D1 (W17, doğrulanamadı) ve idle D30 (W15).
- **Mek 5:** Analizdeki mekaniklerin hemen hepsi çalışır.
- **Mal 3:** İki sistem ve ekonomi dengesi gerekir.
- **Gel 4:** Hybrid-casual büyüyen tek IAP segmenti (W18).

**T1 Beceri/arkade + günlük**
- D1 güçlü, D30 zayıf.
- Hyper-casual pazarı indirmede kalabalık (W18).
- Gelir reklama bağımlı.

**T4 Merge ve 3+4 Merge-idle**
- En yüksek gelir verisine sahipler (W19).
- Paylaşım ve deterministik adalet zayıf.
- Koleksiyon içeriği için asset yükü yüksek.

**T3 Idle + prestij**
- Güçlü D30.
- Paylaşılacak bir "an" yok, beceri rekabeti yok.

**T2 Roguelite ve roguelite birleşimleri**
- Maliyet yüksek.
- Mobil pazar verisi zayıf ve olumsuz (W20).

**T5 Hafif otomasyon**
- Mobil kanıt yok, maliyet çok yüksek.

**N1 Kısa içerik akışı**
- Retention kanıtı en güçlü format (W1–W3, D1–D11).
- Ancak içerik arzı, moderasyon, AB DSA ve KVKK riski ve altyapı "1 geliştirici" ile yapılamaz.
- **Sonuç:** Oyun dışı format kazanmıyor.

**N2 Alışkanlık uygulaması**
- Seri kanıtı güçlü (W4).
- Ancak kategori D30 %3–8 (W23); değer, içeriğe (eğitim, sağlık) bağlı.
- Oyunun doğal "an"larını (near-miss, rekor) taşımaz.

---

## 4. Duyarlılık testi

### 4.1 Ağırlık senaryoları (ilk 3)

| Senaryo | 1. | 2. | 3. |
|---|---|---|---|
| Temel | 6+3 (4,05) | 1+3 (3,90) | T6 (3,70) |
| Eşit ağırlık | 6+3 (4,12) | 1+3 (3,88) | T1 (3,75) |
| Retention %40 | 6+3 (4,04) | 1+3 (3,91) | T6 (3,74) |
| Maliyet %30 | 6+3 (4,04) | T1 (3,83) | 1+3 (3,78) |
| Gelir %25 | 1+3 (3,91) | 6+3 (3,91) eşit | T4 (3,65) |
| Paylaşım %0 | 6+3 (3,94) | 1+3 (3,89) | T1 (3,61) |
| Adalet %0 | 6+3 (4,00) | 1+3 (3,89) | T6 (3,63) |
| Mekanik %30 | 1+3 (4,04) | 6+3 (4,04) eşit | T1 (3,70) |
| Doygunluk %25 | 6+3 (3,91) | 1+3 (3,78) | T6 (3,48) |

### 4.2 Rastgele ağırlık testi
- **Yöntem:** 20.000 rastgele ağırlık seti (Dirichlet dağılımı).
- **6+3:** %74,6 oranla 1. sırada, %95,8 oranla ilk 3'te.
- **1+3:** %14,9 oranla 1. sırada, %68,0 oranla ilk 3'te.
- **T1:** %6,1 oranla 1. sırada.
- **Oyun dışı formatlar:** N1 %0,1, N2 %0 oranla 1. sırada.

### 4.3 Tek puan değişikliği testi
- **Yöntem:** Matristeki her puan ±1 değiştirildi (temel ağırlıklarla).
- **Sonuç:** 1. sıra yalnızca 5 durumda değişiyor ve hepsinde 1+3 öne geçiyor:
  - 6+3'ün Retention, Mekanik veya Maliyet puanı 1 düşerse
  - 1+3'ün Retention veya Maliyet puanı 1 artarsa

### 4.4 Sağlamlık yorumu
- **Ağırlıklara karşı sağlam:** Farklı ağırlıklarda ilk iki aday hep 6+3 ve 1+3. Hiçbir senaryoda başka bir tür 1. olmuyor.
- **Puanlara karşı kırılgan:** 6+3 ile 1+3 arasındaki fark (0,15) tek bir puanlık hataya eşit. İkisi arasındaki seçim büyük ölçüde şu varsayıma bağlı: 6+3'ün retention ve mekanik puanının 4 olması.
- **Kesin sonuçlar:**
  - Roguelite, otomasyon, saf idle ve oyun dışı formatlar elenir.
  - Kazanan, "günlük deterministik içerik + meta katman" ailesidir.

---

## 5. Sonuç

### 5.1 İlk 3

| Sıra | Tür | Toplam | Güven | En zayıf varsayım |
|---|---|---|---|---|
| 1 | **6+3 Günlük bulmaca + meta/prestij** | 4,05 | **Orta** | Günde tek bulmaca olan bir yapının, alıştırma modu ve meta katmanıyla günde birden fazla oturum üretebileceği (günlük oturum ≥ 3 hedefi). Bu konuda doğrudan veri yok. |
| 2 | 1+3 Beceri + idle | 3,90 | Orta | Arkade D1 üstünlüğü (W17 doğrulanamadı) ve beceri turu ile idle ekonomisinin dengelenebileceği |
| 3 | T6 Günlük bulmaca (tekil) | 3,70 | Orta | Meta katmanı olmadan D30 ve gelir sağlanabileceği; Wordle başarısının tekrarlanabilir olduğu |

### 5.2 Nihai öneri

**Önerilen tür: 6+3, günlük deterministik bulmaca + meta/prestij katmanı.**

- **Çekirdek:** Herkesin aynı gün çözdüğü tek bir beceri/mantık bulmacası.
  - Şans yok.
  - Sonuç paylaşılabilir bir ızgaraya dönüşür.
  - Seri ve gün/hafta/tüm zaman rekoru tutulur.
- **Oturum içi:** Sınırsız alıştırma bulmacaları. Algoritmik zorluk seçimi ile "bir tur daha" hissi burada sağlanır.
- **Meta:** Günlük bulmaca performansı çarpanı belirler; prestij yalnızca bulmaca hedefleriyle açılır. Onaylanan B + C bağlantı modeli bu türe değişmeden uyar.
- **Gün düzeyi:** Günlük bulmaca bitince gün biter (Mastodon modeli). Bu, D30 tükenmişliğine karşı korumadır.

### 5.3 1+3 kararından farkı
- **Farklı mı?** Evet, kısmen.
  - Meta katmanı (3) ve B + C bağlantısı aynı kalıyor.
  - Değişen, çekirdek katman: refleks tabanlı arkade tur (1) yerine günlük deterministik bulmaca (6).
- **Nedenleri:**
  1. **Paylaşılabilirlik:** Günlük bulmacanın sonucu, herkes aynı içeriği oynadığı için kıyaslanabilir ve paylaşılabilir. Arkade skorunda bu bağlam zayıf. x-algorithm'de en yüksek pozitif ağırlık paylaşımda (D1). Wordle bu kanalın gerçek dünyadaki kanıtı (W21).
  2. **Maliyet:** Mantık bulmacası, his ve cila (game feel) yatırımı gerektiren arkade turdan daha ucuz. Determinizm kendiliğinden sağlanıyor; arkade turda fizik/zamanlama determinizmi ayrıca kurulmalı.
  3. **Retention dengesi:** Arkade, D1 için güçlü ama D30 için zayıf. Bulmaca türü D30'da türler arası üst sıralarda (W14); seri mekaniği bulmacada doğal.
  4. **Risk:** İkisi de düşük riskli. Bulmacada near-miss "kumar benzeri" algısından daha uzak; near-miss örneği: "1 hamle fazla".

### 5.4 Öneriyi çürütebilecek en güçlü karşı argüman
- **Günlük bulmaca, tasarımı gereği az oturum üretir.**
  - Wordle'ın gücü "günde bir kez, 3 dakika" olmasıdır. Bu, proje hedefindeki "uzun oturum, sık geri dönüş" hedefiyle çelişir.
  - Alıştırma modu eklenince günlük bulmacanın özel ve kıt olma hissi zayıflar.
- **Pazar ve marka:**
  - Kelime tabanlı günlük bulmaca pazarı NYT gibi güçlü markaların elinde (W21–W22).
  - Wordle'ın büyümesi zamanlama ve şansa bağlı tek bir viral olay olabilir (hayatta kalan yanlılığı).
- **1+3'ün avantajı:** Sınırsız "bir tur daha" ile hem oturum süresinde hem günlük oturum sayısında doğal olarak daha güçlü. Gelir verisi de hybrid-casual lehine (W18).
- **Sonucu değiştirecek koşul:** Sizin için ana metrik "ortalama oturum süresi" ise, ağırlık değişikliği değil retention tanımı değişir ve 1+3 öne geçer.

### 5.5 Bu öneri neyi seçmiyor
- Bulmacanın türü (mantık, uzamsal, sayı, kelime), tema, isim ve mekanik seçilmedi.
- Tür onaylanırsa bir sonraki adımda bulmaca türü adayları ayrı bir dokümanda sunulacak.
- ROADMAP.md tür onayından sonra güncellenecek.

---

## 6. Karar (2026-11-26)

### 6.1 Ana metrik tanımı
- **Ana metrik: Günlük toplam oynama süresi** (DAU başına).
  - Hesap: Günlük oturum sayısı × ortalama oturum süresi.
  - Oturum: Uygulamanın ön plana gelmesinden arka plana gitmesine kadar geçen süre. Arada 30 dakikadan uzun boşluk varsa yeni oturum sayılır.
- **İkincil metrikler:**
  - D30 retention
  - Paylaşım oranı (günlük meydan okumayı bitirenler içinde paylaşım akışını tamamlayanlar)

### 6.2 Kesinleşen tür
**1 + 3: Beceri/arkade tur + idle/prestij meta katmanı.** Bağlama modeli B + C (ROADMAP bölüm 1.3) geçerlidir.

### 6.3 Gerekçe
1. **Önerilen türün en zayıf varsayımı, ana hedefle doğrudan çakışıyor.**
   - 6+3'ün en zayıf varsayımı "günde 3+ oturum" idi (5.1).
   - Ana metrik oturum sayısı ile oturum süresinin çarpımı olduğu için bu varsayım artık bir yan risk değil, hedefin kendisi.
   - Günlük bulmaca tasarımı gereği "günde bir kez, birkaç dakika" oynanır (5.4). Hem çarpanın oturum sayısı hem oturum süresi bileşenini sınırlar.
   - Beceri/arkade tur ise sınırsız "bir tur daha" döngüsüyle iki bileşeni de doğal olarak büyütür (D14, D15).
2. **Bulmacanın paylaşım avantajı 1 + 3'te karşılanıyor.**
   - 6+3'ün paylaşımdaki üstünlüğü, herkesin aynı içeriği oynamasından geliyordu.
   - 1 + 3'te aynı koşul iki araçla sağlanır:
     - Günlük tohum: herkes aynı gün aynı meydan okumayı oynar (D16).
     - Paylaşılabilir sonuç kartı: x-algorithm'deki paylaşım ağırlığı gerekçesiyle (D1).
   - Böylece ikincil metrik olan paylaşım oranı korunur.
3. **Duyarlılık testiyle tutarlılık.**
   - 4.4'te iki aday arasındaki farkın tek bir puan değişikliğine eşit olduğu ve oturum süresi önceliğinde 1 + 3'ün öne geçtiği gösterilmişti.
   - Ana metrik tanımı bu koşulu gerçekleştirdi.

### 6.4 Tasarım ilkesi: "Günlük deterministik içerik + meta katman"
Analizdeki kazanan aile bulgusu (4.4), türden bağımsız bir tasarım ilkesi olarak kaydedilir:

- **İ1. Günlük deterministik içerik:** Her gün, herkes için aynı ve şanstan arındırılmış bir meydan okuma bulunur. Bu meydan okuma sıralamanın ve paylaşımın tek temelidir.
- **İ2. Eşit koşul:** Günlük içerikte meta bonuslar kapalıdır; sonuç yalnızca beceriyi ölçer.
- **İ3. Meta katman:** Gösterilen beceri, kalıcı ilerlemeye (çarpan, prestij) dönüşür. Oynanan hiçbir tur boşa gitmez.
- **İ4. Bitirilebilir gün:** Günlük içerik biter. Sınırsız oyun serbest modda sürer, ama ödül verimi azalır.
- **İ5. Paylaşılabilir an:** Her günlük sonuç, aynı içeriği oynayan başkalarıyla kıyaslanabilir bir karta dönüşür.

Bu ilkeler tur mekaniği seçilirken (ROADMAP Sprint 3) kabul kriteri olarak kullanılır.

### 6.5 Seçilmeyenler
- Oyun fikri, tur mekaniği, isim, tema ve görsel kimlik seçilmedi; son aşamada (ROADMAP Sprint 3) belirlenecek.
- `docs/TUR-ADAYLARI.md` olduğu gibi kalır. Oradaki hiçbir aday seçilmiş sayılmaz.

---

## 7. Yeni kaynaklar [V]

- [V1] GameAnalytics, 2026 Mobile & PC Gaming Benchmarks: https://www.gameanalytics.com/reports/2026-mobile-pc-gaming-benchmarks
- [V2] GameAnalytics Benchmarks Hub: https://www.gameanalytics.com/benchmarks-hub
- [V3] Mistplay, Puzzle game trends: https://business.mistplay.com/resources/puzzle-game-trends ; Game Dev Reports, Mistplay & AppsFlyer Loyalty Index: https://gamedevreports.substack.com/p/mistplay-and-appsflyer-player-loyalty
- [V4] PocketGamer.biz, "Marketing a new mobile game" (AppQuantum): https://www.pocketgamer.biz/marketing-a-new-mobile-game-where-should-studios-start/
- [V5] GameAnalytics, idle oyunlarda bağlılık: https://www.gameanalytics.com/blog/how-to-keep-players-engaged-and-coming-back-to-your-idle-game
- [V6] AppAgent, Mobile Game Retention Benchmarks: https://appagent.com/blog/mobile-game-retention-benchmarks/ ; Innovecs: https://www.innovecsgames.com/blog/mobile-game-retention-benchmarks/
- [V7] Game Dev Reports, Sensor Tower State of Gaming 2026: https://gamedevreports.substack.com/p/sensor-tower-state-of-gaming-2026 ; Sensor Tower, State of Mobile Gaming 2025: https://sensortower.com/blog/state-of-mobile-gaming-2025
- [V8] Game Dev Reports, AppMagic Mobile Market Landscape 2026: https://gamedevreports.substack.com/p/appmagic-mobile-market-landscape
- [V9] Naavik, mobil bulmaca alt türleri: https://naavik.co/digest/how-niche-subgenres-are-reshaping-the-mobile-puzzle-market/
- [V10] Worldwide Roguelike Game Market 2026 (düşük güven): https://pmarketresearch.com/worldwide-roguelike-game-market-research/ ; Mobidictum, AppMagic Monetization Report 2025: https://mobidictum.com/appmagic-monetization-report-2025/
- [V11] TechCrunch, NYT Wordle satın alımı: https://techcrunch.com/2022/01/31/popular-puzzle-game-wordle-is-being-purchased-by-the-new-york-times ; Fortune: https://fortune.com/2022/01/31/new-york-times-wordle-game-acquisition/
- [V12] Dünya Ekonomik Forumu, Wordle ve NYT iş planı: https://www.weforum.org/stories/all/wordle-game-new-york-times-business-plan/
- [V13] NeoAds Substack (düşük güven): https://neoads.substack.com/p/nyt-just-hit-116m-subscribers-by ; AP / WTOP: https://wtop.com/consumer-news/2026/01/this-just-in-from-the-new-york-times-its-first-2-player-game-and-an-evolving-business-model/
- [V14] Business of Apps, Health & Fitness benchmarks: https://businessofapps.com/data/health-fitness-app-benchmarks ; Adjust: https://www.adjust.com/blog/what-makes-a-good-retention-rate/
- [V15] GamesBeat, Sensor Tower: https://gamesbeat.com/?p=241428 ; Gamesforum Casual Gaming Report: https://investgame.net/wp-content/uploads/2025/07/Gamesforum-Intelligence-Casual-Gaming-Report.pdf
