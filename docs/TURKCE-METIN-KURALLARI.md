# Türkçe Metin Kuralları

Bu dosya `humanizer` ve `stop-slop` skill'lerinin Türkçe tamamlayıcısıdır. Oyundaki her metin bu kurallardan geçer: arayüz, tur sonu ekranı, bildirim, paylaşım kartı, mağaza açıklaması, gizlilik metninin sade özeti.

## Akış

1. **Yaz.** Kısa ve sesli okunabilir yaz.
2. **humanizer:** Dilden bağımsız kalıpları uygula.
   - Abartı
   - Zorlama üçlüler
   - "X değil, Y" kalıbı
   - Etkileyici görünmek için yazılmış kapanış cümleleri
3. **stop-slop:** Klişe açılış ve kapanışları, dolgu kelimeleri temizle.
4. **Bu dosya:** Türkçeye özgü kalıpları tara (bölüm 2 tablosu, bölüm 3 kontrol listesi).
5. **Sesli oku.** Bir arkadaşa mesaj atarken böyle yazar mısın? Yazmazsan yeniden yaz.

## 1. Temel ilkeler

- **Hitap:** Oyuncuya her yerde **"sen"** diye hitap et. "Siz" yalnızca hukuki metinlerde kullanılır.
- **Fiil:** Etken fiil kullan. Metni yapan özne oyuncu ya da oyundur.
- **Uzunluk:**
  - Arayüz düğmesi: en fazla 2 kelime
  - Bildirim: en fazla 60 karakter
  - Tur sonu mesajı: en fazla 6 kelime
- **Sayı biçimi (Türkçe yazım kuralları):**
  - Binlik ayırıcı nokta: 3.420
  - Ondalık ayırıcı virgül: 1,8
  - Yüzde işareti başta: %40
- **Ünlem:** Bir ekranda en fazla 1 ünlem. Emoji en fazla 1 adet ve yalnızca paylaşım kartında.

## 2. Kalıp listesi (öncesi → sonrası)

### 2.1 "-mektedir / -maktadır" yığılması
Resmi yazışma ve makine çevirisi kokar. Oyun dilinde geniş zaman veya şimdiki zaman kullan.

| Önce | Sonra |
|---|---|
| Günlük meydan okuma her gün yenilenmektedir. | Günlük meydan okuma her gün yenilenir. |
| Üretiminiz çevrimdışıyken de devam etmektedir. | Sen yokken de üretim sürüyor. |
| Bu tur hesaplanmaktadır, lütfen beklenmektedir. | Hesaplanıyor… |

### 2.2 Abartı zarfları: "oldukça", "son derece", "büyük ölçüde", "inanılmaz"
Bilgi vermez, sesi yapaylaştırır. Ya sayı ver ya da sil.

| Önce | Sonra |
|---|---|
| Oldukça iyi bir skor elde ettin! | 3.420. Dünkünden 600 fazla. |
| Bu bölüm son derece zorlu olacak. | Bu bölüm zor. |
| Kombo sistemi skorunu büyük ölçüde artırır. | Kombo skorunu 3 katına çıkarır. |
| İnanılmaz bir performans sergiledin! | Haftanın en iyisi. |

### 2.3 Cümle başı resmi bağlaçlar
"Bununla birlikte", "Ayrıca", "Öte yandan", "Sonuç olarak", "Dolayısıyla", "Nitekim", "Bu bağlamda" gibi. Oyun metni iki cümleden uzun olmaz; bağlaç gerekmez.

| Önce | Sonra |
|---|---|
| Ayrıca, günlük görevleri tamamlayarak ödül kazanabilirsin. | Günlük görevler ödül verir. |
| Sonuç olarak, serin 5 güne ulaştı. | Seri: 5 gün. |
| Öte yandan, prestij yaparak kalıcı bonus elde edebilirsin. | Prestij yap, kalıcı bonus al. |

### 2.4 Çeviri kokan fiiller
| Kalıp (İngilizce kökü) | Önce | Sonra |
|---|---|---|
| "deneyimlemek" (experience) | Yeni modu deneyimle! | Yeni modu dene. |
| "gerçekleştirmek" (perform) | Prestij işlemini gerçekleştir. | Prestij yap. |
| "sahip olmak" (have) | 3 dondurucuya sahipsin. | 3 dondurucun var. |
| "sağlamak" (provide) | Bu güçlendirme ek süre sağlar. | +5 saniye. |
| "keşfetmek" (explore / dive into) | Yeni dünyaları keşfet! | Yeni bölüm açıldı. |
| "bir sonraki seviyeye taşı" (take to the next level) | Becerini bir sonraki seviyeye taşı! | Daha hızlı tur açıldı. |
| "-e adım at" (step into) | Meydan okumaya adım at! | Bugünün turu hazır. |
| "yolculuk" (journey) | Prestij yolculuğun başlıyor! | İlk prestij açıldı. |

### 2.5 "Sadece X değil, aynı zamanda Y" / "X değil, Y"
İngilizce "not only… but also" kalıbı. Tek ve net bilgi ver.

| Önce | Sonra |
|---|---|
| Bu sadece bir oyun değil, aynı zamanda bir beceri testi. | Refleks oyunu. 60 saniye. |
| Bu bir yenilgi değil, yeni bir başlangıç! | Rekora 120 puan kaldı. |

### 2.6 Zorlama üçlüler
Üç sıfat veya üç isim art arda geliyorsa birini, çoğu zaman ikisini sil.

| Önce | Sonra |
|---|---|
| Hızlı, eğlenceli ve bağımlılık yapan bir deneyim! | 60 saniyelik turlar. |
| Hızını, dikkatini ve refleksini test et. | Refleksini test et. |

