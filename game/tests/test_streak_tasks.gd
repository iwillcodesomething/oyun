extends RefCounted
var t

const D := 20800


func test_streak_consecutive_and_same_day() -> bool:
	var s := Streak.new()
	s.complete(D); s.complete(D + 1)
	t.eq(s.complete(D + 1)["already"], true, "aynı gün ikinci kez sayılmaz")
	t.eq(s.current, 2, "ardışık 2 gün")
	t.eq(s.status(D + 2), "pending", "ertesi gün devam ettirilebilir")
	t.eq(s.status(D + 1), "done", "bugün tamam")
	return true


func test_freeze_covers_missed_day() -> bool:
	var s := Streak.new()
	s.complete(D); s.complete(D + 1)
	t.eq(s.status(D + 3), "will_freeze", "1 gün kaçırıldı, dondurucu var")
	var r := s.complete(D + 3)
	t.eq([r["used_freezes"], s.current, s.freezes], [1, 3, 0], "dondurucu kullanıldı, seri sürdü")
	t.eq(s.status(D + 6), "lost", "dondurucu yokken 2 gün kaçırma")
	r = s.complete(D + 6)
	t.eq([r["broken"], s.current, s.best], [true, 1, 3], "seri bozuldu, en iyi korundu")
	return true


func test_ring_gives_freeze_capped() -> bool:
	var s := Streak.new()
	for i in 14:
		s.complete(D + i)
	t.eq(s.freezes, 2, "iki halka sonrası dondurucu (en fazla 2)")
	t.eq(s.ring, 0, "halka sıfırlandı")
	t.eq(s.current, 14, "seri 14")
	return true


func test_daily_tasks_deterministic_and_complete() -> bool:
	var a := DailyTasks.new(); a.ensure_day(D)
	var b := DailyTasks.new(); b.ensure_day(D)
	t.eq(a.tasks, b.tasks, "aynı gün aynı görevler (herkes için)")
	t.eq(a.tasks.size(), 3, "3 görev")
	t.eq(a.tasks[0]["kind"], "daily", "ilk görev günlük tur")
	for i in 10:
		a.on_round(D, "free", 900, 5)
	t.ok(not a.all_done(), "günlük tur oynanmadan gün tamamlanmaz")
	a.on_round(D, "daily", 100, 0)
	t.ok(a.all_done(), "tüm görevler tamam")
	t.ok(a.should_celebrate(), "kutlama bir kez")
	a.ensure_day(D + 1)
	t.ok(not a.all_done(), "ertesi gün yeni görevler")
	return true


func test_meta_game_integrates_streak_tasks() -> bool:
	var g := MetaGame.new()
	var r := g.on_round("daily", 500, {}, false, D, D * 86400 + 100, 2)
	t.eq(int(r["streak"]["current"]), 1, "günlük tur seriyi başlattı")
	t.ok(r["new_tasks"].has("Günün turunu bitir"), "görev tamamlandı")
	var c := MetaGame.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq(c.streak.current, 1, "serileştirme: seri")
	t.eq(c.tasks.tasks.size(), 3, "serileştirme: görevler")
	return true
