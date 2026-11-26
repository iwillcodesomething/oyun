# Tur mekaniği adayları

- **Tarih:** 2026-11-26
- **Bağlam:** ROADMAP.md, tür 1 + 3, bağlama modeli B + C.
- **Durum:** Seçim bekleniyor. Bu dosyadaki hiçbir aday sabit değildir.
- **Benzer oyunlar:** Yalnızca karşılaştırma içindir. Kod, asset, isim veya görünüm alınmaz.

## Ortak kriterler

| # | Kriter |
|---|---|
| K1 | Tek başparmakla oynanabilir |
| K2 | Bir tur 30–90 saniye sürer |
| K3 | Tamamen beceriye dayalı; şansa dayalı değil |
| K4 | Kıl payı kaçırma (near-miss) anı oyuncuya açıkça görünür |
| K5 | Sonuç paylaşılabilir bir karta dönüştürülebilir |
| K6 | Günlük tohumla her gün farklı ama herkes için aynı içerik üretebilir |

**Ortak teknik not (K3 + K6):** Günlük tohumla üretilen içerik herkes için aynıdır. Ancak "herkes için adil" olması için oyun simülasyonunun cihazdan bağımsız deterministik olması gerekir. Godot'nun fizik motoru platformlar arası deterministik değildir. Bu nedenle tüm adaylarda hareket, fizik motoru yerine sabit adımlı kendi basit hesabımızla yapılmalıdır. Aday 3 bu açıdan en riskli olandır.

**Durum işaretleri:** ✅ uyar · ⚠️ şartlı uyar · ❌ uymaz

---

## Aday 1: Tutturamazsan Düşersin (zamanlamalı tırmanış)

> **Yorum notu:** Bu ismin sizin kafanızdaki mekaniği bana tanımlanmadı. Aşağıdaki tanım isimden yaptığım yorumdur. Farklıysa düzeltmenizi isterim.

**Tanım:**
- Karakter, iki yana salınan platformların üzerinden yukarı tırmanır.
- Oyuncu, platform tam altındayken ekrana dokunarak zıplar.
- Erken veya geç dokunuş, platformun kenarına basmaya ve kısmi kayba ya da düşmeye yol açar. Tam isabet kombo zincirini büyütür.
- Tur 60 saniyedir; hedef olabildiğince yükseğe çıkmaktır.

| Kriter | Uyum | Not |
|---|---|---|
| K1 | ✅ | Tek dokunuş |
| K2 | ✅ | 60 sn süre; düşüş turu erken bitirir, ortalama 30–60 sn |
| K3 | ✅ | Platform hızı ve salınımı deterministik; tek değişken oyuncunun zamanlaması |
| K4 | ✅ | En güçlü aday: kenara basma anı yavaşlatılarak gösterilir ("%94 isabet"). Tur sonunda "rekora 3 kat kaldı" |
| K5 | ✅ | Kule silüeti + yükseklik + isabet şeridi (tam / kenar / kaçırma ızgarası) |
| K6 | ✅ | Tohum her katın salınım hızını, genişliğini ve yönünü belirler |

**B + C bağlantısı:**
- **B (günlük çarpan):** Günün en yüksek tırmanışı → idle üretim çarpanı.
- **C (prestij için tur hedefleri):** "10 tam isabet üst üste", "hiç düşmeden 40 kat", "60 sn'de 80 kat".
- **Prestij ile açılan kural varyasyonları:** iki platformlu katlar, ters yönlü salınım, kırılgan platform.

**Sprint 0 zorluğu:** Düşük.
- Tek sahne, basit kinematik hareket, tek giriş.
- Asset ihtiyacı minimum.

**Benzer başarılı oyunlar:**
- Stack (Ketchapp): zamanlamalı istifleme
- Tower Bloxx (Digital Chocolate): sallanan blok bırakma

**Risk:** Tür kalabalık; farklılaşma tur cilasına ve meta katmana bağlı.

---

## Aday 2: Tek dokunuşlu ritim koşusu

**Tanım:**
- Karakter sabit hızla sağa koşar. Oyuncu dokunarak zıplar, basılı tutarak daha yükseğe çıkar.
- Engel dizilimi günlük tohumla üretilen, sabit tempolu bir parkurdur.
- Her denemede parkur aynı olduğu için oyuncu ezberler ve ustalaşır.
- Tur, parkuru bitirmek (yaklaşık 60–90 sn) ya da düşmekle sona erer.

