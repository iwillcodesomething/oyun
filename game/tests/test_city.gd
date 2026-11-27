extends RefCounted
## A5.1 · 2×2 km ada şehri: semtler, yol ağı, GPS rotası, kaldırım, chunk determinizmi.
var t


func test_districts_cover_all_eight() -> bool:
	var seen := {}
	var x := -980.0
	while x <= 980.0:
		var z := -980.0
		while z <= 980.0:
			seen[SokakCity.district(Vector3(x, 0, z))] = true
			z += 20.0
		x += 20.0
	for d in ["merkez", "gokdelen", "carsi", "banliyo", "liman", "sanayi", "gecekondu", "cevreyolu"]:
		t.ok(seen.has(d), "semt var: " + d)
	t.eq(SokakCity.district(Vector3.ZERO), "merkez", "merkez ortada")
	t.eq(SokakCity.district(Vector3(400, 0, 600)), "sanayi", "GD sanayi")
	t.eq(SokakCity.district(Vector3(600, 0, -100)), "liman", "doğu liman")
	t.eq(SokakCity.district(Vector3(-400, 0, 600)), "gecekondu", "GB gecekondu")
	t.eq(SokakCity.district_name(Vector3(-500, 0, 0)), "BANLİYÖ", "semt adı Türkçe")
	return true


func test_road_grid_and_snap() -> bool:
	t.ok(SokakCity.on_road(Vector3(80, 0, 13)), "x=80 yol")
	t.ok(not SokakCity.on_road(Vector3(100, 0, 100)), "blok ortası yol değil")
	t.ok(not SokakCity.on_road(Vector3(990, 0, 0)), "kıyıda yol yok")
	var s := SokakCity.snap_to_road(Vector3(97, 0, 13))
	t.ok(SokakCity.on_road(s), "yola oturtma yol üstünde")
	t.ok(s.distance_to(Vector3(97, 0, 13)) <= 20.0, "yola oturtma yakın")
	return true


func test_route_follows_roads() -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var bad := 0
	for i in 200:
		var a := Vector3(r.randf_range(-900, 900), 0, r.randf_range(-900, 900))
		var b := Vector3(r.randf_range(-900, 900), 0, r.randf_range(-900, 900))
		var pts := SokakCity.route(a, b)
		if pts.size() < 1 or pts.size() > 4:
			bad += 1
			continue
		for k in range(1, pts.size()):
			var p0 := pts[k - 1]
			var p1 := pts[k]
			# her parça eksen hizalı ve bir yol çizgisinin üstünde
			var axis := absf(p0.x - p1.x) < 0.01 or absf(p0.z - p1.z) < 0.01
			var mid := (p0 + p1) * 0.5
			if not axis or not SokakCity.on_road(mid):
				bad += 1
				break
		if pts[pts.size() - 1].distance_to(SokakCity.snap_to_road(b)) > 0.1:
			bad += 1
	t.eq(bad, 0, "200 rastgele GPS rotası yol üstünde ve L biçimli")
	return true


func test_sidewalk_near_stays_close() -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var bad := 0
	for i in 200:
		var c := Vector3(r.randf_range(-800, 800), 0, r.randf_range(-800, 800))
		var p := SokakCity.sidewalk_near(r, c, 40.0, 80.0)
		if p.distance_to(c) > 100.0 or SokakCity.on_road(p) or not SokakCity.on_island(p):
			bad += 1
	t.eq(bad, 0, "kaldırım noktası yakın, yolda değil, adada")
	# küçük yarıçapta bile sabit noktaya düşmez (taksi inişi)
	var far := 0
	for i in 100:
		var c2 := Vector3(r.randf_range(-800, 800), 0, r.randf_range(-800, 800))
		var q := SokakCity.sidewalk_near(r, c2, 0.0, 10.0)
		if q.distance_to(c2) > 40.0 or SokakCity.on_road(q):
			far += 1
	t.eq(far, 0, "dar yarıçapta kaldırım yakın ve yolda değil")
	return true


