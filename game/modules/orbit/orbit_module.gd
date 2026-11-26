class_name OrbitModule
extends RoundModule
## PROTOTİP · Aday 4 "Merkez etrafında dönerek kaçış". Kaba prototip; görsel cila yok.
## Oyuncu merkez çevresindeki çemberde döner: ekranın sol yarısına basılı tutunca saat yönünün tersine,
## sağ yarısına basılı tutunca saat yönünde. Dışarıdan daralan halkaların boşluklarından geçilir.
## Boşluk kenarını sıyırmak puan verir (kıl payı ödüle dönüşür). Hedef 60 sn hayatta kalmak.
## Açılar 0..ANG (milidereceler), yarıçaplar 0..R0 tamsayı.
## Geçilebilirlik yapı gereği: her halkanın boşluğu, önceki halkanın boşluğundan oyuncunun iki halka
## arasındaki sürede dönebileceği açının %70'i içinde üretilir.

const ANG := 360_000
const OMEGA := 4_500              # tick başına dönüş (4,5°)
const R0 := 1_000_000
const RP := 160_000               # oyuncunun yarıçapı
const PLAYER_HALF := 6_000        # oyuncunun açısal yarı genişliği
const GRAZE := 9_000              # boşluk kenarına bu kadar yakınsa sıyırma
const DEFAULT_DURATION := 60

var _rng := DetRng.new()
var _end_tick := 0
var _tick := 0
var angle := 0
var rings: Array = []             # [r, vr, [[başlangıç, genişlik], ...]]
var _next_spawn := 0
var _last_gap_center := 0
var _last_arrival := 0            # önceki halkanın oyuncuya ulaşacağı tick
var _last_two := false            # önceki halkada karşılıklı iki boşluk vardı
var survived := 0
var grazes := 0
var completed := false
var dead := false


func module_id() -> String:
	return "orbit"


func _on_start() -> void:
	_rng.reseed(seed_value)
	_end_tick = SimClock.seconds_to_ticks(int(rules.get(RULE_DURATION_SECONDS, DEFAULT_DURATION)) + int(rules.get("extra_seconds", 0)))
	_tick = 0; angle = 0; rings = []; _next_spawn = 30; _last_gap_center = 0; _last_arrival = 0; _last_two = false
	survived = 0; grazes = 0; completed = false; dead = false


func _difficulty() -> float:
	return clampf(float(_tick) / float(SimClock.seconds_to_ticks(60)), 0.0, 1.0)


func _spawn() -> void:
	var d := _difficulty()
	var vr := 9_000 + int(d * 7_000)
	var interval := 56 - int(d * 22)
	var gap_w := 64_000 - int(d * 18_000)
	var two := _rng.range_int(0, 99) < int(25 + d * 25)
	# Erişilebilirlik ölçütü: halkaların oyuncuya VARIŞ aralığı (hız arttıkça yumurtlama aralığından kısadır).
	var arrival := _tick + ceili(float(R0 - RP) / vr)
	if _last_arrival == 0:
		_last_arrival = arrival - interval
	if _last_two and not two:
		# İki boşluktan teke geçiş: oyuncu karşı boşlukta olabilir; yarım tur dönebileceği süre bırakılır.
		var need := ceili(float(ANG / 2) / (OMEGA * 0.6))
		if arrival - _last_arrival < need:
			_next_spawn = _tick + (need - (arrival - _last_arrival))
			return
	var dt := maxi(1, arrival - _last_arrival)
	var reach := mini(ANG / 2, int(OMEGA * dt * 0.6))
	var shift := _rng.range_int(-reach, reach)
	var center := posmod(_last_gap_center + shift, ANG)
	var gaps := [[posmod(center - gap_w / 2, ANG), gap_w]]
	if two:
		gaps.append([posmod(center + ANG / 2 - gap_w / 2, ANG), gap_w])   # karşı tarafta ikinci boşluk
	rings.append([R0, vr, gaps])
	_last_gap_center = center
	_last_arrival = arrival
	_last_two = two
	_next_spawn = _tick + interval


