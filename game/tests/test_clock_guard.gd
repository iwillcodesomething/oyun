extends RefCounted
var t

const D := 20800
const T := D * 86400 + 12 * 3600


func test_normal_progress_ok() -> bool:
	var g := ClockGuard.new()
	t.eq(g.check(T, 1000)["tampered"], false, "ilk açılış")
	t.eq(g.check(T + 3600, 4600)["tampered"], false, "1 saat sonra, uptime uyumlu")
	t.eq(g.check(T + 7200, 10)["tampered"], false, "cihaz yeniden başladı (uptime küçük): ileri kontrolü atlanır")
	t.ok(g.daily_allowed(D), "günlük tur açık")
	return true


func test_clock_set_back_locks_today() -> bool:
	var g := ClockGuard.new()
	g.check(T, 1000)
	var r := g.check(T - 3600, 1100)
	t.eq([r["tampered"], r["reason"]], [true, "geri"], "geri alma tespit edildi")
	t.ok(not g.daily_allowed(D), "bugünün günlük turu kilitli")
	return true


func test_small_ntp_correction_tolerated() -> bool:
	var g := ClockGuard.new()
	g.check(T, 1000)
	t.eq(g.check(T - 60, 1001)["tampered"], false, "60 sn geri düzeltme tolere edilir")
	return true


func test_forward_jump_locks_future_day_then_normal_day_ok() -> bool:
	var g := ClockGuard.new()
	g.check(T, 1000)
	var r := g.check(T + 86400, 1100)              # 100 sn geçmiş ama saat 1 gün ileri
	t.eq([r["tampered"], r["reason"]], [true, "ileri"], "ileri atlama tespit edildi")
	t.ok(not g.daily_allowed(D + 1), "ileri atlanan gün kilitli")
	var r2 := g.check(T + 200, 1200)               # saat düzeltildi
	t.eq(r2["tampered"], false, "düzeltme yanlış alarm vermez")
	t.ok(g.daily_allowed(D), "gerçek gün açık")
	return true


func test_day_regression_across_restart() -> bool:
	var g := ClockGuard.new()
	g.check(T, 1000)
	g.check(T + 86400, 5)                           # yeniden başlatma + ertesi gün (tespit edilemez)
	var r := g.check(T + 300, 10)                   # gün geri gitti
	t.eq([r["tampered"], r["reason"]], [true, "geri"], "geri gitme tespit edildi")
	t.ok(not g.daily_allowed(D), "geriye dönülen gün kilitli")
	var c := ClockGuard.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.ok(not c.daily_allowed(D), "serileştirme")
	return true