### 2.7 Edilgen ve "-ebilmek" yığılması
| Önce | Sonra |
|---|---|
| Ödüller ana ekrandan toplanabilir. | Ödülünü ana ekrandan al. |
| Ayarlar menüsünden bildirimler kapatılabilmektedir. | Bildirimleri Ayarlar'dan kapat. |
| Skorun arkadaşlarınla paylaşılabilir. | Paylaş |

### 2.8 Uzun isim tamlaması zinciri
| Önce | Sonra |
|---|---|
| Oyun deneyiminin iyileştirilmesinin sağlanması amacıyla veri toplanır. | Oyunu iyileştirmek için hangi turları oynadığını kaydediyoruz. |
| Günlük çarpan değerinin hesaplanması işlemi | Bugünkü çarpan |

### 2.9 Pazarlama sıfatları: "eşsiz", "benzersiz", "muhteşem", "harika bir deneyim"
| Önce | Sonra |
|---|---|
| Eşsiz bir oyun deneyimine hazır ol! | (Sil. Ekran zaten oyunu gösteriyor.) |
| Muhteşem ödüller seni bekliyor! | 7. gün ödülü: 1 dondurucu. |

### 2.10 Klişe açılış ve kapanışlar
"Hazır mısın?", "Hadi başlayalım!", "Unutma ki…", "Haydi!" ile her ekranı açmak; "Her tur yeni bir fırsat!" ile kapatmak.

| Önce | Sonra |
|---|---|
| Hazır mısın? Hadi başlayalım! | Başla |
| Unutma ki pratik mükemmelleştirir! | (Sil.) |
| Her tur yeni bir fırsat! | Tekrar |

### 2.11 Gereksiz "bir"
İngilizcedeki "a/an" çevirisi.

| Önce | Sonra |
|---|---|
| Bu bir harika skor! | Harika skor. |
| Yeni bir rekor kırdın! | Yeni rekor. |

### 2.12 Genelleme eki "-dır/-dir" fazlalığı
| Önce | Sonra |
|---|---|
| Kombo, skor kazanmanın en iyi yoludur. | Kombo yap, skor katlansın. |
| Seri, her gün oynayınca artmaktadır. | Her gün oyna, seri artsın. |

### 2.13 "-ki" ve İngilizce söz dizimi
| Önce | Sonra |
|---|---|
| Biliyor muydun ki kombo süre kazandırır? | Kombo süre kazandırır. |
| Görünüyor ki bugün formdasın! | Bugün 3 rekor. |

### 2.14 Başlıkta Her Kelimeyi Büyük Yazmak (Title Case)
Türkçede başlıklarda yalnızca ilk kelime ve özel adlar büyük harfle başlar.

| Önce | Sonra |
|---|---|
| Günlük Meydan Okuma Sonuçları | Günlük meydan okuma |
| Prestij Yap Ve Güçlen | Prestij |

### 2.15 Uzun çizgi (—) ve noktalı virgül
İngilizce yazıda yaygın, Türkçe arayüz metninde yapay durur. Nokta kullanıp cümleyi böl.

| Önce | Sonra |
|---|---|
| Rekorunu kırdın — tebrikler! | Rekor kırdın. |
| Serin bitti; yarın yeniden başla. | Serin bitti. Yarın yeniden başla. |

### 2.16 Baskı ve suçlama dili (bildirimler)
Mağaza politikası ve itibar riski taşır. Bkz. ROADMAP 5.3 ve ANALIZ 4.

| Önce | Sonra |
|---|---|
| Seni özledik 😢 Neredesin? | Bugünün turu hazır. |
| Serini kaybetmek üzeresin!!! Hemen gel! | Serin 3 saat sonra bitiyor. |
| Son şans! Bu fırsat bir daha gelmeyecek! | Etkinlik pazar 23.59'da bitiyor. |

### 2.17 Kesme işareti ve ek hataları
| Önce | Sonra |
|---|---|
| Godot da | Godot'da |
| % 40'lık indirim | %40'lık indirim |
| 3,420 puan | 3.420 puan |

### 2.18 Sen/siz karışıklığı
| Önce | Sonra |
|---|---|
| Rekorunu kırdınız, tebrikler! | Rekor kırdın. |
| Lütfen tekrar deneyin. | Tekrar dene. |

## 3. Hızlı tarama listesi

Bu kelime veya ekler bir metinde geçiyorsa yeniden yazılır. Liste ileride metin denetim betiğine dönüştürülebilir. Betik kod olduğu için onayınızla yazılır.

- `-mektedir`, `-maktadır`, `-ilmektedir`, `-ılmaktadır`
- `oldukça`, `son derece`, `büyük ölçüde`, `önemli ölçüde`, `inanılmaz`, `muhteşem`, `eşsiz`, `benzersiz`
- `Bununla birlikte`, `Ayrıca,`, `Öte yandan`, `Sonuç olarak`, `Dolayısıyla`, `Nitekim`, `Bu bağlamda`, `söz konusu`
- `deneyimle`, `gerçekleştir`, `sahip ol`, `sağla`, `keşfet`, `yolculuk`, `bir sonraki seviye`, `adım at`
- `sadece … değil`, `aynı zamanda`
- `Hazır mısın`, `Hadi`, `Haydi`, `Unutma ki`
- `—`, `;`
- `siz`, `-iniz`, `-ınız` (hukuki metinler hariç)
- Birden fazla `!` veya emoji

## 4. Hızlı karar testi

Bir metni yayınlamadan önce üç soru sor:

1. Bu metni bir arkadaşıma mesajla atar mıydım?
2. Sayı verebiliyorsam sıfat mı kullandım?
3. Bir kelimeyi silince anlam kayboluyor mu? Kaybolmuyorsa sil.
