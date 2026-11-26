# Debug APK'yı telefona kurma (Samsung Galaxy S25+, Android 17)

## Dosyalar
| Dosya | Grafik arka ucu | Uygulama adı | Paket |
|---|---|---|---|
| `prototip-debug.apk` | Compatibility (OpenGL ES 3.0), varsayılan | Prototip | `org.prototip.sprint0` |
| `prototip-debug-mobile.apk` | Mobile (Vulkan), yalnızca karşılaştırma için | Prototip Vulkan | `org.prototip.sprint0.vulkan` |

- Paket adları farklı olduğu için iki APK aynı anda kurulabilir.
- Paket adı geçicidir; yayın adı Sprint 3'te belirlenecek.

## Yöntem A: Telefona dosya olarak indirip kurma (kablosuz)

1. **APK'yı telefona indir.** Claude uygulamasında, sohbete eklenen APK dosya kartına dokun ve indir. Dosya genellikle **Dosyalarım → İndirilenler** klasörüne gider.
2. **APK'yı aç.** Samsung'un **Dosyalarım** uygulamasını aç, **İndirilenler**'e gir, `prototip-debug.apk` dosyasına dokun.
3. **Bilinmeyen kaynaklardan yükleme izni:** Android "Güvenliğiniz için bu kaynaktan bilinmeyen uygulamaların yüklenmesine izin verilmiyor" uyarısı gösterir.
   - Uyarıdaki **Ayarlar** düğmesine dokun.
   - Açılan ekranda **"Bu kaynaktan izin ver"** (Allow from this source) anahtarını aç.
   - Geri tuşuyla kuruluma dön.
   - İzin, APK'yı açan uygulamaya verilir: Dosyalarım, Chrome ya da Claude.
   - Elle açmak için: **Ayarlar → Uygulamalar → (⋮) Özel erişim → Bilinmeyen uygulamaları yükle** → ilgili uygulama → **İzin ver**.
4. **Yükle**'ye dokun.
5. **Google Play Protect uyarısı:** "Uygulama taranmadı" veya "Güvenli olmayan uygulama engellendi" uyarısı çıkabilir.
   - Uyarının nedeni: Uygulama bir geliştirici (debug) anahtarıyla imzalı ve Play'den gelmiyor. Beklenen bir durumdur.
   - **Ayrıntılar → Yine de yükle** (Install anyway) seçin.
   - "Uygulamayı taramaya gönder" sorusuna **Gönderme** diyebilirsiniz.
6. **Samsung Otomatik Engelleyici (Auto Blocker):** Bu özellik açıksa bilinmeyen kaynaklardan kurulum tamamen engellenir.
   - **Ayarlar → Güvenlik ve gizlilik → Otomatik Engelleyici** yolunu izleyin, özelliği test süresince kapatın ve kurulumdan sonra tekrar açın.
   - Bu menünün adı ve yeri One UI sürümüne göre değişebilir; Android 17'deki karşılığını doğrulayamadım.
7. Kurulum bitince **Aç**'a dokunun.
8. Karşılaştırma için `prototip-debug-mobile.apk` dosyasını da aynı yolla kurun. Ana ekranda **Prototip Vulkan** adıyla görünür.

**Güvenlik notu:** Test bitince "Bu kaynaktan izin ver" anahtarını kapatmanız önerilir.

## Yöntem B: USB kablo ile (adb)
Bilgisayarınızda Android platform-tools varsa:
1. Telefonda **Ayarlar → Telefon hakkında → Yazılım bilgileri → Yapım numarası**'na 7 kez dokun. Geliştirici seçenekleri açılır.
2. **Ayarlar → Geliştirici seçenekleri → USB hata ayıklama**'yı aç.
3. Telefonu USB ile bağla, telefonda çıkan "USB hata ayıklamaya izin ver" sorusunu onayla.
4. Bilgisayarda: `adb install -r prototip-debug.apk` ve `adb install -r prototip-debug-mobile.apk`

## Kaldırma
Uygulama simgesine basılı tut → **Kaldır**. Kayıt verileri de silinir.
