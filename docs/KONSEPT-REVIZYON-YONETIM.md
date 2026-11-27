# Revizyon taslağı: "Kural Dışı 3D" → yönetim, darbe ve kurumlar (ONAY BEKLİYOR)

- **Tarih:** 2026-11-27
- **Durum:** Kullanıcı revizyonu geldi; Claude'un yapılandırması ve soruları kullanıcıya sunuldu. **Kod yazılmadı.**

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
