# Kural Dışı 3D · his prototipi test formu (telefon)

- **Amaç:** "Absürt özgürlük + izlenme + tırmanan aranma" eğlenceli mi, bir gün daha oynatıyor mu?
- **Cihaz:** Samsung Galaxy S25+ (Android 17), ön test.
- **Dosya:** `kural-disi-3d-arm64.apk` (yalnızca 64 bit; S25+ için yeterli). Uygulama adı **Kural Dışı 3D**. Kurulum: `docs/test/APK-KURULUM.md`, Yöntem A.
- **Açılış:** Uygulama üretim ekranında açılır. **Serbest tur** ile oyna.

## Nasıl oynanır
- **Sol başparmak:** Ekranın sol tarafında herhangi bir yere bas ve sürükle. Joystick orada açılır.
- **TUT / AT** (sarı): Yakındaki eşyayı kafanın üstüne kaldır. Tekrar bas: fırlat.
- **ZIPLA** (mavi).
- **DANS** (pembe): Günün yasası "sokakta dans etmek yasak". Dans ettiğin her saniye izlenme ×2, ama aranman da hızlanır.
- **İzlenme:** Kaos çıkarınca yakındaki vatandaşlar durur, telefonu kaldırır ("● REC"). Ne kadar çok kişi çekerse o kadar izlenme.
- **Canlı video:** İzlenme önce "CANLI" olarak birikir. Kimse seni kovalamazken 3,5 sn sakin kalırsan video yüklenir ve İZLENME'ye geçer.
- **Aranma:** ★1 zabıta (koşarak gelir) · ★2 polis arabası (hızlı ama geniş döner, yana kaç) · ★3 tank (yavaş, önüne çıkanı devirir, karpuz topu atar). Yakalanırsan canlı video silinir.
- **Gündem:** Sağ üstteki 3 görev. Her biri +30B.
- **Süre:** 3 dakika. Süre bitince kovalanıyorsan canlı video yüklenmez.

**Bilinçli olarak YOK:** Menü ve meta ekranının yeni tasarımı, kostüm, ikinci mahalle, yaşayan şehir (C), ağır çekim.

## Sorular (en az 2 gün oturumu oynadıktan sonra)

| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | |
| E2 | 2. oturumdan sonra "bir gün daha" oynamak istedin mi? (evet/hayır) | |
| A1 | Absürtlük: Gülümsediğin veya "bunu da mı yapabiliyorum" dediğin an oldu mu? Hangisi? | |
| A2 | Tank geldiğinde ne hissettin? (komik / gergin / umursamadım / hiç gelmedi) | |
| İ1 | İzlenme fikri (vatandaşların çekmesi) anlaşıldı mı, motive etti mi? (1–5) | |
| İ2 | "Yükleneceğim mi, yakalanacak mıyım" gerilimi oldu mu? (1–5) | |
| K1 | Joystick ve düğmeler (1–5). Ne zorladı? | |
| K2 | Kamera açısı ve uzaklığı rahat mı? | |
| H1 | Çarpma, karpuz patlaması, sarsıntı ve ses tatmin edici mi? (1–5) | |
| H2 | Görsel olarak hâlâ "dandik" his var mı? Varsa en çok nerede? | |
| H3 | En çok hoşuna giden an | |
| H4 | En çok sıkan veya kafa karıştıran an | |
| D1 | Takılma, FPS düşüşü, ısınma var mı? | |
| X1 | Hata, donma, çökme (varsa kısaca) | |

## Karar kuralı (Claude'un önerisi)
- **E1 ≥ 4 ve E2 = evet:** Yön tuttu. Sonraki sprint: ikinci yasa ve gündem havuzu, kostüm/meta bağlantısı, görsel kimlik (menü, karakter seçimi), performans ölçümü (orta segment).
- **E1 = 3:** Çekirdek doğru, ayar yanlış. Cevaplara göre kontrol, kamera, aranma eşikleri ve izlenme değerleri ayarlanır.
- **E1 ≤ 2:** Kod yazmadan önce hangi absürt anın eksik olduğu konuşulur.

---

## Sonuçlar: 2026-11-27 · S25+ · kullanıcı testi (arm64 APK)
| # | Cevap |
|---|---|
| E1 Eğlence | **3** (fena değil) |
| E2 Bir gün daha | "Şu an hâlâ prototip olduğu için eksikler var. Biraz sonra ekleme vereceğim, o hâliyle oyun daha da eğlenceli olacak." |
| A2 Tank | Pek etki uyandırmadı. Zabıtadan da genelde kaçamıyorsun, hep senden hızlı. Polis arabası sadece kovalıyor. |
| İ1 İzlenme | Vatandaşlar sadece NPC gibi dolaşıyor, dikkat çekmiyor, etkisi büyük değil "ama iyi". Bazı zabıtalar duvara toslayıp takıldı (bug). |
| İ (ek) | "Sadece video çekmek için gelirse tuhaf olur. Neyin videosunu çektiğine bağlı da değişebilmeli." |
| K1 Kontrol | Düğmeler kötü yerde |
| K2 Kamera | Çok yakın |
| H2 Görsel | Hâlâ "dandik" his var |
| D1 Performans | Ara ara takılıyor |

**Karar:** Kullanıcı revizyon listesi verecek ("şimdi revizyon vereceğim, çok daha saracak oyun"). Kod, revizyon gelene kadar bekler.

**Claude'un notları (revizyonla birlikte ele alınacak):**
1. Zabıta hızı (6,2) oyuncuya (7,5) fazla yakın; ivme ve kayma yüzünden pratikte kaçılamıyor.
2. Polis ve tank yalnızca düz kovalıyor; davranış çeşitliliği yok (pusu, barikat, megafon, tankın şov anları).
3. Vatandaş tepkisi tek tip (dur, çek). Olaya göre farklı tepki yok (alkış, kaçış, kavga, viral kalabalık).
4. Zabıta duvara takılıyor: navigasyon ağı yok; NavigationRegion3D veya basit engelden kaçınma gerekir.
5. Kamera uzaklaştırılacak; düğmeler yeniden yerleştirilecek.
6. Takılma: büyük olasılıkla patlama/karpuz dilimi sayısı, gölge ve yeni CPUParticles3D örnekleri; havuzlama ve gölge mesafesi ayarı.
