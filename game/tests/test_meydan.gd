extends RefCounted
## Meydan (yıkım çekirdeği): sahne ağacı gerektirmeyen mantık testleri.
var t


func test_tur_150_saniye_headless() -> bool:
	var m := MeydanModule.new()
	m.mod_zorla = "santiye"
	var r := RoundRunner.simulate(m, 7, {}, InputLog.new())
	t.eq(m.module_id(), "meydan", "modül kimliği")
	t.ok(m.is_3d(), "3B modül")
	t.eq(r["ticks"], MeydanModule.SURE * 60, "varsayılan süre 150 sn")
	t.eq(r["score"], 0, "atış yoksa hasar yok")
	t.ok(String(r["stats"]["summary"]).begins_with("Hasar ₺0"), "tur özeti hasarla başlar")
	t.eq(m.sure_metni(), "0:00", "süre bitince 0:00")
	m.free()
	return true


func test_sure_kurali_uygulanir() -> bool:
	var m := MeydanModule.new()
	m.mod_zorla = "santiye"
	var r := RoundRunner.simulate(m, 7, {RoundModule.RULE_DURATION_SECONDS: 30}, InputLog.new())
	t.eq(r["ticks"], 30 * 60, "süre kuralı tick'e çevrilir")
	m.free()
	return true


func test_puan_ozeti() -> bool:
	var m := MeydanModule.new()
	m.mod_zorla = "santiye"
	m.puan = 1250000
	m.atis_sayisi = 4
	m.cokus_sayisi = 2
	m.kirilan = 11
	var s := m.produce_score()
	t.eq(s["score"], 1250000, "puan hasara eşit")
	t.eq(s["stats"]["summary"], "Hasar ₺1.250.000\nAtış 4 · Çöken bina 2 · Kırılan eşya 11", "özet metni")
	m.free()
	return true


func test_para_bicimi() -> bool:
	t.eq(MeydanHud.para(0), "0", "sıfır")
	t.eq(MeydanHud.para(950), "950", "bin altı")
	t.eq(MeydanHud.para(1000), "1.000", "bin")
	t.eq(MeydanHud.para(750000), "750.000", "yüz binler")
	return true


func test_mansetler_iki_satir() -> bool:
	for ad in MeydanModule.MANSET:
		var parcalar := String(MeydanModule.MANSET[ad]).split(" · ")
		t.eq(parcalar.size(), 2, "manşet başlık + alt satır: %s" % ad)
		t.ok(parcalar[0] == parcalar[0].to_upper(), "başlık büyük harf: %s" % ad)
	return true


## 2026-12-15 telefon testi: tank enkaza tırmanıp uçuyor, zeminin altına batıyordu.
## Tank yalnız dünyaya çarpar, düzlemde (yüzer kip) hareket eder; eşyalar tankı görür ve onunla itilir.
func test_tank_yalniz_dunyaya_carpar() -> bool:
	var tk := MeydanTank.new()
	tk.kur(null)
	t.eq(tk.collision_layer, MeydanModule.KATMAN_TANK, "tank kendi katmanında")
	t.eq(tk.collision_mask, MeydanModule.KATMAN_DUNYA, "tank enkaz ve eşyaya çarpmaz (tırmanamaz, itilemez)")
	t.eq(tk.motion_mode, CharacterBody3D.MOTION_MODE_FLOATING, "yüzer kip: zemin/eğim mantığı yok")
	t.ok(MeydanTank.SINIR >= MeydanModule.KALDIRIM, "sınır bina cephelerinin ötesinde (enkaza girilebilir)")
	tk.free()
	return true


func test_tank_sinir_konumu() -> bool:
	t.eq(MeydanTank.sinirli(Vector3(3, 211.5, -5)), Vector3(3, MeydanTank.ZEMIN_Y, -5), "havaya fırlayan tank zemine iner")
	t.eq(MeydanTank.sinirli(Vector3(3, -40.0, -5)), Vector3(3, MeydanTank.ZEMIN_Y, -5), "batan tank zemine çıkar")
	t.eq(MeydanTank.sinirli(Vector3(90, 0, -90)), Vector3(MeydanTank.SINIR, MeydanTank.ZEMIN_Y, -MeydanTank.SINIR), "harita dışı köşeye kıstırılır")
	return true


