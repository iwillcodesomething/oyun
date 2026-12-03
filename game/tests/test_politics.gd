extends RefCounted
## Absürdiye güç döngüsü (SokakPolitics) mantık testleri.
var t


func _pol() -> SokakPolitics:
	var p := SokakPolitics.new()
	p.setup(11)
	return p


func test_setup_bot_president_and_player() -> bool:
	var p := _pol()
	t.eq(p.actors.size(), 8, "oyuncu + 7 bot")
	t.ok(p.actors[p.president]["bot"], "dönem bir bot başkanla başlar")
	t.ok(not p.can_candidate(0), "nüfuzsuz oyuncu aday olamaz")
	p.gain(0, 40.0)
	t.ok(p.can_candidate(0), "nüfuz 40 → aday olabilir")
	return true


func test_election_cycle_and_inactive_misses_vote() -> bool:
	var p := _pol()
	p.actors[0]["nufuz"] = 120.0
	p.actors[0]["pop"] = 100.0
	p.register_candidate(0)
	var opened := [false]
	p.election_open.connect(func(_c): opened[0] = true)
	var winner := [-1]
	p.election_result.connect(func(_r, w): winner[0] = w)
	p.bot_free_for_test()
	while p.elapsed < SokakPolitics.ELECTION_EVERY + 0.5:
		p.update(0.25)
	t.ok(opened[0], "5 dk'da oy penceresi açılır")
	t.ok(p.vote(0), "oyuncu oy verebilir")
	p.actors[0]["nufuz"] = 150.0
	p.actors[0]["pop"] = 80.0
	while p.voting:
		p.update(0.25)
	t.eq(winner[0], 0, "yüksek nüfuz + popülerlik seçimi kazanır")
	t.eq(p.president, 0, "oyuncu başkan oldu")
	var p2 := _pol()
	p2.bot_free_for_test()
	p2.actors[0]["jail"] = 999.0
	while p2.elapsed < SokakPolitics.ELECTION_EVERY + 0.5:
		p2.update(0.25)
	t.ok(not p2.vote(p2.president), "hapisteki (aktif olmayan) oyuncu oy kullanamaz")
	return true


func test_coup_success_and_failure() -> bool:
	var p := _pol()
	p.bot_free_for_test()
	t.ok(not p.start_coup(0), "nüfuz 70 altı darbe yapamaz")
	p.actors[0]["nufuz"] = 80.0
	t.ok(p.start_coup(0), "darbe başlar")
	for i in 100:
		p.coup_tick(0.1, i % 2 == 0)   # yarı süre sarayda
	t.ok(p.president != 0, "sarayda yeterince kalmadan olmaz")
	for i in 200:
		p.coup_tick(0.1, true)
	t.eq(p.president, 0, "sarayı 20 sn tutunca başkan olunur")
	var p2 := _pol()
	p2.bot_free_for_test()
	p2.actors[0]["nufuz"] = 80.0
	p2.start_coup(0)
	p2.fail_coup("YAKALANDI")
	t.eq(p2.actors[0]["jail"], SokakPolitics.JAIL_TIME, "başarısız darbe: 30 sn hapis")
	t.eq(p2.actors[0]["nufuz"], 50.0, "başarısız darbe: −30 nüfuz")
	return true


func test_dawn_op_and_kayyum_powers() -> bool:
	var p := _pol()
	p.bot_free_for_test()
	p.president = 0
	p.op_cd = 0.0
	t.ok(p.dawn_op(0, [1, 2, 3, 4]), "operasyon yapılır")
	t.eq([p.actors[1]["jail"] > 0, p.actors[3]["jail"] > 0, p.actors[4]["jail"] > 0], [true, true, false], "en fazla 3 kişi")
	t.ok(not p.dawn_op(0, [5]), "bekleme süresi")
	t.ok(p.repression >= 1.0, "baskı artar")
	p.kayyum_cd = 0.0
	var para_before: float = p.actors[5]["para"]
	t.ok(p.kayyum(0, 5), "kayyum atanır")
	t.ok(p.actors[5]["para"] < para_before, "mal varlığının yarısı başkana")
	var n0: float = p.actors[5]["nufuz"]
	p.gain(5, 10.0)
	t.eq(p.actors[5]["nufuz"], n0 + 5.0, "kayyum altındaki nüfuz kazancı yarı")
	t.ok(not p.set_law(3, 1), "başkan olmayan yasa koyamaz")
	t.ok(p.set_law(0, 1), "başkan yasa koyar")
	return true


