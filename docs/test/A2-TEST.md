# A2 · Kontrol + araç test formu (telefon / tablet)

- **Dosya:** `absurdiye-a2-arm64.apk` (uygulama adı **Kural Dışı 3D**; öncekinin üstüne kurulur). Kurulum: `docs/test/APK-KURULUM.md`, Yöntem A.
- **Bu aşamanın soruları:** Oynamak artık rahat mı? Araç kullanmak eğlenceli mi? (Ev, meclis, kurumlar sonraki aşamalarda.)

## Yenilikler
- **Dikey ve yatay (R18):** Telefonu çevir, oyun döner. Ekran döndürme kilidi açık olmalı.
- **Araç (U5):** Bir arabanın yanına git → yeşil **BİN**. Joystick'i gitmek istediğin yöne çek; araba o yöne döner ve hızlanır. Ters yöne çekersen geri vites. **KORNA** vatandaşları çağırır. **İN** ile in.
  - Yayalara ve botlara çarparsan devrilirler; binalara hızlı çarparsan hasar verirsin.
  - **Polis arabasını kaçır:** kovalayan polis arabasının yanına gidip BİN.
  - **Tankı kaçır:** ★3'te gelen tankın yanına gidip BİN. Ana düğme **ATEŞ** (karpuz topu, otomatik nişan). Binaya dalarsan bina çöker.
  - **Başkan tankı:** Başkan olunca sarayın önüne sana ait bir tank gelir.
- **Otomatik nişan:** Elinde eşya varken öndeki en yakın hedefin üstünde kırmızı halka çıkar; AT onu hedefler.
- **Radar (R19):** Sağ ortada. Yukarı = baktığın yön. Altın kare saray, mavi polis, kırmızı tank, pembe botlar (altın: başkan), yeşil kare binilebilir araç.
- **POV (R19):** Dikeyde görüş açısı genişledi (~88°); takipçiler arkana dizilir.
- **Kamera:** Sağ yarıda sürükle → döndür. Araçtayken bir süre dokunmazsan kamera aracın arkasına geçer.
- **FPS:** Sol altta küçük. Takılma olursa o anki değeri yaz.

## Sorular
| # | Soru | Cevap |
|---|---|---|
| E1 | Eğlence (1–5) | |
| K1 | Kontrol artık rahat mı? (1–5) En çok ne zorladı? | |
| K2 | Yatayda mı dikeyde mi oynadın? İkisi de düzgün mü? (tablette de denediysen yaz) | |
| K3 | POV'da artık etrafı görebiliyor musun? | |
| A1 | Araba sürmek kolay ve keyifli mi? (1–5) | |
| A2 | Polis arabası / tank kaçırabildin mi? Tank sürmek nasıldı? | |
| A3 | Otomatik nişan işe yaradı mı? | |
| R1 | Radar yön bulmaya yardım etti mi? | |
| D1 | FPS kaç civarı? Takılma var mı (kalabalık, patlama, yıkım)? | |
| X1 | Hata, donma, çökme | |

---

## Sonuçlar: 2026-11-27 · kullanıcı testi (telefon + tablet)
**Kullanıcının kendiliğinden bildirdikleri:**
- Sadece tablette oynanabilir olmuş; **telefonda yönetmek çok zor**.
- **Zabıta her şeye 5 sn'de bir geliyor, hiçbir şey yapmasam bile.**
- **Yasak değilken dans ediyorum, yine de yakalıyor.**
- **Darbeyi nasıl yapacağımı anlamadım; "halkayı tut" ne demek?**
- Arayüz hâlâ biraz dandik; neredeyse tüm tuşlar.

**Soru cevapları:**
| Soru | Cevap |
|---|---|
| E1 Eğlence | **1–2** |
| A1 Araç | "Araba mı sürebiliyorduk? Oyun bozuk olunca mekanik anlamında yapamadım." (özellik keşfedilemedi) |
| K1 Telefon | Düğmeler küçük · Çok fazla düğme · Kamera/bakma zor · Joystick zor |
| K3/R1 POV ve radar | İkisi de işe yaramadı |

**Claude'un kök neden tespiti (kod incelemesi):**
1. Zabıta: Botların tekmelediği eşyaların çarpışmaları da oyuncunun "kaosu" sayılıyor; ısı (aranma) oyuncuya yazılıyor. Hiçbir şey yapmasan da botlar yüzünden zabıta geliyor. (Hata)
2. Yasal dans: Dans yasak değilken de az da olsa ısı veriyordu; birikince zabıta geliyor. (Tasarım hatası)
3. Darbe: "Halka" yalnızca yerde soluk bir daire; ne yapılacağı ekranda adım adım söylenmiyor.
4. Telefon: Düğmeler ve yazılar telefon ekranında çok küçük/kalabalık; tek elde 6+ düğme.
5. Arayüz: Düz renkli daireler ve metin etiketleri; ikon ve tutarlı görsel dil yok.
6. Keşfedilebilirlik: Araç gibi özellikler oyunun içinde öğretilmiyor; "BİN" düğmesi yalnızca arabanın 4 m yakınında çıkıyor. Oyuncu var olduğunu bilmiyor.
7. Süreç: Claude her aşamada özellik ekledi ama telefonda oynanabilirliği doğrulamadı (yalnızca masaüstü ekran görüntüsü). Özellik eklemek durdurulmalı, önce temel çalışmalı.