## M1.1 ölçüm kaydı: yüzdelikler ve %1 en düşük FPS.
func test_olcum_ozeti() -> bool:
	var ms := PackedFloat32Array()
	for i in 99:
		ms.append(16.0)
	ms.append(40.0)   # tek takılma
	var o := MeydanOlcum.ozet(ms)
	t.eq(o["n"], 100, "kare sayısı")
	t.ok(absf(o["p50"] - 16.0) < 0.01, "p50 16 ms")
	t.ok(absf(o["p99"] - 16.0) < 0.01, "p99 16 ms (tek takılma en kötü %1'de)")
	t.ok(absf(o["dusuk1_fps"] - 25.0) < 0.01, "%1 en düşük = en kötü karenin FPS'i (40 ms → 25)")
	t.ok(absf(o["ort_fps"] - 1000.0 / 16.24) < 0.01, "ortalama FPS")
	t.eq(MeydanOlcum.ozet(PackedFloat32Array())["n"], 0, "boş kayıt")
	var k := MeydanOlcum.new()
	k.kare(1.0 / 60.0)
	t.eq(k.kareler().size(), 0, "ilk 2 sn (yükleme) sayılmaz")
	for i in 200:
		k.kare(1.0 / 60.0)
	t.ok(k.kareler().size() > 50, "ısınmadan sonra kareler kaydedilir")
	t.ok(k.metin({}).begins_with("MEYDAN ÖLÇÜM"), "panoya konan metin")
	t.eq(MeydanOlcum.pil(), -1, "masaüstünde pil yok")
	return true


## M1.1 dinamik çözünürlük kararı.
func test_dinamik_cozunurluk() -> bool:
	t.ok(is_equal_approx(MeydanModule.dc_karar(1.0, 15.0, 16.7, 0.6, 1.5), 0.9), "GPU yavaş → düşür")
	t.ok(is_equal_approx(MeydanModule.dc_karar(1.0, 5.0, 25.0, 0.6, 1.5), 0.9), "kare uzun → düşür")
	t.ok(is_equal_approx(MeydanModule.dc_karar(1.0, 6.0, 16.7, 0.6, 1.5), 1.1), "GPU boş → artır")
	t.ok(is_equal_approx(MeydanModule.dc_karar(1.5, 6.0, 16.7, 0.6, 1.5), 1.5), "ekranın gerçek çözünürlüğünü aşmaz")
	t.ok(is_equal_approx(MeydanModule.dc_karar(0.6, 20.0, 30.0, 0.6, 1.5), 0.6), "%60'ın altına inmez")
	t.ok(is_equal_approx(MeydanModule.dc_karar(1.0, 11.0, 16.7, 0.6, 1.5), 1.0), "arada kalırsa dokunmaz")
	t.ok(is_equal_approx(MeydanModule.dc_karar(0.8, 0.0, 16.0, 0.6, 1.5), 0.9), "GPU ölçülmüyorsa (OpenGL) kare süresi iyiyse artır")
	return true


## V2 · Günün hedefi: her gün aynı, ilk atışın zaten yıktığı binalar hedef olmaz, günler arasında değişir.
func test_gunun_hedefi() -> bool:
	var gorulen := {}
	for gun in 30:
		var h := MeydanModule.gunun_hedefi(20000 + gun)
		t.eq(h, MeydanModule.gunun_hedefi(20000 + gun), "aynı gün aynı hedef")
		t.ok(not h in ["BELEDİYE", "OTEL", "BANKA"], "ilk atış zincirindeki bina hedef değil: %s" % h)
		gorulen[h] = true
	t.eq(gorulen.size(), MeydanModule.HEDEFLER.size(), "30 günde bütün hedefler sırayla gelir")
	t.ok(MeydanModule.gunun_hedefi(20000) != MeydanModule.gunun_hedefi(20001), "ardışık günler farklı")
	return true


