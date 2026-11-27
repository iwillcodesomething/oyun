extends RefCounted
## Kural Dışı 3D: sahne ağacı gerektirmeyen mantık testleri.
var t


func test_fmt_views() -> bool:
	t.eq(SokakModule.fmt_views(950), "950", "bin altı")
	t.eq(SokakModule.fmt_views(10800), "10,8B", "bin: virgüllü ondalık + B")
	t.eq(SokakModule.fmt_views(2345678), "2,35Mn", "milyon")
	return true


func test_slot_runs_three_minutes_headless() -> bool:
	var m := SokakModule.new()
	var r := RoundRunner.simulate(m, 5, {RoundModule.RULE_DURATION_SECONDS: 180}, InputLog.new())
	t.eq(r["ticks"], 180 * 60, "süre kuralı uygulanır")
	t.eq(m._duration_ticks, 180 * 60, "süre tick'e çevrilir")
	t.eq(r["score"], 0, "kaos yoksa izlenme yok")
	t.ok(String(r["stats"]["summary"]).begins_with("İzlenme"), "tur özeti")
	m.free()
	return true


func test_event_scoring_live_and_law_multiplier() -> bool:
	var m := SokakModule.new()
	m._event("break", Vector3.ZERO, 1000, 3.0)
	t.eq(m.live, 1250, "ilk olay: kombo 1 → ×1,25")
	t.eq(m.views, 0, "olay önce canlı videoya yazılır")
	var before := m.live
	m._event("dance", Vector3.ZERO, 1000, 1.5, false, true)
	t.eq(m.live - before, 2500, "yasak eylem ×2 (dans komboyu artırmaz)")
	t.ok(m.heat > 3.0, "yasak ısıyı da katlar")
	m._upload(true)
	t.eq(m.views, before + 2500, "yükleme canlıyı kasaya geçirir")
	t.eq(m.live, 0, "canlı sıfırlanır")
	m.free()
	return true


func test_end_with_stars_loses_live_video() -> bool:
	var m := SokakModule.new()
	m.live = 5000
	m.stars = 2
	m.finish()
	t.eq(m.views, 0, "kovalanırken süre biterse video yüklenmez")
	t.eq(int(m.stats["lost"]), 5000, "kaybolan izlenme sayılır")
	var m2 := SokakModule.new()
	m2.live = 5000
	m2.finish()
	t.eq(m2.views, 5000, "kovalayan yoksa son video yüklenir")
	m.free(); m2.free()
	return true


func test_prop_factory_builds_shapes() -> bool:
	for k in ["karpuz", "sandik", "sedan", "pizza"]:
		var p := SokakProp.make(k)
		var shapes := p.find_children("*", "CollisionShape3D", false, false)
		t.eq(shapes.size(), 1, "%s: tek çarpışma şekli" % k)
		t.ok(p.height() > 0.05, "%s: model boyutu ölçüldü" % k)
		p.free()
	return true
