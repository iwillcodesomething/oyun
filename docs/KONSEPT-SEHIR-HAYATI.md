# Konsept genişlemesi: şehir hayatı, ev, meclis, modüler kanun (ONAY BEKLİYOR)

- **Tarih:** 2026-11-27
- **Kullanıcının hedefi:** Herkesin evi olan, istediği yere ev kurabildiği, TR'deki gibi (hiciv) kanunları olan, mecliste herkesin kuralını değiştirebildiğin, vergi kaçırabildiğin, belediyede tanıdık edinebildiğin ya da normal yaşayabildiğin bir şehir. Gizli şifreli odalar. Modüler kanun yapıcı.

## Araştırma: benzer mekaniğe sahip popüler oyunlar
| Oyun | Benzeyen mekanik | Ölçek / not |
|---|---|---|
| **Brookhaven RP** (Roblox) | Herkesin evi, rol yapma, evlerde gizli oda ve kasa | Roblox'un tüm zamanların en çok ziyaret edilen deneyimi (2026'da ~80 milyar+ ziyaret, yüz binlerce eşzamanlı oyuncu). Siyaset ve kanun yok |
| **PK XD** | Ev tasarlama, arkadaş davet etme, sosyal dünya | Google Play'de 100M–500M+ indirme (listelere göre). Çocuk odaklı, kanun/siyaset yok |
| **Garry's Mod DarkRP** | Seçilen başkan yasa koyar, polis uygular, meslekler, sokağa çıkma yasağı (lockdown), vergiler | 15+ yıldır en popüler GMod modlarından; PC, sunucu bazlı |
| **Eco** (Strange Loop) | Oyuncular yasa teklif eder ve oylar; programlanabilir yasa sistemi; seçimle lider vergi belirler; yasalar hükümetin kurallarını bile değiştirebilir | PC; ciddi ekoloji simülasyonu, absürt değil |

**Sonuç:**
- Parçaların her biri kanıtlanmış: sosyal ev/rol yapma (Brookhaven, PK XD) çok büyük kitle çekiyor; seçilen yöneticinin yasa koyması (DarkRP) ve oyuncuların programlanabilir yasa yazması (Eco) yıllardır çalışıyor.
- **Hiçbiri hepsini birleştirmiyor:** mobilde, absürt kaosla, modüler kanun yapıcıyla ve "imar, torpil, vergi kaçırma" gibi bürokrasi hicviyle. Farklılaşma burada.
- **Ders 1:** Bu türlerde eğlence büyük ölçüde diğer insanlardan gelir. Botlu tek oyunculu sürüm bir "his ve sistem testi" olur; asıl değerlendirme online'da.
- **Ders 2:** Eco'nun yasa sistemi güçlü ama karmaşık; DarkRP'ninki basit (tahtaya yazılan metin). Bizim "Ekstra" menüsü bu ikisinin ortası olmalı: cümle kurar gibi 4 seçim.

## Modüler kanun yapıcı (V1) taslağı
Panelde varsayılan: hazır yasalar (bugünkü gibi). "Ekstra" açılırsa cümle kurucu:
- **KİM:** herkes · bir kişi · bir meslek (polis, esnaf, gazeteci) · bir mahalle · ev sahipleri
- **NE:** ürün (karpuz, araba, megafon) · eylem (dans, zıplamak, inşaat, gece dışarı çıkmak)
- **SÜRE:** 1 dk · 5 dk · dönem sonuna kadar
- **YAPTIRIM:** yasakla · vergi koy · zorunlu görev ver (ör. "her 2 dakikada meydanda marş söyle", "gece çöp topla")
- Demokrasi: kanun meclise gider, oylanır. Monarşi: ferman (doğrudan). Sosyalizm: parti komitesi.

## Önerilen aşama planı
| Aşama | İçerik |
|---|---|
| **A2** | Kontrol temeli (dikey + yatay, POV düzeltmesi, radar) + araç kullanma (araba, polis arabası, tank) |
| **A3** | Yeni büyük şehir (V2'ye göre) + net görev zinciri (her an "sıradaki görev" ve ok) |
| **A4** | Ev ve inşa: arsa al, modüler ev kur (oda, kat, kapı), imar izni / kaçak yapı / imar affı, gizli şifreli oda (para ve eşya sakla) |
| **A5** | Ekonomi ve kurumlar: meslekler (polis, belediye, TV, vergi dairesi, esnaf), maaş, vergi, vergi kaçırma (denetim riski), torpil (belediyede tanıdık) |
| **A6** | Meclis + modüler kanun yapıcı ("Ekstra"), oylama; başkanlığın gerçek etkisi |
| **A7** | Rejimler: monarşi (ferman), sosyalizm (parti komitesi) |
| **B** | Online (bedava: oyuncu barındırmalı oda + Firebase/Supabase lobi), bot ekleme |
| **C** | Kalıcı büyük şehir (Oracle Always Free denemesi) |

## Kaynaklar
- Eco: https://store.steampowered.com/app/382310/Eco/ · https://www.moddb.com/games/eco-global-survival-game/news/how-player-created-laws-work-in-eco
- DarkRP: https://wiki.facepunch.com/gmod/gamemodes/DarkRP · https://lambdagaming.github.io/cityrp/about.html
- Brookhaven: https://www.statista.com/statistics/1220905/roblox-most-visited-games · https://www.pocketgamer.com/roblox/brookhaven-all-secret-locations
- PK XD: https://apps.apple.com/app/id1449842729