## V2 · Tur sonu kartı içeriği.
func test_tur_sonu_icerik() -> bool:
	var k := MeydanModule.tur_sonu_icerik(4184000, 3, 7, 12, ["BELEDİYE", "OTEL", "BANKA"], "ECZANE", false,
		{"tier": "none", "all_best": 5000000})
	t.eq(k["baslik"], "BANKA ÇÖKTÜ", "son çöken bina manşette")
	t.eq(k["hasar"], "₺4.184.000", "hasar biçimi")
	t.eq(k["rekor"], "", "rekor yok")
	t.eq(k["alt"], "Rekora ₺816.000 kaldı", "rekora kalan")
	t.eq(k["hedef"], "Günün hedefi ECZANE: ayakta", "hedef durumu")
	var r := MeydanModule.tur_sonu_icerik(6000000, 5, 9, 20, ["BELEDİYE", "ECZANE"], "ECZANE", true, {"tier": RecordBook.TIER_ALL, "all_best": 6000000})
	t.eq(r["baslik"], "GÜNÜN HEDEFİ YERLE BİR", "hedef yıkıldıysa manşet onu söyler")
	t.eq(r["rekor"], "YENİ REKOR", "rekor şeridi")
	t.ok(r["hedef_ok"], "hedef işaretli")
	t.eq(MeydanModule.tur_sonu_icerik(0, 0, 0, 0, [], "HAL", false, {})["baslik"], "MEYDANDA SESSİZ BİR GÜN", "hiç atış yoksa")
	var dz := MeydanModule.tur_sonu_icerik(25000000, 14, 31, 40, ["BELEDİYE"], "HAL", true, {}, {"dumduz": 5160000})
	t.eq(dz["baslik"], "MEYDAN DÜMDÜZ", "her şey çökünce başlık")
	t.eq(MeydanModule.tur_sonu_icerik(1, 14, 1, 1, [], "HAN", false, {}, {"dumduz": 1, "mekan": "ÇARŞI"})["baslik"], "ÇARŞI DÜMDÜZ", "çarşıda başlık çarşı")
	t.ok(String(dz["ozet"]).contains("Erken bitiş +₺5.160.000"), "erken bitiş ödülü özette")
	return true


## V3 · Yapılar: kurulum, puan, manşet anahtarı.
func test_yapilar_kurulur() -> bool:
	for tur in ["kule", "gecit", "saat"]:
		var y := MeydanYapi.new()
		y.kur(null, tur)
		t.ok(y.parcalar.size() >= 1, "%s parçaları kuruldu" % tur)
		t.ok(MeydanModule.MANSET.has(y.ad), "%s için manşet var" % y.ad)
		t.ok(y.ad in MeydanModule.HEDEFLER or y.ad in MeydanModule.HEDEFLER_CARSI, "%s günün hedefi olabilir" % y.ad)
		for pr in y.parcalar:
			t.ok((pr as RigidBody3D).freeze, "%s başta donmuş" % tur)
			t.eq((pr as RigidBody3D).collision_mask & 2, 2, "%s tankla itilebilir" % tur)
		y.free()
	return true


## V4 · Kalıcı ilerleme: boyalar toplam hasarla açılır, sıfırlama, bozuk değerlere dayanıklılık.
func test_ilerleme_boyalar() -> bool:
	var d := MeydanIlerleme.boya_durumu(0)
	t.eq(d["acik"], ["HAKİ"], "başta yalnız haki")
	t.eq(d["sonraki"], "ÇÖL", "sıradaki boya")
	t.eq(d["kalan"], 10000000, "kalan hasar")
	t.eq(MeydanIlerleme.boya_durumu(200000000)["sonraki"], "", "hepsi açık")
	var kayit := {}
	var oku := func(k, v): return kayit.get(k, v)
	var yaz := func(k, v): kayit[k] = v
	var r1 := MeydanIlerleme.tur_ekle(oku, yaz, 6000000, 3)
	t.eq(r1["yeni"], [], "6 milyonda yeni boya yok")
	var r2 := MeydanIlerleme.tur_ekle(oku, yaz, 5000000, 2)
	t.eq(r2["toplam"], 11000000, "toplam birikir")
	t.eq(r2["yeni"], ["ÇÖL"], "10 milyonu geçince ÇÖL açılır")
	t.eq(kayit[MeydanIlerleme.K_TUR], 2, "tur sayısı")
	t.eq(kayit[MeydanIlerleme.K_COKUS], 5, "toplam çöküş")
	kayit[MeydanIlerleme.K_TOPLAM] = -999
	t.eq(MeydanIlerleme.tur_ekle(oku, yaz, 100, 0)["toplam"], 100, "bozuk (eksi) değer sıfır sayılır")
	MeydanIlerleme.sifirla(yaz)
	t.eq(kayit[MeydanIlerleme.K_TOPLAM], 0, "sıfırlama toplamı siler")
	t.eq(kayit[MeydanIlerleme.K_BOYA], "HAKİ", "sıfırlama boyayı hakiye döndürür")
	t.ok(MeydanModule.ilerleme_metni({"toplam": 11000000}).ends_with("GECE boyaya ₺14.000.000 kaldı"), "kart satırı")
	return true



