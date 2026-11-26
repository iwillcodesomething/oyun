extends RefCounted
var t


func test_day_index_known_date() -> bool:
	# 2026-11-26 00:00 UTC = 20783 * 86400
	t.eq(DailySeed.day_index(20783 * 86400), 20783, "gün başı")
	t.eq(DailySeed.day_index(20783 * 86400 + 86399), 20783, "gün sonu")
	t.eq(DailySeed.day_index(20784 * 86400), 20784, "ertesi gün")
	t.eq(DailySeed.date_label(20783), "2026-11-26", "tarih etiketi")
	t.eq(DailySeed.challenge_number(20783), 1, "ilk meydan okuma numarası")
	return true


func test_same_day_same_seed_next_day_different() -> bool:
	var a := DailySeed.seed_for_day(DailySeed.day_index(20783 * 86400 + 100))
	var b := DailySeed.seed_for_day(DailySeed.day_index(20783 * 86400 + 80000))
	var c := DailySeed.seed_for_day(20784)
	t.eq(a, b, "aynı gün aynı tohum")
	t.ok(a != c, "ertesi gün farklı tohum")
	return true


func test_outside_user_range() -> bool:
	t.ok(DailySeed.seed_for_day(0) >= DailySeed.USER_SEED_MAX, "günlük tohum kullanıcı aralığı dışında")
	t.ok(DailySeed.is_daily_seed(DailySeed.seed_for_day(20783)), "günlük tohum tanınır")
	t.ok(not DailySeed.is_daily_seed(123456), "kullanıcı tohumu günlük sayılmaz")
	return true


func test_week_starts_monday() -> bool:
	# 2026-11-23 pazartesi (20780), 2026-11-29 pazar (20786), 2026-11-30 pazartesi (20787)
	var w := DailySeed.week_index(20780)
	t.eq(DailySeed.week_index(20786), w, "pazar aynı haftada")
	t.eq(DailySeed.week_index(20787), w + 1, "pazartesi yeni hafta")
	t.eq(DailySeed.week_index(20779), w - 1, "pazar önceki haftada")
	return true
