extends RefCounted
## A6 · Meclis + modüler kanun + bütçe (M1–M6).
var t


func _m() -> SokakMeclis:
	var p := SokakPolitics.new()
	p.setup(5)
	p.bot_free_for_test()
	var m := SokakMeclis.new()
	m.setup(p, 5)
	return m


func test_kanun_metni_ve_tablo() -> bool:
	var k := SokakMeclis.yap("esnaf", "dans", "3dk", "yasak")
	t.eq(k["metin"], "ESNAFA DANS YASAK · 3 DK", "kanun cümlesi")
	t.eq(SokakMeclis.yap("herkes", "karpuz", "1dk", "vergi")["metin"], "HERKESE KARPUZ TAŞIMAK VERGİSİ 10 P · 1 DK", "vergi cümlesi")
	for kim in SokakMeclis.KIM:
		for ne in SokakMeclis.NE:
			t.ok(SokakMeclis.yap(kim, ne, "donem", "zorunlu")["metin"] != "", "her birleşim cümle kurar: %s/%s" % [kim, ne])
	return true


func test_bagliyor_baskan_dahil() -> bool:
	var m := _m()
	var p := m.pol
	t.ok(m.bagliyor(SokakMeclis.yap("herkes", "dans", "1dk", "yasak"), p.president), "HERKES başkanı da bağlar (M3)")
	p.actors[0]["is"] = "esnaf"
	t.ok(m.bagliyor(SokakMeclis.yap("esnaf", "dans", "1dk", "yasak"), 0), "esnaf kanunu esnafı bağlar")
	t.ok(not m.bagliyor(SokakMeclis.yap("polis", "dans", "1dk", "yasak"), 0), "polis kanunu esnafı bağlamaz")
	p.actors[0]["ev"] = true
	t.ok(m.bagliyor(SokakMeclis.yap("evsahibi", "ev", "1dk", "vergi"), 0), "ev sahibi kanunu")
	return true


func test_oylama_ve_yururluk() -> bool:
	var m := _m()
	m._bot_t = 1e9   # bot başkan araya girmesin
	var p := m.pol
	p.actors[0]["nufuz"] = 30.0
	t.ok(m.vekil_mi(0), "nüfuz 30: milletvekili (M1)")
	p.actors[0]["nufuz"] = 10.0
	t.ok(not m.vekil_mi(0), "nüfuz 10: vekil değil")
	t.ok(not m.teklif(0, SokakMeclis.yap("herkes", "dans", "1dk", "yasak")), "vekil olmayan teklif edemez")
	p.actors[0]["nufuz"] = 30.0
	for a in p.actors:
		if int(a["id"]) != 0: a["nufuz"] = 30.0
	t.ok(m.teklif(0, SokakMeclis.yap("polis", "araba", "1dk", "vergi")), "vekil teklif eder")
	t.ok(not m.teklif(0, SokakMeclis.yap("polis", "dans", "1dk", "vergi")), "oylama sürerken ikinci teklif yok")
	t.ok(not m.oy_ver(0, true), "teklif eden zaten evet saydı")
	var sonuc := [null]
	m.oylama_bitti.connect(func(k, g, e, h): sonuc[0] = [g, e, h])
	for i in 100:
		m.update(0.25)
	t.ok(sonuc[0] != null, "20 sn sonra oylama kapanır")
	var g: bool = sonuc[0][0]
	t.eq(m.kanunlar.size(), 1 if g else 0, "geçen kanun yürürlükte")
	if g:
		for i in 300:
			m.update(0.25)
		t.eq(m.kanunlar.size(), 0, "1 dk sonra süresi dolar")
	return true


func test_ihlal_ve_zorunlu() -> bool:
	var m := _m()
	m.kanunlar.append(SokakMeclis.yap("herkes", "dans", "3dk", "yasak"))
	m.kanunlar.append(SokakMeclis.yap("herkes", "dans", "3dk", "vergi"))
	m.kanunlar.append(SokakMeclis.yap("herkes", "zipla", "3dk", "zorunlu"))
	t.eq(m.ihlal(0, "dans"), ["yasak", "vergi"], "dans: yasak + vergi")
	t.eq(m.ihlal(0, "karpuz"), [], "karpuz serbest")
	t.eq(m.zorunlular(0).size(), 1, "zıplamak zorunlu")
	return true


func test_butce_toplam_100() -> bool:
	var m := _m()
	var p := m.pol
	t.ok(not m.butce_ayarla(0, "polis", 10), "başkan olmayan bütçeye dokunamaz")
	p.president = 0
	var r := RandomNumberGenerator.new()
	r.seed = 2
	for i in 200:
		var k: String = ["polis", "belediye", "tv"][r.randi() % 3]
		m.butce_ayarla(0, k, [-10, 10, 30, -30][r.randi() % 4])
		var top := int(m.butce["polis"]) + int(m.butce["belediye"]) + int(m.butce["tv"])
		if top != 100 or int(m.butce["polis"]) < 0 or int(m.butce["tv"]) < 0 or int(m.butce["belediye"]) < 0:
			t.ok(false, "bütçe bozuldu: %s" % str(m.butce))
			return true
	t.ok(true, "200 rastgele ayarda toplam 100, eksi yok")
	m.butce = {"polis": 100, "belediye": 0, "tv": 0}
	t.eq(m.devriye(), 5, "polis %100: 5 devriye")
	t.ok(m.yeniden_yapim_carpani() > 1.5, "belediyesiz yeniden yapım yavaş")
	return true


func test_bot_baskan_teklif_eder() -> bool:
	var m := _m()
	var p := m.pol
	for a in p.actors: a["nufuz"] = 30.0
	var acildi := [false]
	m.oylama_basladi.connect(func(_k): acildi[0] = true)
	for i in 400:
		m.update(0.25)
	t.ok(acildi[0], "bot başkan 100 sn içinde kanun teklif eder")
	return true