## V3b · Çarşı: kendi hedef listesi; ilk atış zincirindeki binalar hedef değil; her adın manşeti var.
func test_carsi_hedefleri() -> bool:
	var gorulen := {}
	for gun in 24:
		var h := MeydanModule.gunun_hedefi(30000 + gun, "ÇARŞI")
		t.ok(h in MeydanModule.HEDEFLER_CARSI, "çarşı hedefi listede: %s" % h)
		t.ok(not h in ["BEDESTEN", "HAN", "SARRAF"], "ilk atış zinciri hedef değil")
		gorulen[h] = true
	t.eq(gorulen.size(), MeydanModule.HEDEFLER_CARSI.size(), "12 günde bütün çarşı hedefleri gelir")
	for ad in MeydanModule.HEDEFLER_CARSI + ["BEDESTEN", "HAN", "SARRAF"]:
		t.ok(MeydanModule.MANSET.has(ad), "manşet var: %s" % ad)
	t.eq(MeydanModule.gunun_hedefi(30000), MeydanModule.gunun_hedefi(30000, "MEYDAN"), "varsayılan mekân meydan")
	return true



## Ekran oranları: menü (770) ve kart her oranda sığar; uzun telefonlarda ölçek eskisi gibi genişlikten gelir.
func test_hud_olcegi() -> bool:
	for v in [Vector2(1080, 2340), Vector2(1440, 3120), Vector2(720, 1280), Vector2(1752, 2800), Vector2(540, 960)]:
		var o := MeydanHud.hud_olcegi(v)
		t.ok(v.y / o >= 829.0, "%s: tasarım yüksekliği ≥ 830 (%.0f)" % [v, v.y / o])
	t.eq(MeydanHud.hud_olcegi(Vector2(1080, 2340)), 1080.0 / 420.0, "uzun telefonda genişlik ölçeği")
	return true


## Çentik/kamera deliği: güvenli alan yoksa üst şerit 30'da, varsa altında başlar; aşırı değerler sınırlı.
func test_guvenli_alan() -> bool:
	t.eq(MeydanHud.guvenli_ust_hesapla(0.0, 2.57), 30.0, "güvenli alan yoksa 30")
	t.ok(MeydanHud.guvenli_ust_hesapla(130.0, 3.2) > 130.0 / 3.2, "kamera deliğinin altında başlar")
	t.eq(MeydanHud.guvenli_ust_hesapla(2000.0, 1.0), 90.0, "en fazla 90")
	return true


## Yatay ekranda oyun düğmeleri küçülmez (menü ayrı ölçeklenir).
func test_kontrol_olcegi() -> bool:
	t.eq(MeydanHud.kontrol_olcegi(Vector2(1560, 720)), MeydanHud.kontrol_olcegi(Vector2(720, 1560)), "yatay ve dikeyde aynı düğme boyu")
	t.ok(MeydanHud.hud_olcegi(Vector2(1560, 720)) < MeydanHud.kontrol_olcegi(Vector2(1560, 720)), "yatayda menü düğmelerden küçük ölçekte (sığsın)")
	return true


