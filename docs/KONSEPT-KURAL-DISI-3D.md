# Konsept: "Kural Dışı 3D" (onaylı, 2026-11-27)

- **Durum:** Kullanıcı onayladı ("İŞTE BU MÜKEMMEL FİKİR"). 2D "Kural Dışı" his prototipi reddedildi; bkz. `docs/test/KURAL-DISI-PROTOTIP-TEST.md`.
- **Ana tema:** Absürtlük. Gerçek hayatta yapamadığın ama içinden geçen şeyler (bkz. GTA, Minecraft özgürlüğü). Abartı serbest: zabıta → polis → tank.

## Tek cümle
Her gün şehre saçma bir yasa gelir. 3 dakikada o yasayı en absürt biçimde çiğnersin, vatandaşlar seni telefonla çeker. Ne kadar çılgınsan o kadar izlenirsin; yakalanırsan video silinir.

## Çekirdek
- **Dünya:** Low-poly 3D mahalle (Kenney 3D şehir, araba, yiyecek, karakter kitleri).
- **Fiiller:** Tut, fırlat, it, zıpla, dal. Fizikli eşyalar: karpuz (parçalanır), sandık, çöp kovası, koni, sandalye, arabalar.
- **Günün yasası:** Absürt ve günlük. Yasaklı eylem çekilirken yapılırsa izlenme katlanır ama aranma seviyesi de hızlanır.
- **Skor = izlenme:** Kaos yakınındaki vatandaşlar durur, telefonu kaldırır, çeker. Kaos zinciri "canlı" videoda birikir. Kimse kovalamazken birkaç saniye sakin kalınca video yüklenir (kasaya geçer). Yakalanırsan canlı video silinir.
- **Aranma seviyesi (tırmanan absürtlük):** ★1 zabıta (yaya) · ★2 polis arabası · ★3 tank. Tankın ezdiği her şey de izlenmeye yazılır. Görünmezsen seviye zamanla düşer.
- **Günlük gündem:** Herkese aynı 3 trend görev (ör. "Karpuzu zabıtaya at", "Bir arabayı devir", "Tankı çağır").
- **Yaşayan şehir (C):** Dünün toplam kaosu bugünün yasasını ve şehrin hâlini belirler (sunucu sayacı, Sprint 4+).
- **Meta:** Takipçi = idle gelir (mevcut altyapı). Kostüm, yeni mahalle, yeni eşya açılır.
- **A ("Bekçi ol"):** İlk sezon güncellemesi (karar değişmedi).

## Onaylanan karar değişiklikleri (2026-11-27)
1. **Tur → "gün" oturumu:** 60–90 sn arkade tur yerine **3 dakikalık** oturum. Günlük tohum, rekor, idle meta aynen kalır.
2. **Kontrol:** Tek başparmak kuralı kalktı. **Sol: sanal joystick · Sağ: Tut/Fırlat ve Zıpla düğmeleri.** Kamera otomatik takip.
3. **3D:** Compatibility (OpenGL ES 3.0) devam; performans kabulü orta segment cihazda.

## Teknik not
- His prototipi Godot fiziğini (Jolt) kullanır; cihazlar arası deterministik değildir. Günlük sıralama adaleti için çözüm (ör. sunucu tarafı doğrulama yerine "en iyi video" puanı + hile sınırları) mekanik tutarsa ayrıca tasarlanır.
