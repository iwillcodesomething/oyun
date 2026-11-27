# Kullanıcı istekleri takip listesi

Her istek tek satır, durumuyla. Yeni istek gelince buraya eklenir; sprint sonunda kullanıcıya bu liste gösterilir.
Durum: ✅ yapıldı · 🟡 kısmen · 🔨 şimdi yapılıyor · ⏳ planlı (hangi aşama)

## Revizyon mesajı (2026-11-27): yönetim, darbe, kurumlar
| # | İstek (kullanıcının sözleriyle) | Durum | Not |
|---|---|---|---|
| R1 | Darbe yapabilme seçeneği | ✅ | 3A.1: saray halkasını 20 sn tut; takipçiler hızlandırır (3A.1b) |
| R2 | Rejime göre haritalar: monarşi, demokrasi, sosyalizm (daha fazla olabilir) | 🟡 | Yalnızca demokrasi var. Monarşi ve sosyalizm ⏳ 3A.3 |
| R3 | Herkes yönetici olabilsin | ✅ | Oyuncu ve 7 bot |
| R4 | Belli aralıklarla seçim (ör. 5 dk), aktif olmayan kaçırır | ✅ | 5 dk; hapisteki oy veremez |
| R5 | Yeterince kargaşa çıkarınca aday olabilme | ✅ | Kaos → izlenme → nüfuz ≥ 40 |
| R6 | Darbe yapmayı deneyebilme | ✅ | Nüfuz ≥ 70 |
| R7 | Yönetici 3 kişiyi şafak operasyonuyla alıp 30 sn hapsedebilsin | ✅ | 90 sn bekleme; 6+ takipçi "halk engelledi" |
| R8 | Mal varlığına kayyum atayabilsin | ✅ | Paranın yarısı, 60 sn gelir ve nüfuz cezası |
| R9 | Kayyumlara talimat paneli: yasakladığı ürünleri almayı yasaklasın | ⏳ 3A.2 | Çarşı ve ürünler gerekiyor |
| R10 | Yönetim dışında başka kurumlar; insanlar içine girip çalışabilsin | ⏳ 3A.2 | Karakol (polis ol), TV kanalı, belediye, çarşı |
| R11 | Binalar ve insanlar otomatik yeniden doğsun (Minecraft benzeri, bloklu olması şart değil) | ✅ | İnsanlar yol uçlarından yeniden gelir. 24 bina yıkılabilir (tank çarpması, karpuz topu, fırlatılan araba/eşya); moloz + "BELEDİYE YENİDEN YAPIYOR", 40 sn sonra yerden yükselerek kurulur. Oyuncunun inşa etmesi ⏳ (belediye kurumu, 3A.2) |
| R12 | Oyun mekaniği artırılabilir olsun | 🟡 | Modüler yapı (politika, bot, eşya ayrı); yeni yasa/kurum eklemek tek tablo |
| R13 | POV görüş seçeneği | ✅ | Sağ üstte POV/3P düğmesi; sağ tarafta sürükle: bak (3P'de kamera döner); POV'da baktığın yere fırlatır |
| R14 | Online olsun, bot ekleme seçeneği | 🟡 | Botlar ✅. Online ⏳ 3B (bedava: oyuncu barındırmalı oda) |
| R15 | Sunucu bedava olsun (Firebase, Vercel vb.) | ⏳ 3B | Firebase/Supabase lobi + telefon sunucu; sonra Oracle Always Free |
| R16 | Gerçek değil, hayali ülke | ✅ | Absürdiye Cumhuriyeti |
| R17 | Aklımdaki büyük kalıcı şehir (MMO) | ⏳ 3C | Oracle Always Free üzerinde deneme |

## Ek istekler (2026-11-27, 3A.1c sonrası)
| # | İstek | Durum | Not |
|---|---|---|---|
| R18 | Hem dikey hem yatay oynanabilsin (tablette dikey zorluyor, telefonda da yatay isteyebilirim) | ⏳ sıradaki | Ekran yönü serbest; HUD ve kontroller her iki yöne yerleşir |
| R19 | POV'da etraf pek görünmüyor, çözüm düşün | ⏳ sıradaki | Kök neden: Godot kamerası dikey ekranda yatay görüş açısını daraltıyor (dikeyde ~45°). Çözüm önerisi aşağıda |

## Büyük vizyon eklemesi (2026-11-27, kullanıcı: "bu cidden tutar")
| # | İstek | Durum | Plan |
|---|---|---|---|
| V1 | Modüler kanun: [kişi/görevli/meslek seç] → [ürün veya eylem] → [süre] → yasakla / zorunlu görev ver; yalnızca panelde "Ekstra" seçilince görünsün | ⏳ | A6 |
| V2 | "Amerika gibi bir yer" | ❓ | Kullanıcıya soruldu: görünüm (banliyö, geniş cadde, downtown) mi, yönetim (eyalet, senato) mi |
| V3 | PK XD gibi ama çok farklı: herkesin evi olsun, istediği yere istediği evi kurabilsin | ⏳ | A4 |
| V4 | TR'deki gibi kanunlar (imar, ruhsat vb.; hayali ülkede hiciv olarak) | ⏳ | A4–A5 |
| V5 | Meclis: bütün oyuncuların kuralını değiştirebilmek; mecliste oylama | ⏳ | A6 |
| V6 | Vergi kaçırabilmek | ⏳ | A5 |
| V7 | Belediyede tanıdık edinmek (torpil) | ⏳ | A5 |
| V8 | Normal şekilde yaşamak da mümkün olsun | ⏳ | A5 (meslek, maaş) |
| V9 | Evin istediğin yerine gizli ve şifreli bölüm/oda | ⏳ | A4 |
| V10 | Gerekirse tek seferde değil A2, A3 diye bölünsün | ✅ | Aşama planı: docs/KONSEPT-SEHIR-HAYATI.md |
| V11 | İşlemeden önce benzer mekaniğe sahip popüler oyun var mı bak | ✅ | Araştırma: docs/KONSEPT-SEHIR-HAYATI.md |

## 3A.1c testi (2026-11-27): eğlence 1–2
| # | İstek / geri bildirim | Durum |
|---|---|---|
| U1 | Kontrol ve kamera kötü, oynamak zor | ⏳ öncelik 1 |
| U2 | Başkanlık boş, darbeden sonra bir şey olmadı | ⏳ |
| U3 | Hedef belirsiz | ⏳ |
| U4 | Yapacak şey az | ⏳ |
| U5 | Araç kullanmak (araba, polis arabası, tank) | ⏳ |
| U6 | İnşa etmek | ⏳ |
| U7 | Kurumda çalışmak (R10 ile aynı) | ⏳ |
| U8 | Daha büyük şehir | ⏳ |

## Kural Dışı 3D testi (2026-11-27)
| # | İstek / geri bildirim | Durum | Not |
|---|---|---|---|
| T1 | Zabıtadan kaçılamıyor, hep daha hızlı | ✅ | 5,0 m/sn, oyuncu 8,0; takipçiler zabıtayı devirir |
| T2 | Polis arabası sadece kovalıyor, tank etki uyandırmadı | 🟡 | Tank artık binaları yıkıyor (çarpınca bina çöker). Polis davranış çeşitliliği ⏳ |
| T3 | Vatandaşlar sadece NPC gibi dolaşıyor | 🟡 | Takipçi kalabalığı ✅; olaya göre farklı tepki ⏳ |
| T4 | Neyin videosunu çektiğine göre değişsin | ⏳ 3A.2 | Video türüne göre tepki (alkış, kaçış, öfke) |
| T5 | Zabıtalar duvara toslayıp takılıyor | ✅ | Yan adım |
| T6 | Düğmeler kötü yerde, kamera çok yakın | ✅ | |
| T7 | Görsel olarak "dandik" his | 🟡 | Sürekli iyileştiriliyor; menü ve görsel kimlik ⏳ |
| T8 | Ara ara takılma | 🟡 | Gölge/sis ayarı yapıldı; telefonda ölçülecek |

## Önceki konsept kararları
| # | İstek | Durum |
|---|---|---|
| K1 | Absürtlük ana tema; tank, polis gibi abartılar | ✅ |
| K2 | 3D | ✅ |
| K3 | Kurulu GitHub skill'lerini kullan | ✅ (her adımda yükleniyor; kurulu olmayanlar not edildi) |
| K4 | Yapılanları GitHub'a yaz | ✅ (docs/ILERLEME.md + bu dosya) |
