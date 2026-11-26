class_name DeterminismCheck
extends RefCounted
## Aynı tohum + aynı girdi kaydı → aynı skor ve durum karması.
## Hem headless testler hem de telefondaki hata ayıklama ekranı bu sınıfı kullanır;
## böylece masaüstü ve Android sonuçları doğrudan karşılaştırılabilir.

const SEED := 4242
const TICKS := 1800
## Masaüstünde (Linux, Godot 4.7.2) üretilen referans değerler. Telefonda aynı çıkmalıdır.
const EXPECTED_SCORE := 2080
const EXPECTED_HASH := 1362036409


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


## Aday 1 modülünü referans senaryoyla oynar: deterministik "iyi oyuncu" politikası (iniş anında üst
## platformun konumunu öngörüp yarım genişliğin 1/3'ü içindeyse dokunur). Politika da oyun durumu
## üzerinden çalıştığı için hem politika hem simülasyon cihazlar arasında aynı sonucu vermelidir.
static func run() -> Dictionary:
	var m := ClimbModule.new()
	m.start(SEED, {})
	var log := InputLog.new()
	var tick := 0
	while not m.is_finished() and tick < 60 * 120:
		var act := 0
		if m.jump_left == 0 and (tick % 7) != 3:      # bazı tick'ler bilerek atlanır (zamanlama çeşitliliği)
			var nx := m.next_x
			var nv := m.next_vel
			for i in ClimbModule.JUMP_TICKS + 1:
				var r := ClimbModule._move(nx, nv, m.next_half)
				nx = r[0]; nv = r[1]
			if absi(m.char_x - nx) * 3 <= m.next_half:
				act = InputLog.ACTION_TAP
		log.record(tick, act)
		m.step(tick, act)
		tick += 1
	var res := {"score": int(m.produce_score()["score"]), "hash": m.state_hash(), "ticks": tick}
	m.free()
	res["match"] = res["score"] == EXPECTED_SCORE and res["hash"] == EXPECTED_HASH
	return res
