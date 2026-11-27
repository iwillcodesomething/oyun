# Sprint 3A.1 · "Dönem · botlarla" test formu (telefon)

- **Amaç:** Güç döngüsü eğlenceli mi? Kaos → nüfuz → aday/darbe → başkanlık → baskı → yeni darbe.
- **Dosya:** `absurdiye-3a1c-arm64.apk` (takipçiler, heykel, korumalar, POV, yıkılan/yeniden kurulan şehir) (uygulama adı **Kural Dışı 3D**; önceki sürümün üstüne kurulur). Kurulum: `docs/test/APK-KURULUM.md`, Yöntem A.
- **Açılış:** Üretim ekranı → **Serbest tur**. Bir dönem 15 dakika.

## Nasıl oynanır
- **Absürdiye Cumhuriyeti.** Sen + 7 bot (isyancı, siyasetçi, polis). Başkan başta **Bulut Bey** (taçlı).
- **Kaos çıkar, video yükle → NÜFUZ** (sol üstteki mavi çubuk). Altın çizgiler: 40 = aday olabilirsin, 70 = darbe yapabilirsin.
- **Seçim her 5 dakikada bir** (orta üstte sayaç). 25 sn kala uyarı gelir; sol ortadaki **ADAY OL** düğmesine bas. Oylamada (12 sn) bir adaya dokunarak oy ver. Hapisteysen oy kullanamazsın.
- **DARBE** (nüfuz 70+): Düğmeye bas, **saraya** (sol üst köşedeki altın kubbeli bina, önündeki altın halka) koş, halkada **20 sn** kal. Polis gelir; yakalanırsan 30 sn nezarethane, −30 nüfuz.
- **Başkan olunca:** Sol ortada **YÖNETİM**:
  - Günün yasasını değiştir (dans / karpuz taşımak / zıplamak yasak).
  - **Şafak operasyonu:** en fazla 3 kişiyi seç, 30 sn nezarethane (90 sn bekleme).
  - **Kayyum:** bir kişinin parasının yarısı sana, 60 sn gelirine ve nüfuz kazancına el konur.
  - Botlar sana darbe dener: darbeciye eşya fırlatıp devir, ya da gözaltına al.
- **Bot başkan da aynısını sana yapar.** Nüfuzun yükselince şafak operasyonu gelebilir.
- **Yasa çiğnemek** izlenmeyi ×2 yapar ama polis bot seni kovalar.
- **Skor:** izlenme + başkanlık süresi.
- **Takipçiler (3A.1b):** Kaosunu çeken vatandaşlar hayranın olur, pankartla peşinden yürür ("KAHRAMAN!", "BAŞKAN SEN OL"). Takipçi = nüfuz.
  - Darbede takipçilerin saray halkasına girerse darbe hızlanır (×3'e kadar).
  - Peşindeki zabıtayı 3+ takipçin devirir.
  - Yanında 6+ takipçi varken gelen şafak operasyonunu **halk engeller**.
  - Yakalanırsan veya içeri girersen takipçilerin bir kısmı dağılır. Botlar da miting yapıp takipçi toplar.
- **Heykel:** Başkanın dev taş heykeli meydanın ortasına dikilir; başkan değişince devrilir.
- **Korumalar:** Başkan olunca 2 zabıta peşinden gelir, sana darbe yapanı yakalar.
- **Oklar:** Ekran kenarında SARAY ve DARBECİ okları.
- **POV:** Sağ üstteki POV düğmesi birinci şahısa geçirir (3P geri döner). Sağ yarıda sürükleyerek etrafa bak; üçüncü şahısta kamera döner.
- **Yıkılan şehir:** Tank binaya çarpınca, karpuz topu patlayınca veya üstüne araba/eşya fırlatınca bina çöker (+40B). 40 sn sonra belediye yeniden kurar.

**Bilinçli olarak YOK (3A.2'de):** Kurumlarda çalışmak, çarşı/ürün yasağı, yeniden doğan şehir, POV kamera, monarşi/sosyalizm haritaları, online.

## Sorular (en az 1 tam dönem, 15 dk)

| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | |
| E2 | Bir dönem daha oynamak istedin mi? | |
| P1 | Başkan olabildin mi? Nasıl (seçim / darbe)? Kaç dakikada? | |
| P2 | Başkanken panelden en çok neyi kullandın, keyif verdi mi? | |
| P3 | Şafak operasyonuna uğradın mı? Ne hissettin (komik / sinir / haksız)? | |
| P4 | Darbe denemesi heyecanlı mıydı? 20 sn uzun mu, kısa mı? | |
| P5 | Botlar canlı ve "rakip" gibi hissettirdi mi? | |
| T1 | Takipçi kalabalığı güç hissi verdi mi? (1–5) | |
| T2 | Heykelin devrilmesi / kendi heykelin keyif verdi mi? | |
| T3 | "Halk engelledi" anını yaşadın mı? | |
| V1 | POV kullanışlı mı? Hangisinde daha çok oynadın (POV / 3P)? | |
| V2 | Bina yıkılması ve yeniden kurulması "Minecraft" hissine yaklaştı mı? Ne eksik? | |
| P6 | Seçim sıklığı (5 dk) iyi mi? | |
| K1 | Düğmelerin yeni yeri ve kamera uzaklığı daha iyi mi? | |
| K2 | Zabıtadan artık kaçabiliyor musun? | |
| H1 | Görsel olarak hâlâ "dandik" his var mı? En çok nerede? | |
| D1 | Takılma azaldı mı? | |
| X1 | Hata, donma, çökme | |

---

## Sonuçlar: 2026-11-27 · 3A.1c (arm64) · kullanıcı testi
| Soru | Cevap |
|---|---|
| E1 Eğlence | **1–2** |
| Neden (çoklu) | Kontrol/kamera kötü · Başkanlık boş · Hedef belirsiz · Yapacak şey az |
| P1 Başkanlık | Darbeyle oldu. Sonrası: "Bir şey olmadı" (panel dışında fark yok) |
| T1 Takipçi | Biraz güç hissi |
| V2 Yıkım | Göremedi (bina yıkamadı) |
| İstek (çoklu) | Araç kullanmak · İnşa etmek · Kurumda çalışmak · Daha büyük şehir |
| Teknik | Kontrol zor (performans sorun değil) |
| Ek istek | Dikey + yatay oynanabilsin (R18); POV'da etraf görünmüyor (R19) |

**Karar:** Güç döngüsü bu hâliyle kabul edilmedi. Claude'un yeniden sıralama önerisi kullanıcıya sunuldu (aşağıdaki "3A.2 yeniden" planı, ISTEKLER.md).
