# ⚠️ AKTİF EMİR — MODERATÖR EMRİ #2 · ÖZELLİK DONDURMA + GÖRSEL YENİDEN DOĞUŞ (2026-12-03)

> Bu emir yürürlükte. Her işe başlamadan önce oku; bu dosyadaki diğer her şeyin önündedir.

**KULLANICI GERİ BİLDİRİMİ (A6.2):** "Hâlâ çok sıkıcı. Grafikler hiç gerçekçi değil, dandik görünüyor."
Bu, 5. kez eğlence 1–2 demek. Sorun eksik özellik değil; çekirdek his ve görsel kalite.

**KARARLAR (tartışmaya kapalı):**
1. **ÖZELLİK DONDURMA:** B2, A7, C ve yeni sistemlerin hepsi durduruldu. Mevcut sistemlere ekleme yapılmayacak.
2. **HARİCİ API/SUNUCU YOK:** Firebase/Supabase planı (R15) iptal. asset-gen (API kullanır) yasak. Online yalnızca mevcut yerel ağ (B1) olarak kalır.
3. **ÇEKİRDEK = YIKIM:** Testlerde en yüksek puanı tankla bina yıkma aldı (4–5). Oyunun merkezi gerçekçi parçalanan yıkım. Siyaset (yasa bandı, başkan) yalnızca arka plan ve mizah olarak kalır.
4. **ALAN KÜÇÜLÜR:** 2×2 km şehir yerine elle kurulmuş TEK MEYDAN (yaklaşık 120×120 m). Yoğun, detaylı, her köşesinde kırılacak bir şey olacak.

**GÖREV — A7-G: Görsel yeniden doğuş + yıkım çekirdeği (tek aşama)**
Görsel hedef: "yarı gerçekçi" (PBR dokular, gerçek ışık/gölge). Fotogerçekçilik hedeflenmeyecek.
- Renderer: gl_compatibility → Mobile (Vulkan). OpenGL yedeği açık kalsın. S25+'ta FPS ölç.
- Işık: gölgeli DirectionalLight, WorldEnvironment + Poly Haven HDRI gökyüzü, ACES/AgX tonemap, hafif glow. Meydan statik olduğu için LightmapGI ile baked ışık.
- Asset: Kenney kutu modelleri kaldırılacak. Poly Haven + ambientCG (CC0) PBR dokular ve modeller: taş kaldırım, sıva, cam, metal, ahşap.
- Karakterler: kutu insan yok. CC0 ve daha gerçekçi oranlı bir model seç; bulamazsan dur ve 2–3 seçeneği ekran görüntüsüyle sun. Lisanslar CREDITS.md'ye.
- Yıkım: binalar, tezgâhlar ve araçlar önceden parçalanmış (fracture) modellerle gerçek parçalara ayrılsın. Toz, cam kırığı, kıvılcım parçacıkları ve gerçek CC0 sesler. Sarsıntı ve flaş varsayılan kapalı kalsın.
- HUD: ekranda en fazla 3 kalıcı öğe (joystick, ana eylem, skor). Gerisi MENÜ'ye taşınsın.
- İlk 10 saniye: oyuncu ilk dokunuşta bir şeyi gösterişli biçimde yıkmalı. Rehber ve görev zinciri bu tura girmeyecek.

