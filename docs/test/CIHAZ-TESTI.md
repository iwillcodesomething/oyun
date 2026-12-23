# Meydan · cihaz testi kontrol listesi (Galaxy S25+)

Her yeni APK'da bu listeyi sırayla dene. Sorun görürsen madde numarasını yazman yeterli (ör. "B3 olmadı").
Ekran kaydı (Hızlı Ayarlar → Ekran kaydedici) en hızlı geri bildirimdir.

## A · Kurulum ve açılış
1. APK kuruluyor; simge kırmızı bantlı Meydan simgesi, adı "Meydan".
2. Uygulama 5 saniyeden kısa sürede doğrudan meydanda açılıyor (menü yok).
3. Bildirim izni sorulursa reddedebilirsin; oyun yine çalışır. (İnternet izni yok: oyun ağ kullanmaz.)
4. Telefonu yan çevirince ekran dikey kalıyor; durum çubuğu ve gezinme çubuğu gizli.

## B · Kontroller
1. Sol alttaki boş alana dokunup sürükleyince tank o yöne dönüp gidiyor; parmağı kaldırınca duruyor.
2. Joystick'i yana basılı tut: tank dönüp o yöne düz gidiyor, daire çizmiyor.
3. Parmağı kaldırınca kamera birkaç saniyede tankın arkasına geçiyor.
4. ATEŞ'e dokununca hemen atış oluyor; arka arkaya basınca yaklaşık yarım saniyede bir atıyor.
5. Sürerken aynı anda ATEŞ'e basabiliyorsun (iki parmak birlikte çalışıyor).
6. Üstteki puan alanına dokununca menü açılıyor; menü kapanınca kontroller yine çalışıyor.

7. MENÜ'de SES (AÇIK/YARIM/KAPALI) ve TİTREŞİM düğmeleri çalışıyor; atışta kısa, çöküşte uzun titreşim var.

## C · Oynanış
1. İlk atış BELEDİYE'yi vuruyor; bina büyük parçalar hâlinde çöküyor, enkaz yere yığılıyor.
2. Tank enkazın içine girebiliyor, parçaları itiyor; hiç havaya fırlamıyor, yere batmıyor.
3. Tank meydanın dışına (köşelerden) çıkamıyor; kamera hiçbir zaman binaların içine girmiyor.
4. Arabalar, tüpler, tezgâhlar vurulunca ya da üstlerine sürülünce kırılıyor ve puan veriyor.
5. Tur 2:30 sürüyor; sonunda puan özeti görünüyor; yeni tur başlatılabiliyor.
6. Dört bina yıktıktan sonra da oyun akıcı kalıyor (enkaz birikince donma yok).
7. MENÜ → MEKÂN: ÇARŞI açılıyor; ilk atış BEDESTEN'i yıkıyor, saat kulesi vurulunca devriliyor.
8. Tur sırasında ana ekrana çıkıp dönünce menü açık ve süre kaldığı yerde.
9. Bütün binaları yıkınca "DÜMDÜZ" manşeti çıkıyor ve tur birkaç saniyede bitiyor. Tur bitmeden MENÜ → ÖLÇÜMÜ KOPYALA ile metni yapıştırman yeter; kaçıncı saniyede olduğu içinde yazar.

## D · Performans ve ısı
1. Menüdeki FPS sayacını aç: normal sürüşte 55–60 arası (oyun 60'a kilitli).
2. Bina çökerken ve toz bulutunun içindeyken FPS 40'ın altına uzun süre düşmüyor.
3. Üç tur arka arkaya oyna: telefon ılık olabilir, rahatsız edecek kadar ısınmamalı; FPS ilk tura göre çok düşmemeli.
4. Oyun FPS düşerse kendiliğinden düşük grafiğe geçer (gölge basit, glow kapalı, çözünürlük %70). Bu olduysa yaz.
5. Tur bitince MENÜ → ÖLÇÜMÜ KOPYALA, sonra sohbete yapıştır. FPS, takılmalar, pil ve ısı bu metinde (1.0.1 ve sonrası).

## E · Görüntü
1. Görüntü bulanık mı? (3B sahne ekranın yaklaşık üçte ikisi çözünürlükte çizilir; bulanıksa artırılabilir.)
2. Gölgeler titriyor ya da kesik kesik mi?
3. Toz ve duman doğal mı, yoksa düz kartlar gibi mi görünüyor?
4. Gökyüzü, ufuk ve uzak binalar doğru renkte mi (siyah ya da pembe leke yok)?

## F · Kesinti
1. Oyun sırasında ana ekrana çık ve geri dön: oyun kaldığı yerden sürüyor, ses geri geliyor.
2. Ekranı kilitle ve aç: oyun çökmeden devam ediyor.
3. Bir arama ya da bildirim gelince oyun bozulmuyor.

## Ölçülen değerler (masaüstü, yazılım çizici)
- Açılışta bir karede 470 çizim çağrısı, 691 gölge çizim çağrısı, yaklaşık 690 bin üçgen.
- Parçacıklar CPU'da (CPUParticles3D), yayıcı başına 8–48 parçacık; tek özel gölgelendirici gökyüzü (bir doku okuma, kendisi bir kez hesaplanır).
- Asıl yük gölge geçişi ve enkaz sayısı (en fazla 600 parça, 200'ü fizikte uyanık). Gerçek kare süresi yalnız telefonda ölçülebilir.
