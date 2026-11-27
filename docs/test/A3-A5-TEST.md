# A3 + A4 + A5 test formu · `absurdiye-a3a5-arm64.apk`

Üç aşama tek sürümde. Önce yeni bir oyun aç (Serbest tur), sol üstteki **GÖREV** şeridini takip et: görev zinciri seni sırayla her sisteme götürür.

## A3 · Şehir + hedef
- **Büyük Amerikan şehri:** 3×3 yol ızgarası (önceki 78 m → 128 m). Kuzeyde gökdelenli merkez; ortada saray meydanı (heykel), çarşı, TV kulesiyle park, karakol + belediye + vergi dairesi; güney/doğu/batıda çimenli banliyöler (15 arsa: 7'si botların evi, 8'i satılık).
- **Görev zinciri (9 adım, her biri para ödülü):** 3 kaos çıkar → video yükle → 5 takipçi → arsa al → evini kur → işe gir → aday ol → başkan ol → yasa çıkar. Ekranda tek hedef oku.
- **Sürüş:** joystick'i bırakınca fren, daha iyi tutunma, en yüksek hız 18 m/sn.
- **Vatandaş tepkileri:** şiddete "YUH!/AYIP!", şova "BRAVO!", yıkıma "KAÇIN!".

## A4 · Ev + inşa
- **Arsa al:** banliyöde "SATILIK ARSA" tabelasına yürü → yeşil **ARSA AL · 150**.
- **Ev kur:** sağ üstteki bayrak düğmesi (İNŞA) ya da arsanda **EVİNİ KUR**. 10 ev tipi (< >). Arsanda **yasal** (290 P, imar izni 30 sn), başka yerde **kaçak** (120 P, anında). Yola ve önemli binalara kurulamaz.
- **Kaçak yapı:** belediye yıkım ekibi (kepçe) gelir, 8 sn sayar, yıkar. Yanına gidip **RÜŞVET VER · 100** ile durdurabilirsin. Başkan **İMAR AFFI** çıkarırsa kaçaklar yasallaşır.
- **Eve gir:** kapıda **EVE GİR**. Evdeyken polis yakalayamaz, aranman hızla düşer.
- **Gizli oda:** 4 haneli şifre (100 P). İçindeki parayı kayyum ve vergi göremez. Bot başkan "ev araması" yapabilir: **zayıf şifre (1234, 0000…) çoğunlukla çözülür.**

## A5 · Ekonomi + kurumlar
- **Para:** maaş + izlenme geliri (yüklenen her 1000 izlenme = 1 P) + görev ödülleri. Şeritte "… P".
- **5 kurum (kapıdaki krem halka):** KARAKOL (polis: isyancı botu yakala), BELEDİYE (memur: yapı denetle; kaçak bulursan kepçe gider), TV KANALI (muhabir: olay yerinde 4 sn çek → izlenme), VERGİ DAİRESİ (müfettiş: zengini denetle), ÇARŞI (esnaf: tezgâhtan karpuzu müşteriye götür). Her birinde maaş (10 sn'de bir) + görev başı ödül.
- **Vergi:** 2 dakikada bir tahsilat. Vergi dairesinde beyan: TAM / YARISI / HİÇ. Eksik beyanda denetim olasılığı ~%60: 2 kat ceza + 20 sn hapis.
- **Torpil:** belediyede **TANIDIK EDİN · 200**. İzin anında çıkar, kaçağına kepçe gelmez; %15 yolsuzluk soruşturması (kayyum) riski.
- **Çarşı:** KARPUZ 10, MEGAFON 80 (45 sn çift hayran), HAVAİ FİŞEK 40. Başkan yasaklarsa **karaborsa: 3 kat fiyat + aranırsın.**
- **Başkanken:** YÖNETİM → **EKONOMİ** sekmesi: vergi oranı (%0/%20/%40), ürün yasakları, imar affı. Bot başkan da bunları yapar.

## Sorular
| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | 3 (önceki sürüm 1–2) |
| E2 | "Bir dönem daha" oynamak istedin mi? | Hayır. Sebep: amaç/ödül yok (kalıcı ilerleme yok), her dönem aynı, ne yapacağımı bilmedim, evler 3D değildi |
| G1 | Görev zinciri yön verdi mi? Takıldığın adım? | Kısmen. Takıldığım adımlar: 1–3 (kaos/video/takipçi), 4–5 (arsa/ev), 6 (işe gir), 7–9 (aday/başkan/yasa). Sebep: nereye gideceğimi bilmedim, ne yapacağımı anlamadım, adımlar çok uzun sürdü, metin küçük/hızlı |
| Ş1 | Şehir yeterince büyük mü? Araçla gezmek keyifli mi? | Hâlâ küçük. Sebep: harita dar, semt çeşitliliği az, şehir boş, araç çok hızlı |
| V1 | Ev kurmak / kaçak yapı / kepçe / rüşvet: komik ve anlaşılır mı? | Karışık |
| V2 | Gizli oda ve ev araması: ilginç mi? | Fark edilmiyor |
| K1 | Hangi mesleği denedin? Görevi anlaşılır mıydı? | Müfettiş / esnaf |
| K2 | Vergi kaçırma / torpil / karaborsa: oynadın mı, nasıldı? | Nerede olduğunu bulamadım |
| B1 | Başkanken ekonomi sekmesini kullandın mı? | Başkan olamadım |
| U1 | Arayüz (Manşet) artık nasıl? Ekranı kaplıyor mu? (1–5) | 3, biraz kalabalık. En kalabalık: açılan paneller, kartlar/bildirimler |
| D1 | FPS / takılma (büyük şehirde) | Akıcı |
| X1 | Hata, donma, çökme | Hata yok |

---

## Sonuçlar
Test tarihi: 2026-11-27 (soru-cevap, AskUserQuestion). Bulgular `docs/ISTEKLER.md` → "A3–A5 testi" (Y1–Y21).

**Özet teşhis:**
- Eğlence 1–2'den 3'e çıktı; telefonda kontrol ve FPS artık sorun değil (akıcı, hata yok).
- Ana sorun **keşfedilebilirlik ve tempo**: görev zincirinin her adımında takılma (yer bulunamadı, eylem anlaşılmadı, adım uzun, metin küçük). Sistemlerin çoğu (vergi, torpil, karaborsa, gizli oda, başkanlık) hiç görülmedi.
- İkinci sorun **tekrar oynama motivasyonu**: kalıcı ilerleme ve dönemler arası çeşitlilik yok; ev içi 3D değil.
- Üçüncü sorun **şehir ölçeği**: dar harita, az semt, boş sokak, aracın fazla hızlı olması.
