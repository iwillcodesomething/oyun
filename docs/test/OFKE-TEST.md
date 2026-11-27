# ÖFKE prototipi · test formu · `ofke-arm64.apk`

Atılabilir prototip (ayrı uygulama: "ÖFKE"; ana oyunun yerine geçmez, yanına kurulur). Brief: `prototypes/ofke/BRIEF.md`.
**Hiçbir şey açıklamadan oyna**, 3 dakikalık turu bitir, istersen tekrar oyna.

## Neler var
- **Mahalle:** 120 m'lik sıkışık bir mahalle. Ortada BANKA ve heykel, etrafta kutu parçalardan yapılmış binalar. Binalar parça parça kopar, yanar, desteği giderse çöker.
- **Eylemler:**
  - **VUR:** insanı uçurur, arabayı iter, duvarı koparır.
  - **KALDIR/AT:** araba dahil her şeyi başının üstüne kaldırıp fırlatırsın.
  - **MOLOTOF:** ateş yayılır; insanlar yanarak çığlıkla koşar.
  - **BOMBA:** patlama, zincirleme tüp ve araba patlamaları.
- **İnsanlar:** çığlık atıp kaçarlar, telefonla çekerler. Vurulunca ragdoll gibi uçarlar; kan izi ve yerde kalan bedenler olur.
- **İsyan:** kaos büyüdükçe insanlar kırmızı bandanayla sana katılır. **SALDIR** ile onları polise, tanka ya da binaya salarsın.
- **Tırmanma:** önce polis, sonra çevik kuvvet, sonra tank (o da şehri yıkar), sonra ordu helikopteri. Hepsi patlatılabilir.
- **KIYAMET:** ÖFKE barı dolunca meteor yağmuru, deprem ya da ateş yağmuru.
- **Cehennem:** hasar arttıkça gökyüzü kızıla, sis turuncuya döner.
- **Sesler:** çığlık, ateş ve patlama. Yerel ve ücretsiz sentezlendi (model yok).
- **His:** kısa duraklama yok, sarsıntı az ve sınırlı.

## Sorular (4)
| # | Soru | Cevap |
|---|---|---|
| 1 | Öfke attın mı? (1–5)  | 1–2 |
| 2 | Turu kendiliğinden yeniden oynadın mı?  | Hayır |
| 3 | En tatmin eden an neydi?  | Hiçbiri |
| 4 | Ne eksik ya da fazla?  | Görseller çok basit, sesler zayıf/sahte, kontrol/kamera zor, takılıyor/yavaş |

**Karar ölçütü (brief):**
- **Devam et:** 1. soruya ≥ 4 ve kendiliğinden tekrar oynama.
- **Bırak:** ≤ 2 ya da ilk turu bitirmeme.
- **Ayar:** "tatmin var ama X zayıf" ise tek ayar değiştirilip yeniden denenir.

---

## Doğrulama (APK'dan önce)
- **Telefon çözünürlüğünde bot turu** (`prototypes/ofke/tests/shot_ofke.gd`, 1080×2340): vur, molotof, bomba, tüp, araba fırlatma, isyan + SALDIR, aranma 4/4 (tank ve helikopter), kıyamet, tur sonu. Betik hatası yok.
  - Sonuç: 2 bina çöktü, 7 araba patladı, 70 kişi isyana katıldı, hasar ₺2,1 milyon.
- **En çok aktif fizik gövdesi:** 142 (bütçe 250).
- **CPU kare süresi** (masaüstü, ekransız): ortalama 6,9 ms. Telefondaki grafik performansı senin FPS notuna kalıyor (sol altta).
- **Ekran görüntüleri:** `docs/test/ekran/ofke-*.png`.

## Bilinen sınırlar (prototip)
- Görseller gri kutu ve Kenney karakterleri; gerçekçi model ya da doku yok. "Gerçekçilik" ateş, duman, kan, ses ve tepkiyle sağlanıyor.
- Ragdoll tek parça gövde; uzuvlar ayrı sallanmıyor.
- Sesler sentetik; gerçek kayıt değil.
- Tek oyunculu; "başkasını sinir etmek" online aşamasına kaldı.

## Sonuçlar
Test tarihi: 2026-11-27. **Karar (brief ölçütü): BIRAK (kill).** Öfke 1–2, tekrar oynanmadı, hiçbir an tatmin etmedi.
Öğrenilen: Bu fantezi (gerçekçi yıkım, çığlık, alev) üretim kalitesine dayanıyor. Gri kutu görsel, sentetik ses, tek parça ragdoll ve telefonda düşük FPS ile tatmin oluşmuyor. Mekanik çeşitliliği tek başına yetmedi.
