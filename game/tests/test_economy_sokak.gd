extends RefCounted
## Absürdiye ekonomisi (A4–A5): vergi kaçırma, gizli oda, karaborsa, torpil.
var t


func _eco() -> SokakEconomy:
	var p := SokakPolitics.new()
	p.setup(5)
	p.bot_free_for_test()
	var e := SokakEconomy.new()
	e.setup(p, 5)
	return e


func test_salary_and_tax_honest() -> bool:
	var e := _eco()
	e.ise_gir(0, "esnaf")
	e.update(SokakEconomy.MAAS_ARALIGI + 0.01)
	t.eq(e.para(0), 50 + 8, "maaş yattı")
	e.pol.actors[0]["gelir"] = 100.0
	var r := e.vergi_tahsil()
	t.eq(r["odenen"], 20, "%20 vergi, tam beyan")
	t.eq(r["yakalandi"], false, "dürüst mükellef denetlenmez")
	return true


func test_tax_evasion_can_be_caught() -> bool:
	var yakalanan := 0
	for s in 40:
		var e := _eco()
		e.rng.seed = s
		e.pol.actors[0]["para"] = 500.0
		e.pol.actors[0]["gelir"] = 200.0
		e.beyan(0, 0.0)
		var r := e.vergi_tahsil()
		t.eq(r["odenen"], 0, "sıfır beyan: vergi ödenmez")
		if r["yakalandi"]: yakalanan += 1
	t.ok(yakalanan > 10 and yakalanan < 35, "kaçıran ~%%60 olasılıkla yakalanır (%d/40)" % yakalanan)
	return true


func test_secret_room_and_raid() -> bool:
	var e := _eco()
	e.pol.actors[0]["para"] = 300.0
	t.ok(e.gizli_oda_yap(0, "1234"), "gizli oda yapılır (100)")
	e.sakla(0, 150.0)
	t.eq([e.para(0), int(e.pol.actors[0]["gizli"])], [50, 150], "para gizli odaya")
	t.ok(not e.kod_dogru(0, "9999"), "yanlış şifre açmaz")
	t.ok(e.kod_dogru(0, "1234"), "doğru şifre açar")
	var bulunan := 0
	for s in 30:
		e.rng.seed = s
		e.pol.actors[0]["gizli"] = 100.0
		if e.ev_aramasi(0)["buldu"]: bulunan += 1
	t.ok(bulunan > 18, "zayıf şifre (1234) çoğunlukla bulunur (%d/30)" % bulunan)
	e.pol.actors[0]["kod"] = "5831"
	bulunan = 0
	for s in 30:
		e.rng.seed = s
		e.pol.actors[0]["gizli"] = 100.0
		if e.ev_aramasi(0)["buldu"]: bulunan += 1
	t.ok(bulunan < 10, "güçlü şifre nadiren bulunur (%d/30)" % bulunan)
	return true


func test_black_market_and_torpil() -> bool:
	var e := _eco()
	var pres := e.pol.president
	t.eq(e.urun_fiyati("megafon"), 80, "normal fiyat")
	t.ok(e.yasakla(pres, "megafon", true), "başkan yasaklar")
	t.ok(not e.yasakla(0, "fisek", true), "başkan olmayan yasaklayamaz")
	t.eq(e.urun_fiyati("megafon"), 240, "karaborsa 3 kat")
	e.pol.actors[0]["para"] = 300.0
	t.eq(e.satin_al(0, "megafon")["karaborsa"], true, "yasaklı ürün karaborsadan")
	t.eq(e.izin_suresi(0), SokakEconomy.IZIN_SURESI, "torpilsiz izin bekler")
	e.pol.actors[0]["para"] = 300.0
	t.ok(e.torpil_al(0), "torpil alınır")
	t.eq(e.izin_suresi(0), 0.0, "torpille izin anında")
	return true
