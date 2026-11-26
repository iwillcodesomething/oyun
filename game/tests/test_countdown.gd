extends RefCounted
var t

const DAY := 20800


func test_turkey_local_reset_time() -> bool:
	var now := DAY * 86400 + 20 * 3600 + 30 * 60   # 20.30 UTC = 23.30 TR
	t.eq(DailyCountdown.countdown_text(now, 3 * 3600), "Yeni günlük tur 3 sa 30 dk sonra · 03.00", "TR: 03.00'te değişir")
	return true


func test_utc_and_last_minute() -> bool:
	t.eq(DailyCountdown.countdown_text(DAY * 86400 + 86400 - 45, 0), "Yeni günlük tur 45 sn sonra · 00.00", "son dakika saniye gösterir")
	t.eq(DailyCountdown.countdown_text(DAY * 86400 + 86400 - 600, -5 * 3600), "Yeni günlük tur 10 dk sonra · 19.00", "UTC-5")
	return true
