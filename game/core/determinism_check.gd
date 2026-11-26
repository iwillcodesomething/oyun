class_name DeterminismCheck
extends RefCounted
## Aynı tohum + aynı girdi kaydı → aynı skor ve durum karması.
## Hem headless testler hem de telefondaki hata ayıklama ekranı bu sınıfı kullanır;
## böylece masaüstü ve Android sonuçları doğrudan karşılaştırılabilir.

const SEED := 4242
const TICKS := 1800
## Masaüstünde (Linux, Godot 4.7.2) üretilen referans değerler. Telefonda aynı çıkmalıdır.
const EXPECTED_SCORE := 740
const EXPECTED_HASH := 1389940746


## Tohumdan türetilen sabit bir "oyuncu" girdi kaydı.
static func scripted_log(seed_value: int = SEED, ticks: int = TICKS) -> InputLog:
	var r := DetRng.new(seed_value ^ 0x5bd1e995)
	var log := InputLog.new()
	var next := r.range_int(20, 60)
	for tick in ticks:
		if tick == next:
			log.record(tick, InputLog.ACTION_TAP)
			next += r.range_int(25, 70)
	return log


## Test mekaniğini referans senaryoyla simüle eder.
static func run() -> Dictionary:
	var m := TestBarModule.new()
	var res := RoundRunner.simulate(m, SEED, {}, scripted_log())
	m.free()
	res["match"] = res["score"] == EXPECTED_SCORE and res["hash"] == EXPECTED_HASH
	return res
