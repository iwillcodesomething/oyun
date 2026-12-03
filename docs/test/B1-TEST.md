# A6.1 + B1 test formu · `absurdiye-b1-arm64.apk`

A6 testindeki şikâyetlerin düzeltmesi (A6.1) ve yerel ağ online oda (B1) tek sürümde. Kararlar: `docs/ISTEKLER.md` D4, D5.
Test koşulu: 1 telefon (D3, D7). Online oyunun kendisi ikinci bir telefon ister; bu sürümde oda açma ekranını ve botlu modu test ediyorsun. Online akış konteynerde 1 host + 2 istemci ile doğrulandı (aşağıda).

## Ne değişti
### Daha az yorucu his (S6, S12)
- **Sarsıntı, duraklama ve flaş varsayılan olarak KAPALI.** Vuruşta oyun artık hiç durmuyor; ekran sarsılmıyor ve renge boyanmıyor.
- İstersen MENÜ → AYARLAR → **SARSINTI · FLAŞ: AÇIK** ile geri açabilirsin.

### Akıcılık (S9)
- Ölçüm sonucu: semt yükleme (chunk) masaüstünde 1 ms'nin altında. Takılmanın asıl kaynakları, her vuruştaki duraklama ve telefonda gölgeli tam çözünürlük render'dı.
- **Duraklama kalktı** (yukarıda anlatılan ayar).
- **Düşük grafik modu:** MENÜ → AYARLAR → **GRAFİK: DÜŞÜK (AKICI)**. Gölge kapanır, 3B görüntü %70 çözünürlükte çizilir, kalabalık ve trafik yarıya iner.
- **Otomatik geçiş:** kendin seçmediysen oyun 4 sn boyunca 30 FPS'in altında kalırsa düşük grafiğe kendiliğinden geçer ve "DÜŞÜK GRAFİĞE GEÇİLDİ" yazar.

### Hızlı ulaşım (S8)
- Hat başına 14 araç var (önce 6). Tramvay ve dolmuş daha hızlı, durakta bekleme 2,5 sn.
- **Durakta bekleme ortalama 6 sn, en fazla 7 sn** (16 durakta ölçüldü; önce ortalama 13,5 sn).
- **Bindiğin anda araç ×8 hızla gider.** Yol yine aynı, ışınlanma yok. Düğme artık **YAVAŞ** (manzara için normal hız). Taksi de ×8 gider ve sana daha hızlı gelir.

### Rakip botlar (S14 "sadece dönüyorlar")
- Ekranda kırmızı bir şerit var: **SANA KARŞI: <ad> · <plan>**. Kimin sana karşı ne hazırladığını ve kaç saniye kaldığını gösterir.
- **Bot başkan** (nüfuzun 15 ve üstüyse):
  - Şafak operasyonunda **önce seni** alır.
  - 60 P'den fazla paran varsa **sana kayyum** atar.
  - Meclise **en sık yaptığın şeyi** (dans, zıplama, araba…) seni bağlayacak şekilde yasaklayan kanun getirir.
- **En güçlü bot:**
  - Sokakta **peşine düşer** ve **seni yere serer**. 3 nüfuzunu o alır, 2 takipçin dağılır.
  - Sen aday olunca **karşına aday çıkar.**
  - Sen başkansan **darbe** kurar.
- Botlar daha sık karar veriyor (5 sn yerine 3 sn).

### Online oda (B1 · aynı Wi‑Fi)
- **MENÜ → ONLINE ODA**
  - **ODA AÇ:** ekranda **ODA KODU** çıkar (ör. `1023`; telefonun Wi‑Fi adresinin son iki hanesi).
  - **ODAYA KATIL (KOD):** tuş takımıyla kodu yaz ve **BAĞLAN**'a bas.
- Herkes aynı şehirde, aynı başkan, seçim, darbe, şafak operasyonu, kayyum ve meclis içinde oynar. Boş koltukları botlar doldurur. Ayrılan oyuncunun koltuğu bota geri döner.
- Diğer oyuncular **yeşil isimle** görünür. Oyunda alt ortada yeşil **ONLINE · n KİŞİ · KOD** çipi durur.
- Bu sürümün sınırı: eşyalar, trafik ve kalabalık her telefonda ayrı simüle edilir. Ortak olan siyaset ile oyuncu ve bot konumlarıdır.

## Bot doğrulaması (konteyner)
- **Telefon çözünürlüğü** (`tests/shot_b1.gd`, 1080×2340, dpi 505): GEÇTİ. Görüntüler `docs/test/b1/`:
  - oyun ve rakip şeridi
  - ayarlar
  - MENÜ
  - oda paneli
  - kod girişi
  - açık oda
  - online çipi
  - düşük grafik
- **Ağ testi** (`scripts/test-net.sh`, 1 host + 2 istemci, üç ayrı oyun süreci): **24 kontrol geçti, 0 kaldı**, ağ hatası yok. Doğrulananlar:
  - katılma ve koltuk alma
  - istemcinin nüfuzunun host'a geçmesi
  - adaylık ve meclis teklifinin host'ta görünmesi
  - istemci bedeninin host'ta doğru konumda olması
  - ikinci istemcinin birinciyi doğru yerde görmesi
  - host başkan olunca herkesin bunu görmesi
  - istemciye şafak operasyonu: hapse düşüp hücreye taşınması
- **Birim testleri:** 492 geçti, 0 başarısız (yeni: `test_rakip_oyuncuya_karsi`).

## Sorular (tek telefon)
| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | |
| H1 | Sarsıntı ve flaş kapalı hâli nasıl? (rahat / çok sönük / yine yorucu) | |
| H2 | Takılma oldu mu? (hiç / semt geçişinde / sürekli) · Düşük grafiğe kendiliğinden geçti mi? | |
| U1 | Ulaşım: bekleme ve ×8 hız yeterli mi? (yeterli / hâlâ yavaş / fazla hızlı) | |
| R1 | Rakip bot hissettirdi mi? ("SANA KARŞI" şeridi, peşine düşmesi, sana operasyon/kayyum/kanun) (evet, sinir etti / fark etmedim / fazla) | |
| R2 | Botlar hâlâ "sadece dönüyor" gibi mi? | |
| O1 | ONLINE ODA ekranı anlaşılır mı? ODA AÇ'a basınca kod çıktı mı? | |
| O2 | İkinci telefon bulabilir misin? (B1'i gerçek iki kişiyle denemek için) | |
| N1 | Ne eksik / ne fazla? | |