func _on_step(tick: int, actions: int) -> void:
	_tick = tick
	if tick >= _end_tick:
		completed = true
		finish(); return
	if actions & InputLog.ACTION_LEFT:
		angle = posmod(angle - OMEGA, ANG)
	if actions & InputLog.ACTION_RIGHT:
		angle = posmod(angle + OMEGA, ANG)
	if tick >= _next_spawn:
		_spawn()
	var keep := []
	for ring in rings:
		var before: int = ring[0]
		ring[0] = before - int(ring[1])
		if before > RP and int(ring[0]) <= RP:
			if not _pass_ring(ring[2]):
				dead = true
				finish()
				return
		if int(ring[0]) > -50_000:
			keep.append(ring)
	rings = keep
	survived = tick


## Oyuncu halkanın içinden geçerken: tamamen bir boşluğun içindeyse geçer; kenara yakınsa sıyırma.
func _pass_ring(gaps: Array) -> bool:
	for g in gaps:
		var rel := posmod(angle - int(g[0]), ANG)
		var w: int = g[1]
		if rel >= PLAYER_HALF and rel <= w - PLAYER_HALF:
			var edge := mini(rel - PLAYER_HALF, w - PLAYER_HALF - rel)
			if edge < GRAZE:
				grazes += 1
				near_miss.emit({"tick": _tick, "pos": Vector2(0.5, 0.5), "ratio": 1.0 - float(edge) / GRAZE, "severity": 0.8, "label": "Sıyırdın"})
			return true
	return false


func produce_score() -> Dictionary:
	var sc := survived / 6 + grazes * 25 + (200 if completed else 0)
	return {"score": sc, "stats": {"survived_ticks": survived, "grazes": grazes, "completed": 1 if completed else 0}}


func state_hash() -> int:
	var h := DetHash.start()
	for v in [angle, survived, grazes, _next_spawn, _last_gap_center, rings.size(), _rng.get_state()]:
		h = DetHash.add(h, v)
	for ring in rings:
		h = DetHash.add(h, int(ring[0]))
	return h


## Test botu ve oyun içi ipucu için: sıradaki halkanın en yakın boşluk merkezi.
func next_target() -> int:
	var best_r := R0 * 2
	var target := angle
	for ring in rings:
		if int(ring[0]) > RP and int(ring[0]) < best_r:
			best_r = int(ring[0])
			var best_d := ANG
			for g in ring[2]:
				var c := posmod(int(g[0]) + int(g[1]) / 2, ANG)
				var dd := absi(_shortest(angle, c))
				if dd < best_d:
					best_d = dd; target = c
	return target


static func _shortest(from: int, to: int) -> int:
	var d := posmod(to - from, ANG)
	return d - ANG if d > ANG / 2 else d


# --- Çizim (greybox) ---
func _draw() -> void:
	var r := get_viewport_rect().size
	var c := Vector2(r.x * 0.5, r.y * 0.5)
	var scale := r.x * 0.46 / R0
	for ring in rings:
		var rad := float(int(ring[0])) * scale
		if rad <= 0.0:
			continue
		# Engel = boşluklar dışındaki yay parçaları
		var gaps: Array = ring[2].duplicate()
		gaps.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		var start := int(gaps[0][0]) + int(gaps[0][1])
		for i in gaps.size():
			var nxt: Array = gaps[(i + 1) % gaps.size()]
			var end := int(nxt[0])
			if i == gaps.size() - 1:
				end += ANG
			var a0 := float(start) / ANG * TAU - PI / 2
			var a1 := float(end) / ANG * TAU - PI / 2
			if a1 > a0:
				draw_arc(c, rad, a0, a1, 48, Color(0.8, 0.8, 0.85), 18.0)
			start = int(nxt[0]) + int(nxt[1])
	draw_arc(c, RP * scale, 0, TAU, 64, Color(1, 1, 1, 0.12), 2.0)
	var pa := float(angle) / ANG * TAU - PI / 2
	var p := c + Vector2(cos(pa), sin(pa)) * RP * scale
	draw_circle(p, 14.0, Color(0.98, 0.75, 0.3))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.1), "%.1f sn · Sıyırma %d" % [survived / 60.0, grazes], HORIZONTAL_ALIGNMENT_LEFT, -1, 46)
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.92), "Prototip · Aday 4. Sol / sağ yarıya basılı tut.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.45))
