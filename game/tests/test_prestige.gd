extends RefCounted
var t


func test_idle_alone_cannot_prestige() -> bool:
	var p := Prestige.new()
	t.ok(not p.can_prestige(BigNum.of(1e30)), "hedefler yoksa sınırsız üretim prestij açmaz")
	return true


func test_goals_from_round_stats() -> bool:
	var p := Prestige.new()
	var newly := p.submit_round(700, {"max_combo": 2})
	t.eq(newly.size(), 1, "skor hedefi tamamlandı")
	t.ok(not p.all_goals_done(), "kombo hedefi eksik")
	p.submit_round(100, {"max_combo": 5})
	t.ok(p.all_goals_done(), "farklı turlarda hedefler tamamlanabilir")
	t.ok(not p.can_prestige(BigNum.of(10.0)), "üretim eşiği de gerekir")
	t.ok(p.can_prestige(BigNum.of(60_000.0)), "hedefler + eşik = prestij açık")
	return true


func test_missing_stat_is_skipped() -> bool:
	var p := Prestige.new()
	p.submit_round(700, {"taps": 3})   # sahte modül: max_combo üretmez
	t.ok(p.all_goals_done(), "modülde olmayan istatistik hedefi atlanır, skor hedefi yeter")
	return true


func test_prestige_effects() -> bool:
	var p := Prestige.new()
	p.submit_round(700, {"max_combo": 5})
	var target0: int = p.goals()[0]["target"]
	var gain := p.do_prestige(BigNum.of(200_000.0))
	t.eq(gain, 2, "puan = taban(kök(200000/50000))")
	t.eq(p.level, 1, "seviye arttı")
	t.ok(not p.all_goals_done(), "hedefler sıfırlandı")
	t.ok(int(p.goals()[0]["target"]) > target0, "hedef zorlaştı")
	t.ok(absf(p.multiplier() - 1.5) < 0.0001, "2 puan → ×1,5")
	t.eq(p.free_mode_rules(), {"extra_seconds": 5}, "seviye 1 kural açılımı")
	var c := Prestige.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq([c.level, c.points], [1, 2], "serileştirme")
	return true
