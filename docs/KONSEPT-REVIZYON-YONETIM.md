# Revizyon taslağı: "Kural Dışı 3D" → yönetim, darbe ve kurumlar (ONAY BEKLİYOR)

- **Tarih:** 2026-11-27
- **Durum:** Yön ONAYLANDI (2026-11-27). Prototip kapsamı onay bekliyor. **Kod yazılmadı.**

## Kullanıcının revizyonu (özet, kendi sözleriyle)
- Darbe yapabilme seçeneği.
- Rejime göre farklı haritalar: monarşi, demokrasi, sosyalizm (daha fazlası olabilir).
- Herkes yönetici olabilir:
  - Demokratik seçimle (belli aralıklarla, ör. 5 dakikada bir başkan seçimi; aktif olmayan kaçırır),
  - Yeterince kargaşa çıkararak aday olarak,
  - Ya da darbe deneyerek.
- Yönetici yetkileri:
  - İstediği 3 kişiyi "şafak operasyonu" ile alıp 30 sn hapsetmek,
  - Mal varlığına kayyum atamak,
  - Kayyumlara talimat paneli: yasakladığı ürünleri veya şeyleri almayı yasaklamak.
- Yönetim dışında başka kurumlar: insanlar içine girip çalışabilsin.
- Binalar ve insanlar otomatik yeniden doğsun (Minecraft benzeri ama bloklu olması gerekmez).
- POV (birinci şahıs) görüş seçeneği.

## Claude'un yapılandırması (öneri)
- **Bu revizyon oyunu çok oyunculu (online) yapar.** Darbe, seçim, şafak operasyonu ve kayyum ancak karşıda gerçek oyuncu varken anlamlıdır.
- **Önerilen biçim: "Dönem" odaları.** 12–24 oyunculu oda, 20–30 dakikalık dönem. Her 5 dakikada bir seçim (demokrasi haritası). Dönem sonunda kazanan: en çok süre yönetimde kalan / en çok izlenme toplayan.
- **İzlenme = nüfuz:** Kaos ve izlenme seni aday yapar veya darbe gücü verir. (Mevcut prototipin çekirdeği korunur.)
- **Rejim haritaları gücün nasıl el değiştirdiğini belirler:**
  - Demokrasi: 5 dk'da bir seçim; aday olmak için izlenme eşiği.
  - Monarşi: seçim yok; taht ancak darbeyle (saray + TV kulesi ele geçirilir) ya da varis olarak.
  - Sosyalizm: parti kurultayı; kurumlarda çalışarak "parti puanı".
- **Kurumlar (oyuncu meslekleri):** Polis/zabıta (oyuncular isyancıları kovalar; yapay zekâ bekçinin sıkıcılığını çözer), TV kanalı (izlenmeyi büyütür/sansürler), belediye (yeniden inşa), banka/çarşı (mal varlığı, kayyum hedefi).
- **Yönetici yetkileri sınırlı ve geri tepebilir:** Şafak operasyonu bekleme süreli; her baskı kaos ve muhalefet izlenmesini artırır.
- **Yeniden doğan şehir:** Yıkılan binalar belediye ekibi veya zamanla yeniden kurulur; NPC'ler yeniden doğar.
- **POV:** Üçüncü şahıs + birinci şahıs geçişi.

## Riskler
1. **Maliyet ve süre:** Gerçek zamanlı çok oyunculu sunucu (Godot yüksek seviye multiplayer + başsız sunucu), eşleştirme, hile önleme. 1 geliştirici + Claude için en büyük kapsam artışı.
2. **Test:** Tek telefonla test edilemez; en az 3–5 kişi gerekir. Boş odaları botlar doldurmalı.
3. **Hassas siyasi terimler:** "Şafak operasyonu", "kayyum" gerçek Türkiye siyasetinden. Hayali ülke, absürt adlar ve gerçek kişi/parti/sembol kullanmama ile hiciv olarak kalmalı; mağaza ve hukuki risk böyle düşer.
4. **Oyuncuya baskı (griefing):** Bir oyuncunun diğerini sürekli hapsetmesi oyundan soğutur; bekleme süreleri ve koruma şart.

