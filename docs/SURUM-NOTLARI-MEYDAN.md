# Meydan · sürüm notları

## 1.6.0-rc11 (sürüm adayı, 2026-12-28)
- Oyun aynı (rc9). Yayın hazırlığı: sürüm etiketinin derlemesi, kalıcı anahtarla imzalı APK'yı aynı adlı GitHub sürümüne "Meydan-1.6.0.apk" olarak kendiliğinden ekliyor; APK test anahtarıyla imzalıysa eklemiyor ve duruyor.

## 1.6.0-rc10 (sürüm adayı, 2026-12-27)
- Oyun aynı (rc9). Yalnız yayın hazırlığı: GitHub derlemesi kalıcı sürüm anahtarını ağır adımlardan önce açıp denetliyor; parola yanlışsa, Türkçe harf içeriyorsa (Java açamıyor), base64 metni bozuksa ya da takma ad "meydan" değilse hangi sırrın sorunlu olabileceğini yazıp hemen duruyor. Parola ve anahtar günlüğe yazılmıyor.
- Anahtar rehberi: parola yalnız İngilizce harf ve rakam, en az 8 karakter.

## 1.6.0-rc9 (sürüm adayı, 2026-12-27)
- Şantiye turunun rekoru artık yalnız şantiye turlarından geliyor. Önceden ihale kârı ile şantiye hasarı aynı rekor defterine yazılıyordu: kârlı bir ihaleden sonra ilk şantiye turu "YENİ REKOR" yerine "Rekora ₺… kaldı" diyordu. İhale turları kendi defterine yazılıyor; eski kayıt silinmiyor, yeni defter boş başlıyor. Tur sayısı ve ihale kartı değişmedi.

## 1.6.0-rc8 (sürüm adayı, 2026-12-27)
- Taşeron Sezonu'nda en az bir atış yapılmışken İLERLEMEYİ SIFIRLA artık sezonu gerçekten siliyor. Önceden atılan mermi kasadan düşülüp eski sezon kayda geri yazılıyordu; kasa azsa "ŞİRKET BATTI" kartı açılıyordu. Normal YENİDEN KUR'da harcama eskisi gibi kasadan düşer.
- Sezonda atış yaptıktan sonra listeden başka ihale ya da MOD: ŞANTİYE seçilip kasa eksiye düşerse batış kartının düğmesi artık gerçekte açılacak olanı yazıyor ("İHALE 2", "GÜNÜN İHALESİ", "ŞANTİYE'YE GEÇ"); önceden "YENİ SEZON" yazıp seçilen ihaleyi açıyordu. Kart açıkken mod manşeti yazılmıyor, mod düğmeye basınca değişiyor.

## 1.6.0-rc7 (sürüm adayı, 2026-12-27)
- İzinler: Meydan artık bildirim izni istemiyor; bildirim kütüphanesi ve alıcısı pakete girmiyor. Pakette yalnız titreşim izni var. (Meydan hiç bildirim göndermiyordu; izin gereksizdi.)
- Gizlilik notu gerçeğe göre yazıldı: bildirim yok, saklanan bilgiler (ihale yıldızları, sezon, Günün İhalesi kaydı dahil) tam liste, İLERLEMEYİ SIFIRLA'nın neyi sildiği, yayaların yere yığılması.
- İLERLEMEYİ SIFIRLA artık Günün İhalesi kaydını ve seriyi de siliyor.
- Derleme denetimi: Meydan paketi imzasızsa, titreşim dışında izin ya da bildirim alıcısı taşıyorsa, sürüm derlemesi hata ayıklanabilirse derleme durur. Sürüm (release) yolu herkese açık test anahtarıyla prova edildi.

## 1.6.0-rc6 (sürüm adayı, 2026-12-27)
- Yayalar artık giyinik insan gibi: ten renkli yüz ve eller, kısa ya da uzun saç ya da şapka, ayrı üst ve alt giysi, ayakkabı; on farklı kişi tipi. Önceden tek renk manken gibiydiler. Mankenin kendisi (Quaternius, CC0) ve yürüme, kaçma, yere yığılma ve ceza davranışı aynı; renkler kodla, kemiğe göre veriliyor.
- Çizim çağrısı ve üçgen sayısı değişmedi (açılışta Meydan 494 çizim / 759.169 üçgen, Çarşı 446 / 709.065; mobil çizici, 270×585).
- Mağaza görüntüleri ve tanıtım görseli Yıkım İhalesi'nden yeniden çekildi (eski ŞANTİYE ekranı yerine).