## A5.1 · Z13: ilk dönem kolaylığı (çaylak)
func test_rookie_first_term_fast_track() -> bool:
	var p := _pol()
	p.bot_free_for_test()
	p.actors[0]["nufuz"] = 26.0
	t.ok(not p.can_candidate(0), "çaylak değilken 26 nüfuz yetmez")
	p.rookie = true
	t.ok(p.can_candidate(0), "çaylak: 25 nüfuzla aday olunur")
	t.ok(p.register_candidate(0), "aday kaydı")
	t.ok(p.next_election - p.elapsed <= 45.01, "aday olunca erken seçim (≤45 sn)")
	# 200 seçimde çaylak, eşit nüfuzlu rakibe karşı çoğunlukla kazanır
	var wins := 0
	for k in 200:
		var q := _pol()
		q.bot_free_for_test()
		q.rookie = true
		q.rng.seed = k + 1
		q.actors[0]["nufuz"] = 30.0
		q.actors[q.president]["nufuz"] = 45.0
		q.candidates = [q.president, 0]
		var res := q.tally()
		if int(res[0]["id"]) == 0:
			wins += 1
	t.ok(wins >= 120, "çaylak seçimlerin çoğunu kazanır (%d/200)" % wins)
	return true


## A6.1 · S14: rakip bot oyuncuya karşı oynar.
func test_rakip_oyuncuya_karsi() -> bool:
	var p := _pol()
	# Bot başkan + güçlü oyuncu → rakip başkan; operasyon önce oyuncuyu alır
	p.actors[0]["nufuz"] = 30.0
	p.op_cd = 0.0
	p._bots_decide()
	t.eq(p.rakip, p.president, "bot başkan oyuncunun rakibi")
	t.ok(p.actors[0]["jail"] > 0.0, "şafak operasyonu oyuncuyu aldı")
	t.ok(p.rakip_plan != "", "plan yazıldı")
	# Kayyum: oyuncu zenginse
	var p2 := _pol()
	p2.actors[0]["nufuz"] = 30.0
	p2.actors[0]["para"] = 200.0
	p2.op_cd = 50.0
	p2.kayyum_cd = 0.0
	p2._bots_decide()
	t.ok(p2.actors[0]["kayyum"] > 0.0, "zengin oyuncuya kayyum")
	# Oyuncu aday → rakip karşı aday olur
	var p3 := _pol()
	p3.actors[0]["nufuz"] = 5.0
	p3.announced = true
	p3.actors[0]["candidate"] = true
	p3.op_cd = 99.0
	p3.kayyum_cd = 99.0
	p3._bots_decide()
	t.ok(p3.karsi_aday > 0 and p3.karsi_aday != p3.president, "karşı aday başkan olmayan bot")
	t.ok(bool(p3.actors[p3.karsi_aday]["candidate"]), "sana karşı aday oldu")
	# Oyuncu başkan → rakip darbe peşinde
	var p4 := _pol()
	p4.president = 0
	p4._rakip_dusun()
	t.ok(p4.rakip_plan.begins_with("DARBE"), "oyuncu başkanken rakip darbe kurar")
	# Alışkanlığa karşı kanun
	var m := SokakMeclis.new()
	m.setup(p, 3)
	for i in 5: p.aliskanlik_say("dans")
	p.aliskanlik_say("zipla")
	var k := m.oyuncuya_karsi_kanun()
	t.eq(String(k.get("ne", "")), "dans", "en sık eylem yasaklanır")
	t.ok(m.bagliyor(k, 0), "kanun oyuncuyu bağlar")
	return true