func test_pencere_ritmi() -> bool:
	# Her ritimde ön cephede en az iki pencere sütunu olmalı; 1 (sık) köşe sütunlarını boş bırakır.
	for rt in 3:
		var say := 0
		for s in 8:
			if MeydanBina.pencere_mi(rt, s, 0, 8):
				say += 1
		if say < 2:
			return false
	return not MeydanBina.pencere_mi(1, 0, 0, 8) and MeydanBina.pencere_mi(1, 3, 0, 8)



func test_ihale_hesap_ve_yildiz() -> bool:
	var ih := MeydanIhale.bul(3)
	var h := MeydanIhale.hesap(ih, 2, 4, [])
	t.eq(h["hakedis"], int(ih["odeme"]), "iki hedef yıkılınca hakedişin tamamı")
	t.eq(h["kar"], int(ih["odeme"]) - 4 * int(ih["mermi"]), "kâr = hakediş − mermi")
	t.eq(MeydanIhale.yildiz(ih, h), 3, "az mermi, cezasız: 3 yıldız")
	var yarim := MeydanIhale.hesap(ih, 1, 2, [])
	t.eq(MeydanIhale.yildiz(ih, yarim), 0, "hedef kaldıysa yıldız yok")
	t.eq(yarim["hakedis"], int(ih["odeme"]) / 2, "yarım iş yarım hakediş")
	var savurgan := MeydanIhale.hesap(ih, 2, 14, [["Korunan PALAS %30 hasar", MeydanIhale.bina_cezasi(0.3, true, false)]])
	t.eq(MeydanIhale.yildiz(ih, savurgan), 1, "çok mermi ve ceza: 1 yıldız")
	t.eq(MeydanIhale.bina_cezasi(0.5, true, true), MeydanIhale.KORUNAN_DEGER + MeydanIhale.KORUNAN_COKUS, "çöken korunan: tam ceza + çöküş cezası")
	return true


func test_ihale_kilitleri() -> bool:
	t.ok(MeydanIhale.acik_mi(1, {}), "ilk ihale hep açık")
	t.ok(not MeydanIhale.acik_mi(2, {}), "ikinci ihale yıldızsız kapalı")
	t.ok(MeydanIhale.acik_mi(2, {"1": 1}), "bir yıldız ikinciyi açar")
	t.eq(MeydanIhale.toplam_yildiz({"1": 3, "2": 5}), 6, "yıldız ihale başına en fazla 3")
	t.eq(MeydanIhale.sonraki_acik(1, {"1": 1}), 2, "menüde sıradaki açık ihale")
	t.eq(MeydanIhale.sonraki_acik(2, {"1": 1}), 1, "kapalıları atlayıp başa döner")
	var no_onceki := 0
	for x in MeydanIhale.LISTE:
		t.ok(int(x["no"]) == no_onceki + 1, "ihale numaraları sıralı")
		no_onceki = int(x["no"])
		t.ok(int(x["y3"]) > int(x["y2"]) and int(x["y2"]) > 0 and int(x["y3"]) < int(x["odeme"]), "yıldız eşikleri sıralı: %d" % no_onceki)
		t.ok(String(x["mekan"]) in MeydanModule.MEKANLAR, "ihale mekânı geçerli")
	return true


func test_ihale_makbuz_karti() -> bool:
	var ih := MeydanIhale.bul(1)
	var h := MeydanIhale.hesap(ih, 1, 2, [["Korunan OTEL %10 hasar", 400000]])
	var k := MeydanIhale.kart_icerik(ih, h, MeydanIhale.yildiz(ih, h), [["Korunan OTEL %10 hasar", 400000]], {"1": 2}, 0, 2)
	t.eq(k["etiket"], "KÂR", "kâr etiketi")
	t.ok(String(k["ozet"]).contains("Mermi 2 × ₺200.000"), "makbuzda mermi gideri")
	t.ok(String(k["hedef"]).contains("OTEL"), "en büyük ceza kalemi yazılır")
	t.ok(not bool(k["hedef_ok"]), "korunan hasarlı")
	t.ok(bool(k["sonraki_acik"]), "2 yıldız ikinci ihaleyi açar")
	t.ok(String(k["ilerleme"]).contains("İhale 2 açıldı"), "açılan ihale kartta: %s" % k["ilerleme"])
	var z := MeydanIhale.hesap(ih, 1, 20, [])
	t.eq(MeydanIhale.kart_icerik(ih, z, 1, [], {"1": 1}, 1, 20)["etiket"], "ZARAR", "eksi kâr zarar yazar")
	return true


