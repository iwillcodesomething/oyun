# Prototip: ODA (3D ragdoll işkence odası) · BRIEF

Kaynak: kullanıcı (2026-11-27): "asıl istediğim şey insanlara yapamadığım, içimde kalanlar. işkence makinasında npcler, hidrolik preste ezilenler vs istiyor canım. biraz sadistçe ama istiyorum". Kararlar: 3D oda; kan + uzuv kopması; makineler: hidrolik pres, döner testere/öğütücü, elektrik/ateş çukuru, çivili duvar/top.
Sınır: figürler kurgusal ve anonim; gerçek kişinin adı, fotoğrafı ya da benzerliği eklenmez.

```text
QUESTION:   Tek bir 3D odada, eklemli insanları parmakla tutup makinelere atmak (pres, testere, elektrik, ateş,
            çivi, top) öfke boşaltma tatmini veriyor mu ve tekrar oynatıyor mu?
CORE VERB:  TUT-SÜRÜKLE-AT: parmakla insanı (ya da uzvunu) yakala, makineye at, makineyi çalıştır.
THROWAWAY:  evet · prototypes/oda/ ayrı Godot projesi; ana oyuna ve ÖFKE'ye dokunmaz.
TIMEBOX:    tek sprint; sonunda tek APK + 4 soruluk test.
KEEP IF:    "öfke attım" ≥ 4 VE kendiliğinden yeniden oynama.
KILL IF:    ≤ 2 ya da 2 dakikadan önce bırakma.
RETUNE IF:  tatmin var ama tek bir şey zayıf (ör. ses, kan, ezilme): tek ayarı değiştir, yeniden oynat.
RESULT:     (test sonrası) · APK build/oda-arm64.apk, form docs/test/ODA-TEST.md
```

## Kapsam (yalnız soruya hizmet eden)
- **Oda:** tek kapalı oda (beton, loş ışık, endüstriyel). Kamera sabit 3/4 açı; iki parmakla döndür/yakınlaştır.
- **İnsanlar:** 6 kurgusal insan; her biri 10 fizik parçası (baş, gövde, 2×üst kol, 2×alt kol, 2×üst bacak, 2×alt bacak) eklemlerle bağlı. Kıyafet renkleri farklı, yüzler basit.
  - Yaşarken kıpırdanır, kaçmaya çalışır, yalvarır, çığlık atar; can azaldıkça zayıflar.
  - Kuvvet eşiği aşılınca **eklem kopar** → uzuv ayrılır, kan fışkırır, kan izi kalır.
  - Yeni insan: "GETİR" ile kapıdan biri girer.
- **Etkileşim:** Parmakla herhangi bir parçayı tut, sürükle, fırlat. Makine düğmeleri dünyada (dokun → çalıştır).
- **Makineler:**
  1. Hidrolik pres: iner, altındakini ezer (parçalar yassılır, kan sıçrar), kalkar.
  2. Döner testere / öğütücü: değen uzvu keser; öğütücüye düşen yok olur, kan fışkırır.
  3. Elektrik sandalyesi / tel: kasılma, kıvılcım, duman, kararma.
  4. Ateş çukuru: yanar, çığlık, kararır.
  5. Çivili duvar: fırlatılan saplanır, asılı kalır.
  6. Top: insanı içine koy, duvara ateşle.
- **Ses:** çığlık, yalvarma, ezilme, kemik kırılma, testere, elektrik, ateş. Önce CC0 gerçek kayıt paketleri denenir (ağ izin verirse); olmazsa yerel sentez (açıkça belirtilir).
- **His:** kısa duraklama yok, sarsıntı çok az; kan ve ses taşır.
- **Puan yok, süre yok.** Serbest kum havuzu; köşede sayaçlar (ezilen, kopan uzuv).

## Performans bütçesi (telefon)
- Aynı anda en çok 6 canlı insan (60 parça) + 40 kopuk uzuv; eski cesetler sırayla kaybolur. Hedef ≥ 30 FPS.

## Test (4 soru)
1. Öfke attın mı? (1–5)  2. Kendiliğinden yeniden oynadın mı?  3. En tatmin eden makine?  4. Ne eksik ya da fazla?
