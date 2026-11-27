# ODA prototipi · test formu · `oda-arm64.apk`

Atılabilir prototip, ayrı uygulama ("ODA"). Brief: `prototypes/oda/BRIEF.md`. Figürler kurgusal ve anonim.
Açıklama okumadan oyna, en az 2 dakika kal.

## Neler var
- **Oda:** tek beton oda, loş ışık. İçinde 6 makine ve en fazla 6 canlı insan; **GETİR** ile yenisi kapıdan girer.
- **İnsanlar:** 10 parçalı ve eklemli (baş, gövde, kollar, bacaklar). Kıpırdanırlar, dik durmaya çalışırlar, çığlık atarlar. Eklem fazla gerilir ya da kesilirse **uzuv kopar**; kan fışkırır, yerde iz kalır.
- **Kontrol:**
  - Tek parmakla bir insanı ya da kopan uzvu tut, sürükle, bırakıp fırlat.
  - İki parmakla odayı döndür ve yakınlaştır.
- **Makineler:**
  - **Hidrolik pres** (PRES düğmesi): iner, altındakini ezip yassıltır.
  - **Döner testere:** değen uzvu keser.
  - **Öğütücü:** içine düşen parça yok olur, etrafa kan saçılır.
  - **Elektrik sandalyesi** (ELEKTRİK): kasılma, kıvılcım, kararma.
  - **Ateş çukuru:** içine atılan yanar, kararır, duman çıkar.
  - **Top** (TOP): içine konanı **çivili duvara** fırlatır; hızla gelen saplanıp asılı kalır.
- **Sesler:**
  - Gerçek CC0 kayıtlar: yumruk, ıslak darbe, metal, kırılma, ateş.
  - Sentez: çığlık, kemik çatırtısı, ezilme, testere, elektrik, hidrolik. Bu ortamda gerçek çığlık kaydına erişilemedi.

## Sorular (4)
| # | Soru | Cevap |
|---|---|---|
| 1 | Öfke attın mı? (1–5) | |
| 2 | Kendiliğinden yeniden oynadın mı? | |
| 3 | En tatmin eden makine? | |
| 4 | Ne eksik ya da fazla? | |

**Karar (brief):**
- Devam: 1. soruya ≥ 4 ve kendiliğinden yeniden oynama.
- Bırak: ≤ 2 ya da 2 dakikadan önce bırakma.
- Ayar: tatmin var ama tek şey zayıfsa o ayar değiştirilip yeniden denenir.

---

## Doğrulama (APK'dan önce, 1080×2340)
- **Bot turu** (`prototypes/oda/tests/shot_oda.gd`):
  - Ekrandan dokunarak tutma: gövde 0,95–3 m sürüklendi.
  - Başlangıçta 36/36 eklem sağlam; kopmaların hepsi makinelerden geldi.
  - Pres 10 parçayı ezdi. Testere, elektrik, ateş, top → çivili duvar ve öğütücü çalıştı.
  - Sonuç: 37 uzuv koptu, 5 kişi öldü. Betik hatası yok.
- **CPU kare süresi** (masaüstü, ekransız): ortalama 6,9 ms. Telefondaki grafik performansı senin FPS notuna kalıyor (sol üst).
- **Ekran görüntüleri:** `docs/test/ekran/oda-*.png`.

## Bilinen sınırlar
- Görseller basit (kapsül ve kutu insanlar, düz renk). İç organ yok.
- Pres ezme anı görsel yassılma ile yapılıyor; yumuşak gövde (soft body) yok.
- Çığlık sesleri sentetik.

## Sonuçlar
(Test sonrası doldurulacak.)