func test_kolon_karari() -> bool:
	t.eq(MeydanBina.kolonlar(6), [0, 5], "6 sütunlu binada iki köşe kolonu")
	t.eq(MeydanBina.kolonlar(8), [0, 2, 5, 7], "8 sütunda dört simetrik kolon")
	t.eq(MeydanBina.kolonlar(7), [0, 3, 6], "7 sütunda üç kolon, biri ortada")
	for g in range(4, 14):
		var k := MeydanBina.kolonlar(g)
		for i in k.size():
			t.eq(int(k[i]) + int(k[k.size() - 1 - i]), g - 1, "kolonlar ortaya göre simetrik (%d sütun)" % g)
	t.eq(MeydanBina.kolonlar(12).size(), 4, "12 sütunda dört kolon")
	t.eq(MeydanBina.kolon_karari([0, 5], [true, true], 6), [false, 0], "kolonlar sağlam: çökmez")
	t.eq(MeydanBina.kolon_karari([0, 5], [true, false], 6), [true, 1], "sağ köşe kırıldı: sağa devrilir")
	t.eq(MeydanBina.kolon_karari([0, 5], [false, true], 6), [true, -1], "sol köşe kırıldı: sola devrilir")
	t.eq(MeydanBina.kolon_karari([0, 3, 6], [true, false, true], 7), [false, 0], "üç kolonda biri yetmez")
	t.eq(MeydanBina.kolon_karari([0, 3, 6], [true, false, false], 7), [true, 1], "sağdaki iki kolon: sağa")
	t.eq(MeydanBina.kolon_karari([0, 4, 7, 11], [true, false, false, true], 12), [false, 0], "ortadaki iki kolon tek başına çökertmez")
	t.eq(MeydanBina.kolon_karari([0, 4, 7, 11], [false, false, false, true], 12)[0], true, "dörtte üç kolon: çöker")
	return true


func test_gunluk_ihale() -> bool:
	var a := MeydanIhale.gunluk(20500)
	t.eq(a, MeydanIhale.gunluk(20500), "aynı gün aynı ihale")
	var farkli := 0
	for g in range(20500, 20530):
		var ih := MeydanIhale.gunluk(g)
		if str(ih["hedef"]) != str(a["hedef"]):
			farkli += 1
		t.ok((ih["hedef"] as Array).size() >= 1 and (ih["korunan"] as Array).size() >= 1, "hedef ve korunan var")
		for h in ih["hedef"]:
			t.ok(not h in ih["korunan"], "hedef korunan olamaz")
		t.ok(int(ih["odeme"]) > int(ih["y3"]) and int(ih["y3"]) > int(ih["y2"]) and int(ih["y2"]) > 0, "eşikler sıralı (gün %d)" % g)
		t.eq(int(ih["no"]), 0, "günlük ihale numarası 0")
		for h in ih["hedef"]:
			t.ok(not h in MeydanIhale.ENGELLI, "önü geçitle kapalı bina hedef olmaz")
	t.ok(farkli >= 15, "otuz günde ihaleler değişiyor (%d farklı)" % farkli)
	return true


func test_seri() -> bool:
	var s := MeydanIhale.seri_guncelle({}, 100, 2)
	t.eq(s["sayi"], 1, "ilk gün seri 1")
	s = MeydanIhale.seri_guncelle(s, 101, 1)
	t.eq(s["sayi"], 2, "ertesi gün seri 2")
	t.eq(MeydanIhale.seri_guncelle(s, 101, 3)["sayi"], 2, "aynı gün ikinci kez sayılmaz")
	t.eq(MeydanIhale.seri_guncelle(s, 103, 1)["sayi"], 1, "gün atlanınca seri baştan")
	t.eq(MeydanIhale.seri_guncelle(s, 102, 0)["sayi"], 2, "yıldızsız gün seriyi artırmaz")
	t.eq(MeydanIhale.seri_guncelle(s, 105, 0)["sayi"], 0, "kırılmış seri sıfır görünür")
	t.ok(MeydanIhale.paylasim_metni(MeydanIhale.gunluk(100), {"kar": 1500000}, 2, 3, 4).contains("★★☆"), "paylaşım metninde yıldızlar")
	return true


