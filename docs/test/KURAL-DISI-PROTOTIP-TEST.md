# Kural Dışı · his prototipi test formu (telefon)

- **Amaç:** Tek soru: **2 dakikada "eğlenceli mi, bir tur daha?"** Cila, denge ve meta katman bu testin konusu değil.
- **Cihaz:** Samsung Galaxy S25+ (Android 17), ön test.
- **Dosya:** `prototip-kural-disi.apk` → uygulama adı **Kural Dışı**. Kurulum: `docs/test/APK-KURULUM.md`. Eski adaylarla aynı anda kurulabilir.
- **Açılış:** Uygulama üretim ekranında açılır. **Serbest tur** ile oyna.

## Nasıl oynanır (oyunda da ilk 2,5 sn yazar)
1. **Sürükle, bırak, fırla.** Ekranın herhangi bir yerinden parmağını sürükle. Karakter sürüklediğin **yöne** fırlar. Sürükleme uzadıkça güç artar.
2. **Kaos çıkar.** Sandık, saksı, varil, meyve tezgâhı. Zincirleme çarpışma kombo yapar (×4'e kadar).
3. **Günün yasası: güvercinleri korkutmak suç.** Güvercin korkutmak en çok puanı verir, en çok da gürültüyü yapar.
4. **Puan önce sabıkadır.** Kafanın üstündeki sarı çantada birikir, henüz senin değildir.
5. **Çalıya dal, kasaya koy.** Yeşil halkalı çalıya girince sabıka kasaya geçer. Kullanılan çalı 7 sn dinlenir (gri halka).
6. **Bekçiler:**
   - **Gözcü** (üstte) yerinden kıpırdamaz, sağa sola bakar.
   - **Devriye** çeşmenin çevresinde dolaşır, gürültüye gider.
   - Sabıkan varken koniye girersen "?" dolar. Dolunca "!" olur ve kovalar. Yakalanırsan çantadaki her şey gider.
   - Çantan boşsa sana dokunmazlar.
7. **60 sn.** Süre bitince çantada kalan sayılmaz. Skor = kasa.

**Bilinçli olarak YOK:** Ağır çekim, menü cilası, müzik, meta bağlantısının yeniden tasarımı, ikinci meydan.

## Sorular (en az 5 tur oynadıktan sonra)

| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | |
| E2 | 5. turdan sonra "bir tur daha" oynamak istedin mi? (evet/hayır) | |
| E3 | Kaç tur oynadın, toplam kaç dakika? | |
| B1 | **Çekirdek karar:** "Bir şey daha kırayım mı, yoksa şimdi çalıya mı kaçayım?" gerilimini hissettin mi? (1–5) | |
| B2 | Yakalanıp çantayı kaybedince ne hissettin? (haksızlık / "bir daha" / umursamadım) | |
| B3 | Bekçilerin nereye baktığını okuyup zamanlama yapabildin mi? (evet/kısmen/hayır) | |
| B4 | Bekçiler çok mu kolay, çok mu zor? (kolay/iyi/zor) | |
| H1 | Fırlatma kontrolü (1–5). Yön ve güç istediğin gibi mi? | |
| H2 | Çarpma, kırılma, sarsıntı ve ses tatmin edici mi? (1–5) | |
| H3 | Güvercin korkutmak keyifli mi? Yasa fikri komik/anlamlı geldi mi? | |
| H4 | Kalp atışı ve kızaran kenar tehlikeyi hissettirdi mi? Rahatsız etti mi? | |
| H5 | En çok hoşuna giden an | |
| H6 | En çok sıkan veya kafa karıştıran an | |
| Ö1 | Kuralı açıklama okumadan anladın mı? (evet/kısmen/hayır) | |
| Ö2 | Sprint 2 prototipleriyle kıyasla: daha iyi / aynı / daha kötü | |
| D1 | Dokunuşta gecikme, takılma veya FPS düşüşü var mı? | |
| X1 | Hata, donma, çökme (varsa kısaca) | |

## Karar kuralı (Claude'un önerisi)
- **E1 ≥ 4 ve E2 = evet:** Mekanik tutuldu. Sprint 3'te tamsayı fizik (günlük sıralama adaleti), ikinci yasa ve C (yaşayan şehir) sayaç taslağı.
- **E1 = 3 veya B1 ≤ 2:** Çekirdek doğru, ayar yanlış. Cevaplara göre bekçi zorluğu, puanlar ve çalı sayısı ayarlanır, aynı prototip yeniden test edilir.
- **E1 ≤ 2:** Fırlatma fiili veya bakış açısı sorgulanır. Kod yazılmadan önce yeni seçenekler sunulur.

---

## Sonuçlar: 2026-11-27 · S25+ · kullanıcı testi (arm64 APK)
- **Genel:** "Biraz daha iyi" (Sprint 2'ye göre). Ama hâlâ **sıkıcı**.
- **His:** "Çok dandik bir uygulama hissi veriyor." Kullanıcı bunu kısmen prototip olmasına bağlıyor.
- **Format:** "Konuştuğumuz TAM oyun formatında değil."
- **Döngü:** "Sürekli güvercin toplamak???" Tek baskın strateji ortaya çıktı.
- **Karar:** Mekanik bu hâliyle kabul edilmedi. Kod yazılmadan önce yön yeniden belirlenecek.

**Kök neden değerlendirmesi (Claude):**
1. **Yasa hedefe dönüştü:** Güvercin başına 100 × kombo puanı, yasayı bir ikilem olmaktan çıkarıp toplanacak bir nesneye çevirdi. Yasa çiğnemenin anlamı "yasak bir şeyi bekçinin burnunun dibinde yapmak" olmalıydı; bu prototipte "güvercine çarp" oldu.
2. **Hedef çeşitliliği yok:** 60 saniye boyunca aynı eylem. Komik, özgül görevler ("bekçinin şapkasını çeşmeye düşür") ve tırmanan bir yay (küçük şaka → meydan isyanı) yok.
3. **Tam format eksik:** Günün değişen yasası, şehrin tepkisi (C), ilerleme, karakter ve kimlik yok. Tek ekranlık deneme, oyun değil mini oyun gibi duruyor.
4. **Ucuz his:** Varsayılan font, sabit kamera, animasyonsuz karakterler, müzik ve kalabalık yok.
