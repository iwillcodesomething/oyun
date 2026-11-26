# Konsept: "Kural Dışı" (çalışma adı)

- **Durum (2026-11-26):** **ONAYLANDI.** Kullanıcı üç eksik teşhisinin (A, B, C) hepsine katıldı ve Claude'un önerisini onayladı: **B + C şimdi, A ilk sezon güncellemesinde.** Taslak "his" prototipi kapsamı da aynı mesajla onaylandı (bkz. "İlk prototip kapsamı").
- **Kökeni:**
  - Sprint 2'deki üç prototip telefon testinde reddedildi (sıkıcı, basit, Aday 2 Chrome Dino'ya benziyor; bkz. `docs/test/SPRINT2-PROTOTIP-TEST.md`).
  - Kullanıcının yön tercihi: fizik + yıkım, kaos, belirsizlik, karşı gelme, oyuncuların birbirinin zihnini okuması.
  - Kullanıcının seçtiği eğlence türleri: görsel/işitsel tatmin, ustalık, rekabet.
  - Kullanıcı, asenkron "zula ve baskın" önerisini (Coin Master / Steal a Brainrot karışımı) beğenmedi.

## Tek cümle
Her gün şehirde saçma bir yasa ilan edilir. Oyuncu 60 saniyede o yasayı en büyük kaosla çiğner ve bekçilere yakalanmadan sıvışır.

## Çekirdek
- **Günün yasası:** Herkes için aynı (günlük tohum). Hayali ve komik; gerçek siyasete değmez. Örnekler:
  - "Bugün meydanda koşmak yasak"
  - "Kırmızı olan hiçbir şeye dokunulmaz"
  - "Güvercinleri korkutmak suçtur"
- **Kaos:** Tek başparmak (sürükle-fırlat). Tezgâh, meyve, güvercin, araba ile zincirleme fizik. Yasayı ne kadar gösterişli çiğnersen o kadar puan.
- **Zihin okuma:** Bekçilerin bakış ve dönüş düzenleri, sesi takip etme alışkanlıkları var. Ustalık, onları okuyup doğru anda kaos çıkarmak.
- **Kıl payı:** Bekçi döndüğü anda saklanmak. **Ağır çekim YOK** (testte rahatsız edici bulundu). Bunun yerine kalp atışı sesi ve ekran kenarının kızarması.
- **Rekabet ve paylaşım:** Aynı gün, aynı yasa, aynı meydan. Skor tablosu. Paylaşım kartında kaos zincirinin tekrar görüntüsü ve özeti.
- **Meta (mevcut altyapı):** İsyanlar takipçi kazandırır. Takipçiler idle üretim yapar (afiş, ortalığı karıştırma). Prestij = isyan seviyesi; yeni mahalle ve yasalar açar.

## "Eksik" teşhisi ve karar (2026-11-26, onaylı)

| | Teşhis | Çözüm | Zamanlama |
|---|---|---|---|
| **B** | 60 saniyenin içinde karar yok | **Sabıka ve kaçış:** Kaos puanı "sabıka" olarak birikir, henüz senin değildir. Saklanma noktasına (çalı) ulaşınca kasaya geçer. Yakalanırsan birikmiş sabıka gider. Tur bittiğinde kasaya girmemiş sabıka sayılmaz. Sabıkası olmayan oyuncuya bekçi dokunmaz. | Çekirdek; ilk prototipte |
| **C** | Dünya tepki vermiyor | **Yaşayan şehir:** Dün herkesin çıkardığı toplam kaos bugünün yasasını belirler ("Dün 41.230 karpuz patladı. Bugün karpuz yasak."). Sunucuda yalnızca sayaç toplanır. | Sprint 3–4 (sunucu sayaç) |
| **A** | İnsanlar yok | "Bekçi ol, isyancı ol" (aşağıda) | İlk sezon güncellemesi. Gerekçe: soğuk başlangıç (ilk haftalarda tuzak kuracak oyuncu yok), sunucu, moderasyon ve adalet maliyeti |

## A: "Bekçi ol, isyancı ol" (ilk sezona ertelendi)
**Diğer insanlar eksik.** Önerilen ekleme: **"Bekçi ol, isyancı ol"** (asenkron, gerçek zamanlı sunucu gerektirmez):
- Her oyuncu gün sonunda yarının meydanına kendi bekçisini veya tuzağını yerleştirir ("Karpuz tezgâhına pusu kurayım").
- Ertesi gün herkes, başka oyuncuların kurduğu bekçilere karşı oynar. Tuzağın birini yakalarsa puan.
- Böylece zihin okuma gerçek insanlar arasında olur.
- Sunucu gerekir: tuzak yerleşimleri ve sonuçlar için (ör. Supabase / Firebase).

## Benzerler (kopya değil)
- **Untitled Goose Game:** Yaramazlık + gizlenme; tek oyunculu, hikâyeli.
- **Goat Simulator:** Kaos.

İkisinde de günlük yasa, bekçi okuma, günlük rekabet ve oyuncular arası tuzak yok.

## Teknik notlar
- **Determinizm:** Günlük sıralamanın adil olması için kaos fiziği kendi sabit adımlı, tamsayı hesabımızla yazılmalı; Godot fiziği cihazlar arası deterministik değil. İlk "his" prototipinde bu çözülmeyebilir; önce eğlence test edilir.
- **İlk prototip kapsamı (2–3 gün):**
  - Tek meydan, tek yasa, iki bekçi
  - Kenney görselleri ve sesleri
  - Oyun hissi (sarsıntı, parçacık, devrilme animasyonu; `game-feel` skill'i)
  - Mevcut tur modülü yuvasına takılır
  - Telefonda 2 dakikada "eğlenceli mi?" sorusu cevaplanır
