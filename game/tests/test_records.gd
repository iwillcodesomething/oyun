extends RefCounted
var t

const MON := 20787   # 2026-11-30 pazartesi


func test_first_score_breaks_all_time() -> bool:
	var b := RecordBook.new()
	var r := b.submit(100, MON)
	t.eq(r["tier"], RecordBook.TIER_ALL, "ilk skor tüm zamanlar rekoru")
	return true


func test_zero_score_is_not_record() -> bool:
	var b := RecordBook.new()
	t.eq(b.submit(0, MON)["tier"], RecordBook.TIER_NONE, "0 puan rekor sayılmaz")
	return true


func test_tiers_and_gap() -> bool:
	var b := RecordBook.new()
	b.submit(500, MON)                       # tüm zamanlar 500
	var r := b.submit(300, MON)
	t.eq(r["tier"], RecordBook.TIER_NONE, "aynı gün düşük skor")
	t.eq(r["gap"], 200, "günün rekoruna 200 kaldı")
	r = b.submit(200, MON + 1)               # yeni gün, aynı hafta
	t.eq(r["tier"], RecordBook.TIER_DAY, "ertesi gün yeni gün rekoru")
	r = b.submit(450, MON + 2)
	t.eq(r["tier"], RecordBook.TIER_DAY, "hafta rekoru 500 iken 450 gün rekorudur")
	r = b.submit(600, MON + 3)
	t.eq(r["tier"], RecordBook.TIER_ALL, "600 tüm zamanlar")
	return true


func test_week_reset_on_monday() -> bool:
	var b := RecordBook.new()
	b.submit(800, MON + 6)                   # pazar
	var r := b.submit(100, MON + 7)          # sonraki pazartesi
	t.eq(r["tier"], RecordBook.TIER_WEEK, "yeni hafta: 100 hafta rekoru")
	t.eq(r["week_best"], 100, "hafta rekoru sıfırlandı")
	t.eq(r["all_best"], 800, "tüm zamanlar korunur")
	return true


func test_serialization() -> bool:
	var b := RecordBook.new()
	b.submit(321, MON)
	var c := RecordBook.from_dict(b.to_dict())
	t.eq(c.to_dict(), b.to_dict(), "sözlüğe ve geri")
	return true
