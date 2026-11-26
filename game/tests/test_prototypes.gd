extends RefCounted
var t


func _run(m: RoundModule, seed_value: int, log: InputLog) -> Dictionary:
	var r := RoundRunner.simulate(m, seed_value, {}, log)
	m.free()
	return r


func test_climb_skilled_bot_climbs_and_is_deterministic() -> bool:
	var a := ProtoBots.play_climb(11, 1.0)
	t.ok(int(a["stats"]["floors"]) >= 15, "usta bot en az 15 kat çıkar (%d)" % a["stats"]["floors"])
	var replay := _run(ClimbModule.new(), 11, a["log"])
	t.eq(replay["score"], a["score"], "kayıttan yeniden oynatma aynı skor")
	var low := ProtoBots.play_climb(11, 0.2)
	t.ok(int(low["score"]) < int(a["score"]), "düşük beceri daha düşük skor")
	return true


func test_climb_near_miss_on_fall() -> bool:
	var m := ClimbModule.new()
	m.start(1, {})
	var got := []
	m.near_miss.connect(func(e): got.append(e))
	m.char_x = 500_000; m.next_x = 500_000 + m.next_half + m.next_half / 5; m.next_vel = 0
	m._land()
	t.ok(m.fell and m.is_finished(), "kenar dışı iniş = düşüş, tur biter")
	t.eq(got.size(), 1, "kıl payı olayı")
	t.ok(String(got[0]["label"]).begins_with("%"), "yüzde etiketi")
	m.free()
	return true


func test_runner_courses_solvable_and_solution_completes() -> bool:
	var day := DailySeed.today_index()
	for i in 7:
		var s := DailySeed.seed_for_day(day + i)
		var c := RunnerCourse.generate(s)
		var plan := c.solve()
		t.ok(not plan.is_empty(), "gün %d parkuru geçilebilir" % (day + i))
		t.ok(not c.fallback, "gün %d: üretici düz parkura düşmedi (%d denemede buldu)" % [day + i, c.attempts_used])
		var log := InputLog.new()
		for tk in plan:
			if int(tk) >= 0:
				log.record(int(tk), InputLog.ACTION_TAP)
		var r := _run(RunnerModule.new(), s, log)
		t.eq(int(r["stats"]["completed"]), 1, "çözücünün planı oyunda parkuru bitirir (gün %d)" % (day + i))
	return true


func test_runner_no_input_dies() -> bool:
	var r := _run(RunnerModule.new(), DailySeed.seed_for_day(20800), InputLog.new())
	t.eq(int(r["stats"]["completed"]), 0, "hiç zıplamadan bitirilemez (parkur boş değil)")
	return true


func test_orbit_bot_survives_many_seeds() -> bool:
	var ok := 0
	for sd in 40:
		var r := ProtoBots.play_orbit(1000 + sd, 1.0)
		if int(r["stats"]["completed"]) == 1:
			ok += 1
	t.eq(ok, 40, "kusursuz bot 40 tohumun hepsinde 60 sn hayatta kalır (erişilebilirlik)")
	var r2 := ProtoBots.play_orbit(1234, 1.0)
	var replay := _run(OrbitModule.new(), 1234, r2["log"])
	t.eq(replay["hash"], RoundRunner.simulate(OrbitModule.new(), 1234, {}, r2["log"])["hash"], "deterministik")
	return true


func test_orbit_idle_player_dies() -> bool:
	var r := _run(OrbitModule.new(), 5, InputLog.new())
	t.eq(int(r["stats"]["completed"]), 0, "hareketsiz oyuncu 60 sn dayanamaz")
	return true


func test_modules_contract() -> bool:
	for m in [ClimbModule.new(), RunnerModule.new(), OrbitModule.new()]:
		var r := RoundRunner.simulate(m, 3, {}, InputLog.new())
		t.ok(r.has("score") and r.has("stats") and r.has("hash"), "%s sözleşmeye uyar" % r["module"])
		m.free()
	return true
