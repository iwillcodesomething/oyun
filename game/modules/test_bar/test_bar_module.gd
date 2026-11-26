class_name TestBarModule
extends RoundModule
## GEÇİCİ TEST MEKANİĞİ. Bir oyun fikri değildir; TUR-ADAYLARI.md adaylarından biri değildir.
## Amaç: Sprint 0 altyapısını (tur yuvası, determinizm, kıl payı, rekor, tur sonu) doğrulamak.
## Sprint 2'de silinecek.
##
## Kural: Çubuk üzerinde gidip gelen işaretçiyi hedef bölgede durdurmak için dokun.
## Tüm durum tamsayıdır: konumlar 0..SCALE aralığında sabit noktalıdır.

const SCALE := 1_000_000
const COOLDOWN_TICKS := 18
const DEFAULT_DURATION := 30

var _rng := DetRng.new()
var _end_tick: int = 0

# İşaretçi ve hedef
var pos: int = 0
var vel: int = 0
var zone_center: int = 0
var zone_half: int = 0
var cooldown: int = 0
var last_result: int = 0   # 0 yok, 1 isabet, 2 tam isabet, 3 kıl payı, 4 ıska

# İstatistikler
var score: int = 0
var combo: int = 0
var max_combo: int = 0
var attempts: int = 0
var hits: int = 0
var perfects: int = 0
var near_misses: int = 0
var misses: int = 0
var best_near_permille: int = 0
var _tick: int = 0


func module_id() -> String:
	return "test_bar"


func _on_start() -> void:
	_rng.reseed(seed_value)
	var dur := int(rules.get(RULE_DURATION_SECONDS, DEFAULT_DURATION)) + int(rules.get("extra_seconds", 0))
	_end_tick = SimClock.seconds_to_ticks(dur)
	score = 0; combo = 0; max_combo = 0; attempts = 0; hits = 0; perfects = 0
	near_misses = 0; misses = 0; best_near_permille = 0; cooldown = 0; last_result = 0; _tick = 0
	pos = 0
	_new_target()


func _new_target() -> void:
	var shrink := mini(hits * 3_000, 50_000)
	zone_half = maxi(25_000, _rng.range_int(70_000, 90_000) - shrink)
	zone_center = _rng.range_int(150_000, 850_000)
	var speed := _rng.range_int(9_000, 15_000) + mini(hits * 250, 8_000)
	vel = speed if _rng.range_int(0, 1) == 0 else -speed


func _on_step(tick: int, actions: int) -> void:
	_tick = tick
	if tick >= _end_tick:
		finish()
		return
	if cooldown > 0:
		cooldown -= 1
		if cooldown == 0:
			last_result = 0
			_new_target()
		return
	pos += vel
	if pos >= SCALE:
		pos = SCALE - (pos - SCALE)
		vel = -vel
	elif pos <= 0:
		pos = -pos
		vel = -vel
	if actions & InputLog.ACTION_TAP:
		evaluate_tap(pos)


## Dokunuşu değerlendirir. Testler doğrudan çağırabilir.
func evaluate_tap(at: int) -> int:
	attempts += 1
	var dist := absi(at - zone_center)
	if dist <= zone_half:
		hits += 1
		combo += 1
		max_combo = maxi(max_combo, combo)
		var gain := 100 + 20 * (combo - 1)
		if dist * 5 <= zone_half:
			perfects += 1
			gain += 50
			last_result = 2
		else:
			last_result = 1
		score += gain
	elif dist < zone_half * 2:
		near_misses += 1
		combo = 0
		# Bölge dışı en fazla %99,9 gösterilir; "%100" yalnızca isabete aittir.
		var permille := mini(999, 1000 - ((dist - zone_half) * 1000) / zone_half)
		best_near_permille = maxi(best_near_permille, permille)
		last_result = 3
		near_miss.emit({
			"tick": _tick,
			"pos": Vector2(float(at) / SCALE, 0.5),
			"ratio": permille / 1000.0,
			"severity": permille / 1000.0,
			"label": "%%%d" % (permille / 10),
		})
	else:
		misses += 1
		combo = 0
		last_result = 4
	cooldown = COOLDOWN_TICKS
	return last_result


func produce_score() -> Dictionary:
	return {
		"score": score,
		"stats": {
			"attempts": attempts, "hits": hits, "perfects": perfects,
			"near_misses": near_misses, "misses": misses,
			"max_combo": max_combo, "best_near_permille": best_near_permille,
		},
	}


func state_hash() -> int:
	var h := DetHash.start()
	for v in [pos, vel, zone_center, zone_half, cooldown, score, combo, max_combo,
			attempts, hits, perfects, near_misses, misses, best_near_permille, _rng.get_state()]:
		h = DetHash.add(h, v)
	return h


# --- Çizim (yalnızca görsel; kayan nokta burada serbest) ---
func _draw() -> void:
	var r := get_viewport_rect().size
	var bar := Rect2(r.x * 0.08, r.y * 0.5 - 24.0, r.x * 0.84, 48.0)
	draw_rect(bar, Color(0.2, 0.2, 0.22))
	var zx := bar.position.x + bar.size.x * float(zone_center - zone_half) / SCALE
	var zw := bar.size.x * float(zone_half * 2) / SCALE
	draw_rect(Rect2(zx, bar.position.y, zw, bar.size.y), Color(0.25, 0.55, 0.35))
	var mx := bar.position.x + bar.size.x * float(pos) / SCALE
	var mc := Color(0.95, 0.95, 0.9)
	match last_result:
		1, 2: mc = Color(0.5, 0.95, 0.5)
		3: mc = Color(0.98, 0.75, 0.3)
		4: mc = Color(0.95, 0.4, 0.4)
	draw_rect(Rect2(mx - 4.0, bar.position.y - 20.0, 8.0, bar.size.y + 40.0), mc)
	var font := ThemeDB.fallback_font
	var left := maxi(0, (_end_tick - _tick) / SimClock.TICK_RATE)
	draw_string(font, Vector2(r.x * 0.08, r.y * 0.2), "Skor %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 48)
	draw_string(font, Vector2(r.x * 0.08, r.y * 0.2 + 56.0), "Kombo %d   Süre %d" % [combo, left], HORIZONTAL_ALIGNMENT_LEFT, -1, 32)
	draw_string(font, Vector2(r.x * 0.08, r.y * 0.85), "Test mekaniği. Oyun fikri değildir.", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.4))