| Kriter | Uyum | Not |
|---|---|---|
| K1 | ✅ | Dokun / basılı tut |
| K2 | ✅ | Parkur uzunluğu 60–90 sn'ye ayarlanır; düşüş erken bitirir |
| K3 | ✅ | Parkur sabit, şans yok |
| K4 | ✅ | İlerleme yüzdesi: "%97'de düştün". Bu oran kıl payını sayıyla gösterir |
| K5 | ✅ | Parkur şeridi + düşülen noktaların ısı haritası + yüzde |
| K6 | ⚠️ | Tohum parkur üretir. Ancak her parkurun geçilebilir olması üretim sırasında otomatik doğrulanmalıdır (çözücü / bot gerekir) |

**B + C bağlantısı:**
- **B (günlük çarpan):** Günlük parkurda ulaşılan en yüksek yüzde ve süre → çarpan.
- **C (prestij için tur hedefleri):** "Bir parkuru %100 bitir", "hatasız bitir", "3 farklı günün parkurunu bitir".
- **Prestij ile açılan varyasyonlar:** yerçekimi tersine dönen bölümler, hız değişimi, çift zıplama.

**Sprint 0 zorluğu:** Orta.
- Hareket kolay; asıl iş, adil parkur üreten jeneratör ve geçilebilirlik doğrulayıcısıdır.

**Benzer başarılı oyunlar:**
- Geometry Dash (RobTop Games): tek dokunuş, ilerleme yüzdesi
- Flappy Bird (dotGEARS): tek dokunuş, anında yeniden başlama

**Risk:**
- Zor parkur D1'i düşürür. Zorluk eğrisi tohumla birlikte ayarlanmalıdır.
- Müzik senkronu eklenirse müzik lisansı gerekir.

---

## Aday 3: Çek-bırak hassas atış

**Tanım:**
- Oyuncu başparmağıyla geri çekip bırakarak bir nesneyi fırlatır. Çekme yönü açıyı, mesafe gücü belirler.
- Günlük tohum, art arda gelen hedef dizisini (delik, halka, platform) üretir.
- 60 saniyede olabildiğince çok hedefi tek atışta vurmak amaçtır.

| Kriter | Uyum | Not |
|---|---|---|
| K1 | ✅ | Çek-bırak |
| K2 | ✅ | 60 sn süreli |
| K3 | ⚠️ | Beceri tabanlı. Ancak fizik cihazlar arası deterministik olmazsa aynı atış farklı sonuç verir; kendi fizik hesabı şarttır |
| K4 | ✅ | Hedef kenarından seken top, ağır çekim ve "2 cm" ölçüsü |
| K5 | ✅ | Atış yörüngeleri çizimi + isabet sayısı |
| K6 | ✅ | Tohum hedef konum ve engellerini üretir |

**B + C bağlantısı:**
- **B (günlük çarpan):** Günün en çok isabeti → çarpan.
- **C (prestij için tur hedefleri):** "Art arda 5 tek atış", "duvardan sekerek isabet".
- **Prestij ile açılan varyasyonlar:** rüzgârlı bölüm, hareketli hedef, sekme zorunluluğu.

**Sprint 0 zorluğu:** Orta–Yüksek (deterministik fizik).

**Benzer başarılı oyunlar:**
- Desert Golfing (Justin Smith): tek parmak, herkes aynı parkuru oynar
- Angry Birds (Rovio): çek-bırak atış

**Risk:** Fizik determinizmi ve tek başparmakla küçük ekranda hassasiyet.

---

## Aday 4: Merkez etrafında dönerek kaçış

**Tanım:**
- Oyuncunun nesnesi ekran merkezinin etrafındaki bir çemberde hareket eder.
- Başparmak sola veya sağa sürüklenerek döndürülür.
- Dışarıdan merkeze doğru daralan duvar desenlerindeki boşluklardan geçilir.
- Desenler günlük tohumla seçilir ve hızlanır. 60 sn hayatta kalma hedeftir.

| Kriter | Uyum | Not |
|---|---|---|
| K1 | ✅ | Tek parmakla yatay sürükleme |
| K2 | ✅ | 60 sn hedef; çoğu tur daha erken biter |
| K3 | ✅ | Desen dizisi sabit; tamamen refleks |
| K4 | ✅ | Duvara milimetre kala sıyırma: "sıyırma" sayacı ve ekran efekti. Kıl payı kaçırmayı ödüllendiren mekanik |
| K5 | ✅ | Hayatta kalma süresi (saniye.salise) + sıyırma sayısı |
| K6 | ✅ | Tohum desen sırasını ve dönüş yönlerini belirler |

