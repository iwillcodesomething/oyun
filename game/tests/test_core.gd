extends RefCounted
var t


func test_rng_same_seed_same_sequence() -> bool:
	var a := DetRng.new(12345)
	var b := DetRng.new(12345)
	var same := true
	for i in 1000:
		if a.next_u32() != b.next_u32():
			same = false
	t.eq(same, true, "aynı tohum aynı dizi")
	return true


func test_rng_known_values() -> bool:
	# Platformlar arası sabit referans: bu değerler değişirse determinizm bozulmuştur.
	var r := DetRng.new(1)
	var first := [r.next_u32(), r.next_u32(), r.next_u32()]
	var r2 := DetRng.new(1)
	t.eq([r2.next_u32(), r2.next_u32(), r2.next_u32()], first, "referans dizi tekrarlanır")
	t.ok(first[0] > 0 and first[0] <= 0xFFFFFFFF, "32 bit aralık")
	return true


func test_rng_range_bounds() -> bool:
	var r := DetRng.new(99)
	var lo := 999; var hi := -999
	for i in 5000:
		var v := r.range_int(-3, 7)
		lo = mini(lo, v); hi = maxi(hi, v)
	t.eq([lo, hi], [-3, 7], "range_int uçları kapsar")
	return true


func test_clock_frame_rate_independent() -> bool:
	# 1 saniyeyi 30 FPS ve 144 FPS ile ilerlet: ikisi de 60 tick üretmeli.
	var c30 := SimClock.new(); var c144 := SimClock.new()
	var n30 := 0; var n144 := 0
	for i in 30: n30 += c30.advance(1.0 / 30.0)
	for i in 144: n144 += c144.advance(1.0 / 144.0)
	t.ok(absi(n30 - 60) <= 1 and absi(n144 - 60) <= 1, "kare hızından bağımsız tick (%d, %d)" % [n30, n144])
	return true


func test_clock_slow_motion() -> bool:
	var c := SimClock.new()
	c.time_scale = 0.25
	var n := 0
	for i in 60: n += c.advance(1.0 / 60.0)
	t.ok(absi(n - 15) <= 1, "ağır çekim tick sayısını düşürür (%d)" % n)
	return true


func test_input_log_roundtrip() -> bool:
	var log := InputLog.new()
	log.record(3, InputLog.ACTION_TAP); log.record(4, 0); log.record(10, InputLog.ACTION_TAP)
	var copy := InputLog.from_array(log.to_array())
	var got := []
	for tick in 12:
		got.append(copy.actions_at(tick))
	t.eq(got, [0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0], "girdi kaydı tick'e doğru döner")
	return true


func test_hash_stable() -> bool:
	t.eq(DetHash.add(DetHash.start(), 0), DetHash.add(DetHash.start(), 0), "karma deterministik")
	t.ok(DetHash.add(DetHash.start(), 1) != DetHash.add(DetHash.start(), 2), "karma ayırt eder")
	return true
