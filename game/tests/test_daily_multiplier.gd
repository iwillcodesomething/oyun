extends RefCounted
var t

const DAY := 20800
const NOW := DAY * 86400 + 3600


func test_first_day_average_performance_gives_x2() -> bool:
	var dm := DailyMultiplier.new()
	var r := dm.submit("free", 500, DAY, NOW, false)
	t.eq(r["value"], 2.0, "geçmiş yok: oran 1 → ×2")
	return true


func test_normalized_against_personal_average() -> bool:
	var dm := DailyMultiplier.new()
	for i in 7:
		dm.submit("free", 1000, DAY - 7 + i, (DAY - 7 + i) * 86400, false)
	var r := dm.submit("free", 500, DAY, NOW + 90000, false)   # önceki çarpanın süresi doldu
	t.eq(r["value"], 1.0, "ortalamanın yarısı → taban ×1")
	r = dm.submit("free", 1500, DAY, NOW + 90100, false)
	t.eq(r["value"], 3.0, "ortalamanın 1,5 katı → tavan ×3")
	t.ok(r["raised"], "yükseldi")
	return true


func test_never_decreases_within_window() -> bool:
	var dm := DailyMultiplier.new()
	dm.submit("free", 800, DAY, NOW, false)
	var r := dm.submit("free", 100, DAY, NOW + 60, false)
	t.eq(r["value"], 2.0, "kötü tur çarpanı düşürmez")
	return true


func test_expires_after_24h() -> bool:
	var dm := DailyMultiplier.new()
	dm.submit("free", 800, DAY, NOW, false)
	t.eq(dm.current(NOW + 86399), 2.0, "24 saat içinde geçerli")
	t.eq(dm.current(NOW + 86400), 1.0, "24 saat sonra taban")
	return true


func test_permanent_record_bonus_capped() -> bool:
	var dm := DailyMultiplier.new()
	for i in 40:
		dm.submit("daily", 100 + i, DAY, NOW, true)
	t.ok(absf(dm.permanent_bonus() - 0.5) < 0.0001, "kalıcı bonus +%50'de sınırlı")
	var c := DailyMultiplier.from_dict(JSON.parse_string(JSON.stringify(dm.to_dict())))
	t.eq(c.all_time_records, 40, "serileştirme")
	return true
