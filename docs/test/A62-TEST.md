# A6.2 kaos turu test formu · `absurdiye-a62-arm64.apk`

Bu sürüm A6.1 + B1'in (test edilmedi; kullanıcı kararı D8) üstüne A6.2'yi ekler. Bu yüzden form iki sürümün sorularını birlikte içerir. Kararlar: `docs/ISTEKLER.md` D9, D10. Değişiklik ayrıntısı A6.1 ve B1 için: `docs/test/B1-TEST.md`.

## A6.2'de ne değişti
### Botlar gerçekten kaos çıkarıyor (D9)
- Bir **kaos yönetmeni** her 2 saniyede yakınındaki bir bota iş verir. Bot 40 m'den uzaktaysa 15–25 m yakınına gelir. Hedef, senin 30 m çevrende ve bota en yakın olandır. Kaosu kaçırmazsın.
  - **İsyancı bot:** arabayı **devirir** ya da **fişek** atar.
  - **Siyasetçi bot:** başka bir botun mitingini **basar**. Saldırdığı bot 4 sn sonra **misilleme** yapar ve kavga yayılır.
  - **Polis bot:** son 12 saniyede kaos çıkaran botu **kovalar ve gözaltına alır**. Ekranda "POLİS … GÖZALTINA ALDI" yazar.
- Botlar eylem anında bağırır ("DEVİRİN ŞUNU!", "MİTİNGİNİ BASTIK!", "GÖKYÜZÜ BİZİM!").
- Ölçüm: 47 saniyelik oyun süresinde 21 bot eylemi (8 devirme, 5 fişek, 5 itişme, 3 gözaltı), yani yaklaşık 2 saniyede bir.

### Kaos online'da herkeste ortak (D10)
- Odayı açan telefon (host) her eşyaya bir kimlik verir. Katılan telefon kendi eşyalarını host'unkilerle değiştirir; eşyalar herkeste aynı yerde başlar.
  - Plandaki "tohum paylaşımı" yerine bunu seçtim. Olaylarla sonradan doğan eşyaları (kaza arabaları, satın alınan karpuz) da kapsıyor.
- Hareket eden eşyalar herkese saniyede 10 kez gönderilir (her oyuncuya en yakın 40 tanesi, 150 m içinde).
- **Kim ne yaparsa herkes görür:**
  - devirdiğin araba
  - ittiğin sandık
  - attığın fişek
  - patlattığın şey
  - yıktığın bina
- **Tuttuğun ya da sürdüğün eşya senindir:** sen hareket ettirirsin, diğerleri izler. Bırakınca 2,5 sn sonra kontrol odayı açan telefona döner.
- Yoldaki trafik ve kalabalık her telefonda ayrı çalışır (plan gereği kapsam dışı).

## Bot doğrulaması (konteyner)
- **Ağ testi** (`scripts/test-net.sh`, 1 host + 2 istemci, üç ayrı oyun süreci): **36 kontrol geçti, 0 kaldı.** A6.2 ile gelen yeni kontroller:
  - eşya listesinin aktarılması
  - host'un devirdiği arabanın istemcilerde hareket etmesi
  - istemcinin ittiği sandığın host'ta hareket etmesi
  - istemcinin tuttuğu eşyanın host'ta onun konumunda görünmesi
  - istemcinin yıktığı binanın host'ta ve diğer istemcide yıkılması
  - fişek olayının herkese ulaşması
  - bot kaosunun çalışması
- **Telefon çözünürlüğü** (`tests/shot_a62.gd`, 1080×2340, dpi 505): kaos anları `docs/test/a62/` klasöründe (devrilmiş minibüs, gözaltı, fişek, itişme).
- **Birim testleri:** 492 geçti, 0 başarısız.

## Sorular (tek telefon)
| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | |
| K1 | Şehir artık yeterince kaotik mi? (az / tam kıvamında / fazla) | |
| K2 | En çok hangi bot eylemi hoşuna gitti? (devirme / fişek / bot kavgası / polis gözaltısı / hiçbiri) | |
| R1 | Rakip bot hissettirdi mi? ("SANA KARŞI" şeridi, seni yere sermesi, sana operasyon, kayyum ya da kanun) | |
| H1 | Sarsıntı ve flaş kapalı hâli nasıl? (rahat / sönük / yine yorucu) | |
| H2 | Takılma var mı? (hiç / semt geçişinde / sürekli) · Kendiliğinden düşük grafiğe geçti mi? | |
| U1 | Ulaşım: bekleme süresi ve ×8 hız yeterli mi? | |
| O1 | ONLINE ODA ekranı anlaşılır mı? ODA AÇ'a basınca kod çıktı mı? | |
| N1 | Ne eksik, ne fazla? | |