## Açık sorular (kullanıcıya soruldu)
- Online ölçek: küçük dönem odaları (öneri) mi, kalıcı büyük şehir mi?
- Test için kaç kişi bulunabilir? Test sunucusu için aylık küçük bir bütçe var mı?
- İlk prototip: çok oyunculu küçük oda (öneri) mı, botlarla tek oyunculu güç döngüsü mü?

## Kullanıcı kararları (2026-11-27)
1. **Ölçek:** Aklındaki kalıcı büyük şehirdi (b). Ucuz veya kolay yolu yoksa dönem odaları (a).
2. **İlk aşama yalnızca botlarla:** Arkadaşlar yokken de oynanabilmeli.
3. **Sunucu bedava olmalı:** Firebase, Vercel vb. ücretsiz katmanlar.
4. **Online oda (a) yapılacak, bot ekleme seçeneğiyle.**
5. **Hayali ülke + hiciv:** Onaylı. Gerçek kişi, parti, sembol yok.

## Claude'un teknik değerlendirmesi: bedava sunucu
- **Firebase / Vercel / Supabase oyun döngüsünü çalıştıramaz.** Sunucusuz (serverless) yapılardır; saniyede 20–60 kez durum gönderen sürekli bir oyun sunucusu barındırmazlar. Bedava katmanlarında şunlar yapılabilir: hesap, lobi/oda listesi, skor, sohbet, eşleştirme sinyali.
- **Bedava gerçek zamanlı seçenekler:**
  1. **Oyuncu barındırmalı oda (önerilen ilk online adım):** Odayı açan telefon sunucu olur (botlar da onda koşar). Oda listesi ve bağlantı kurulumu bedava Firebase/Supabase ile yapılır; bağlantı WebRTC (Godot webrtc-native eklentisi) ile kurulur. Ücretsiz STUN sunucuları yeterli; bazı mobil ağlarda ücretsiz katmanlı TURN gerekir. Maliyet: 0.
  2. **Oracle Cloud "Always Free" sanal makinesi:** Süresiz bedava (ARM, 4 çekirdek, 24 GB). Başsız Godot sunucusu burada 7/24 çalışır; bu, kalıcı şehre (b) en yakın bedava yoldur. Kayıtta kimlik doğrulaması için kart istenir ama ücret alınmaz. Kapasite ve süreklilik Oracle'ın politikasına bağlıdır.
- **Plan:** Önce botlu tek oyunculu (sunucu yok) → sonra oyuncu barındırmalı oda (bedava) → oyun tutarsa Oracle Always Free üzerinde kalıcı şehir denemesi.

## Önerilen prototip kapsamı: Sprint 3A "Dönem · botlarla" (ONAY BEKLİYOR)
**3A.1 (güç döngüsü):**
- Hayali ülke, demokrasi haritası (mevcut mahalle genişletilir: saray/belediye binası, TV kulesi, karakol, meydan).
- 15 dk dönem, 5 dk'da bir seçim (ayarlanabilir). Oyuncu + 7 bot "oyuncu" (isimli; isyancı, polis, aday davranışları).
- İzlenme = nüfuz. Eşiği geçen aday olur. Seçim: vatandaş ve botların oyu nüfuza ve son olaylara göre.
- Darbe: saray ve TV kulesini belli süre tutmak (polis savunur).
- Yönetici paneli: günün yasasını seç, şafak operasyonu (3 kişi, 30 sn hapis, bekleme süreli), kayyum (hedefin parasını dondur / ürün yasakla).
- Botlar yöneticiye karşı da darbe dener.
- Test düzeltmeleri: zabıta hızı, kamera uzaklığı, düğme yerleri, duvara takılma, takılma (performans).

**3A.2 (dünya):**
- Kurumlar: karakol (polis olarak çalış, isyancı kovala), TV kanalı (yayın izlenmeyi katlar), çarşı (para ile ürün: karpuz, megafon, havai fişek; kayyum yasaklayabilir).
- Yeniden doğma: kırılanlar 30 sn sonra, NPC'ler yeniden.
- POV (birinci şahıs) kamera.
