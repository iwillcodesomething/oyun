# Sprint 0 otomatik test raporu (2026-11-26)

Kullanıcı cihazda test yapamadığı için Sprint 0 kabulü otomatik testlerle yapıldı. Bu ortamda Android emülatörü çalıştırılamıyor: KVM yok. Bunun yerine telefon işlemci mimarileri kullanıcı kipi emülasyonuyla (qemu) test edildi.

## Yapılan testler

| # | Test | Ortam | Sonuç |
|---|---|---|---|
| 1 | Headless birim testleri (71 doğrulama) | Linux x86_64, Godot 4.7.2 | Geçti |
| 2 | Aynı testler | **ARM64** (arm64-v8a; S25+ ve orta segment telefonların mimarisi), qemu-aarch64 | Geçti |
| 3 | Aynı testler | **ARM32** (armeabi-v7a; eski telefonlar), qemu-arm | Geçti |
| 4 | Determinizm referansı: skor 740, karma 1389940746 | x86_64, ARM64, ARM32 | Üçünde de aynı |
| 5 | APK içeriği (derlenmiş bytecode) ayrı çalıştırıldı | APK'dan çıkarılan `assets/` | Ana sahne yüklendi; determinizm eşleşti; hata yok |
| 6 | APK manifest doğrulaması (aapt2) | — | minSdk 24, targetSdk 36, arm64-v8a + armeabi-v7a, debug imzalı |
| 7 | Arayüz duman testi: tam tur otomatik oynandı, ekran görüntüleri incelendi | Sanal ekran (xvfb), Compatibility arka ucu | Geçti |
| 8 | Telefonda açılma (kullanıcı bildirimi: "çalışıyor") | Galaxy S25+, Android 17 | Geçti |

Tekrar üretmek için: `scripts/test.sh` ve `scripts/test-arm.sh`.

## Kod incelemesinde bulunan ve düzeltilen hatalar
1. **Kıl payı etiketinde "%100":** Bölgenin 1/1000'den daha yakınında ıskalanınca etiket "%100" gösterebiliyordu. Bölge dışı en fazla %99 gösterilecek şekilde sınırlandı; test eklendi.
2. **Kayıt dosyasında hatalı tipli alan:** Örneğin `"progress": 5` gibi bir değer geri yüklemede çalışma hatasına yol açabiliyordu. Bu tür alanlar artık varsayılana onarılıyor; test eklendi.

## İncelemede bulunan, sonraki sprintlere bırakılan konular
| Konu | Etki | Plan |
|---|---|---|
| Tur süresi ölçümü, uygulama arka plana gittiğinde de sayıyor | Ana metrik (oynama süresi) şişebilir | Sprint 1 oturum ölçümünde ön plan/arka plan olaylarıyla düzeltilecek |
| Günlük tur UTC gece yarısında değişir (Türkiye'de 03.00) | Ürün kararı | Açık karar olarak eklendi |
| Cihaz saati değiştirilerek başka günün turu oynanabilir | Yerel rekorlar etkilenir; sıralama yok | Risk T4; sunucu saati Sprint 4 (liderlik tablosu) ile |
| Ekran çentiği/kamera deliği için güvenli alan yok | Üst kenar yakınındaki arayüz kesilebilir | Sprint 4 görsel kimlikle (`game-ui-ux`) |
| Ölçüm ekranındaki bellek değeri yalnızca debug derlemede anlamlı | Ölçüm | Debug APK ile ölçülür; not düşüldü |
| "Açılış → ilk sahne" süresi motor başlangıcından ölçülür, işletim sistemi süreç başlangıcını içermez | Ölçüm sapması | Orta segment testinde `adb shell am start -W` ile ölçülecek |

## Doğrulanamayanlar
- **Grafik arka ucu karşılaştırması** (Compatibility ve Vulkan): Gerçek GPU gerekir. Karar zaten Compatibility olarak onaylı; karşılaştırma orta segment cihaz testine veya Sprint 4 Firebase Test Lab taramasına bırakıldı.
- **Gerçek cihaz performansı:** Kare hızı, bellek ve ısınma ölçümleri yapılamadı. Performans kabulü orta segment cihaz testine bağlı kalıyor.
