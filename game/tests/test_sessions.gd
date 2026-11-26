extends RefCounted
var t

const DAY := 20800
const T := DAY * 86400 * 1000 + 10 * 3600 * 1000   # 10.00 UTC
const MIN := 60 * 1000


func test_short_break_same_session() -> bool:
	var s := SessionTracker.new()
	s.foreground(T); s.background(T + 5 * MIN)
	s.foreground(T + 20 * MIN); s.background(T + 25 * MIN)
	var d := s.day_stats(DAY)
	t.eq(d["sessions"], 1, "30 dk'dan kısa ara: aynı oturum")
	t.eq(d["play_ms"], 10 * MIN, "süre yalnızca ön plan")
	return true


func test_long_break_new_session() -> bool:
	var s := SessionTracker.new()
	s.foreground(T); s.background(T + 5 * MIN)
	s.foreground(T + 40 * MIN); s.background(T + 42 * MIN)
	t.eq(s.day_stats(DAY)["sessions"], 2, "30 dk'dan uzun ara: yeni oturum")
	return true


func test_midnight_split() -> bool:
	var s := SessionTracker.new()
	var before_mid := (DAY + 1) * 86400 * 1000 - 10 * MIN
	s.foreground(before_mid); s.background(before_mid + 25 * MIN)
	t.eq(s.day_stats(DAY)["play_ms"], 10 * MIN, "gece yarısından önceki kısım")
	t.eq(s.day_stats(DAY + 1)["play_ms"], 15 * MIN, "sonraki kısım ertesi güne")
	return true


func test_crash_recovery_uses_heartbeat() -> bool:
	var s := SessionTracker.new()
	s.foreground(T); s.heartbeat(T + 3 * MIN)
	var c := SessionTracker.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))   # zorla kapatıldı
	c.foreground(T + 10 * MIN)
	t.eq(c.day_stats(DAY)["sessions"], 1, "son kalp atışından 7 dk sonra dönüş: aynı oturum")
	t.eq(c.day_stats(DAY)["play_ms"], 3 * MIN, "kayıp süre sayılmaz")
	return true


func test_summary_and_csv() -> bool:
	var s := SessionTracker.new()
	s.foreground(T); s.round_played(T + MIN); s.round_played(T + 2 * MIN); s.background(T + 6 * MIN)
	var sm := s.summary(DAY)
	t.eq([sm["sessions"], sm["rounds"]], [1, 2], "özet")
	t.ok(absf(sm["play_min"] - 6.0) < 0.01, "6 dk")
	t.ok(s.to_csv().contains("2026-12-13,1,6.0,2,6.0,0,0"), "CSV satırı")
	return true