func test_taseron_sezonu() -> bool:
	var sz := MeydanIhale.sezon_yeni(42)
	var ih := MeydanIhale.sezon_ihalesi(sz)
	t.eq(int(ih["no"]), -1, "sezon ihalesi numarası -1")
	t.eq(MeydanIhale.madde_secenekleri(sz).size(), 3, "üç madde seçeneği")
	t.eq(MeydanIhale.madde_secenekleri(sz), MeydanIhale.madde_secenekleri(sz), "seçenekler aynı sezonda sabit")
	var sz2 := sz.duplicate(true)
	(sz2["maddeler"] as Array).append("toptan")
	(sz2["maddeler"] as Array).append("bedava")
	sz2["tur"] = 2
	var ih2 := MeydanIhale.sezon_ihalesi(sz2)
	t.ok(not "toptan" in MeydanIhale.madde_secenekleri(sz2), "seçilen madde tekrar çıkmaz")
	var h := MeydanIhale.hesap(ih2, (ih2["hedef"] as Array).size(), 3, [])
	t.eq(int(h["mermi"]), int(ih2["mermi"]), "depo fazlası: 3 mermiden 2'si bedava")
	t.ok(int(ih2["mermi"]) < int(MeydanIhale.gunluk(42 * 13 + 2)["mermi"]), "toptan mermi ucuzlatır")
	var batti := MeydanIhale.sezon_sonu(sz, -2000000)
	t.eq(batti["sonuc"], "batti", "kasa eksiye düşünce şirket batar")
	var son := sz.duplicate(true)
	son["tur"] = MeydanIhale.SEZON_TUR
	t.eq(MeydanIhale.sezon_sonu(son, 100)["sonuc"], "bitti", "beşinci ihaleden sonra sezon kapanır")
	t.eq(int(MeydanIhale.sezon_sonu(sz, 500)["sezon"]["kasa"]), MeydanIhale.SEZON_SERMAYE + 500, "kâr kasaya eklenir")
	var sg := sz.duplicate(true)
	sg["maddeler"] = ["sigorta"]
	var ihs := MeydanIhale.sezon_ihalesi(sg)
	t.eq(int(MeydanIhale.hesap(ihs, 1, 0, [["x", 1000000]])["ceza"]), 600000, "sigorta cezayı %40 azaltır")
	return true


func test_sentez_sesler() -> bool:
	for ad in ["kasa", "damga", "kolon"]:
		var w := MeydanSentez.al(ad)
		t.ok(w.data.size() > 4000, "%s sesi üretildi" % ad)
		var tepe := 0
		for i in range(0, w.data.size(), 2):
			tepe = maxi(tepe, absi(w.data.decode_s16(i)))
		t.ok(tepe > 8000 and tepe <= 32000, "%s sesi duyulur ve kırpılmıyor (tepe %d)" % [ad, tepe])
	t.ok(MeydanSentez.al("kasa") == MeydanSentez.al("kasa"), "ses bir kez üretilir")
	return true


func test_kirma_cati() -> bool:
	for boy in [Vector2(12, 9), Vector2(9, 12), Vector2(10, 10)]:
		var am := MeydanVarlik.kirma_cati(boy.x, boy.y, 2.2)
		var a: Array = am.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		t.ok(v.size() >= 12, "kırma çatıda en az dört eğimli yüz (%s)" % boy)
		var kotu := 0
		for i in range(0, v.size(), 3):
			# Godot ön yüzü saat yönünde: (b-a)×(c-a) normale ters bakar; normaller yukarı
			if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i]) >= 0.0 or n[i].y <= 0.0:
				kotu += 1
		t.eq(kotu, 0, "kırma çatı yüzleri dışa ve yukarı bakar (%s)" % boy)
	return true