**GÖRSEL KAPI (zorunlu, APK'dan ÖNCE):**
- 1080×2340'ta 4 ekran görüntüsü: aynı açıdan önce/sonra ×2 + yıkım anı ×2.
- Görüntüleri gönder ve DUR. Kullanıcı "görsel onay" demeden APK üretme.

**TESLİM (görsel onaydan sonra):**
- Tek APK (ARM64_ONLY=1), tek test formu, yalnızca 2 soru: (1) Grafik hâlâ dandik mi? (2) İlk turdan sonra bir tur daha oynamak istedin mi?
- Commit + push (çalışma branch'i ve main), ISTEKLER/ILERLEME güncel. DUR.

**YASAK:**
- Yeni sistem, yeni panel, yeni görev zinciri eklemek.
- Kullanıcı isteğine "evet" deyip kapsamı büyütmek. Yeni istek gelirse ISTEKLER'e "dondurma sonrası" olarak yaz ve moderatöre sor.
- Kenney kutu modeli, düz renkli doku, dokusuz yol.

---

> **DURUM (2026-12-13): A7-G GÖRSEL KAPIDA DURDU — dördüncü geri bildirim (2026-12-14: yüksek kamera, az toz, ağaçlar, çatı ayrıntıları) uygulandı (ILERLEME "GÖRSEL GERİ BİLDİRİM 4"), "görsel onay" yeniden bekleniyor.** Kullanıcı 2026-12-11'de devam dedi ("neredeyse tüm hedefleri tamamlayana kadar durma"). Meydan modülü, ilk atış çöküşü, Mobile renderer, testler ve görsel kapı görüntüleri `claude/oyun-roadmap` dalında (taslak PR). Görüntüler: docs/test/meydan/. Ayrıntı ve dürüst notlar (lavapipe Mobile güneş kusuru, LightmapGI, APK araç zinciri): docs/ILERLEME.md "DEVAM (2026-12-11)". Onay gelince: `ARM64_ONLY=1 scripts/build-apk.sh` → build/prototip-meydan.apk + 2 soruluk form → DUR.

> **HATIRLATICI KURALI (kullanıcı, 2026-12-03):** Devam hatırlatıcısı (send_later) her tetiklendiğinde çalışmaya başlamadan ÖNCE 5 saat 15 dk sonrası için aynı hatırlatıcıyı yeniden kur (zincir; limit bitse de iş sürer). İş tamamen bitip DUR noktasına gelindiğinde zinciri sil.

# Yeni sohbet için devir prompt'u (2026-12-03) · AKTİF: Absürdiye A6.2 test bekliyor (A6.1 + B1 dahil)

> **Güncel (A6.2):** Kullanıcı B1'i test etmeden A6.2'ye geçti (D8). A6.2: bot kaos yönetmeni (D9) + ortak kaos online (D10). APK `build/absurdiye-a62-arm64.apk`, form `docs/test/A62-TEST.md` (B1 soruları dahil). Ağ testi 36/36.

> **Durum (2026-12-03):** Proje yeniden açıldı; ana proje Absürdiye (game/). ODA ve ÖFKE prototipleri arşivde.
> - Son sprint: A6.1 (sarsıntı/flaş kapalı, düşük grafik, ulaşım ×8 ve ~6 sn bekleme, rakip botlar) + B1 (yerel ağ online oda, `game/modules/sokak/sokak_net.gd`). ISTEKLER D1–D7.
> - Kullanıcı testi bekleniyor: `build/absurdiye-b1-arm64.apk`, form `docs/test/B1-TEST.md`. "Sor" denince formu AskUserQuestion ile sor.
> - Kullanıcının 1 telefonu var, bilgisayarı yok: online akış `scripts/test-net.sh` (1 host + 2 istemci) ile konteynerde doğrulanır.
> - Sıradaki aday: B2 (internet üzerinden oda) yalnızca B1 eğlenceli çıkarsa (D6). Onaysız yeni aşamaya geçme.

# Yeni sohbet için devir prompt'u (2026-11-27) · PROJE BEKLEMEDE

> **Durum (2026-11-27):** Kullanıcı kararıyla proje **beklemede** ("Burada dur").
> - Absürdiye (game/, A6 + Çekirdek) testinde eğlence 1–2; kullanıcı asıl ihtiyacın **öfke boşaltma** olduğunu söyledi (ISTEKLER S16–S24).
> - ÖFKE prototipi (prototypes/ofke) testi: **KILL** (öfke 1–2; görsel, ses, kontrol/kamera, FPS zayıf; ISTEKLER O1–O8).
> - Ders: bu fantezi üretim kalitesine bağlı; gri kutu ile sınanamaz. Dönülürse önerilen seçenekler: (1) Öfke Odası (tek oda, gerçek CC0 sesler, parça parça kırılan nesneler), (2) PC'de ÖFKE, (3) Absürdiye + online (B).
> - Dönüşte ilk iş: kullanıcıya hangi seçenekle döneceğini sor; kod yazmadan önce brief onaylat (prototype-fast).

# (Önceki) Yeni sohbet için devir prompt'u (A6 + Çekirdek sonrası)

Aşağıdaki metni yeni sohbetin ilk mesajı olarak yapıştırın.

---

Rolün: Kıdemli oyun tasarımcısı, davranış tasarımı (engagement) uzmanı ve teknik proje yöneticisi. Godot 4.7.2 / Android 3D mobil oyun projesine devam ediyorsun. Repo: `iwillcodesomething/oyun` (private). Güncel iş `main` ve `ccr-21bb64b1-p0h4rn` branch'lerinde (aynı commit).

## Önce oku (bu sırayla)
1. `docs/DEVIR-PROMPT.md` (bu dosya)
2. `docs/ISTEKLER.md`: Kullanıcının TÜM istekleri, durumları ve 30 maddelik yol haritası sırası. **Her sprint sonunda bu tabloyu kullanıcıya göster.**
3. `docs/ILERLEME.md`: Oturumlar arası iş kaydı (en alttaki A3–A5 bölümü)
4. `docs/KONSEPT-KURAL-DISI-3D.md`, `docs/KONSEPT-REVIZYON-YONETIM.md`, `docs/KONSEPT-SEHIR-HAYATI.md`: Konsept, karar ve araştırma
5. `docs/test/A6-TEST.md`: Son teslim edilen sürümün test formu (sonuçlar boş, kullanıcı testi bekleniyor). Önceki: `docs/test/A51-TEST.md` (dolu)
6. `docs/TURKCE-METIN-KURALLARI.md`, `docs/KURULUM.md`

## Kullanıcı kuralları (kesin)
- Türkçe, resmi ama rahat, net, madde madde. Yuvarlak cevap verme; seçim gereken yerde kendi önerini gerekçesiyle ver. Emin değilsen sor.
- Her çalışan adımı commit et, hem çalışma branch'ine hem `main`'e push et. Yapılanları GitHub'daki dosyalara (ILERLEME, ISTEKLER) yaz; token/kota bitebilir.
- **Sprintleri gereksiz küçük parçalara bölme** (kullanıcı: "3.1 3.2 yaparsak bitmez"). Onaylı aşamaları tek seferde bitir, sonunda tek APK + tek test formu + ISTEKLER tablosu ile DUR.
- Onay olmadan yeni aşamaya geçme / kod yazma. Kullanıcı "sor sorularını" derse test sorularını AskUserQuestion ile sor.
- Kullanıcının saydığı her isteği tek tek listele (`docs/ISTEKLER.md`); toplu "sonraki aşamada" deyip geçme.
- Önce telefon: APK'dan önce telefon çözünürlüğünde (1080×2340, dpi 505) bot doğrulaması ve ekran görüntüsü; görüntüleri kullanıcıya göster.
- Her adımda ilgili skill'i yükle; aşağıdaki "GitHub skill'leri" tablosuna bak.
- Hedef kitle 18+, Android, Godot 4.7.2, targetSdk 36, minSdk 24, Compatibility. Test cihazı Samsung Galaxy S25+ (ve tablet). APK'lar `ARM64_ONLY=1` ile (≈35 MB; 62 MB'lık dosya telefona inmedi).
- Hayali ülke "Absürdiye Cumhuriyeti"; gerçek kişi/parti/sembol yok (hiciv).

## GitHub skill'leri (repoda kurulu, yeni oturumda otomatik gelir)
- **Konum:** `.claude/skills/` (33 skill) ve `.claude/agents/` (impeccable ajanları). Kaynaklar ve lisanslar: `docs/KURULUM.md` (godogen, awesome-gamedev-agent-skills, impeccable, humanizer, stop-slop; godot-mcp `.mcp.json`'da).
- **Kural:** Her işin başında `gamedev-router`'ı çalıştır, önerdiği skill'leri `Skill` aracıyla yükle. Kullanıcı skill kullanılıp kullanılmadığını takip ediyor; hangi skill'i neden yüklediğini kısaca söyle.
- **Repoda YOK (router önerse de):** `camera-systems`, `game-ai`, `input-systems`, `create-game-assets`. Bu konuları bilgiyle yaz ve kullanıcıya bunu belirt.

| Aşama / iş | Yüklenecek skill'ler |
|---|---|
| Her iş başı | `gamedev-router` |
| Süreç / prototip | `prototype-fast`, `game-docs` (doküman istenirse) |
| 3D sahne, ışık, kamera kurulumu | `godot-3d-essentials` |
| Fizik, çarpışma katmanları, araçlar | `godot-physics`, `physics-tuning` yoksa bilgiyle |
| Oyun hissi (sarsıntı, parçacık, vuruş) | `game-feel` |
| Arayüz, HUD, paneller, ekran yönü, güvenli alan | `game-ui-ux`, `godot-ui-control`; görsel denetim için `impeccable` (+ `.claude/agents/impeccable-*`) |
| Animasyon | `godot-animation` |
| Ses, müzik | `godot-audio`, `audio-design` |
| Kayıt (ev, para, ilerleme kalıcılığı) | `save-systems`, `godot-resources` |
| A6 meclis / kanun yapıcı veri modeli | `godot-resources`, `game-ui-ux` |
| Şehir / harita genişletme | `level-design`, `procedural-gen` |
| Performans (büyük şehir, FPS) | `performance-optimization` |
| B · online oda | `godot-multiplayer` |
| Testler, CI | `godot-gdscript-headless-testing` |
| APK / dışa aktarım | `godot-export` |
| GDScript hataları, sahne yapısı | `godot-gdscript`, `godot-nodes-scenes`, `godot-signals-groups` |
| Oyun içi Türkçe metinler | `humanizer` → `stop-slop` → `docs/TURKCE-METIN-KURALLARI.md` |
| Asset üretimi | `asset-gen` YALNIZCA kullanıcı onayıyla (ROADMAP: üretilmiş görsel yasak; Kenney CC0 kullanılır) |
| Motor seçimi / headless görüntü | `engine-guide` |

## A6 + Çekirdek eklemeleri (teslim edildi, test bekliyor)
- `sokak_meclis.gd`: meclis (8 koltuk, nüfuz ≥ 25), tek tablo kanun (KİM/NE/SÜRE/YAPTIRIM), 20 sn oylama, bütçe (polis/belediye/TV). Modülde: meclis binası, kanun ihlali, sokak panoları, devriye.
- Sade arayüz: MENÜ, tek satır görev, manşet bandı kartlar, tek bildirim, yakın mesafe dünya yazıları; yatayda iki sütun paneller.
- Kaos/his: `feedback(kademe)` + gerçek zamanlı hit-stop; EYLEM satırı (devir, dans, miting, afiş, fişek).
- Yaşayan sokak: sokak olayları (kavga, protesto, kaza, seyyar, düğün), semt işleri (Liman, Sanayi, Gecekondu), apartman/cam kule.
- Ulaşım: hat başına 6 araç, ×4 hızlanma, yorumlar. Takılma: shader ısınması, 300 m önden yükleme.
- Yol haritası değişti: A6 → **B (online)** → A7 → C. Doğrulama betikleri: shot_meclis, shot_his, shot_yasam (+ öncekiler). Testler 483.

## A5.1 eklemeleri
- `sokak_city.gd`: 2×2 km ada, 160 m chunk akışı, 8 semt, deniz, derinlik sisi. `sokak_transit.gd`: trafik, tramvay (K–G), dolmuş (D–B), taksi (ışınlanma yok). `sokak_sohret.gd`: şöhret seviyesi + dönem olayları. `sokak_ev.gd`: 3D düzenlenebilir ev içi + gizli oda.
- HUD: mini harita + tam harita (taksi/işaretle), GPS, 3D hedef işareti, nabız atan bağlamsal ana düğme, görev kartı + "nasıl" satırı, engellemeyen kart kuyruğu, kompakt kurum paneli, yatay uyum.
- Çaylak dönem (Save `donem`=0): 1 kaos, 3 takipçi, aday 25, erken seçim, 3x oy. Şöhret Save `sohret_xp`, ev düzeni Save `ev_duzen`.
- Doğrulama betikleri: `tests/shot_zincir.gd` (görev zinciri botu), `shot_ulasim.gd`, `shot_yon.gd`, `shot_ev.gd`, `shot_olay.gd`, `shot_sehir.gd`, ölçüm `olc_kare.gd`. Testler 418.

## Oyunun A3–A5 hâli
- **Modül:** `game/modules/sokak/` (module id `sokak`, varsayılan). Dosyalar:
  - `sokak_module.gd` (≈2.900 satır): dünya/şehir kurulumu, izlenme, aranma (★1 zabıta, ★2 polis arabası, ★3 tank), kamera (TP/POV), araçlar, rehber, kartlar, takipçiler, heykel, yıkılan/yeniden kurulan binalar, A3–A5 (evler, inşa, imar, kepçe, kurumlar, meslek görevleri, çarşı, görev zinciri)
  - `sokak_politics.gd`: nüfuz, 5 dk'da seçim, darbe, şafak operasyonu, kayyum, yasa, bot başkan
  - `sokak_economy.gd`: para, maaş, vergi + kaçırma/denetim, torpil, gizli oda + ev araması, çarşı + yasak/karaborsa, meslekler
  - `sokak_hud.gd`: "Manşet" arayüzü (kullanıcı seçimi C: krem kâğıt, siyah mürekkep, kırmızı mühür; Anton + Barlow Condensed), dpi ölçeği, sabit joystick, bağlamsal ana düğme, paneller (oy, sonuç, başkanlık + ekonomi sekmesi, ev + şifre tuş takımı, kurum, ayarlar, kartlar), inşa modu UI
  - `sokak_player.gd`, `sokak_npc.gd` (vatandaş/zabıta/takipçi/tepki), `sokak_bot.gd` (7 bot oyuncu), `sokak_vehicle.gd` (polis/tank; sürülebilir), `sokak_prop.gd` (fizik eşya, araba sürüşü, kaos atfı)
- **Şehir:** yol ızgarası x,z ∈ {−40, 0, 40}, harita ±64. KB saray + darbe halkası + heykel, KD çarşı, GB TV + park, GD karakol/nezarethane + belediye + vergi dairesi, kuzey gökdelenler, banliyöde 15 arsa (7 bot evi, 8 satılık).
- **Testler:** `scripts/test.sh` → 373 doğrulama geçiyor. Görsel/akış betikleri: `tests/shot_rehber.gd` (rehber + darbe, telefon), `tests/shot_a35.gd` (A4–A5 akışı), `tests/shot_sokak.gd`, `tests/shot_temiz.gd`, ölçüm `tests/olc_takilma.gd`.
- **APK:** `ARM64_ONLY=1 scripts/build-apk.sh` → `build/prototip-kural-disi-3d.apk` (git dışı; kullanıcıya dosya kartıyla gönder).
- **Arayüz tarzı örnekleri:** `docs/test/ekran/arayuz-tarzlari.html` (yayın: claude.ai/artifact/G8RotceRk4sS4U9yRi3miH).

## Test geçmişi (özet)
- 2D prototipler reddedildi → 3D "Kural Dışı" → yönetim/darbe revizyonu → kontrol sorunları (A2.1/A2.2 ile telefonda 4–5'e çıktı; tank dokunarak ateş 4–5; araba 3; takılma azaldı ama bitmedi) → arayüz C (Manşet) seçildi → A3+A4+A5 teslim edildi (**henüz test edilmedi**).

## İlk yapacağın iş
1. Kullanıcıdan A6 testini iste ya da "sor sorularını" derse `docs/test/A6-TEST.md` sorularını AskUserQuestion ile sor; cevapları forma ve ISTEKLER'e işle, commit/push. Sonra B (bedava online oda + bot) kapsamını onaylat.
2. Bulguları düzelt (tek seferde), sonra yol haritasında sıradaki: **A6 · Meclis + modüler kanun yapıcı** ("Ekstra" menüsünde: [kim] → [ürün/eylem] → [süre] → [yasakla / vergi / zorunlu görev]; mecliste oylama; başkanlığın görünür etkisi), ardından A7 (monarşi, sosyalizm, federal yönetim seçeneği), B (bedava online oda + bot), C (kalıcı şehir). Her aşamaya başlamadan kapsamı onaylat.

## Bilinen eksikler / riskler
- Serbest inşa (barikat, heykel) yok; ev içi 3D değil (gazete paneli).
- Kepçenin evi yıktığı an ve vergi tahsilatı ekranda doğrulanmadı (testle doğrulandı).
- Büyük şehirde telefonda FPS ölçülmedi (HUD'da sol altta FPS var).
- Fizik Jolt ile, cihazlar arası deterministik değil (çok oyunculuda sunucu otoritesi gerekecek).

## Teknik başlangıç (yeni konteyner)
- `scripts/setup-godot.sh --android` (Godot 4.7.2, şablonlar, SDK 36, debug anahtarı). "oyun" bulut ortamı `dl.google.com`'a izinli; kenney.nl kapalı → Kenney asset'leri `github.com/series-ai/jam-ready-assets` aynasından (LFS: `media.githubusercontent.com/media/series-ai/jam-ready-assets/HEAD/<yol>`), fontlar `raw.githubusercontent.com/google/fonts`.
- Headless: önce `--import`, stdin `/dev/null`, `timeout`. Ekran görüntüsü: `xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --resolution 1080x2340 --script res://tests/shot_rehber.gd -- <klasör> 505 darbe`.
