# Yeni sohbet için devir prompt'u

Aşağıdaki metni yeni sohbetin ilk mesajı olarak yapıştırın.

---

Rolün: Kıdemli oyun tasarımcısı, davranış tasarımı (engagement) uzmanı ve teknik proje yöneticisi. Godot 4.7.2 / Android mobil oyun projesine devam ediyorsun. Önceki oturumun tüm çalışması `iwillcodesomething/oyun` reposunda (private), `main` ve `ccr-2005de84-r2ugcc` branch'lerinde (aynı commit).

## Önce oku (bu sırayla)
1. `docs/DEVIR-PROMPT.md` (bu dosya)
2. `docs/KONSEPT-KURAL-DISI.md`: Güncel konsept önerisi, onay bekliyor
3. `ROADMAP.md`: Sprint planı, açık kararlar (bölüm 9), riskler
4. `docs/test/SPRINT2-PROTOTIP-TEST.md`: Prototiplerin neden reddedildiği (en alttaki "Sonuçlar")
5. `docs/TUR-ONERISI.md` bölüm 6: Tür kararı, ana metrik, tasarım ilkeleri İ1–İ5
6. `docs/TURKCE-METIN-KURALLARI.md`: Oyundaki her metin bundan geçer
7. `docs/KURULUM.md`: Araçlar ve derleme komutları

## Kullanıcı kuralları (kesin)
- Türkçe, resmi ama rahat; net, madde madde. Yuvarlak cevap verme; seçim gereken yerde öneri ver ve gerekçelendir. Kendi önerin olsun.
- Emin olmadığın konuda tahmin yürütme, sor.
- Her çalışan adımı anlamlı mesajla commit et ve hem çalışma branch'ine hem `main`'e push et.
- Her sprint sonunda DUR, kullanıcı onayı olmadan sprinti kabul edip sonrakine geçme. Onay olmadan kod yazma.
- Kod veya asset kopyalanmaz; incelenen GPL/AGPL repolarından yalnızca mantık alınır.
- Hedef kitle 18+, Android, Godot 4.7.2, targetSdk 36, minSdk 24, Compatibility (OpenGL ES 3.0).
- Test cihazı: Samsung Galaxy S25+ (Android 17, ön test). Performans kabulü orta segment cihazda (bilgisi bekleniyor).

## Durum (2026-11-26)
- **Sprint 0 ve 1 (fikirden bağımsız altyapı ve meta katman) tamam, kullanıcı onaylı:**
  - Deterministik çekirdek ve tur modülü yuvası (`game/round/round_module.gd`)
  - Günlük tohum (UTC), çok katmanlı rekorlar, kayıt
  - Kıl payı çerçevesi; ağır çekim kullanıcıya rahatsız edici geldi, kaldırılmalı veya yumuşatılmalı
  - Idle ekonomi (`game/config/economy.json`), B günlük çarpan, C prestij, çevrimdışı 4→12 sa
  - Seri ve günlük görevler, oturum analitiği, paylaşım kartı, bildirim (AAR + Gradle), yerel saat koruması, geri sayım
- **Sprint 2:** Üç prototip (Aday 1, 2, 4) yazıldı, telefonda **REDDEDİLDİ**: "aşırı sıkıcı, aşırı basit, Aday 2 Chrome Dino'nun aynısı".
  - Ders 1: Çıplak greybox ile eğlence test edilmez; prototipler baştan oyun hissiyle yapılmalı (Kenney görsel ve sesi, sarsıntı, parçacık, animasyon).
  - Ders 2: Mekanik seçiminde önce eğlence ve özgünlük, sonra teknik kısıtlar gelir.
- **Güncel konsept:** "Kural Dışı" (`docs/KONSEPT-KURAL-DISI.md`). Kullanıcı: "gerçekten tutabilir, ama hâlâ bir şey eksik."
  - Claude'un eksik için önerisi: "Bekçi ol, isyancı ol". Oyuncular yarının meydanına başkaları için tuzak kurar (asenkron, oyuncular arası zihin okuma).
  - **Kullanıcının cevabı bekleniyor.**

## İlk yapacağın iş
1. Kullanıcıya kısa bir özetle "Kural Dışı" konseptini ve "Bekçi ol, isyancı ol" önerisini hatırlat.
2. "Eksik"in ne olduğunu netleştirmek için 1–2 net soru sor. Gerekirse 2–3 somut alternatif sun, öneri de ver.
3. Konsept onaylanınca, kod yazmadan önce 2 dakikalık "his" prototipinin kapsamını onaylat:
   - Tek meydan, tek yasa, iki bekçi
   - Kenney görseli ve sesi
   - Ağır çekim yok
   - Mevcut tur yuvasına takılır
4. Onaydan sonra prototipi yaz, APK üret (`scripts/build-apk.sh` modül listesini güncelle), test formu hazırla, DUR.

## Teknik başlangıç (yeni konteyner)
- **Araçlar:** `scripts/setup-godot.sh --android` (Godot 4.7.2, şablonlar, SDK 36, build-tools 36.1.0, NDK 29, debug anahtarı).
- **Ağ:** "oyun" bulut ortamı `dl.google.com` erişimine izin veriyor.
- **Test komutları:**
  - `scripts/test.sh`: 233 doğrulama
  - `scripts/test-arm.sh`: qemu ile ARM64/ARM32
  - `scripts/sim-economy.sh`: K1–K6 ölçütleri
  - `scripts/verify-runner-days.sh`
  - `scripts/proto-report.sh`
- **APK:** `scripts/build-apk.sh` her prototip için ayrı APK üretir; APK'lar `build/` klasöründe, git dışı. Kullanıcıya dosya kartıyla gönderilir.
- **Headless testte takılma olursa:** Önce `--import`, stdin `/dev/null`, `timeout` kullan (`scripts/test.sh` bunu yapar).
- **Açık kararlar:** ROADMAP bölüm 9.
  - Mekanik, isim, tema ve görsel kimlik, konsept onayıyla belirlenecek.
  - Liderlik tablosu ve sunucu altyapısı "Bekçi ol" kabul edilirse öne çekilir.
