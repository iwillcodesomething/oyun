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


func test_citizen_becomes_follower_and_scatters_on_bonk() -> bool:
	var c := SokakNpc.new()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	c.setup("vatandas", null, r)
	var leader := Node3D.new()
	t.ok(not c.admire(0, leader, 0.6, "Sen"), "yarım hayranlık: henüz takipçi değil")
	t.ok(c.admire(0, leader, 0.6, "Sen"), "hayranlık dolunca takipçi olur")
	t.eq(c.state, SokakNpc.S.FOLLOW, "takip durumu")
	t.ok(c.sign_label.visible, "pankart görünür")
	c.bonk(Vector3.ZERO, 3.0)
	t.eq(c.leader_id, -1, "devrilen takipçi dağılır")
	var z := SokakNpc.new()
	z.setup("zabita", null, r)
	t.ok(not z.admire(0, leader, 5.0, "Sen"), "zabıta hayran olmaz")
	c.free(); z.free(); leader.free()
	return true


func test_chaos_attribution_only_player() -> bool:
	var p := SokakProp.make("koni")
	t.ok(not p.by_player(), "kimse dokunmadı: oyuncunun değil")
	p.touch(3)
	t.ok(not p.by_player(), "bot tekmeledi: oyuncunun değil")
	p.touch(0)
	t.ok(p.by_player(), "oyuncu dokundu: oyuncunun")
	var m := SokakModule.new()
	m._mine = false
	m._event("bonk", Vector3.ZERO, 1000, 5.0)
	t.eq([m.live, m.heat], [0, 0.0], "başkasının kaosu izlenme ve aranma yazmaz")
	m._mine = true
	m._event("dance", Vector3.ZERO, 900, 0.0, false, false)
	t.eq(m.heat, 0.0, "yasal dans aranma vermez")
	p.free(); m.free()
	return true



func test_city_has_free_plots_and_kurum_doors() -> bool:
	var m := SokakModule.new()
	var r := RandomNumberGenerator.new()
	r.seed = 7
	m.world = Node3D.new()
	m._plots(r)
	var free := m.plots.filter(func(p): return p["owner"] < 0).size()
	t.ok(m.plots.size() >= 12, "en az 12 arsa (%d)" % m.plots.size())
	t.ok(free >= 6, "oyuncuya satılık arsa kalır (%d)" % free)
	t.eq(m.kurum_kapilari().size(), 5, "5 kurum kapısı")
	m.world.free()
	m.free()
	return true