func test_chunk_generation_is_deterministic() -> bool:
	var a := SokakCity.new()
	var b := SokakCity.new()
	a.load_chunk(Vector2i(3, -2))
	b.load_chunk(Vector2i(3, -2))
	var ra: Array = a.chunks[Vector2i(3, -2)]["rects"]
	var rb: Array = b.chunks[Vector2i(3, -2)]["rects"]
	t.ok(ra.size() > 0, "chunk'ta bina var")
	t.eq(ra, rb, "aynı tohum, aynı chunk")
	a.load_chunk(Vector2i(-3, 4))
	t.ok(a.blocked(Vector3((ra[0] as Rect2).get_center().x, 0, (ra[0] as Rect2).get_center().y)), "bina tabanı dolu sayılır")
	a.free()
	b.free()
	return true


## A5.1 · Z9–Z10: şöhret seviyesi, açılanlar ve dönem olayı takvimi
func test_sohret_levels_and_unlocks() -> bool:
	t.eq(SokakSohret.seviye(0), 1, "0 puan: seviye 1")
	t.eq(SokakSohret.seviye(100), 2, "100 puan: seviye 2")
	t.eq(SokakSohret.seviye(99999), 10, "üst sınır 10")
	t.eq(SokakSohret.ev_tipleri(1).size(), 6, "başta 6 ev tipi")
	t.eq(SokakSohret.ev_tipleri(5).size(), 10, "seviye 5: 10 ev tipi")
	t.eq(SokakSohret.acilanlar(1, 4), ["BAŞLANGIÇ PARASI +100 P", "YENİ EV TİPLERİ: G, H", "DÖNEM BAŞINDA KENDİ ARABAN"], "1→4 açılanlar")
	t.eq(SokakSohret.kazanc(50000, 9, 6, 120), 100 + 225 + 90 + 24, "dönem sonu şöhret kazancı")
	var il := SokakSohret.ilerleme(175)
	t.ok(absf(float(il[0]) - 0.5) < 0.01 and int(il[1]) == 75, "seviye ilerlemesi")
	return true


func test_event_schedule() -> bool:
	var bad := 0
	var seen := {}
	for sd in range(1, 101):
		var tk := SokakSohret.takvim(sd, 900.0)
		if tk.size() < 2 or tk.size() > 3:
			bad += 1
		var ids := {}
		var last := 0.0
		for o in tk:
			ids[o["id"]] = true
			seen[o["id"]] = true
			if float(o["t"]) <= last or float(o["t"]) >= 900.0:
				bad += 1
			last = float(o["t"])
		if ids.size() != tk.size():
			bad += 1
		if str(SokakSohret.takvim(sd, 900.0)) != str(tk):
			bad += 1
	t.eq(bad, 0, "100 tohumda 2–3 farklı olay, sıralı, deterministik")
	t.eq(seen.size(), SokakSohret.OLAYLAR.size(), "her olay türü bir dönemde çıkabiliyor")
	return true


## A5.1 · Z11: ev içi düzeni kaydedilir ve geri yüklenir; bozuk veri güvenle reddedilir.
func test_house_layout_roundtrip() -> bool:
	var e := SokakEv.new()
	e.layout = SokakEv.VARSAYILAN.duplicate(true)
	e.gizli_duvar = "dogu"
	e.layout.append({"m": "toilet", "x": 5.0, "z": 3.0, "r": 1})
	var d := e.to_data()
	var json := JSON.stringify(d)
	var back: Dictionary = JSON.parse_string(json)
	var e2 := SokakEv.new()
	e2.from_data(back)
	t.eq(e2.gizli_duvar, "dogu", "gizli duvar korunur")
	t.eq(e2.layout.size(), e.layout.size(), "eşya sayısı korunur")
	t.eq(int(e2.layout[-1]["r"]), 1, "dönüş korunur (JSON float → int)")
	var e3 := SokakEv.new()
	e3.from_data({"v": 1, "duvar": "tavan", "esya": [{"m": "roket", "x": 0, "z": 0}, {"m": "chair", "x": 99, "z": -99, "r": 6}]})
	t.eq(e3.gizli_duvar, "kuzey", "geçersiz duvar → kuzey")
	t.eq(e3.layout.size(), 1, "bilinmeyen eşya atılır")
	t.ok(absf(float(e3.layout[0]["x"])) < SokakEv.W / 2, "konum odaya kırpılır")
	e.free(); e2.free(); e3.free()
	return true