**B + C bağlantısı:**
- **B (günlük çarpan):** Günün en uzun hayatta kalma süresi → çarpan.
- **C (prestij için tur hedefleri):** "60 sn'yi tamamla", "bir turda 20 sıyırma".
- **Prestij ile açılan varyasyonlar:** ters dönen desen, yanıp sönen duvar, çift çember.

**Sprint 0 zorluğu:** Düşük–Orta.
- Mekanik basit.
- Desen tasarımı ve adil zorluk eğrisi zaman alır.

**Benzer başarılı oyunlar:**
- Super Hexagon (Terry Cavanagh): merkez etrafında dönerek kaçış
- Duet (Kumobius): dönerek engelden kaçma

**Risk:**
- Yüksek zorluk algısı D1'i düşürebilir; ilk turlar yavaş başlamalı.
- Görsel efektler ışığa duyarlı epilepsi uyarısı gerektirebilir.

---

## Aday 5: Hassas kesim (oran tutturma)

**Tanım:**
- Ekrana sırayla geometrik şekiller gelir. Oyuncu tek kaydırmayla şekli keserek hedef oranı tutturmaya çalışır (ör. "%50 / %50", "%30 / %70").
- Sapma ne kadar azsa puan o kadar yüksektir.
- 60 saniyede olabildiğince çok ve isabetli kesim yapılır.

| Kriter | Uyum | Not |
|---|---|---|
| K1 | ✅ | Tek kaydırma |
| K2 | ✅ | 60 sn süreli |
| K3 | ✅ | Şekiller sabit, sonuç tamamen kaydırma hassasiyetine bağlı |
| K4 | ✅ | Sayısal ve çok net: "%49,6 / hedef %50", fark 0,4 |
| K5 | ✅ | Kesilmiş şekiller galerisi + ortalama sapma |
| K6 | ✅ | Tohum şekil sırasını ve hedef oranları belirler |

**B + C bağlantısı:**
- **B (günlük çarpan):** Günün en iyi ortalama sapması → çarpan.
- **C (prestij için tur hedefleri):** "Üst üste 5 kesimde ±%1", "turda 30 kesim".
- **Prestij ile açılan varyasyonlar:** dönen şekil, çoklu kesim, hareketli şekil.

**Sprint 0 zorluğu:** Düşük–Orta.
- Poligon kesme ve alan hesabı gerekir; Godot `Geometry2D` bu iş için yeterli.

**Benzer başarılı oyunlar:**
- Fruit Ninja (Halfbrick): kaydırarak kesme hareketi

**Risk:**
- Hız hissi diğer adaylardan düşük; "bir tur daha" hissi zayıf kalabilir.
- Hedef oranlı kesim için güvenilir bir başarı örneği doğrulamadım.

---

## Karşılaştırma

| Aday | K1 | K2 | K3 | K4 | K5 | K6 | Near-miss gücü | Sprint 0 zorluğu | B + C uyumu |
|---|---|---|---|---|---|---|---|---|---|
| 1. Tutturamazsan Düşersin | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | Çok yüksek | Düşük | Yüksek |
| 2. Ritim koşusu | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ | Çok yüksek (%) | Orta | Yüksek |
| 3. Çek-bırak atış | ✅ | ✅ | ⚠️ | ✅ | ✅ | ✅ | Yüksek | Orta–Yüksek | Orta |
| 4. Dönerek kaçış | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | Çok yüksek (sıyırma) | Düşük–Orta | Yüksek |
| 5. Hassas kesim | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | Yüksek (sayısal) | Düşük–Orta | Orta |

## Öneri

- **Önerim: Aday 1 (Tutturamazsan Düşersin).**
  - Tüm kriterleri şartsız karşılar.
  - Sprint 0 zorluğu en düşük olan aday.
  - Kıl payı kaçırma anı en görünür olan aday.
  - Tur hedefleri (C) için doğal ölçütler sunar: üst üste tam isabet, düşmeden kat sayısı.
- **İkinci tercih: Aday 4.** Sıyırma mekaniği near-miss'i ödüle dönüştürür; ancak ilk 5 dakikada zorluk riski daha yüksektir.
- **Önemli:** Aday 1'in tanımı benim yorumumdur. Seçerseniz, aklınızdaki mekanikle uyuşup uyuşmadığını teyit etmeniz gerekir.