## 1.6.0-rc5 (sürüm adayı, 2026-12-27)
- MENÜ → İHALE artık bir liste açar: 12 ihale, Günün İhalesi ve Taşeron Sezonu; her satırda ad, yıldız ya da kaç yıldızla açılacağı. Önceden düğme ihaleleri sırayla geziyor ve her dokunuşta dünyayı yeniden kuruyordu; şimdi dünya yalnız seçimde kurulur. Geri tuşu listeden MENÜ'ye döner.

## 1.6.0-rc4 (sürüm adayı, 2026-12-27)
- İhale açılışı: tank, nişanın cepheye düştüğü ilk hedefe dönük başlar (önceden her ihalede BELEDİYE/BEDESTEN'e bakıyordu; İhale 1, 3, 6, 9, 11'de hedef ekranda değildi, ilk dokunuş ceza yazdırabiliyordu). Günün İhalesi ve sezonda da geçerli; şantiye açılışı aynı.
- Ekran dışındaki ayakta hedefler için kenarda küçük kırmızı yön oku ve hedefin adı.
- ATEŞ üstündeki "DOKUN" yalnız nişan bir hedefin üstündeyken yanıp söner.
- SES: KAPALI artık yeni turda kendiliğinden açılmıyor.
- SARSINTI · FLAŞ ayarı kaydediliyor (her turda KAPALI'ya dönmüyor).
- İhale ilk saniyelerde değiştirilince eski ihalenin notu ve ipucu yeni ihalede çıkmıyor.
- Büyük harfli yazılarda Türkçe İ: "OTELİN TERSİNE DEVİR".

## 1.6.0-rc3 (sürüm adayı, 2026-12-26)
- Android geri tuşu/hareketi: oyunda MENÜ'yü açar, menü açıkken kapatır, makbuz açıkken bir şey yapmaz. Eski prototipin gri ekranları artık hiçbir yoldan açılmıyor; MENÜ'de OYUNDAN ÇIK var.
- Taşeron Sezonu: ihale sonucu madde kartı açılırken kaydedilir; kart açıkken uygulama kapanırsa açılışta aynı seçim ve aynı kasa gelir, kâr iki kez yazılmaz.
- YENİDEN KUR kasayı eksiye düşürürse "ŞİRKET BATTI" kartı çıkar, kasadan düşen tutar görünür; yeni sezon kartta onaylanınca başlar. Batmadan yeniden kurunca "kasadan düştü" manşeti artık açılış manşetinin altında kalmıyor.
- Cihaz test listesi Yıkım İhalesi'ne göre güncellendi (geri tuşu, sezon kaydı).

## 1.6.0-rc2 (sürüm adayı, 2026-12-26)
- Okunurluk: üst şeritteki kâr 26→31, etiketler ve mermi/ceza satırı 14→17, ATEŞ 15→18; kart dipnotları ve ilerleme satırı 16→17, daha koyu. Uzun satırlar sığmazsa küçülür. S25+ (1080×2340) ve Tab S10+ (dikey ve yatay) ölçülerinde ekran görüntüsüyle taşma denetlendi.

## 1.6.0-rc1 (sürüm adayı, 2026-12-26)
- Nişan halkası neyi vurduğunu söyler: hedefin kolonunda kırmızı ve atar, hedefte sarı, korunan binada yeşil. İhalede merminin etki alanı ince, soluk bir halkayla görünür.
- Hedeflerin her kolonunun önünde inip kalkan kırmızı üçgen.
- Kodla üretilen yeni sesler: kırılan kolonun çatırtısı (titreşim ve sarsıntıyla), mührün "güm"ü, hakedişin yazar kasası.
- Taşeron Sezonu'nda YENİDEN KUR bedava deneme değil: harcanan mermi ve ceza kasadan düşer.
- Kırma çatıda sıfır alanlı üçgenler temizlendi; çatı testi eklendi.
- GitHub sürüm notu: `docs/SURUM-NOTU-1.6.0.md`.

## 1.5.26 (test, 2026-12-25) · denge ölçümü
- Kolonlar artık ortaya göre simetrik (8 sütunlu binada 4 kolon). Zemin katın ortası boşaltılırsa bina kolonlara bakılmadan dikine iner: iki yanı dolu binayı komşuya devirmeden indirmek mümkün.
- İhale 11 (Acele İş) 35 yerine 40 saniye; not "önce yakındakini yık" diyor.
- İhale 2 ve 6'da 3 yıldız için bir mermi daha az pay.
- Tank yapılara (saat kulesi, su kulesi, üst geçit) ancak hızlı çarparsa yıkar; yavaş sürtünme ceza yazdırmaz.
- Gerçekçi denge botu (tank joystickle sürülür, her atışta nişan süresi): 12 ihalenin 11'inde 3 yıldız, 20 Günün İhalesi'nin hepsinde en az 2 yıldız; durmadan ateş eden bot 0–1 yıldız.

## 1.5.25 (test, 2026-12-23) · Yıkım İhalesi aşama 4
- TAŞERON SEZONU (6 yıldızla açılır, MENÜ > İHALE düğmesiyle): beş ihale arka arkaya, ₺1.000.000 sermaye. Kâr ve zarar kasaya taşınır, kasa eksiye düşerse şirket batar.
- Her ihaleden sonra üç sözleşme maddesinden biri seçilir (toptan mermi, sigorta, fazla mesai, riskli iş, depo fazlası, pazar mesaisi); madde sezon boyunca geçerli.
- Sezon sonu kasa ve en iyi sezon kaydedilir.

## 1.5.24 (test, 2026-12-23)
- İhale tamamlanınca ekrana kırmızı belediye mührü basılır ("İHALE TAMAM" ve yıldızlar), titreşim ve gürültüyle.

## 1.5.23 (test, 2026-12-23) · inceleme düzeltmeleri
- Domino sürer: enkazı çarpan komşu çökerse aynı yöne devrilir (geri değil).
- İhaleden Şantiye'ye geçince tur yine 150 saniye.
- Süre biterken havadaki son mermi ve düşen hedef sayılır.
- Kırılmış seri kartta görünmez; günün ilk bitişi "rekor" yazmaz; ilerleme sıfırlanınca tur ilk ihaleden başlar.

## 1.5.22 (test, 2026-12-23) · Yıkım İhalesi aşama 3b
- Dört kurallı ihale (yıldızla açılır, toplam 12 ihale): Pazar Günü (kalabalık meydan, yaralı cezası üç kat), Kısıtlı Bütçe (depoda 4 mermi), Acele İş (35 saniye), Kentsel Dönüşüm (üç bina, dokuz mermi).
- Mermi sınırlı ihalede sol üstte "Depoda N mermi"; mermi bitince ve çöküşler durulunca tur biter.

## 1.5.21 (test, 2026-12-23) · Yıkım İhalesi aşama 3a
- GÜNÜN İHALESİ: her gün tarihten üretilen yeni ihale (herkese aynı; Meydan ve Çarşı sırayla). MENÜ > İHALE düğmesi açık ihaleler ve Günün İhalesi arasında dolaşır.
- Seri: üst üste kaç gün en az 1 yıldızla bitirdiğin. Günün rekoru kartta.
- SONUCU KOPYALA: yıldızlar, kâr, mermi ve seri panoya kopyalanır (internet izni yok, istediğin yere yapıştırırsın).

## 1.5.20 (test, 2026-12-23) · Yıkım İhalesi aşama 2
- Taşıyıcı kolonlar: her binanın zemin katında kırmızı bantlı 2–4 kolon. 2 kolonlu binada biri, 3'te 2, 4'te 3 kolon kırılınca bina çöker.
- Yönlü çöküş: bina, kolonu kırılan yana devrilir. Enkaz yanındaki binaya çarpar; büyük bina küçüğü ezer (domino), küçük bina büyüğü çizer. Korunan komşunun üstüne düşerse ceza.
- Ceza anında görünür: zarar gören binanın önünde kırmızı "−₺ CEZA" yazısı.
- İhale notları ipucu veriyor (hangi yana devireceğin, ne zaman ortadan indireceğin).
- İlk ihalenin ilk atışı soldaki köşe kolonuna kilitli: bina boş köşeye devrilir, kural ilk saniyede görünür.

## 1.5.19 (test, 2026-12-23) · Yıkım İhalesi aşama 1
- Yeni ana mod İHALE: belediye ihaleyi verir, işaretli binaları yıkarsın. Her mermi parayla, korunan binaya ve komşulara verilen zarar ceza. Kâr = hakediş − mermi − ceza.
- Kâra göre 1–3 yıldız; yıldızlar yeni ihaleleri açar (Meydan'da 4, Çarşı'da 4 ihale).
- Tur sonunda gazete kartı yerine hakediş makbuzu: kâr, yıldızlar, en büyük ceza kalemi, açılan ihale; TEKRAR DENE ve SONRAKİ İHALE.
- Binaların üstünde YIKILACAK / KORUNACAK etiketleri. Zemin kat taşıyıcıdır: alt sıra gidince bina çöker, üst katlara atılan mermi boşa gider.
- Eski serbest oyun MENÜ > MOD: ŞANTİYE ile duruyor (para hesabı yok, günün hedefi ve DÜMDÜZ ödülü aynı).
- Binalarda farklı çatı biçimleri (beşik iki yönde, kırma).

## 1.5.18 (2026-12-23)
- Binalar birbirine daha az benziyor: farklı pencere düzenleri ve cumbalar.

## 1.5.17 (2026-12-23)
- Tankla binaya çarpmak artık puan veriyor; duvara sürtünmek takılma yapmıyor.
- Balkon, korniş ve pencere çerçevelerinin gölgesi düzgün.

## 1.5.16 (2026-12-23)
- SES ayarı oyundan çıkınca diğer ekranlara taşmıyor; ilerleme sıfırlama onayı her açılışta baştan istenir.
- Eski Android sürümlerinde "Ölçümü kopyala" çalışıyor; OpenGL'li telefonlarda görüntü çözünürlüğü kendini toparlıyor.

## 1.5.15 (2026-12-23)
- Telefonun alt hareket çubuğu ve ön kamera boşluğu doğru hesaplanıyor; yatay ekranda düğmeler küçülmüyor.
- Çarşıda tur sonu kartı ve ipucu çarşıya göre yazıyor; bina çökerken üst katlar bir an boş görünmüyor.

## 1.5.14 (2026-12-23)
- Yıkım sürerken YENİDEN KUR ya da mekân değiştirmek arka planda hata üretmiyor.

## 1.5.13 (2026-12-23)
- Bina çökerken ve araba patlarken yaşanan anlık takılmalar giderildi.

## 1.5.12 (2026-12-23)
- Köşe dönüşlerinde kamera binanın arkasında kalıp tankı gizlemiyor.

## 1.5.11 (2026-12-23)
- Yayalar tanka yol veriyor; tank artık insanların içinden geçmiyor.

## 1.5.10 (2026-12-23)
- Üstteki yazılar ve alttaki düğmeler ön kamera deliğine ve hareket çubuğuna denk gelmez.

## 1.5.9 (2026-12-23)
- Ana ekran simgesi Android'in yuvarlak ve kare biçimlerine uyuyor.

## 1.5.8 (2026-12-23)
- Yayalar kaçarken binaların içine girmiyor.
- "Ölçümü kopyala" metni turun önemli anlarını da yazıyor.

## 1.5.7 (2026-12-23)
- Tablette ve kısa ekranlı telefonlarda menünün tamamı görünüyor; tur sonu kartında satırlar taşmıyor.

## 1.5.6 (2026-12-23)
- Joystick basılıyken telefon arka plana alınırsa tank dönüşte kendi kendine sürmüyor.

## 1.5.5 (2026-12-23)
- Su kulesinin ayaklarına atılan mermi artık arasından geçip gitmiyor.

## 1.5.4 (2026-12-23)
- Bütün binaları yıkınca tur bekletmez: "MEYDAN DÜMDÜZ", kalan her saniye için ödül.
- Cephedeki delikten içeri giren mermi binanın içinde patlar.

## 1.5.3 (2026-12-23)
- Menü açıkken tur süresi durur; telefon arka plana alınınca oyun kendiliğinden duraklar.

## 1.5.2 (2026-12-23)
- Oyun daha hızlı açılıyor.

## 1.5.1 (2026-12-23)
- Uygulama yaklaşık 60 MB küçüldü; yıkım sırasında gölge yükü azaldı.

## 1.5.0 (2026-12-23)
- **İkinci mekân: ÇARŞI** (MENÜ → MEKÂN): akşamüstü ışığında tuğla dükkânlar, saat kulesi, tezgâhlar; kendi günün hedefi.

## 1.4.0 (2026-12-22)
Tankla bir şehir meydanını yık. 2,5 dakikalık turlar, her gün başka bir hedef bina.

- **Tur sonu gazetesi:** son baskı manşeti, hasar, rekor; BİR TUR DAHA ile tek dokunuşta yeni tur.
- **Günün hedefi:** her gün başka bir bina; yıkana +₺750.000.
- **Yeni yıkımlar:** devrilen su kulesi, çöken üst geçit.
- **Tank boyaları:** toplam hasarla ÇÖL, GECE, KIŞ ve BELEDİYE KIRMIZISI açılır.
- **Kontroller:** joystick basılıyken yön sabit (tank daire çizmez), ateş ve sürüş aynı anda.
- **Performans:** 60 FPS kilidi, dinamik çözünürlük, otomatik düşük grafik; küçük enkaz gölgesiz.
- **Ayarlar:** ses (açık/yarım/kapalı), titreşim, sarsıntı/flaş, grafik; ölçümü kopyala.
- **Gizlilik:** internet izni yok, veri toplanmaz.

Bilinen sınırlar: yalnız Android (arm64).

## 1.0.0 – 1.3.0 (test derlemeleri)
Tankın enkaza tırmanıp uçması/batması düzeltildi; ölçüm kaydı; ağaç, uzak bina ve tank görünümü; tur sonu kartı; su kulesi ve üst geçit; tank boyaları.
