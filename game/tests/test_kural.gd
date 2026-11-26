extends RefCounted
## Kural Dışı his prototipi: mantık testleri (KuralSim, headless).
var t


## Basit bot: sabıka azken en yakın hedefe (güvercin, sandık, tezgâh) fırlar; sabıka birikince
## hazır çalıya kaçar. skill < 1 ise isabeti bozulur.
static func play(seed_value: int, bank_at: int = 250, ticks: int = 3600) -> KuralSim:
	var s := KuralSim.new()
	s.setup(seed_value, ticks / 60)
	var rng := DetRng.new(seed_value + 7)
	while not s.done:
		var act := 0
		if s.tick % 34 == 0 and s.stun == 0:
			var pp: Vector2 = s.player()["pos"]
			var tgt := Vector2(360, 700)
			if s.unbanked >= bank_at:
				var best := 1e9
				for b in s.bushes:
					if b["cool"] == 0 and pp.distance_to(b["pos"]) < best:
						best = pp.distance_to(b["pos"]); tgt = b["pos"]
			else:
				var best2 := 1e9
				for pg in s.pigeons:
					if pg["state"] == 0 and pp.distance_to(pg["pos"]) < best2:
						best2 = pp.distance_to(pg["pos"]); tgt = pg["pos"]
				for b in s.bodies:
					if b["alive"] and b["kind"] == KuralSim.CRATE and pp.distance_to(b["pos"]) < best2:
						best2 = pp.distance_to(b["pos"]); tgt = b["pos"]
			var ang := (tgt - pp).angle() + float(rng.range_int(-10, 10)) * 0.01
			var pw := clampf(pp.distance_to(tgt) / 600.0 + 0.25, 0.3, 1.0)
			act = InputLog.pack_launch(ang, pw)
		s.step(act)
	return s


func test_launch_packing_roundtrip() -> bool:
	var a := InputLog.pack_launch(1.0, 0.5)
	t.ok(a & InputLog.ACTION_LAUNCH != 0, "fırlatma biti")
	t.ok(absf(InputLog.launch_angle(a) - 1.0) < TAU / 256.0, "yön geri açılır")
	t.ok(absf(InputLog.launch_power(a) - 0.5) < 0.01, "güç geri açılır")
	return true


func test_bot_scores_and_is_deterministic() -> bool:
	var a := play(42)
	var b := play(42)
	t.eq(a.state_hash(), b.state_hash(), "aynı tohum + aynı girdi = aynı sonuç")
	t.ok(a.banked > 0, "bot kasaya puan koyar (%d)" % a.banked)
	t.ok(int(a.stats["pigeons"]) > 0, "günün yasası çiğnenir (güvercin)")
	t.ok(int(a.stats["banks"]) > 0, "çalıda kasaya geçiş çalışır")
	return true


func test_greedy_bot_loses_unbanked_at_end() -> bool:
	var s := play(5, 999999)
	t.eq(s.banked, 0, "hiç kaçmayan: kasa boş")
	t.ok(s.lost_end + s.lost_caught > 0, "biriken sabıka yakalanınca veya süre bitince gider")
	t.eq(s.result()["score"], 0, "skor yalnızca kasadır")
	return true


func test_guard_catches_idle_player_with_record() -> bool:
	var s := KuralSim.new()
	s.setup(1, 30)
	s.unbanked = 300
	s.player()["pos"] = Vector2(360, 420)   # gözcünün tam önü
	while not s.done and int(s.stats["caught"]) == 0:
		s.step(0)
	t.eq(int(s.stats["caught"]), 1, "sabıkalı, kıpırdamayan oyuncu yakalanır")
	t.eq(s.lost_caught, 300, "yakalanınca sabıka gider")
	t.eq(s.unbanked, 0, "sabıka sıfırlanır")
	return true


func test_clean_player_is_ignored() -> bool:
	var s := KuralSim.new()
	s.setup(1, 10)
	s.player()["pos"] = Vector2(360, 420)
	while not s.done:
		s.step(0)
	t.eq(int(s.stats["chases"]), 0, "sabıkası olmayan oyuncu kovalanmaz")
	return true


func test_bush_banks_once_then_cools_down() -> bool:
	var s := KuralSim.new()
	s.setup(3, 20)
	s.unbanked = 120
	s.player()["pos"] = s.bushes[2]["pos"]
	s.step(0)
	t.eq(s.banked, 120, "çalıya girince kasaya geçer")
	t.ok(int(s.bushes[2]["cool"]) > 0, "çalı soğumaya girer")
	return true


func test_module_slot_runs_headless() -> bool:
	var m := KuralModule.new()
	var log := InputLog.new()
	for i in 40:
		log.record(i * 60, InputLog.pack_launch(-PI / 2 + i * 0.3, 0.8))
	var r1 := RoundRunner.simulate(m, 77, {}, log)
	var m2 := KuralModule.new()
	var r2 := RoundRunner.simulate(m2, 77, {}, log)
	t.eq(r1["hash"], r2["hash"], "yuva: replay aynı sonucu verir")
	t.eq(r1["ticks"], 3600, "tur 60 sn sürer")
	t.ok(String(r1["stats"]["summary"]) != "", "tur özeti üretilir")
	m.free(); m2.free()
	return true
