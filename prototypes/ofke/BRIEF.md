# Prototip: ÖFKE (Cehennem Sokağı) · BRIEF

Kaynak karar: `docs/ISTEKLER.md` S16–S21. Kullanıcı: "HEPSİ! KAOTİKLİK OLSUN İSTİYORUM SONUNA KADAR. O KAOSU, İÇİMDEKİ GÜNÜN ÖFKESİNİ ÇIKARTMAK İSTİYORUM ... DAHA GERÇEKÇİ OLMALI, ÇIĞLIKLAR ALEVLER CEHENNEM".

```text
QUESTION:   3 dakikalık bir "öfke turu"nda; sıkışık bir mahallede yıkım + ateş + büyüyen isyan kalabalığı
            + kıyamet güçleri, oyuncuya öfke boşaltma tatmini verip tekrar oynatıyor mu?
CORE VERB:  DAĞIT: fırlat / vur / patlat / ateşe ver; sonra kalabalığı ve gücü hedefe sal.
THROWAWAY:  evet. prototypes/ofke/ ayrı; ana oyun (game/modules/sokak) ona dokunmaz, o da ana oyunu import etmez.
            Yalnız Kenney asset'leri ve fontlar paylaşılır.
TIMEBOX:    tek sprint; sonunda tek APK + 4 soruluk test.
KEEP IF:    kullanıcı "öfke attım" sorusuna ≥ 4 der VE turu kendiliğinden en az bir kez daha oynar.
KILL IF:    ≤ 2 der ya da ilk turu bitirmez.
RETUNE IF:  "tatmin var ama X zayıf" (ör. ateş yavaş, binalar sağlam): tek ayarı değiştir, yeniden oynat.
RESULT:     2026-11-27 KILL · öfke 1–2, tekrar yok, "hiçbiri" tatmin etmedi; eksik: görsel, ses, kontrol/kamera, FPS. Ders: fantezi üretim kalitesine bağlı; gri kutu ile sınanamaz.
```

## İçerik (yalnızca soruya hizmet eden)
- **Alan:** 120×120 m tek sıkışık mahalle; 2 km şehir yok, ulaşım yok, görev yok, ekonomi yok, meclis yok.
- **Yıkım (Teardown / Goat Simulator):** Binalar kutu parçalardan yapılır, patlamada ve tankla parça parça çöker. Arabalar devrilir, yanar ve patlar. Tezgâhlar, tüpler ve eşyalar fizikli.
- **Ateş (cehennem):** Ateş yanabilir şeyler arasında yayılır. Duman sütunları yükselir, yanan binalar çöker, tüpler zincirleme patlar.
- **İnsanlar (gerçekçi tepki):** Panik dalgası olur: çığlık atarak kaçarlar, birbirlerini ezerler. Bazıları çeker, bazıları karşılık verir. Yanan kişi çığlıkla koşar. Çarpılan ragdoll gibi yere düşer.
- **İsyan kalabalığı (TABS):** Kaos gördükçe insanlar sana katılır. **SALDIR** ile kalabalığı hedefe (polis barikatı, banka, saray) salarsın.
- **Tırmanma (GTA):** Polis, sonra çevik kuvvet, sonra tank, sonra ordu helikopteri gelir. Bunlar da devrilir ve patlar.
- **Kıyamet güçleri:** Yıkım ÖFKE barını doldurur; dolunca **KIYAMET**: meteor, deprem ya da ateş yağmuru.
- **Puan:** "HASAR ₺" ve tur sonunda "ÖFKE BOŞALDI %".
- **His:** sarsıntı ve duraklama A6 testinde "fazla" bulundu. Duraklama yok; sarsıntı yalnız büyük patlamada ve kısa.

## Kullanıcı kararları (2026-11-27)
- Gerçeklik: çığlık, alev, kaçış, ragdoll **ve kan efekti** ("1 ve 2 bir arada olsun. yaş sınırı çok umrumda değil ... asıl amacım benim öfkemi çıkaracağım bi ürün yapmak"). Kurgusal şehir; gerçek kişi, grup veya sembol yok.
- Ses: yerel ve ücretsiz üretim (asset-gen); görsel üretim yok.
- Plan onaylandı: tek seferde prototip, telefon doğrulaması, APK, 4 soruluk test, sonra DUR.

## Performans bütçesi (telefon)
- Aktif fizik gövdesi ≤ 250 (uyuyanlar sayılmaz); parçacıklar havuzlu; hedef ≥ 30 FPS.

## Test (4 soru)
1. Öfke attın mı? (1–5)
2. Turu kendiliğinden yeniden oynadın mı?
3. En tatmin eden an neydi?
4. Ne eksik ya da fazla?
