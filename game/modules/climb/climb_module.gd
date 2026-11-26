class_name ClimbModule
extends RoundModule
## PROTOTİP · Aday 1 "Tutturamazsan Düşersin" (zamanlamalı tırmanış). Kaba prototip; görsel cila yok.
## Tanım (docs/TUR-ADAYLARI.md, kullanıcı teyidi bekleyen yorum): Karakter bulunduğu platformda durur.
## Üstteki platform iki yana gider gelir. Dokununca karakter dikey zıplar; indiğinde altında platform
## varsa tırmanır, yoksa düşer ve tur biter. Tam isabet kombo büyütür. Süre 60 sn.
## Tüm durum tamsayıdır (yatay sabit nokta 0..SCALE).

const SCALE := 1_000_000
const JUMP_TICKS := 22
const DEFAULT_DURATION := 60
const PERFECT_DIV := 4        # |dx| ≤ yarım genişlik / 4 → tam isabet
const NEAR_FALL_MUL := 160    # düşüşte |dx| ≤ yarım × 1,6 → kıl payı
const EDGE_RATIO := 85        # inişte |dx| > yarım × 0,85 → kenara bastın (kıl payı)

var _rng := DetRng.new()
var _end_tick := 0
var _tick := 0

# Karakter ve platformlar
var char_x := SCALE / 2        # karakterin yatay konumu
var cur_x := SCALE / 2         # bulunduğu platformun merkezi (hareket eder)
var cur_half := 160_000
var cur_vel := 0
var next_x := 0
var next_half := 0
var next_vel := 0
var jump_left := 0             # >0 ise havada
var fell := false

# İstatistikler
var floors := 0
var score := 0
var combo := 0
var max_combo := 0
var perfects := 0
var near_misses := 0
var last_result := 0           # 0 yok, 1 iniş, 2 tam isabet, 3 kenar, 4 düşüş


func module_id() -> String:
	return "climb"


func _on_start() -> void:
	_rng.reseed(seed_value)
	_end_tick = SimClock.seconds_to_ticks(int(rules.get(RULE_DURATION_SECONDS, DEFAULT_DURATION)) + int(rules.get("extra_seconds", 0)))
	_tick = 0; floors = 0; score = 0; combo = 0; max_combo = 0; perfects = 0; near_misses = 0
	fell = false; jump_left = 0; last_result = 0
	cur_x = SCALE / 2; cur_half = 160_000; cur_vel = 0; char_x = SCALE / 2
	_spawn_next()


func _spawn_next() -> void:
	next_half = maxi(45_000, _rng.range_int(110_000, 140_000) - floors * 2_000)
	next_x = _rng.range_int(next_half, SCALE - next_half)
	var speed := mini(24_000, _rng.range_int(7_000, 10_000) + floors * 300)
	next_vel = speed if _rng.range_int(0, 1) == 0 else -speed


static func _move(x: int, v: int, half: int) -> Array:
	x += v
	if x > SCALE - half:
		x = 2 * (SCALE - half) - x; v = -v
	elif x < half:
		x = 2 * half - x; v = -v
	return [x, v]


func _on_step(tick: int, actions: int) -> void:
	_tick = tick
	if tick >= _end_tick:
		finish(); return
	# Platformlar hareket eder; karakter yerdeyse bulunduğu platformla taşınır.
	var c := _move(cur_x, cur_vel, cur_half)
	if jump_left == 0:
		char_x += c[0] - cur_x
	cur_x = c[0]; cur_vel = c[1]
	var n := _move(next_x, next_vel, next_half)
	next_x = n[0]; next_vel = n[1]
	if jump_left > 0:
		jump_left -= 1
		if jump_left == 0:
			_land()
		return
	if actions & InputLog.ACTION_TAP:
		jump_left = JUMP_TICKS
		last_result = 0


func _land() -> void:
	var dx := absi(char_x - next_x)
	if dx <= next_half:
		floors += 1
		combo += 1
		max_combo = maxi(max_combo, combo)
		var gain := 10 + 2 * mini(combo - 1, 20)
		if dx * PERFECT_DIV <= next_half:
			perfects += 1; gain += 5; last_result = 2
		else:
			last_result = 1
		if dx * 100 > next_half * EDGE_RATIO:
			last_result = 3
			combo = 0
			near_misses += 1
			near_miss.emit({"tick": _tick, "pos": Vector2(float(char_x) / SCALE, 0.45), "ratio": 0.95, "severity": 0.6, "label": "Kenar"})
		score += gain
		# Yeni platform: çıktığımız platform "mevcut" olur.
		cur_x = next_x; cur_vel = next_vel; cur_half = next_half
		_spawn_next()
	else:
		last_result = 4
		fell = true
		if dx * 100 <= next_half * NEAR_FALL_MUL:
			near_misses += 1
			var permille := mini(999, 1000 - ((dx - next_half) * 1000) / maxi(1, next_half))
			near_miss.emit({"tick": _tick, "pos": Vector2(float(char_x) / SCALE, 0.45), "ratio": permille / 1000.0, "severity": permille / 1000.0, "label": "%%%d" % (permille / 10)})
		finish()


func produce_score() -> Dictionary:
	return {"score": score, "stats": {"floors": floors, "perfects": perfects, "max_combo": max_combo,
		"near_misses": near_misses, "fell": 1 if fell else 0}}


func state_hash() -> int:
	var h := DetHash.start()
	for v in [char_x, cur_x, cur_half, cur_vel, next_x, next_half, next_vel, jump_left, floors, score,
			combo, max_combo, perfects, near_misses, _rng.get_state()]:
		h = DetHash.add(h, v)
	return h


# --- Çizim (greybox) ---
func _draw() -> void:
	var r := get_viewport_rect().size
	var w := r.x * 0.9
	var x0 := r.x * 0.05
	var y_cur := r.y * 0.68
	var y_next := r.y * 0.42
	var ph := 22.0
	draw_rect(Rect2(x0 + w * float(cur_x - cur_half) / SCALE, y_cur, w * float(cur_half * 2) / SCALE, ph), Color(0.35, 0.35, 0.4))
	draw_rect(Rect2(x0 + w * float(next_x - next_half) / SCALE, y_next, w * float(next_half * 2) / SCALE, ph), Color(0.3, 0.6, 0.4))
	var t := 0.0 if jump_left == 0 else 1.0 - float(jump_left) / JUMP_TICKS
	var cy := lerpf(y_cur, y_next, t) - 44.0 - sin(t * PI) * 60.0
	var cc := Color(0.95, 0.95, 0.9)
	match last_result:
		2: cc = Color(0.5, 0.95, 0.5)
		3: cc = Color(0.98, 0.75, 0.3)
		4: cc = Color(0.95, 0.4, 0.4)
	draw_rect(Rect2(x0 + w * float(char_x) / SCALE - 18.0, cy, 36.0, 44.0), cc)
	var font := ThemeDB.fallback_font
	var left := maxi(0, (_end_tick - _tick) / SimClock.TICK_RATE)
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.12), "Kat %d · Skor %d" % [floors, score], HORIZONTAL_ALIGNMENT_LEFT, -1, 46)
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.12 + 52.0), "Kombo %d   Süre %d" % [combo, left], HORIZONTAL_ALIGNMENT_LEFT, -1, 32)
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.9), "Prototip · Aday 1. Üstteki platform altındayken dokun.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.45))
