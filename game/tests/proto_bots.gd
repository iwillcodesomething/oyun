class_name ProtoBots
extends RefCounted
## Prototipleri otomatik oynayan test botları. Hem testlerde hem prototip raporunda (skor dağılımı) kullanılır.
## skill 0..1: 1 = kusursuz zamanlama, düşük değerler deterministik "hata" ekler.


## Aday 1: atlarsa iniş anında üst platformun nerede olacağını öngörür; yeterince yakınsa dokunur.
static func play_climb(seed_value: int, skill: float, rules: Dictionary = {}) -> Dictionary:
	var m := ClimbModule.new()
	m.start(seed_value, rules)
	var rng := DetRng.new(seed_value ^ 0xB07)
	var log := InputLog.new()
	var tick := 0
	var tol := lerpf(1.3, 0.15, skill)   # isabet toleransı (yarım genişlik oranı)
	while not m.is_finished() and tick < 60 * 120:
		var act := 0
		if m.jump_left == 0:
			var nx := m.next_x; var nv := m.next_vel
			for i in ClimbModule.JUMP_TICKS + 1:
				var r := ClimbModule._move(nx, nv, m.next_half)
				nx = r[0]; nv = r[1]
			var jitter := float(rng.range_int(-1000, 1000)) / 1000.0 * (1.0 - skill) * 0.6
			if absf(float(m.char_x - nx) / m.next_half + jitter) <= tol:
				act = InputLog.ACTION_TAP
		log.record(tick, act)
		m.step(tick, act)
		tick += 1
	var res := m.produce_score()
	res["log"] = log
	res["ticks"] = tick
	m.free()
	return res


## Aday 2: çözücünün dokunma planını izler; düşük beceride bazı dokunuşları geciktirir.
static func play_runner(seed_value: int, skill: float) -> Dictionary:
	var m := RunnerModule.new()
	m.start(seed_value, {})
	var plan := m.course.solve()
	var rng := DetRng.new(seed_value ^ 0x2A2)
	var taps := {}
	for t in plan:
		if int(t) < 0:
			continue
		var miss := float(rng.range_int(0, 1000)) / 1000.0 > (0.97 + skill * 0.03)
		taps[int(t) + (rng.range_int(2, 4) if miss else 0)] = true
	var log := InputLog.new()
	var tick := 0
	while not m.is_finished() and tick < 60 * 300:
		var act := InputLog.ACTION_TAP if taps.has(tick) else 0
		log.record(tick, act)
		m.step(tick, act)
		tick += 1
	var res := m.produce_score()
	res["log"] = log
	res["ticks"] = tick
	m.free()
	return res


## Aday 4: sıradaki halkanın en yakın boşluk merkezine döner; düşük beceride tepki gecikir.
static func play_orbit(seed_value: int, skill: float) -> Dictionary:
	var m := OrbitModule.new()
	m.start(seed_value, {})
	var log := InputLog.new()
	var tick := 0
	var delay := int(lerpf(9.0, 0.0, skill))
	var pending := []
	while not m.is_finished() and tick < 60 * 120:
		var d := OrbitModule._shortest(m.angle, m.next_target())
		var want := 0
		if d > OrbitModule.OMEGA / 2: want = InputLog.ACTION_RIGHT
		elif d < -OrbitModule.OMEGA / 2: want = InputLog.ACTION_LEFT
		pending.append(want)
		var act: int = pending.pop_front() if pending.size() > delay else 0
		log.record(tick, act)
		m.step(tick, act)
		tick += 1
	var res := m.produce_score()
	res["log"] = log
	res["ticks"] = tick
	m.free()
	return res
