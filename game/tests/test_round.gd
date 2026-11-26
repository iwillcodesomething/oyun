extends RefCounted
var t

const SEED := 4242


## Modülü simüle eder ve düğümü serbest bırakır (sızıntı olmasın).
static func run(m: RoundModule, seed_value: int, rules: Dictionary, log: InputLog) -> Dictionary:
	var res := RoundRunner.simulate(m, seed_value, rules, log)
	m.free()
	return res


## Tohumdan türetilen sabit bir "oyuncu" girdi kaydı.
static func scripted_log(seed_value: int, ticks: int) -> InputLog:
	var r := DetRng.new(seed_value ^ 0x5bd1e995)
	var log := InputLog.new()
	var next := r.range_int(20, 60)
	for tick in ticks:
		if tick == next:
			log.record(tick, InputLog.ACTION_TAP)
			next += r.range_int(25, 70)
	return log


func test_determinism_1000_runs() -> bool:
	var log := scripted_log(SEED, 1800)
	var ref := run(TestBarModule.new(), SEED, {}, log)
	var all_same := true
	for i in 1000:
		var res := run(TestBarModule.new(), SEED, {}, log)
		if res["score"] != ref["score"] or res["hash"] != ref["hash"]:
			all_same = false
			break
	t.eq(all_same, true, "1000 tekrarda aynı skor ve durum karması")
	t.ok(int(ref["stats"]["attempts"]) > 10, "senaryo yeterli deneme içerir")
	print("    referans: skor=%d karma=%d" % [ref["score"], ref["hash"]])
	return true


func test_different_seed_different_round() -> bool:
	var log := scripted_log(SEED, 1800)
	var a := run(TestBarModule.new(), SEED, {}, log)
	var b := run(TestBarModule.new(), SEED + 1, {}, log)
	t.ok(a["hash"] != b["hash"], "farklı tohum farklı tur")
	return true


func test_round_duration_rule() -> bool:
	var res := run(TestBarModule.new(), SEED, {RoundModule.RULE_DURATION_SECONDS: 10}, InputLog.new())
	t.eq(res["ticks"], 601, "10 sn kuralı = 600 tick + bitiş adımı")
	return true


func test_module_swap_fake() -> bool:
	# Aynı yuva, farklı modül: altyapıya dokunmadan çalışmalı.
	var log := InputLog.new()
	for tick in [5, 10, 15, 20, 25]:
		log.record(tick, InputLog.ACTION_TAP)
	var res := run(FakeModule.new(), 1, {}, log)
	t.eq(res["module"], "fake", "sahte modül takıldı")
	t.eq(res["score"], 5, "sahte modül skoru")
	t.eq(res["ticks"], 301, "sahte modül 5 sn")
	return true


func test_produce_score_contract() -> bool:
	for m in [TestBarModule.new(), FakeModule.new()]:
		var s: Dictionary = run(m, 7, {}, InputLog.new())
		t.ok(s.has("score") and s.has("stats") and s.has("hash"), "%s sözleşmeye uyar" % s["module"])
	return true
