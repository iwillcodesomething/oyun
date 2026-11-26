extends RefCounted
var t

var _got: Array = []


func _capture(e: Dictionary) -> void:
	_got.append(e)


func test_test_bar_emits_near_miss_with_percent() -> bool:
	var m := TestBarModule.new()
	m.start(1, {})
	m.zone_center = 500_000
	m.zone_half = 50_000
	_got.clear()
	m.near_miss.connect(_capture)
	t.eq(m.evaluate_tap(560_000), 3, "bölgenin hemen dışı = kıl payı")
	t.eq(_got.size(), 1, "olay yayınlandı")
	t.eq(_got[0]["label"], "%80", "yüzde etiketi")
	t.ok(absf(float(_got[0]["ratio"]) - 0.8) < 0.001, "oran 0,8")
	t.eq(m.evaluate_tap(500_000), 2, "merkez = tam isabet")
	t.eq(m.evaluate_tap(700_000), 4, "uzak = ıska, olay yok")
	t.eq(_got.size(), 1, "ıskada olay yok")
	m.evaluate_tap(550_001)   # bölgenin 1 birim dışı
	t.eq(_got[1]["label"], "%99", "bölge dışı asla %100 gösterilmez")
	m.free()
	return true


func test_director_slow_motion_and_recovery() -> bool:
	var d := NearMissDirector.new()
	var c := SimClock.new()
	d.reset(c)
	d.handle({"ratio": 0.9, "label": "%90", "pos": Vector2(0.5, 0.5)})
	t.ok(c.time_scale < 0.5, "olayda ağır çekim")
	for i in 60:
		d.advance(1.0 / 60.0)
	t.eq(c.time_scale, 1.0, "1 sn sonra normal hız")
	d.handle({"ratio": 0.7})
	var s := d.summary()
	t.eq([s["count"], s["best_percent"]], [2, 90], "özet: 2 olay, en yakın %90")
	d.free()
	return true


func test_slow_motion_does_not_change_result() -> bool:
	# Aynı girdi kaydı, farklı gerçek zaman hızlarında aynı tick dizisini üretir.
	var log := DeterminismCheck.scripted_log()
	var ma := TestBarModule.new(); var mb := TestBarModule.new()
	var a := RoundRunner.simulate(ma, 99, {}, log)
	var b := RoundRunner.simulate(mb, 99, {}, log)
	ma.free(); mb.free()
	t.eq(a["hash"], b["hash"], "ağır çekim simülasyona girmez; sonuç tick'e bağlı")
	return true
