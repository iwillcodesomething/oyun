extends RefCounted
var t

const TR := 3 * 3600                  # Türkiye UTC+3
const DAY := 20800
const NOON_TR := DAY * 86400 + 9 * 3600   # 12.00 TR = 09.00 UTC


func test_streak_risk_utc_user() -> bool:
	# UTC kullanıcısı: gün sonu 24.00, 3 saat önce 21.00 (sessiz değil)
	var p := NotificationPlanner.plan(DAY * 86400 + 12 * 3600, 0, {"streak": 4, "streak_status": "pending"})
	t.eq(p.size(), 1, "yalnızca seri bildirimi")
	t.eq(p[0]["at"], (DAY + 1) * 86400 - 3 * 3600, "UTC 21.00")
	t.ok(String(p[0]["body"]).contains("3 saat"), "kalan süre metni")
	return true


func test_streak_risk_turkey_pulled_earlier() -> bool:
	# Türkiye: günlük tur 03.00'te kapanır; 00.00 sessiz saatte → 21.30'a öne çekilir
	var p := NotificationPlanner.plan(NOON_TR, TR, {"streak": 4, "streak_status": "pending"})
	t.eq(p.size(), 1, "seri bildirimi düşmedi")
	t.eq(p[0]["at"], DAY * 86400 + 18 * 3600 + 1800, "TR 21.30 = UTC 18.30")
	t.ok(String(p[0]["body"]).contains("5 saat"), "kalan süre doğru hesaplandı: %s" % p[0]["body"])
	return true


func test_max_two_per_day_and_priority() -> bool:
	var st := {"streak": 5, "streak_status": "done", "daily_done_today": true, "storage_full_at": DAY * 86400 + 20 * 3600}
	var p := NotificationPlanner.plan(DAY * 86400 + 10 * 3600, 0, st)
	var per_day := {}
	for it in p:
		var d := int(it["at"]) / 86400
		per_day[d] = int(per_day.get(d, 0)) + 1
	for d in per_day:
		t.ok(per_day[d] <= 2, "günde en fazla 2 bildirim")
	t.ok(p.size() >= 2, "plan boş değil")
	for it in p:
		t.ok(not String(it["body"]).contains("!"), "ünlem yok")
	return true


func test_quiet_shift_moves_to_nine() -> bool:
	var at := NotificationPlanner._shift_quiet(DAY * 86400 + 23 * 3600, 0)
	t.eq(at, (DAY + 1) * 86400 + 9 * 3600, "23.00 → ertesi gün 09.00")
	t.eq(NotificationPlanner._shift_quiet(DAY * 86400 + 12 * 3600, 0), DAY * 86400 + 12 * 3600, "gündüz değişmez")
	return true


func test_no_streak_no_engagement_no_notifications() -> bool:
	t.eq(NotificationPlanner.plan(NOON_TR, TR, {}).size(), 0, "seri ve oyun yoksa bildirim yok")
	return true


func test_meydan_bildirim_kullanmaz() -> bool:
	t.ok(not NotificationService.modul_bildirim_kullanir("meydan"), "Meydan bildirim kullanmaz")
	t.ok(NotificationService.modul_bildirim_kullanir("sokak"), "öteki prototipler bildirim kullanır")
	var eski: Variant = ProjectSettings.get_setting("prototip/module", "")
	ProjectSettings.set_setting("prototip/module", "meydan")
	t.ok(not NotificationService.available(), "Meydan'da bildirim servisi kapalı")
	t.eq(NotificationService.apply([{"id": 1, "at": 1, "title": "x", "body": "y"}]), 0, "Meydan'da apply hata vermeden 0 döner")
	t.eq(NotificationService.permission_state(), "not_needed", "Meydan'da bildirim izni istenmez")
	ProjectSettings.set_setting("prototip/module", eski)
	return true