func test_yaya_giysi() -> bool:
	# Bölgeler: el ve yüz ten, ayak ayakkabı, uyluk alt, üst kol üst giysi; şapkalı kişide başın üstü şapka.
	var t0 := MeydanInsanGorunum.tip(0)
	t.eq(MeydanInsanGorunum.bolge(10, Vector3(0.7, 1.4, 0), t0), "ten", "el ten rengi")
	t.eq(MeydanInsanGorunum.bolge(6, Vector3(0, 1.65, 0.1), t0), "ten", "yüzün önü ten rengi")
	t.eq(MeydanInsanGorunum.bolge(6, Vector3(0, 1.8, 0), t0), "sac", "başın üstü saç")
	t.eq(MeydanInsanGorunum.bolge(57, Vector3(0.1, 0.05, 0.05), t0), "ayakkabi", "ayak ayakkabı")
	t.eq(MeydanInsanGorunum.bolge(55, Vector3(0.1, 0.7, 0), t0), "alt", "uyluk alt giysi")
	t.eq(MeydanInsanGorunum.bolge(8, Vector3(0.3, 1.45, 0), t0), "ust", "üst kol üst giysi")
	t.eq(MeydanInsanGorunum.bolge(1, Vector3(0, 0.9, 0), t0), "alt", "bel altı alt giysi")
	t.eq(MeydanInsanGorunum.bolge(3, Vector3(0, 1.2, 0), t0), "ust", "gövde üst giysi")
	var t2 := MeydanInsanGorunum.tip(2)
	t.eq(int(t2["bas"]), 2, "kişi 2 şapkalı")
	t.eq(MeydanInsanGorunum.bolge(6, Vector3(0, 1.8, 0), t2), "sapka", "şapka başın üstünde")
	t.eq(MeydanInsanGorunum.bolge(6, Vector3(0, 1.65, 0.1), t2), "ten", "şapkalıda yüz açık")
	for k in MeydanInsanGorunum.KISI_SAYISI:
		t.ok(int(MeydanInsanGorunum.tip(k)["bas"]) in [0, 1, 2], "kişi %d: kısa saç, uzun saç ya da şapka" % k)
	var farkli := {}
	for k in MeydanInsanGorunum.KISI_SAYISI:
		var tk := MeydanInsanGorunum.tip(k)
		t.ok(absf((tk["ust"] as Color).get_luminance() - (tk["alt"] as Color).get_luminance()) >= 0.2, "kişi %d: üst ve alt giysi uzaktan ayrılır" % k)
		farkli[str(tk["ust"]) + str(tk["bas"])] = true
	t.ok(farkli.size() >= 7, "en az 7 farklı görünüş (%d)" % farkli.size())
	# Paylaşılan mesh: aynı üçgen sayısı, köşe rengi var, uzak ayrıntı seviyeleri (LOD) korunur.
	var m: Node3D = MeydanVarlik.glb("res://assets/cc0/karakter/UAL1_Standard.glb").instantiate()
	var mi: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
	var kaynak := mi.mesh
	var yeni := MeydanInsanGorunum.mesh(kaynak, 2)
	t.eq(yeni.get_surface_count(), kaynak.get_surface_count(), "yüzey sayısı aynı (yeni çizim çağrısı yok)")
	for s in kaynak.get_surface_count():
		t.eq((yeni.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), (kaynak.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), "yüzey %d üçgen sayısı aynı" % s)
		t.ok(yeni.surface_get_arrays(s)[Mesh.ARRAY_COLOR] != null, "yüzey %d köşe rengi var" % s)
		var lod_k: Array = RenderingServer.mesh_get_surface(kaynak.get_rid(), s).get("lods", [])
		var lod_y: Array = RenderingServer.mesh_get_surface(yeni.get_rid(), s).get("lods", [])
		t.eq(lod_y.size(), lod_k.size(), "yüzey %d uzak ayrıntı seviyeleri korunur" % s)
	t.ok(MeydanInsanGorunum.mesh(kaynak, 2) == yeni, "kişi mesh'i bir kez kurulur, paylaşılır")
	m.free()
	return true
