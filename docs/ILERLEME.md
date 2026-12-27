# İlerleme kaydı (oturumlar arası devir)

Kullanım limiti nedeniyle oturum yarıda kalabilir. Devam eden oturum önce bu dosyayı ve `git log`'u okur.

## Aktif iş: "Kural Dışı 3D" his prototipi (2026-11-27)
- Konsept onaylı: `docs/KONSEPT-KURAL-DISI-3D.md`. Kullanıcı: "absürtlük ana tema, tank polis vs abartabiliriz, başla".
- Kural: Her adımda ilgili skill yüklenir (gamedev-router çıktısı: godot-3d-essentials, godot-physics, camera-systems, input-systems, game-ai, game-feel, godot-animation, game-ui-ux/godot-ui-control, godot-audio, performance-optimization, prototype-fast; metinler humanizer → stop-slop → TR kuralları).
- Modül: `game/modules/sokak/` (module id `sokak`). Asset: Kenney 3D kitleri, `series-ai/jam-ready-assets` aynası (LFS: media.githubusercontent.com).
- APK: telefon için `ARM64_ONLY=1 scripts/build-apk.sh` (31 MB; 62 MB'lık dosya indirilemedi).

## Kapsam (his prototipi)
- Tek sokak bloğu, tek yasa, 3 dk
- Tut/fırlat/it/zıpla, ~25 fizikli eşya (karpuz parçalanır), arabalar
- 8 vatandaş telefonla çeker → izlenme; canlı video → sakin kalınca yüklenir; yakalanınca silinir
- Aranma ★1 zabıta, ★2 polis arabası, ★3 tank
- 3 gündem görevi, takip kamerası, sarsıntı, parçacık, Kenney ses + müzik, Türkçe destekli font

## Adımlar
- [x] Konsept ve ROADMAP güncellemesi
- [x] Asset'ler (3D GLB, ses, müzik, font) + CREDITS.md
- [x] Sahne: mahalle, oyuncu, kamera, joystick + düğmeler (ilk sürüm yazıldı, görsel kontrol sürüyor)
- [x] Fizik eşyalar, tut/fırlat, karpuz parçalanma, oyun hissi (ilk sürüm)
- [x] Vatandaş (çekme), izlenme ve video yükleme (ilk sürüm)
- [x] Aranma: zabıta, polis, tank (ilk sürüm)
- [x] Gündem görevleri, HUD, tur sonu (ilk sürüm)
- [x] Testler (276), ekran görüntüsü kontrolü (performans: telefonda ölçülecek)
- [x] APK (arm64, 34 MB) + test formu (docs/test/KURAL-DISI-3D-TEST.md) → DUR, kullanıcı testi bekleniyor

## Durum notu (2026-11-27, oturum içi)
- Dosyalar: `game/modules/sokak/` → sokak_module.gd (dünya, izlenme, aranma, his), sokak_player.gd, sokak_npc.gd (vatandaş/zabıta), sokak_vehicle.gd (polis/tank), sokak_prop.gd (fizik eşya, karpuz dilimleri), sokak_hud.gd (joystick, düğmeler, HUD).
- main.gd: varsayılan modül `sokak`; 3D modülde arka plan ColorRect gizlenir. Jolt fizik açık.
- Görsel/akış kontrolü: `xvfb-run -a godot --path game --resolution 720x1280 --script res://tests/shot_sokak.gd -- <klasör> 30,240,600` (bot oynar, ekran görüntüsü + durum satırı).
- Kurulu olmayan skill'ler: camera-systems, game-ai, input-systems (router listeliyor, klasör yok); bu kısımlar bilgiyle yazıldı.
- Sıradaki: ekran görüntüsünü incele → düzelt → test_sokak.gd → `ARM64_ONLY=1 scripts/build-apk.sh` → test formu → DUR.

## 2026-11-27: Kural Dışı 3D test sonucu
- Eğlence 3/5. Kullanıcı revizyon listesi verecek; kod bekliyor. Ayrıntı: `docs/test/KURAL-DISI-3D-TEST.md` Sonuçlar.

## 2026-11-27: Revizyon yönü onaylandı
- Yönetim/darbe/rejim/kurumlar yönü onaylı; ayrıntı ve kullanıcı kararları: `docs/KONSEPT-REVIZYON-YONETIM.md`.
- Sıradaki: Sprint 3A (3A.1 güç döngüsü, 3A.2 dünya) kapsamı kullanıcı onayı bekliyor. Onay gelmeden kod yok.

## Aktif iş: Sprint 3A.1 "Dönem · botlarla" güç döngüsü (2026-11-27, onaylı)
Kapsam: `docs/KONSEPT-REVIZYON-YONETIM.md` 3A.1. Mevcut `game/modules/sokak/` üzerine kurulur.
Tasarım kararları (Claude):
- Ülke: "Absürdiye Cumhuriyeti" (hayali). Bot adları absürt, gerçek kişi yok.
- Dönem 15 dk (RULE_DURATION 900), seçim her 5 dk (5:00, 10:00, 15:00). Başlangıçta başkan bir bot.
- Nüfuz: oyuncu için yüklenen izlenme / 2000; botlar davranışla kazanır. Aday eşiği 40, darbe eşiği 70.
- Seçim: 50 sanal seçmen; ağırlık nüfuz + son popülerlik − baskı cezası. Oyuncu 15 sn oy penceresinde oy verir; hapisteyse kaçırır.
- Darbe: sarayda 20 sn kal (polis savunur); yakalanırsan 30 sn hapis.
- Başkan paneli: yasa seç (3 yasa), şafak operasyonu (3 kişi, 30 sn hapis, 90 sn bekleme), kayyum (1 kişi, para dondur + nüfuz kazancı yarı, 60 sn).
- Bot başkan da bu yetkileri kullanır (oyuncuyu da hapsedebilir).
- Harita: saray (KB çeyrek), TV kulesi (GB), karakol + nezarethane (GD), manav (KD).
- Test düzeltmeleri: zabıta 5,0 m/sn (oyuncu 8), kamera uzak, düğmeler köşe yayına, takılma için yan adım, performans (gölge mesafesi, parçacık).
Dosyalar: sokak_politics.gd (aktörler, seçim, darbe, yetkiler), sokak_bot.gd (bot oyuncular), sokak_panel.gd (başkan paneli, oy ekranı).
Adımlar:
- [x] Test düzeltmeleri
- [x] Harita: saray, TV, karakol/nezarethane
- [x] Politika çekirdeği + testler (test_politics.gd)
- [x] Bot oyuncular (sokak_bot.gd)
- [x] HUD/panel (sokak_hud.gd içinde elle çizilmiş paneller; ayrı sokak_panel.gd yok)
- [x] Görsel kontrol, APK (build/absurdiye-3a1-arm64.apk, 34 MB), docs/test/SPRINT3A1-TEST.md → DUR, kullanıcı testi bekleniyor

## 2026-11-27: "İçime oturmadı" teşhisi ve Sprint 3A.1b (kullanıcı: "ne eksik bul ve tamamlamaya başla")
**Teşhis (Claude):** Güç döngüsü kâğıt üzerinde var ama dünyada hissedilmiyor.
1. **Nüfuz soyut bir sayı.** Fantezi "kalabalığı arkana takmak"; şu an yalnızca çubuk dolüyor. → **Takipçiler:** seni çeken vatandaşlar hayranın olur, pankartla peşinden yürür, tezahürat yapar. Nüfuz = takipçi.
2. **Başkanlığın fiziksel karşılığı yok.** Panel menüsünden ibaret. → Meydana **dev heykelin** dikilir, başkan değişince **heykel devrilir**; **korumalar** peşinden gelir; TV kulesinde adın yazar.
3. **Şafak operasyonuna karşı hamle yok** (yalnızca sinir). → Yanında 6+ takipçi varsa **"halk engelledi"**, operasyon sana işlemez (takipçilerin bir kısmı içeri girer).
4. **Darbe tek kişilik.** → Takipçilerin saray halkasına girer, **darbeyi hızlandırır**; zabıtaya karşı **kalabalık korur** (zabıtayı devirir).
5. **Yön bulma yok.** → Ekran kenarında **saray ve darbeci okları**.
6. Vatandaş sayısı az (10) → 22, eksilen yeniden doğar (3A.2'nin bir parçası öne çekildi).
Adımlar:
- [x] NPC: FOLLOW durumu, pankart, tezahürat; dönüşüm (hayranlık)
- [x] Nüfuz = takipçi; jail/caught takipçi kaybı; bot liderlerin de takipçisi
- [x] Kalabalık: darbe hızı, zabıtayı devirme, operasyonu engelleme
- [x] Heykel (dikilir/devrilir), korumalar, TV kulesi yazısı
- [x] HUD: takipçi sayısı, kenar okları
- [x] Test (307), görsel kontrol, APK (build/absurdiye-3a1b-arm64.apk), form (docs/test/SPRINT3A1-TEST.md güncellendi) → DUR, kullanıcı testi bekleniyor

## Aktif iş: A2 · Kontrol + araç (2026-11-27, onaylı)
Kapsam: docs/ISTEKLER.md "Yol haritası sırası" 1–6 (U1, R18, R19, U5, T2, T8).
Tasarım kararları (Claude):
- R18: Ekran yönü sensöre bağlı (dikey/yatay). 3D SubViewport ekran boyutu değişince yeniden boyutlanır; paneller yatayda ortalanıp genişlik sınırlanır.
- R19: POV'da dikeyde yatay görüş açısı sabitlenir (KEEP_WIDTH, ~85°), yatayda dikey 70°. POV'da takipçiler arkana dizilir. Sağ ortada radar (saray, polis, tank, botlar, binilebilir araçlar).
- U1: Joystick tabanı her zaman görünür; düğme vuruş alanı büyük; TP kamerası dokunulmadığında hareket yönünün arkasına yavaşça döner; fırlatmada otomatik nişan (öndeki 18 m'lik konide en yakın hedef).
- U5: Park etmiş arabalara, polis arabasına ve tanka "BİN". Sürüş: joystick yönüne dön ve hızlan (mobilde en kolay); ters yöne çekince geri vites. Araçla çarpılan yaya devrilir, binaya çarpmak hasar verir. Tankta ana düğme "ATEŞ" (karpuz topu). Başkan olunca saraya "BAŞKAN TANKI" gelir.
- T2: Polis arabaları araçla kovalamaca; tank AI de binaları yıkar (yapıldı).
- T8: HUD'da küçük FPS göstergesi (telefonda ölçüm için).
Adımlar:
- [x] Yön (dikey/yatay) + SubViewport yeniden boyutlama + panel yerleşimi + güvenli alan
- [x] POV görüş açısı + takipçi dizilişi + radar
- [x] Kontrol: joystick tabanı, kamera geri dönüşü, otomatik nişan, FPS
- [x] Araçlar: bin/in, araba sürüşü, polis arabası ve tank kaçırma, tank ateşi, başkan tankı
- [x] Test (307), görsel kontrol (dikey + yatay + sürüş), APK (build/absurdiye-a2-arm64.apk), docs/test/A2-TEST.md → DUR, kullanıcı testi bekleniyor

## Aktif iş: A2.1 · Oynanabilirlik (2026-11-27, onaylı)
Kapsam: docs/ISTEKLER.md W1–W7. Kural: A2.1 bitip kullanıcı "telefonda oynanıyor" demeden A3'e geçilmez.
Tasarım kararları:
- W2/W3: Kaos yalnızca oyuncunun dokunduğu (fırlattığı/ittiği/sürdüğü, son 4 sn) eşyalardan sayılır; botların kaosu oyuncuya ısı yazmaz. Yasal dans ısı vermez.
- W1: HUD fiziksel ölçüye göre ölçeklenir (ekran dpi → mm; ana düğme ~22 mm). Solda sabit büyük joystick; sağda tek bağlamsal ana düğme (TUT/AT/BİN/KORNA/ATEŞ) + ZIPLA (araçta İN) + küçük DANS. Siyasi düğme tek hap (ADAY OL / DARBE / YÖNETİM).
- W7: Radar kaldırıldı; tek hedef oku. Yaya kamerası sabit yönlü (sürükleme gerekmez); araçta arkaya döner. POV ayarlar menüsünde.
- W4: Darbe adım adım: "1/2 SARAYA GİT" + ok + altın ışık sütunu; "2/2 ÇEMBERDE KAL · N SN" + ortada büyük ilerleme halkası.
- W6: İlk açılışta oynayarak öğreten rehber (yürü, karpuz al, fırlat, arabaya bin, sür, in); siyaset ilk gerektiği anda kartla anlatılır. Atlanabilir, ayarlardan yeniden başlatılır.
- W5: Kenney UI Pack + Game Icons ile ikonlu düğmeler.
- Doğrulama: telefon çözünürlüğünde (1080x2340, dpi 505) rehberi oynayan bot + adım adım ekran görüntüsü; kullanıcıya APK'dan önce gösterilir.
Adımlar:
- [x] W2/W3 hata düzeltmeleri + testler
- [x] Kenney UI + ikon asset'leri
- [x] HUD yeniden tasarım (ölçek, joystick, bağlamsal düğme, ikonlar, ayarlar, hedef oku)
- [x] Darbe rehberi (W4)
- [x] Oyun içi rehber (W6) + bağlamsal kartlar
- [x] Telefon çözünürlüğünde bot oynatma + ekran görüntüleri → kullanıcıya göster
- [x] APK (build/absurdiye-a21-arm64.apk) + docs/test/A21-TEST.md → DUR, kullanıcı testi bekleniyor

## Aktif iş: A3.1 · Manşet arayüzü (2026-11-27, kullanıcı seçimi)
- Kullanıcı: "Önerini uygulayalım, C olsun ama ekranın mümkün olduğunca azını kaplasın." Örnekler: docs/test/ekran/arayuz-tarzlari.html
- Tasarım: krem kâğıt (#f3ecdd), siyah mürekkep (#111), kırmızı mühür (#b3121f); Anton (başlık) + Barlow Condensed (küçük yazı). Üst manşet şeridi tek satır (~%9), altında ince yasa bandı. Ana düğme kırmızı mühür; diğerleri krem daire + siyah çerçeve; siyasi düğme kırmızı damga; rehber ve kartlar gazete kupürü.
- Sonra A3.2: Amerikan görünümlü büyük şehir + görev zinciri + sürüş hissi/takılma (X5).
- A3.1 tamam: Manşet HUD (sokak_hud.gd yeniden yazıldı; Anton + Barlow Condensed), telefon dikey/yatay ekran görüntüleri docs/test/ekran/a31-*.png, APK build/absurdiye-a31-arm64.apk → kullanıcı testi bekleniyor. Sonra A3.2 (büyük Amerikan şehri + görev zinciri + sürüş/takılma).

## A3–A5 planı (2026-11-27) · TEK SEFERDE, ARA DURAK YOK
Kullanıcı: "Bozmaya başladın. A3 A4 A5'i inceleyecektim. 3.1 3.2 yaparsak bitmez." → Üç aşama birlikte yapılır, sonunda tek APK + tek test formu + ISTEKLER tablosu, sonra DUR.

### A3 · Şehir + hedef (ISTEKLER 7–11, X5)
- [x] Büyük Amerikan şehri: yol ızgarası (x,z ∈ −40, 0, 40), harita ±64. Merkez dört blok: KB saray meydanı, KD çarşı/merkez, GB TV + park, GD karakol + belediye + vergi dairesi. Dış halka: banliyö evleri (Kenney suburban), çimen, çit; boş arsalar ("SATILIK ARSA"). Kuzeyde gökdelenler.
- [x] Spawn, kaldırım, giriş noktaları yeni haritaya göre.
- [x] Görev zinciri (her an tek "sıradaki görev" + ok + ödül): kaos çıkar → video yükle → 5 takipçi → arsa al → ev kur → işe gir → nüfuz 40 / aday ol → başkan ol (seçim/darbe) → başkan olarak yasa çıkar.
- [x] Sürüş: daha az takılma (kaldırım/eşya), daha tutunan direksiyon, joystick bırakınca fren.
- [x] Performans: görünürlük mesafesi (visibility_range), düşük detaylı uzak binalar.
### A4 · Ev + inşa (ISTEKLER 12–15)
- [x] Para ekonomisi (SokakEconomy, test edilebilir): maaş, izlenme geliri, harcama.
- [x] Arsa satın al (banliyö arsası), ev kur (4 Kenney ev tipi, istediğin yere: kendi arsanda yasal, başka yerde kaçak).
- [x] İmar: yasal ev için imar izni (bekleme); kaçak yapıya belediye yıkım ekibi (kepçe) gelir; başkan "imar affı" çıkarabilir.
- [x] Ev paneli (gazete tarzı): eve gir (polis içeri giremez, arama emri hariç), gizli şifreli oda (para sakla: kayyum ve vergi bulamaz).
- [x] Botların da evi olur.
### A5 · Ekonomi + kurumlar (ISTEKLER 16–21)
- [x] Kurumlar: karakol (polis), belediye (memur), TV (muhabir), vergi dairesi (müfettiş), çarşı (esnaf). Kapıya gir → İŞE GİR; vardiya görevleri (ok + ödeme).
- [x] Vergi: başkan oranı belirler; dönemsel tahsilat; vergi kaçırma (beyan düşür / gizli oda) → denetim riski, ceza.
- [x] Torpil: belediyede tanıdık edin (rüşvet): izin anında, kaçak denetimi atlanır; yolsuzluk soruşturması riski.
- [x] Çarşı ürünleri (karpuz, megafon, havai fişek, bayrak); başkan/kayyum ürün yasaklar (R9); yasaklı ürün karaborsada pahalı.
- [x] Vatandaş tepkisi olaya göre (T3/T4): alkış, kaçış, öfke.
### Kapanış
- [x] Testler + telefon bot doğrulaması (dikey/yatay) + tek APK + docs/test/A3-A5-TEST.md + ISTEKLER güncel → DUR

- A3–A5 tamam (2026-11-27): APK build/absurdiye-a3a5-arm64.apk, test formu docs/test/A3-A5-TEST.md, ekran görüntüleri docs/test/ekran/a3a5-*.png. Kullanıcı incelemesi bekleniyor. Bilinen eksik: serbest inşa (barikat/heykel) yok; ev içi 3D değil (gazete paneli).

## A3–A5 testi işlendi (2026-11-27)
- Kullanıcı "sor sorularını" dedi; 16 soru (form 12 + 4 kök neden) AskUserQuestion ile soruldu. Cevaplar `docs/test/A3-A5-TEST.md`, bulgular `docs/ISTEKLER.md` Y1–Y21.
- Teşhis: eğlence 3 (↑). Kontrol/FPS çözüldü. Ana sorunlar: keşfedilebilirlik + tempo (her adımda takılma), tekrar oynama motivasyonu (kalıcı ilerleme, çeşitlilik, 3D ev), şehir ölçeği (dar, tekdüze, boş, araç hızlı), kalabalık paneller ve kartlar.
- Sıradaki: düzeltme sprinti kapsamı kullanıcı onayında; ardından A6 kapsam onayı.

## Aktif iş: A5.1 · Düzeltme sprinti (2026-11-27, onaylı, TEK SEFERDE)
Kapsam: ISTEKLER Z1–Z15 (Y2–Y20). Sonunda tek APK + tek test formu (docs/test/A51-TEST.md) + ISTEKLER tablosu → DUR. Sonra A6 kapsam onayı.
- [x] Yön + tempo: 3D hedef işareti + ışık sütunu + metre, nabız atan ana düğme (konumdaki iş), büyük görev kartı + "nasıl" satırı, çaylak dönem (1 kaos, 3 takipçi, aday 25, erken seçim, 3x oy) (Z12, Z13)
- [x] 6 yan fırsat (beyan, tanıdık, gizli oda, hat, Liman karaborsası, 2. meslek) + kaçak ev ve kepçe kartları (Z14)
- [x] Arayüz: kurum paneli kompakt alt sayfa, kartlar engellemeyen kuyruk, en fazla 2 bildirim, yeşil konum düğmesi kalktı (Z15)
- [x] 2×2 km chunk'lı prosedürel şehir, 8 semt, kalabalık oyuncu çevresinde, araba 13 m/sn (Z2–Z4); trafik 2. adımda
- [x] Mini harita + GPS (yerde kırmızı şerit), tam harita (taksi + işaretle), taksi, dolmuş (D–B) ve tramvay (K–G) hatları, trafik (12 araç, kaza = izlenme) (Z5–Z8)
- [x] Şöhret seviyesi (10 seviye, unvan, açılanlar: para, ev tipleri, kendi araban, kostüm, nüfuz, taksi indirimi), dönem sonu özetinde; dönem olayları (kriz, deprem, festival, skandal, karpuz yağmuru; dönemde 2–3) (Z9, Z10)
- [x] 3D düzenlenebilir ev içi (Kenney mobilya, KOY/ÇEVİR/SİL, gizli duvar seçimi, kalıcı düzen), kitaplık arkasında gizli oda + kasa, görünür ev araması (dışarıdaysan kamera eve geçer) (Z11)
- [x] Testler (418), telefon bot doğrulaması (görev zinciri botu takılmadan bitirdi; dikey + yatay), ekran görüntüleri docs/test/ekran/a51-*.png, APK build/absurdiye-a51-arm64.apk (34 MB), docs/test/A51-TEST.md → DUR
### A5.1 mimari kararları (devam için)
- Şehir 2×2 km ada (deniz ±1000 dışı). Çekirdek ±64 elle yapılmış kalır (kurumlar, arsalar, saray). Dışarısı `game/modules/sokak/sokak_city.gd`: 160 m chunk, tohumlu, MultiMesh + chunk başına tek StaticBody; oyuncu çevresinde yüklenir/boşaltılır.
- Yollar her 40 m (x, z = 40k). Semtler: Merkez (çekirdek), Gökdelenler (kuzey), Çarşı (iç halka), Banliyö (batı), Liman (doğu; karaborsa burada), Sanayi (GD), Gecekondu (GB), Çevre yolu (±960).
- Kalıcı nesneler (kurum, arsa, ev, durak) hep yüklü; dolgu binalar chunk'lı.
- Ulaşım: mini harita + GPS (L biçimli yol rotası), taksi (haritadan hedef, yol üzerinden gider), dolmuş ve tramvay (sabit hat, duraklarda İN). Işınlanma yok.
- Mobilya: Kenney Furniture Kit (CC0), public ayna `series-ai/jam-ready-assets` → `kenney-furniture-kit/3D/interior-furniture/Models/GLTF format/`.
- Hatırlatıcı: kullanıcı isteğiyle 5 saat sonrası için "A5.1 sprintine devam" planlandı.
- A5.1 tamam (2026-11-27): APK `build/absurdiye-a51-arm64.apk`, test formu `docs/test/A51-TEST.md`. Bot doğrulamasında bulunan gerçek hatalar düzeltildi: dans ederken yürünemiyordu (Y22), kovalanınca video adımı bitmiyordu (Y23). CPU kare (masaüstü, başsız): ort. 1,5 ms, p99 7,6 ms. Kullanıcı testi bekleniyor; sonra A6 kapsam onayı.

## A6 kapsamı onaylandı (2026-11-27), kod başlamadı
- Kararlar ISTEKLER M1–M6: nüfuza göre 8 koltuklu meclis; Ekstra kanun yapıcı; kanun herkesi bağlar; mecliste oylama; bütçe paneli; tek tablo veri modeli.
- Başlama: kullanıcı "başla" deyince. Önerilen sıra: önce A5.1 testi ("sor sorularını"), bulgular A6 ile birlikte tek sprintte.

## Aktif iş: A6 + Çekirdek sprinti (2026-11-27, onaylı, TEK SEFERDE)
Kapsam: ISTEKLER M1–M6 + Q1–Q6 (P1–P28). Sonunda tek APK (absurdiye-a6-arm64.apk) + docs/test/A6-TEST.md + ISTEKLER tablosu → DUR. Sonraki aşama B (online).
- [x] Sade arayüz (Q2): MENÜ (gündem, harita, inşa, ayarlar), tek satır görev kartı (6 sn açık, dokununca), mini harita 160/140, dünyadaki yazılar 28–38 m, KAPI yazısı kalktı, kartlar 4,5 sn manşet bandı, tek bildirim
- [x] Meclis (bina, 8 koltuk, nüfuz ≥ 25 vekil) + Ekstra kanun kurucu (KİM/NE/SÜRE/YAPTIRIM) + 20 sn oylama (bot eğilimli oy, bot başkan teklifi) + kanun herkesi bağlar (yasak = aranma, vergi = 10 P, zorunlu = 60 sn) + şehirde sarı panolar + tek tablo (M1–M4, M6)
- [x] Bütçe (polis/belediye/TV): devriye polis arabaları, yeniden yapım hızı, TV propagandası (M5)
- [x] Kaos çeşitliliği + vuruş hissi (Q3): feedback kademeleri (sarsıntı, gerçek zamanlı hit-stop, parçacık, kısa flaş), EYLEM satırı (DEVİR, DANS, MİTİNG + slogan, AFİŞ, FİŞEK)
- [x] Yaşayan sokak (Q4): 30–45 sn'de bir yakında olay (kavga, protesto, kaza, seyyar, düğün konvoyu; yanına git = ödül, haritada sarı nokta), semt işleri (Liman kaçak mal, Sanayi grev, Gecekondu yıkım direnişi), çarşıda renkli apartmanlar, gökdelenlerde cam kuleler
- [x] Ulaşım (Q5): hat başına 6 araç (bekleme ort. 13,5 sn, en kötü 22 sn), HIZLAN ×4 (yalnız binilen araç, yol üzerinden), şoför/dolmuşçu/anons yorumları
- [x] Chunk takılması (Q6): açılışta shader ısınması, önden yükleme (300 m), ağır karede yükleme ertelenir
- [x] Testler (483), telefon bot doğrulaması (zincir, meclis, eylem, sokak, ulaşım; dikey + yatay), ekran görüntüleri a6-*, APK build/absurdiye-a6-arm64.apk, docs/test/A6-TEST.md → DUR
- A6 + Çekirdek tamam (2026-11-27): APK `build/absurdiye-a6-arm64.apk`, form `docs/test/A6-TEST.md`. Kullanıcı testi bekleniyor; sonra B (online oda + bot).

## A6 testi işlendi (2026-11-27): eğlence 1–2 → çekirdek yeniden düşünülecek
- Bulgular ISTEKLER S1–S15. Kullanıcı: "çok sıkıcı geldi, sadece dönüyorlar, tam istediğim kaotiklikte değil". Karar: yeni sistem ekleme durdu; çekirdek prototip önerisi kullanıcı onayında.
- **Konsept kararı (2026-11-27):** Oyunun amacı öfke boşaltma. Kullanıcı: "HEPSİ! ... İÇİMDEKİ GÜNÜN ÖFKESİNİ ÇIKARTMAK İSTİYORUM ... OLAYI ZATEN BAŞKASINI SİNİR ETMEK ... DAHA GERÇEKÇİ, ÇIĞLIKLAR, ALEVLER, CEHENNEM". Referanslar: GTA, Goat Simulator, TABS, Teardown. Sıradaki: `prototypes/ofke/BRIEF.md` onayı, sonra prototip.

## Aktif iş: ÖFKE prototipi (2026-11-27, onaylı, TEK SEFERDE)
Brief: `prototypes/ofke/BRIEF.md`. Ayrı klasör; ana oyun import etmez. Sonunda tek APK + 4 soruluk test → DUR.
- [x] Sahne, yıkılabilir binalar, araçlar, tüpler
- [x] VUR, KALDIR/AT (araba dahil), MOLOTOF, BOMBA
- [x] Ateş yayılımı, duman, zincirleme patlama, cehennem göğü
- [x] Panik, çığlık, ragdoll, kan, yanarak koşma, polisle dövüş
- [x] İsyan kalabalığı + SALDIR
- [x] Tırmanma: polis → çevik kuvvet → tank → helikopter
- [x] ÖFKE barı + KIYAMET (meteor, deprem, ateş yağmuru)
- [x] Sesler (yerel sentez) + HUD + tur sonu
- [x] Telefon doğrulaması (1080x2340), APK build/ofke-arm64.apk, docs/test/OFKE-TEST.md → DUR
- ÖFKE testi (2026-11-27): **KILL** (öfke 1–2, tekrar yok, hiçbir an tatmin etmedi; görsel, ses, kontrol/kamera, FPS zayıf). ISTEKLER O1–O7. Yön kararı kullanıcıda.

## PROJE BEKLEMEDE (2026-11-27)
- Kullanıcı kararı: "Burada dur". Absürdiye (A6) ve ÖFKE prototipi testleri eğlence 1–2. Son durum ve dönüş seçenekleri: `docs/DEVIR-PROMPT.md` en üst.
- Son teslimler: build/absurdiye-a6-arm64.apk, build/ofke-arm64.apk (git dışı); kod ve belgeler main + ccr-21bb64b1-p0h4rn.
- 2026-11-27: Kullanıcı projeyi yeniden açtı: 3D ragdoll işkence odası (ISTEKLER T1–T7). Brief: prototypes/oda/BRIEF.md (onay bekliyor; kod yok).

## ODA prototipi (2026-11-27) · teslim, test bekliyor
- [x] 10 parçalı eklemli insan, kopan uzuv, kan; parmakla tut-sürükle-at; pres, testere, öğütücü, elektrik, ateş çukuru, çivili duvar, top; CC0 darbe/ateş sesleri + sentez
- [x] Telefon doğrulaması (1080x2340), APK build/oda-arm64.apk (28 MB), docs/test/ODA-TEST.md → DUR

## Absürdiye'ye dönüş (2026-12-03)
- Kullanıcı: "acı değil de ilk şeye dönelim, cb darbe vs gibi olan son sürüme". ODA testi yapılmadı; prototipler (prototypes/ofke, prototypes/oda) arşivde kalır. Sıradaki adım kullanıcı onayında.

## Aktif iş: A6.1 + B1 (2026-12-03, onaylı, TEK SEFERDE)
Kapsam: ISTEKLER D4, D5. Sonunda tek APK (absurdiye-b1-arm64.apk) + docs/test/B1-TEST.md + ISTEKLER → DUR.
- [x] A6.1 his: sarsıntı/flaş varsayılan kapalı, ayarlardan açılır
- [x] A6.1 ulaşım: ×8, bekleme ≤10 sn
- [x] A6.1 performans: düşük grafik modu, chunk süre sınırı
- [x] A6.1 rakip botlar + "SANA KARŞI" göstergesi
- [x] B1 ağ katmanı: ENet yerel ağ, oda kodu (yayın ile bulma), host otoritesi, bot doldurma
- [x] B1 senkron: oyuncu konumları, siyaset (seçim, darbe, operasyon, kayyum), meclis, olaylar
- [x] B1 arayüz: ODA AÇ / ODAYA KATIL ekranı
- [x] Doğrulama: iki istemci bot (konteyner), telefon görüntüleri, APK (build/absurdiye-b1-arm64.apk, ARM64, INTERNET izni doğrulandı), test formu (docs/test/B1-TEST.md) → DUR
  - Ölçüm (tests/olc_chunk.gd): chunk üretimi ≤1 ms (masaüstü). Takılmanın ana nedeni her vuruştaki duraklama (hit-stop) ve tam çözünürlükte gölgeli render. Duraklama/sarsıntı/flaş varsayılan kapalı; düşük grafik: gölge yok, %70 render, yarı kalabalık/trafik; oyuncu seçmediyse 4 sn <30 FPS → otomatik düşük.
  - Ulaşım: hat başına 14 araç, tramvay 36 / dolmuş 30 m/s, durak 2,5 sn → ortalama bekleme ~6 sn; binince otomatik ×8 (düğme: YAVAŞ), taksi 80 m/s gelir.
  - Rakip (S14): politika her 3 sn'de "rakip" seçer. Bot başkan + nüfuzun ≥15 → başkan rakibin: şafak operasyonu önce seni alır, 60 P üstü paran varsa sana kayyum, meclise en sık yaptığın eyleme karşı (seni bağlayan) kanun. Değilse en güçlü bot: sokakta peşine düşer, seni yere serer (−3 nüfuz ona, 2 takipçin dağılır); aday olunca karşına aday çıkar; başkansan darbe kurar. HUD: kırmızı "SANA KARŞI: <ad> · <plan>" şeridi. Test: test_rakip_oyuncuya_karsi.
  - B1 ağ: `sokak_net.gd` (ENet, port 7110, en fazla 6 istemci). Oda kodu = host IP'sinin son iki hanesi (192.168.1.23 → 1023), yayın yok. Şehir tohumu sabit → her telefon şehri kendisi üretir; ağdan siyaset durumu (4/sn) + beden konumları (10/sn) + siyasi olaylar geçer. Koltuk takası: istemcide kendi koltuğu 0 → mevcut modül kodu değişmeden çalışır. İstemci niyetleri (aday, oy, darbe, yasa, operasyon, kayyum, meclis teklif/oy/bütçe) host'ta doğrulanır. Nüfuz/para/pop istemcide birikir, fark olarak host'a gider (uzlaştırma). Botlar boş koltukları doldurur; istemci ayrılınca koltuk bota döner.
  - Doğrulama: `scripts/test-net.sh` → 1 host + 2 istemci, üç süreç: 24 kontrol geçti, 0 kaldı, hata satırı yok.
  - B1 sınırı: eşyalar, trafik, NPC kalabalığı her telefonda yerel (senkron değil).
  - B1 arayüz: MENÜ → ONLINE ODA (ODA AÇ · ODAYA KATIL tuş takımı · oyuncu listesi · ODAYI KAPAT/AYRIL); oyunda alt ortada yeşil "ONLINE · n KİŞİ · KOD" çipi. Android izinleri: INTERNET, ağ durumu, Wi-Fi durumu.
  - Telefon doğrulaması (1080x2340, dpi 505, tests/shot_b1.gd): GEÇTİ. Bekleme ortalama 6,0 sn / en çok 7,3 sn (16 durak); sarsıntı varsayılan kapalı; rakip seçildi. Tam ekran renk flaşı da FLAŞ ayarına bağlandı. Görüntüler: docs/test/b1/.

## Aktif iş: A6.2 kaos turu (2026-12-03, onaylı A + B, TEK SEFERDE)
Kapsam: ISTEKLER D9, D10. Sonunda tek APK (absurdiye-a62-arm64.apk) + docs/test/A62-TEST.md + ISTEKLER → DUR.
- [x] A: bot kaos davranışları (devir, fişek, itişme, miting baskını, polis↔isyancı)
- [x] B: tohum paylaşımı + eşya senkronu + olay yayını + istemci itme/fırlatma niyeti
- [x] Doğrulama: ağ testi 36/36, telefon görüntüleri docs/test/a62/, kaos ölçümü 47 sn'de 21 eylem, APK build/absurdiye-a62-arm64.apk (ARM64, ağ izinleri var), form docs/test/A62-TEST.md → DUR
  - A (D9): kaos yönetmeni 2 sn'de bir oyuncunun yakınından bir bota eylem verir (40 m'den uzaksa 15–25 m yakına gelir). Hedef: oyuncunun 30 m çevresinde bota en yakın olan. İsyancı: araba devirir / fişek atar; siyasetçi: miting baskını (başka bota saldırır, misilleme gelir); polis: son 12 sn'de kaos çıkaran botu kovalar ve gözaltına alır. Ölçüm (tests/olc_kaos.gd): 30 sn'de 10 eylem.
  - B (D10): tohum yerine daha sağlam yol seçildi: host her eşyaya ağ kimliği verir, katılımda tam eşya listesi gider (dinamik doğan eşyalar da kapsanır). İstemcide eşyalar kinematik kukla; host hareketli eşyaları 10/sn yayınlar (istemci başına en yakın 40, 150 m). İstemcinin itme/devirme/patlama itkisi niyet olarak host'a gider. Tutma ve sürmede sahiplik istemciye geçer, bırakınca 2,5 sn sonra host'a döner. Bina hasarı ve patlama/fişek/devirme/kavga olayları herkese yayılır.
  - Ağ testi: 36 kontrol geçti, 0 kaldı (yeni 12: eşya listesi, host devirmesi istemcide, istemci itmesi host'ta, tutulan eşya, bina yıkımı iki yönlü, fişek olayı, bot kaosu).

## Aktif iş: A7-G görsel yeniden doğuş + yıkım çekirdeği (MODERATÖR EMRİ #2, 2026-12-03)
Kapsam: ISTEKLER G1–G14. Ortam: ağ kuralına Poly Haven, ambientCG, Quaternius, OpenGameArt eklendi; lavapipe (Vulkan yazılım) kuruldu → Mobile renderer görüntüsü ve LightmapGI pişirme konteynerde.
- [x] Varlık keşfi + indirme (HDRI, PBR dokular, modeller, karakter, CC0 sesler) + CREDITS.md
- [x] Meydan modülü (game/modules/meydan): elle kurulmuş 120×120 m, PBR, ışık (LightmapGI uygun değil, aşağıda)
- [x] Yıkım çekirdeği: önceden parçalanmış bina/tezgâh/araç, parçacık, ses; ilk dokunuşta yıkım
- [x] HUD ≤3 öğe + MENÜ
- [x] Mobile renderer + OpenGL yedeği
- [x] GÖRSEL KAPI: 4 görüntü → DUR (docs/test/meydan/, "görsel onay" bekleniyor)

### OYNANIŞ DENGESİ (2026-12-23, denge botu)
- `tests/denge_bot.gd`: tank yerinde durur, ilk atış oyuncudaki gibi belediyeye, sonra günün hedefine ve en yakın binaya zemin katını tarayarak ateş eder. test.sh içinde.
- Bulgu 1: cepheyi tarayan biri iki mekânda da 14 binanın hepsini ~21 sn'de yıkıyor; 150 sn'lik turun ~125 sn'si boş kalıyordu. Çözüm: bütün binalar çökünce "MEYDAN DÜMDÜZ" manşeti, kalan her saniye için ₺40.000 ödül, 3 sn sonra tur biter.
- Bulgu 2: aynı deliğe ateş eden mermi binanın içinden geçip arkada boşa patlıyordu (270 atışta bina çökmedi). Artık içeri giren mermi binanın içinde, iki kat geniş etkiyle patlıyor; bina 3 atışta çöküyor.
- Bulgu 3: SU KULESİ ayaklarına nişan alınırsa mermiler ayakların arasından geçiyordu. Artık ayakların arasında patlıyor; alçak nişanla da ilk atışta devriliyor.
- Sürüş: `tests/surus_bot.gd` tankı joystick'le 11 noktaya sürer (köşeler, kenarlar, merkez). İki mekânda, sağlam ve bütün binalar çökmüş hâlde takılan nokta yok; en uzun yol 9,9 sn. test.sh içinde (meydan, enkaz).
- Dokunmatik: menü ya da tur sonu kartı açılınca joystick ve ateş parmakları unutuluyor. Önceden joystick basılıyken uygulama arka plana giderse, dönüşte tank kendi kendine sürebiliyordu. `kontrol_tur.gd` bunu da doğruluyor.
- Ekran oranları: tablet (Tab S10+ oranı) ve 16:9 telefonda menünün alt düğmeleri (FPS satırı, KAPAT) ekran dışında kalıyordu; arayüz ölçeği artık yüksekliği de hesaba katıyor (tasarım yüksekliği ≥ 830). Tur sonu kartında uzun satırlar sığmazsa yazı küçülüyor. Görüntü: `/mnt/project-files/meydan-ekran/`.
- Yayalar kaçarken binaların içine giriyordu (sınır ±40 idi, binalar ±34'te başlıyor); sınır ±32. "Ölçümü kopyala" metni artık mekânı, günün hedefinin ve DÜMDÜZ'ün kaçıncı saniyede olduğunu da yazıyor (K1 ve tur süresi kararı için).
- Simge: uyarlanabilir Android simgesi (ön katman çizim, arka katman gazete kâğıdı ve kırmızı bant). Yuvarlak ve yuvarlatılmış kare maskelerde kesilmiyor; Samsung ana ekranında beyaz çerçeve içinde küçük kalmaz. Kaynaklar `assets/meydan/simge_*.svg`, PNG'ler `tests/simge_uret.gd` ile üretilir.
- Güvenli alan: üst şerit (hasar, süre, menü) ve alttaki joystick/ATEŞ telefonun güvenli alanına göre kayar (ön kamera deliği, hareket çubuğu). Tam ekran modunda Android içeriği zaten çentiğin altından başlattığı için S25+'ta fark çoğunlukla sıfırdır; kenardan kenara çizim açılırsa hazır.
- Yayalar tanka yol veriyor: tank 7 m'ye yaklaşınca gidişine dik yöne kaçıyorlar. Sürüş botunda tankla iç içe geçen yaya karesi 128 → 0; sürüş kontrolü bunu da denetliyor (≥10 kare başarısız). Sınıra dayanan yaya artık geri dönüp tankın üstüne koşmuyor, sınır boyunca kayıyor (çarşıda 21 → 0).
- Kamera: köşe dönüşlerinde yumuşatma sırasında kamera duvarın arkasına kalıp tankı birkaç kare gizliyordu (20–33 kare). Artık kamera konumu her karede tanktan ışınla denetleniyor ve gerekirse beklemeden öne alınıyor: 0–1 kare. Sürüş kontrolü ≥10 kareyi başarısız sayıyor.
- Takılmalar (işlemci, başsız ölçüm): kare ortalaması 3–4 ms, ama en uzun kare 147 ms'ti. Üç neden bulundu ve giderildi: (1) ilk araba ya da heykel patlarken kırık modeli o an hazırlanıyordu (~140 ms), artık açılışta hazırlanıyor; (2) geniş patlamada tek karede 250+ fizik parçası kuruluyordu, artık en yakın 8 panel parçalanıyor, kalanlar tek blok düşüyor; (3) çöküşte 60 blok tek karede kuruluyordu, artık karede 12. Sonuç: en uzun kare 35 ms (meydan) / 30 ms (çarşı), p99 15–20 ms.
- Sürüş botu ağaca takılınca 1 sn yana sapıyor (oyuncu gibi); 6 sn ilerleyemezse takıldı sayılıyor.
- Çöküş sürerken YENİDEN KUR ya da MEKÂN: önceden ~270 "silinmiş nesne" hatası basılıyordu (zamanlayıcı ve ara geçiş geri çağrıları silinmiş blokları yakalıyordu). Artık geri çağrılar nesneyi kimlikle buluyor ya da nesneyle birlikte bitiyor: 0 hata. `tests/kontrol_yeniden.gd` test.sh içinde.
- Kod incelemesi (1.5.0 sonrası değişiklikler, bağımsız gözden geçirme) bulguları giderildi: güvenli alan fiziksel pikselden görüntü birimine çevriliyor (önceden S25+'ta alt boşluk hiç uygulanmıyordu); sınırın ötesindeki paneller sonradan da parçalanmıyor (8 sınırı delinmiyordu, çöküşün parçalanma payını yiyordu); YENİDEN KUR zorlanan mekânı ve geçersiz kaydı dikkate alıyor; çöküşte paneller blokları kurulduğu karede gizleniyor (üst sıralar birkaç kare boş görünüyordu); blok kuyruğu binanın kendi karesinde işleniyor (bekleme yok); kamera yalnız bina arkasında kalınca öne alınıyor (direk/ağaçta sıçramıyor); oyun düğmeleri yatay ekranda küçülmüyor, menü ve kart ayrı ölçekte; çarşıda kart "ÇARŞI DÜMDÜZ", ipucu "BEDESTEN yıkılsın" diyor. Not: menü açıkken yalnız tur süresi durur, süren çöküş tamamlanır.
- V2–V5 kod incelemesi: yatay ekranda kart düğmesinin ve menünün ekran dışında kalması ile YENİDEN KUR'un hedef durumunu sıfırlamaması önceden düzelmişti. Yeni düzeltmeler: SES KAPALI/YARIM modül kapanınca ana ses yoluna kalıcı uygulanıyordu (artık geri açılıyor); İLERLEMEYİ SIFIRLA onayı menü başka yoldan kapanınca kurulu kalıyordu (tek dokunuşla silinebiliyordu); Android 7–9'da ısı durumu çağrısı ölçüm metnini boşaltıyordu; OpenGL yedeğinde GPU süresi 0 geldiği için dinamik çözünürlük hep düşüyor, hiç yükselmiyordu; adsız arka bina son çöken olursa kart başlığı " ÇÖKTÜ" yazıyordu; yavaş telefonda açılış süzülüşü atlanabiliyordu. Bırakılan: saat değiştirildiği için iptal edilen günlük tur Meydan kartında ayrıca belirtilmiyor (oyunda günlük mod öne çıkmıyor).
- Tank/yaya/varlık kod incelemesi: tank binaya çarpınca kırılan paneller puan vermiyordu (artık veriyor); duvara sürtünürken her karede panel kırılıyordu (bina başına 0,3 sn ara); harita kenarında duran tank hızını taşıyordu; arkadaki eşyalar uzaklaşırken itilip puan veriyordu; itme bekleme listesi dolunca hepsi siliniyordu; dibe/arkaya nişan alınca mermi tankın üstüne gidebiliyordu; patlamada yere düşen yaya sınırı aşabiliyordu; kodla yapılan kutularda (balkon, korniş, çerçeve, kule) normaller yumuşatılıp gölge lekeli çıkıyordu; malzeme önbelleği keskinlik değerini ayırt etmiyordu.
- Görsel çeşitlilik 1: pencere ritmi binadan binaya değişiyor (bir pencere bir duvar / her sütun / iki pencere bir duvar; dükkân sıklığı da ritme göre). Bazı binalarda ön cephenin ortasında 2. kattan yukarı cumba (çıkma) var; belediye ve bedesten hariç (pankartı ve saati kapatmasın). Çizim yükü çöküş sonrası MEYDAN 815 / 581, ÇARŞI 786 / 725 (hedef ≤903 / ≤840). Görüntü: `/mnt/project-files/meydan-ekran/cephe-once-sonra.jpg`.
- Dayanıklılık: ana sahnede 10 tur arka arkaya oynatıldı; nesne sayısı ~13 bin, RAM 272–274 MB, kaynak sayısı sabit 555. Sızıntı yok.
- Not: turun ne kadar kolay olduğu gerçek oyuncuda ölçülmeli (K1). Bot tankı hiç sürmüyor; oyuncu sürerken daha yavaş yıkar.

### PERFORMANS VE BOYUT (2026-12-23, cihazsız)
- Çizim yükü: 0,9 m'den küçük eşyalar (meyve, kasa, saksı) gölge çizmez; çarşıda tezgâhlar tek kat kasa ve yarı meyve. Çöküş sonrası ölçüm (`tests/olc_cizim.gd`, Mobile): MEYDAN 870 çizim / 631 gölge, ÇARŞI 832 / 731 (hedef ≤903 / ≤840; önce gölge 818 / 1370).
- Boyut: küçük eşya dokuları 512 piksele indirildi (ekranda 60–150 piksel yer kaplıyorlar), başka modüllerin 3B varlıkları ve kullanılmayan iki model Meydan paketine girmiyor. Oyun paketi 155 MB → 93 MB. Paket denetimi aynı filtreyle dünyayı kuruyor.
- `tests/olc_cizim.gd -- ÇARŞI` ile mekân seçilerek ölçülebilir.
- Duraklatma: menü açıkken tur süresi akmıyor (önceden boya/ses değiştirirken saniye gidiyordu). Uygulama arka plana gidince ya da bildirim perdesi inince menü kendiliğinden açılıyor. `kontrol_tur.gd` her turda bunu doğruluyor.
- OpenGL yedeği (Vulkan'ı olmayan eski telefonlar): çarşı kontrolü gl_compatibility ile hatasız geçti, görüntü Mobile ile aynı düzende.
- Bellek (masaüstü ölçümü, 540×1170): açılışta RAM 132 MB, görüntü belleği 283 MB; bütün binalar çöktükten sonra 151 / 274 MB. Sızıntı yok, S25+ için sorun değil.
- Açılış: dünya kurulumunun yarısı parça çarpışma şekillerinin "basitleştirilmesine" gidiyordu (1,4 sn) ve basitleştirme nokta sayısını artırıyordu (ort. 15 → 28). Basitleştirme kaldırıldı: ilk kare bu makinede 3,9 sn → 2,4 sn.

### V3b İKİNCİ MEKÂN: ÇARŞI (2026-12-23)
- Ekrem: "her şey duracak muhtemelen, her şeyi devam ettir". Yayın kararı beklenirken V3b'ye geçildi.
- MENÜ → MEKÂN: MEYDAN / ÇARŞI (kayıtlı; değişince dünya yeniden kurulur). ÇARŞI: akşamüstü güneşi (alçak, sıcak), arnavut kaldırımı, tuğla/taş dükkânlar (KUYUMCU, HAN, BEDESTEN, SARRAF, ÇAYCI, BAKKAL, KASAP, MANAV, BAKIRCI, DOKUMACI, BERBER, SEMERCİ), heykel yerine devrilen SAAT KULESİ, 10 tezgâh. İlk atış BEDESTEN'i yıkar. Çarşının kendi günün hedefi listesi ve manşetleri var.
- Düzeltme: MENÜ → YENİDEN KUR artık günün hedefi durumunu ve çöken listesini sıfırlıyor (V2'de kalıyordu).
- Kontrol: `tests/kontrol_carsi.gd` (14 bina, BEDESTEN çöker, saat kulesi devrilir, tank zeminde); test.sh içinde. 756 doğrulama + 5 kontrol geçti. Görüntü: `/mnt/project-files/meydan-carsi/`.

### V6 YAYIN HAZIRLIĞI (2026-12-22, anahtarsız kısım)
- `docs/SURUM-NOTLARI-MEYDAN.md` (1.4.0 sürüm adayı), `docs/GIZLILIK-MEYDAN.md` (veri toplanmaz, internet izni yok), `docs/magaza/` (4 telefon görüntüsü 1080×2340, tanıtım görseli 1024×500; 1.6.0-rc6'da Yıkım İhalesi'nden yeniden çekildi). Yazı tipi OFL metinleri depoda mevcut.
- Bekleyen (Ekrem'in onayı): kalıcı sürüm anahtarı ya da test anahtarıyla yayın kararı, `v1.4.0` etiketi ve GitHub sürümü, main'e birleştirme.

### V5 CİLA, SES, İLK 30 SANİYE (2026-12-22)
- Açılış: kamera meydanın üstünden tankın arkasına ~1,5 sn'de süzülür; oyuncu hemen oynayabilir.
- İlk atış ipucu: 9 sn içinde ateş edilmediyse manşet ("Sağ alttaki ATEŞ'e dokun"). Tur kontrolü artık her turda ilk atıştan sonra en az bir binanın çöktüğünü de doğrular (kabul: ilk 30 sn'de ilk bina).
- Ses: MENÜ'de SES AÇIK / YARIM / KAPALI (ana ses yolu), ses düzeyi −30…+3 dB arasında sınırlı (uzak sesler kaybolmaz, yakın patlama kulak tırmalamaz).
- Titreşim (Android): atışta kısa, bina çöküşünde ve su kulesi düşüşünde uzun; MENÜ'den kapatılır. Dışa aktarmada titreşim izni açıldı (internet izni yine yok).
- Telefonda doğrulanmadı: ses dengesi ve titreşim hissi.

### V4 SADE KALICI İLERLEME (2026-12-22)
- `meydan_ilerleme.gd`: toplam hasar, tur sayısı, toplam çöküş (Save ayarları; kayıt dosyası yedekli yazılır). Toplam hasarla tank boyaları açılır: HAKİ (başta), ÇÖL ₺10 milyon, GECE ₺25 milyon, KIŞ ₺50 milyon, BELEDİYE KIRMIZISI ₺100 milyon. Bir tur ₺3–6 milyon getirdiği için ilk yeni boya 2–3 turda gelir.
- Tur sonu kartı: yeni boya açıldıysa "YENİ TANK BOYASI", yoksa toplam ve sıradaki boyaya kalan. MENÜ: TANK BOYASI (açık boyalar arasında döner), İLERLEMEYİ SIFIRLA (iki dokunuşla onay).
- Bozuk değerler (eksi) sıfır sayılır. 660 doğrulama + tank + tur + yapı kontrolü geçti.

### V3 YIKIM ÇEŞİTLİLİĞİ (2026-12-22)
- Kapsam kararı: ikinci mekân yerine aynı meydanda binadan farklı yıkılan iki yapı (daha az risk, aynı test altyapısı). İkinci mekân (çarşı) V3b olarak sonraya kaldı.
- `meydan_yapi.gd`: SU KULESİ (güneydoğu köşesi; vuruşun ters yönüne devrilir, yere çarpınca su sıçrar ve çarptığı yerdeki eşyalar savrulur, +₺400.000) ve ÜST GEÇİT (batı yolu üstünde; tabliye kopar, ayaklar devrilir, tank altından geçebilir, +₺300.000). Tank değince de yıkılır. Her ikisi günün hedefi olabilir (12 aday).
- Kontrol: `tests/kontrol_yapi.gd` (kule 93° devrildi, geçidin en yüksek parçası 0,8 m); `scripts/test.sh` çalıştırır. 647 doğrulama + tank + tur + yapı kontrolü geçti. Görüntüler: `/mnt/project-files/meydan-v3/`.

### V2 "BİR TUR DAHA" DÖNGÜSÜ (2026-12-22)
- Ekrem: "olabildiğince iş yapsınlar", "beni beklemeden geliştirmeye devam etsinler". M1.2 (telefon bulguları) ve K1 kararı test sonucuna kaldı; V2'ye geçildi.
- Tur sonu: genel prototip ekranı yerine Meydan'ın gazete kartı (son baskı manşeti, hasar, rekor şeridi ya da rekora kalan, özet, günün hedefi). Tek büyük düğme BİR TUR DAHA: tur sonundan yeni tura 1 dokunuş. Kart açıldıktan sonraki 0,6 sn'deki dokunuşlar sayılmaz (kazara kapanmasın); kart açıkken ateş ve joystick kapalı.
- Günün hedefi: günlük tohumla 10 adaydan biri (ilk atışın zaten yıktığı belediye, otel, banka hariç); yıkılınca +₺750.000 ve manşet. Tur başında 4. saniyede manşetle duyurulur.
- Kontrol: `tests/kontrol_tur.gd` ana sahnede 3 turu arka arkaya oynatır (kart açılıyor mu, yeni tur sıfırdan mı başlıyor); `scripts/test.sh` çalıştırır. 625 doğrulama + tank + tur kontrolü geçti.

### M1.1 BEKLEME DÖNEMİ (2026-12-22)
- Yol haritası: `docs/YOL-HARITASI-MEYDAN.md` (M1.0 cihaz kapısı → V6 yayın hazırlığı; hedef, çıktı, kabul, tahmini süre).
- Ölçüm kaydı (`meydan_olcum.gd`): kare süresi p50/p95/p99, %1 en düşük FPS, düşük grafiğe geçiş, pil ve ısı (Android API, masaüstünde "-"). MENÜ → ÖLÇÜMÜ KOPYALA panoya kısa metin koyar. Pil/ısı okuması gerçek telefonda doğrulanmadı.
- Dinamik çözünürlük: 1 sn ortalama GPU süresi > 13 ms ya da kare > 18 ms → %10 düşür; GPU < 9 ms → %10 artır; aralık %60 … ekranın gerçek çözünürlüğü (en çok %150; düşük grafikte %100). GPU süresi ölçülemezse dokunmaz.
- Görünüm: ağaç taçları kodla çizilmiş yaprak kartlarıyla (alfa kesme, 3 MultiMesh: gövde+dal, iç taç, kartlar); uzak bloklara vitrin, tente, kat silmesi ve malzeme başına tek ağ; tank boyası soluk haki. Önce/sonra: `/mnt/project-files/meydan-m11/`.
- Çizim (Mobile, yazılım çizici): açılış 448 + 645 gölge; çöküşte 1001 + 1070; çöküş sonrası 863 + 818 (kabul ≤ 903 / ≤ 840 ✓).
- Sürüm: `v*` etiketi kalıcı anahtar sırları yoksa reddedilir (`docs/SURUM-ANAHTARI.md`). Test derlemeleri 1.0.1, sabit test anahtarı, 1.0.0'ın üstüne kurulur.
- Bu oturumda Poly Haven API'sine ağ izni yoktu; görünüm iyileştirmeleri kodla ve depodaki CC0 dokularla yapıldı.

### SÜRÜM HAZIRLIĞI VE MOBİL İNCELEME (2026-12-19)
- Ayarlar: hedef SDK 36 / en düşük 24 doğru. FPS kilidi yoktu (S25+ 120 Hz): `application/run/max_fps=60`. Meydan APK'sında internet ve ağ izinleri kapalı (yalnız bildirim izni kalıyor). Meydan simgesi (`assets/meydan/simge.svg`), sürüm 1.0.0, sürüm kodu = derleme numarası.
- Joystick: kamera tankı izledikçe joystick'in "sağ" yönü de dönüyordu; yana basılı tutunca tank 4 m yarıçaplı sonsuz daire çiziyordu. Artık basılıyken yön çerçevesi ve kamera yönü sabit, bırakınca kamera tankın arkasına geçer. `kontrol_tank.gd` yana sürüşte dönüşü ölçer (eski kod 2 sn'de 1,88 rad).
- GPU (masaüstü yazılım çizici, Mobile yöntemi, `tests/olc_cizim.gd`): açılış 470 çizim + 691 gölge çizimi, ~690 bin üçgen; çöküşte 1022 + 1272; çöküş sonrası 903 + 1071. Parçacıklar CPU'da ve az; tek özel gölgelendirici gökyüzü. Asıl yük gölge geçişi: 0,9 m'den küçük enkaz gölge çizmez → çöküş sonrası gölge çizimi 840.
- Seyrek betik hatası ("silinmiş nesne çevrimi"): silinmiş eşya/parça `as` ile çevrilip sonra denetleniyordu; önce geçerlilik denetimi.
- Test APK'ları her derlemede yeni rastgele anahtarla imzalanıyordu (üstüne kurulamıyordu). Artık sabit test anahtarı (`scripts/imza/`, herkese açık, yalnız test). Kalıcı sürüm anahtarı depo sırlarında olursa sürüm derlemesi yapılır; bu sunucu sırları yazamıyor.
- Cihaz testi kontrol listesi: `docs/test/CIHAZ-TESTI.md`.

### TELEFON TESTİ 1 (2026-12-15): TANK UÇUYOR / BATIYOR
- Kullanıcı S25+'ta: "berbat durumda, sadece tank var, tank harita dışına uçuyor, bazen yerin dibine giriyor".
- Kök neden (burada yeniden üretildi, `tests/kontrol_tank.gd`): tank (CharacterBody3D, kutu) enkaz ve eşya katmanına çarpıyordu. Yıkılan binanın enkazına girince parçaların eğik yüzlerine tırmanıp yukarı hız kazanıyor, bir ölçümde 211 m'ye fırladı; enkaz tankı görmediği için üstüne düşen parçalar onu zemin kutusunun altına itebiliyordu. Tank dünyanın dışına çıkınca kamera da çıktığı için ekranda yalnız tank kalıyordu.
- Dışa aktarılan paket masaüstünde açıldı: dünya eksiksiz (29 sabit gövde, 189 eşya, 14 bina); sorun içerik değil fizikti.
- Düzeltme: tank yalnız dünyaya (zemin, bina duvarı, ağaç) çarpar, yüzer kipte düzlemde gider; y her karede 0'a, x/z ±42 m'ye kıstırılır (köşe boşluklarından kaçamaz). Eşya ve enkaz tankı görür ve onunla itilir; donmuş eşyalar şekil sorgusuyla çözülür, itilir, puanlanır.
- Testler: `test_meydan` iki yeni test (538 doğrulama). `scripts/test.sh` gerçek fizik kontrolünü de çalıştırır (60 sn, 3 çöküş, 600 parça, tank y 0,000). `build-apk.sh` APK'dan sonra aynı ayarlarla paket çıkarıp ana sahneyle açar: dünya kurulmuş mu, 25 sn sürüşte tank zeminde mi; değilse derleme başarısız.
- Gerçek telefonda doğrulanamadı; yeni APK ile kullanıcı testi bekleniyor.

### GÖRSEL ONAY VE TESLİM (2026-12-14)
- Kullanıcı dördüncü turun görüntülerine "görsel onay" verdi.
- Bu konteyner Android araçlarının indirildiği siteye erişemiyor; APK burada derlenemez. Kullanıcı GitHub'da derlemeyi ve Android SDK lisansının orada kabul edilmesini onayladı.
- `.github/workflows/apk.yml`: Java 21, Android SDK (lisans kabulü, platform 36, build-tools 35), Godot 4.7.2 + şablonlar, hata ayıklama anahtarı, `ARM64_ONLY=1 scripts/build-apk.sh`, çıktı `prototip-meydan-apk` eki. `game/**` değişince ve elle (workflow_dispatch, yalnız varsayılan dalda) çalışır.
- İlk çalışma (49389856157) başlamadı: hesabın Actions harcama sınırı (gizli depo, ücretsiz süre bitmiş). Kullanıcı "süre yenilenince derle" dedi. Yeniden çalıştırma: `gh api -X POST repos/iwillcodesomething/oyun/actions/runs/49389856157/rerun`.
- 2 soruluk form: docs/test/MEYDAN-TEST.md. main'e birleştirme kullanıcının onayını bekliyor.
- 2026-12-15: Kullanıcı depoyu geçici olarak açık yaptı (önce tüm geçmiş tarandı: anahtar, parola, kişisel bilgi yok). Çalışma 49389856157 yeniden başlatıldı ve başarılı oldu; APK `prototip-meydan-apk` eki olarak 2027-01-14'e kadar indirilebilir. Sırada: S25+ testi ve iki sorunun yanıtı. DUR.

### GÖRSEL GERİ BİLDİRİM 4 (2026-12-14, kullanıcı: altı alanın hepsi yine)
- Kamera: yüksek takip açısı (19 m geri, 10 m yukarı, FOV 70). Tank ekranın altında küçük, meydan ve binalar ekranın çoğunda. Arkada duvar varsa kamera duvarın önünde durur (ışın denetimi). Tank başlangıcı z=13.
- Yıkım: toz sayısı, boyutu, ömrü ve yoğunluğu azaltıldı; çöküş ve enkaz yığını görünür kalıyor. Havada parçalanacak blok bütçe yüzünden önceden silinince `_blok_parcala` hata veriyordu (tipli parametre); düzeltildi, parçalanma artık her blokta çalışıyor.
- Işık: güneş 3.2, ortam 0.55, sis 0.0013, kontrast 1.1, doygunluk 1.08, ufuk pusu daha mavi.
- Binalar: arka sokak bloklarına çatı korkuluğu, su deposu/asansör kulesi, anten; üç cephe türü (eski apartman, dar üçlü pencere, şerit pencereli büro), perdeli/açık renk camlar.
- Meydan: büyük taş plak zemin, arnavut kaldırımı şerit ızgarası (tek doku tekrarı yok); 12 çınar ağacı (gövde çarpışmalı, gürültü dokulu taç).
- Kalan sınırlar: ağaç taçları biraz çizgi film gibi, arka bloklar sade, tank köşeli; indirilmiş varlık olmadığı için gerçekçilik tavanı aynı.
- Görüntüler: docs/test/meydan/ (puan 4.184.000, 3 çöküş, 394 parça). Testler 531/0. "görsel onay" yeniden bekleniyor.

### GÖRSEL GERİ BİLDİRİM 3 (2026-12-14, kullanıcı: altı alanın hepsi → tarz seçimi "Daha gerçekçi")

- **Işık/gök:** gün batımı bırakıldı. Gök `meydan_gok.gdshader`: ışık ve yansımalar Palermo HDRI'sinden (cubemap geçişi), görünen arka planda HDRI ufkundaki dev binalar yerine puslu mavi şehir ufku. Güneş HDRI güneşiyle aynı yönde (-37°, yaw -26,6), nötr beyaza yakın. ACES, doygunluk/kontrast doğal (1,0/1,04), mavi-gri şehir pusu.
- **Arka sokaklar:** `_siluet()`: meydanın dört yanında iki katman yıkılmayan blok (18–50 m), prosedürel pencere dokusu (6×3 m karo), gölge düşürmez.
- **Cepheler:** renk paleti krem, kirli beyaz, açık gri beton, soluk sarı, somon, toprak; pencereler gerçek cam gibi (koyu, düşük pürüzlülük, gök yansıması; %22 perde, %12 stor). Taş zemin dokusu gerçek ölçeğe (0,35 → 0,6).
- **Yıkım:** ön cephe bloklarının bir kısmı (bina başına en çok 14) düşerken 0,1–0,32 s sonra önceden kırılmış panel parçalarına ayrılır (`_blok_parcala`); düşen parçalar kirli/koyu sıva (`kirli_mat`). Toz gri-kahve beton rengi, daha az yoğun; toz dalgası 3,4 s.
- **Kamera:** tank oyunlarındaki gibi tam arkadan (16 m geri, 5,6 m yukarı, FOV 62); tank alt ortada.
- **Tank:** boya zeytin yeşili (green_metal_rust tonu).
- **Arayüz:** kutusuz gölgeli skor (sol üst), küçük süre hapı ve menü (sağ üst), ince joystick, yarı saydam koyu daire + beyaz halka ATEŞ (dolumda soluk), küçük "DOKUN".
- **İnsanlar:** gündelik kıyafet tonları + ten rengi (manken görünümü azaldı).
- **Görüntüler:** docs/test/meydan/ (r3 çekimi; puan 4.184.000, 3 çöküş, 350 parça). Forward+ ile çekildi (lavapipe Mobile güneş kusuru).
- **Testler:** 531 geçti, 0 başarısız.
- **Bilinen sınırlar:** parçalanmayan bloklar havada hâlâ levha gibi okunabiliyor; arka sokak blokları yakından sade; tank modeli prosedürel ve köşeli. İndirilebilir doku/model olmadığı için gerçekçilik buradan sınırlı.

### GÖRSEL GERİ BİLDİRİM 2 (2026-12-13, kullanıcı: "Değişiklik istiyorum" → binalar hâlâ yapay, yıkım küçük, kamera, ışık/renk, tank ve arayüz)

- **Binalar:** kat sayıları çeşitlendi (3–8 kat); ahşap panjurlar (bina başına renk), klima dış üniteleri, köşe taşları; binaların yarısında teras çatı (korkuluk, güneş enerjili su ısıtıcıları), kiremit çatılarda baca; tüm çatılarda çanak anten ve TV anteni; Belediye'ye saat kulesi (ışıklı kadranlar). Her binada 3 kir decali (prosedürel 128×256 doku: dip kiri, saçak isi, yağmur izleri).
- **Yıkım:** Belediye çöker, aynı sıradaki komşuları 0,85 s + k·0,6 s aralıkla zincirleme çöker (`_komsu_yik`). Bloklar kaydırmalı gruplanıyor (kare levha yerine düzensiz parçalar), yukarıdan aşağı "pancake" düşüş, çatı erken düşer. Yere yayılan yönlü toz dalgası, enkaz yığını 4,6 m tepe + 36 inşaat demiri. PARCA_TOPLAM 600.
- **Kamera:** tankın arkasından çapraz alçak açı (geri 15 m, sağa 4 m, 4 m yukarı, FOV 58); binalar ekranı dolduruyor. geri 18 m kamerayı güney sıranın içine soktuğu için 15 m'de kaldı.
- **Işık:** HDRI bırakıldı; ProceduralSky ile gün batımı (turuncu ufuk, mor-mavi tepe), alçak güneş (-11°, sıcak turuncu), uzun gölgeler, sıcak sis, hafif glow.
- **Tank:** `meydan_tank_model.gd` (class MeydanTankModel) tamamen prosedürel modern tank: paletler (MultiMesh zincir), 6 yol tekerleği/taraf, avara, zincir dişlisi, çamurluk, etek, kule kaması, termal kılıflı namlu, komutan kubbesi, makineli tüfek, sis havanları. Eski frac/tank.glb artık kullanılmıyor.
- **Arayüz:** üst bar tek yuvarlatılmış yarı saydam kutu (HASAR ₺ + sayaç + süre + menü); ince halka joystick; kırmızı daire nişangâhlı ATEŞ düğmesi, ilk atıştan önce "DOKUN!". Kalıcı öğe sayısı 3.
- **Görüntüler:** docs/test/meydan/ (k14 çekimi; puan 4.184.000, 3 çöküş). Not: lavapipe yazılım Vulkan'ı Mobile renderer'da güneşi düşürdüğü için kapı görüntüleri Forward+ ile çekildi; telefonda Mobile renderer kullanılacak.
- **Testler:** 531 geçti, 0 başarısız.
- **Bilinen zayıflık:** düşen dilimler havadayken yer yer düz levha gibi okunabiliyor; toz çoğunu örtüyor.

### GÖRSEL GERİ BİLDİRİM (2026-12-13, kullanıcı: "Değişiklik istiyorum" → binalar daha gerçekçi, yıkım daha büyük, kamera açısı ve ışık/renk değişsin)
- **Binalar:** katta tek pencere sırası (12 katlı kule görüntüsü gitti), kat bantları, taş kaide, ön cephede rastgele balkonlar (paslı korkuluk), dükkân kepenklerinde renkli tenteler, camlarda perde/karanlık oda tonları. Yıkılan panelin süsleri de gizlenir.
- **Yıkım:** ilk atış yarıçapı 6 → 7,5 m. Belediye çökünce 1,2 sn sonra yerden enkaz yığını yükselir (3,4 m tepe, öne taşan). Çöken binanın iki yanındaki OTEL ve BANKA'nın bitişik köşeleri `kose_cok` ile 2×2 bloklar halinde çöker (parçalara bölünmez, parça bütçesini doldurmaz). İlk atış puanı 2.144.000 → 4.394.000.
- **Parça bütçesi:** uyanık parça sınırı aşılınca havadaki parça artık dondurulmaz (havada asılı kalıyordu), silinir; yerdeki dondurulur.
- **Kamera:** tankın arkasından alçak açı (10,5 m geri, 4,6 m yukarı, FOV 72).
- **Işık/renk:** sıcak öğleden sonra güneşi (2,5 enerji, 1.0/0.89/0.74), yumuşak sıcak sis, kontrast 1,16, doygunluk 1,18, pozlama 0,86.
- Testler: 531 geçti, 0 başarısız. Yeni kapı görüntüleri docs/test/meydan/ (0-yan-yana.jpg dahil). Aynı lavapipe notu geçerli: görüntüler Forward+ ile çekildi, telefonda Mobile renderer kullanılır.
- Durum: **görsel kapıda yeniden DURDU, "görsel onay" bekleniyor.**

### DEVAM (2026-12-11, kullanıcı: "oyun reposunu incele ve neredeyse tüm hedefleri tamamlayana kadar durma")
Dal: `claude/oyun-roadmap` (taslak PR; ana dala birleştirme kullanıcı onayıyla).
- `meydan_module.gd` (RoundModule, 150 sn tur): SubViewport dünya; PanoramaSky palermo HDRI, ACES, softlight glow, hafif sis; PSSM gölgeli güneş HDRI güneşine hizalı (yükseklik 37°, sapma -26,6°); asfalt yol, kaldırım, taş meydan, bordür, rögar; 4 sıra × 14 bina (BELEDİYE, OTEL, BANKA, PASAJ, KIRAATHANE, ECZANE, PALAS, POSTANE, HAL, OTOPARK, TERZİ, MUHTARLIK); kurucu başkan heykeli; 6 pazar tezgâhı; 9 araba; sokak eşyası; 15 NPC; tank.
- İlk atış: mermi yalnız binalara çarpar, büyük patlama (6 m) + BELEDİYE `cok()`; 2×2 panellik bloklar alttan yukarı sırayla düşer (parça bütçesine takılmaz), döşeme/çatı/korniş/tabelalar düşer, 3 toz bulutu, manşet. Ölçüm: ilk atışta ₺1.874.000 hasar, 1 çöküş.
- Cephe: pencere çerçevesi + denizlik (tek MultiMesh), opak cam (örnek başına ton: perde/gölge), tabela panosu saçak önünde.
- Doku içe aktarma: mipmap açık, `_nor_` dosyaları normal map; `.import` dosyaları depoda (.gitignore istisnası).
- main.gd: "meydan" modülü; meydan seçiliyse menüsüz doğrudan tur. project.godot: `module="meydan"`, renderer mobile + `fallback_to_opengl3=true`.
- build-apk.sh: varsayılan APK `prototip-meydan.apk` (Mobile); Kural Dışı 3D artık `--sokak` ile.
- Testler: `tests/test_meydan.gd` (süre, özet, para biçimi, manşet biçimi) → 531 doğrulama, 0 hata.
- Görsel kapı: `tests/shot_meydan.gd -- <klasör> kapi` → 1-once, 2-an-1, 3-an-2, 4-sonra (1 ve 4 aynı açı).
- Dürüst notlar:
  - Konteynerdeki yazılım Vulkan'ı (lavapipe) Mobile renderer'da güneş ışığını tamamen düşürüyor (sis/glow/ayar/tonemap/yansıma birlikte kapatılınca geliyor; en küçük Mobile sahnede doğru). Bu sürücü kusuru; görsel kapı görüntüleri aynı sahneyle Forward+ ile alındı. Telefonda Mobile çalışır; S25+'ta ışık ve FPS gerçek cihazda doğrulanmalı.
  - LightmapGI uygulanmadı: pişmiş gölgeler yıkımdan sonra havada kalır, MultiMesh paneller pişirilemez, pişirme editör + GPU ister. Yerine gerçek zamanlı gölgeli güneş + gökyüzü ambiyansı.
  - APK araç zinciri: dl.google.com bu ortamda kapalı (Android SDK platform/build-tools inmiyor); gradle derlemesi için SDK gerekli. Onaydan sonra APK için ya ağ kuralına dl.google.com eklenmeli ya da APK SDK'lı bir makinede `ARM64_ONLY=1 scripts/build-apk.sh` ile üretilmeli.

### DURAKLATILDI (2026-12-03, kullanıcı: "şimdilik nerede kaldığını not et toparla, ben diyene kadar devam etme")
Zincir hatırlatıcı silindi; kullanıcı "devam" demeden iş sürmeyecek.

**Bitti**
- Ortam: ağ kuralına api.polyhaven.com, dl.polyhaven.org, ambientcg.com, quaternius.com, opengameart.org eklendi (kullanıcı onaylı). Konteynere lavapipe (mesa-vulkan-drivers), blender 4.0.2, python3-numpy kuruldu (yeni konteynerde yeniden kurulmalı: `apt-get install -y mesa-vulkan-drivers vulkan-tools blender python3-numpy`).
- Varlıklar `game/assets/cc0/` (CREDITS.md'de): HDRI palermo_square 2k; 12 PBR doku (1k); 20 Poly Haven modeli; Quaternius UAL1 manken (animasyonlar: Walk, Sprint, Death01, Idle, Hit_Chest…); OpenGameArt Panzer III (CC0; run-chisel tankı CC0 DEĞİL → kullanılmadı); OpenGameArt CC0 gerçek sesler (kırılma/düşme/cam/metal/ahşap/patlama/kalabalık).
- Önceden parçalanmış varlıklar (Blender Cell Fracture, betik `scripts/frac_uret.py`): panel_duvar_0..2, panel_pencere_0..1 (1,5×1,5×0,3 m, iç yüz malzemesi "ic"), araba_butun/araba_kirik (covered_car), heykel_butun/heykel_kirik (×12 ölçekli), tank.glb (Plane_000 taret, Plane_004 gövde; 2 m → oyunda ×2,9). İndirici: `scripts/polyhaven_indir.py`.
- HDRI güneşi: Blender piksel (1176, 721)/2048×1024 → yükseklik ~37°; yatay açı Godot'ta görüntüyle doğrulanacak.
- Kod (YARIM, henüz main'e bağlı değil): `game/modules/meydan/`
  - `meydan_varlik.gd`: ORM PBR malzeme (nesne uzayı triplanar), cam malzemesi, parça kütüphanesi (`parcali()` → parçalar + birleşik "butun" mesh + konveks şekiller), duman dokusu.
  - `meydan_bina.gd`: panel binası (ön+2 yan cephe, duvar/pencere/kepenk, MultiMesh, panel başına çarpışma kutusu, `vur()`, destek zinciri, %35 altı zeminde `cok()`, döşeme/çatı düşürme, nişan noktası).
  - `meydan_tank.gd`: CharacterBody3D tank (joystick sürüş, taret nişanı, ATEŞ, eşya itme, hızlı çarpmada panel kırma).
  - `meydan_insan.gd`: UAL manken NPC (yürü/kaç/yığıl, kıyafet tonu).
  - `meydan_hud.gd`: 3 kalıcı öğe (joystick, ATEŞ, skor→MENÜ), geçici manşet, MENÜ (yeniden kur, grafik, sarsıntı/flaş, FPS+renderer).

**Sıradaki (devam edince)**
1. `meydan_module.gd` (RoundModule): SubViewport dünya; WorldEnvironment (PanoramaSky palermo HDRI, ambient/reflection sky, ACES ya da AgX, hafif glow); gölgeli güneş; zemin (cobblestone), çevre yol (asphalt_02), kaldırım (rectangular_paving), bordür; 120×120 m elle yerleşim (kuzey/doğu/batı/güney bina sıraları, ortada heykel kaidesi, tezgâhlar, arabalar, lambalar, banklar, saksılar, çöp, sandık, propan tüpü); NPC 14–16; tank güneyde kuzeydeki "BELEDİYE" binasına dönük; mermi + ışın testi; `patlama()` (bina vur, eşya itkisi, araba/heykel parçalama, insanlara haber, ışık parlaması, ateş/toz/kıvılcım/cam parçacıkları, ses); parça bütçesi (aktif ≤200, uyuyan → dondur); puan; 150 sn tur. Modülün çağırdığı fonksiyonlar: parca_dok, cam_kir, serbest_birak, dosemeyi_dusur, toz_bulutu, ses, mansette, puan_ekle, carpti, mermi_at, insan_dustu, ates_bas, sure_metni, yeniden_kur, grafik_ayarla, renderer_adi, his_acik, dusuk_grafik, puan, atis_sayisi, tank.
2. İlk atış garantili gösterişli çöküş (ilk mermi büyük yarıçap + belediye binası çöker); siyaset yalnız pankart/heykel plaketi/manşet mizahı.
3. `scenes/main.gd`: "meydan" modülü + meydan ise menüsüz doğrudan tur başlat. `project.godot`: renderer mobile + `rendering_device/fallback_to_opengl3=true`, `[prototip] module="meydan"` (geri alındı; yarım modül uygulamayı bozmasın diye). build-apk.sh: meydan varyantı, mobile.
4. Doku içe aktarma: `assets/cc0/tex/**/*.jpg.import` → mipmaps açık, `*_nor_gl_*` için compress/normal_map=1.
5. LightmapGI pişirme denemesi (editör + lavapipe; başarısızsa dürüstçe bildir).
6. Görsel kapı: `tests/shot_meydan.gd` ile 1080×2340'ta 4 görüntü (aynı açıdan önce/sonra ×2 + yıkım anı ×2) → gönder → DUR. "görsel onay" gelmeden APK yok.


## YIKIM İHALESİ: KÂR-ZARAR (yeni çekirdek, 2026-12-23)
Ekrem "en az 8, tercihen 9" dedi, seçimi bana bıraktı. Araştırma (Teardown tasarım notları, Smash Hit, Poly Bridge, Angry Birds seviye tasarımı, Wordle) sonucu A'nın geliştirilmiş hâli seçildi. Dürüst tahmin: yıkım 9, tekrar 9, denge 8,5, özgünlük 8,5, arayüz 8, görsel 7, teknik 7; genel ≈ 8,7.
- Aşama 1 · Ekonomi (1.5.19): `modules/meydan/meydan_ihale.gd` (8 ihale, hesap, yıldız, kilit, makbuz kartı; saf işlevler, testli). Modülde İHALE/ŞANTİYE modu, canlı kâr, ceza (korunan bina hasar oranı × ₺4M + çökerse ₺2,5M; diğer binalar × ₺1,5M; ihale dışı yapı ₺900 bin; yaralı vatandaş ₺120 bin), hedef bitince 3 sn sonra tur sonu. `tests/kontrol_ihale.gd`: dikkatli bot 8 ihalenin hepsinde 3 yıldız (2–4 mermi, cezasız); durmadan üst katlara ateş eden bot 1 yıldız, kâr üçte birine düşüyor.
- Aşama 2 · Taşıyıcı kolon ve çöküş yönü (1.5.20): `MeydanBina.kolonlar`, `kolon_karari` (testli), `cok(sessiz, yon)`, `MeydanModule.enkaz_komsuya` (etki yarıçapı devrilenin katıyla: 2,5 + 0,7 × kat). Bot stratejileri: iyi (ortadan), usta (hedefi hedefe devir, iki yanı korunuyorsa ortadan), devir (korunana devir → ceza beklenir), savurgan. Usta bot 8 ihalenin 7'sinde 3 yıldız; iki yanı korunan 12 sütunlu binada köşe kolonu komşuyu da vurduğu için doğru çözüm ortadan indirmek. Kesilen kapsam: mermi türleri ve ayrı keşif görünümü yok (kolonlar kırmızı bantla zaten görünüyor).
- Aşama 3a · Günün İhalesi (1.5.21): `MeydanIhale.gunluk(gun)` üç kalıp (tek hedef + korunan komşu; yan yana iki hedef; iki hedef arasında korunan), eşikler tahmini en az mermiden; önü üst geçitle kapalı OTOPARK ve DOKUMACI hedef olmaz. Seri ve günün rekoru kayıtlı, sonuç panoya kopyalanır. 12 gün denendi: dikkatli ya da usta bot 11 günde en az 2 yıldız; kalan günde (iki hedef korunanın iki yanında) doğru çözüm ikisini de ortadan indirmek.
- Aşama 3b · Kurallı ihaleler (1.5.22): 9–12 (kalabalık + yaralı ×3, mermi sınırı 4, 35 sn, üç hedef + 9 mermi). Yeni mekân yerine kural: aynı iki mekânda farklı karar. Usta bot dördünde de 3 yıldız; savurgan bot mermi sınırlı ihalede hedefi bitiremiyor (0 yıldız).
- Aşama 4 · Taşeron Sezonu (1.5.25): `sezon_yeni`, `sezon_ihalesi` (günlük üreticiden, maddelerle değiştirilmiş), `madde_secenekleri` (sezon ve tura göre sabit), `sezon_sonu` (devam/batti/bitti). Kartta üç madde düğmesi. Bilinen boşluk: sezon ihalesi YENİDEN KUR ile ya da uygulama kapatılarak yeniden denenebilir.
- 1.5.23: bağımsız inceleme bulguları (domino yönü, şantiye süresi, seri, son saniye çöküşü, sıfırlama). 1.5.24: İHALE TAMAM mührü.
- Aşama 4 (isteğe bağlı) · Taşeron Sezonu.

### Denge ölçümü (2026-12-25)
`tests/kontrol_ihale.gd -- <ihale> <strateji>+` gerçekçi kip: tank ışınlanmaz, joystick hesabıyla sürülür (takılınca yana kaçar), her atıştan önce 0,75 sn nişan. Stratejiler: usta, iyi, merkez (dikine indirme), savurgan.
- Kampanya (usta+): 1–9, 11, 12 üç yıldız; 10 iki yıldız (bot düz sürüp çarşıdaki saat kulesine çarpıyor, ₺900 bin yapı cezası). Süreler 8–19 sn; ihale 11'de 15 sn (insan için 40 sn verildi).
- Savurgan+: 0–1 yıldız, kâr çoğunlukla üçte birin altında ya da eksi.
- Günün İhalesi (20 gün, usta+ ve merkez+ içinden iyisi): hepsi en az 2 yıldız, 14'ü 3 yıldız. Önceden 3 gün (PALAS hedef, ECZANE korunan) iki bot için de 1 yıldızdı; neden 8 sütunlu binanın orta kolonunun sağa kaymasıydı (kolonlar [0,4,7]).
- Düzeltmeler: simetrik kolonlar, zemin sırası %35 altına inince yönsüz (dikine) çöküş kolon kararından önce, ihale 2 ve 6 eşikleri, ihale 11 süresi.

### Dürüst yeniden puan (2026-12-26, telefonda denenmedi)
| Yön | 23 Ara | Şimdi | Dayanak |
|---|---|---|---|
| Görsel | 5,5 | 7 | cephe ritmi, cumba, üç çatı biçimi, kolon bantları, mühür; ışık ve gök aynı. Telefonda doğrulanmadı |
| Yıkım hissi | 6,5 | 8,5 | yönlü çöküş, domino, kolon çatırtısı, sarsıntı ve titreşim |
| Denge | 4 | 8 | gerçekçi bot: usta 11/12 ihalede 3 yıldız, savurgan 0–1; günlük 20/20 en az 2 yıldız |
| Tekrar oynatma | 5 | 8,5 | 12 ihale, Günün İhalesi + seri, Taşeron Sezonu |
| Arayüz | 7 | 7,5 | canlı kâr, makbuz, renkli nişan halkası, etki alanı; HUD yazıları küçük (14 px) |
| Teknik | 6 | 7,5 | 1.094 doğrulama, 14 kontrol, çizim yükü hedef altında; gerçek cihaz ölçümü yok |
| Özgünlük | 6,5 | 8,5 | ihale/hakediş hicvi, lira ekonomisi, Türk meydanı |
Genel ≈ 8. En zayıf iki yön görsel ve arayüz; ikisinin de kesin değeri telefonda görülecek.
