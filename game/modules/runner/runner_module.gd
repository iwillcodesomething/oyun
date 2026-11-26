class_name RunnerModule
extends RoundModule
## PROTOTİP · Aday 2 "Tek dokunuşlu ritim koşusu". Kaba prototip; görsel cila yok.
## Karakter sabit hızla koşar; dokununca zıplar. Parkur tohumdan üretilir ve geçilebilirliği
## doğrulanmıştır (RunnerCourse.solve). Dikene çarpınca veya çukura düşünce tur biter.
## Kıl payı: dikeni çok az farkla aşmak ("Sıyırdın") ve düşüş anındaki ilerleme yüzdesi.

const NEAR_CLEAR := 30_000

var course: RunnerCourse
var state: Array = []
var _tick := 0
var jumps := 0
var near_misses := 0
var completed := false
var dead := false
var _last_spike_tile := -1


func module_id() -> String:
	return "runner"


func _on_start() -> void:
	course = RunnerCourse.generate(seed_value)
	state = RunnerCourse.start_state()
	_tick = 0; jumps = 0; near_misses = 0; completed = false; dead = false; _last_spike_tile = -1


func progress_permille() -> int:
	return mini(1000, int(state[RunnerCourse.X]) * 1000 / maxi(1, course.length_units()))


func _on_step(tick: int, actions: int) -> void:
	_tick = tick
	var tap := (actions & InputLog.ACTION_TAP) != 0
	if tap and state[RunnerCourse.GR] == 1:
		jumps += 1
	state = course.step(state, tap)
	_check_graze()
	if state[RunnerCourse.DEAD] == 1:
		dead = true
		var p := progress_permille()
		near_miss.emit({"tick": tick, "pos": Vector2(0.3, 0.55), "ratio": p / 1000.0, "severity": p / 1000.0, "label": "%%%d" % (p / 10)})
		finish()
	elif state[RunnerCourse.X] >= course.length_units():
		completed = true
		finish()
	elif tick > 60 * 300:
		finish()


## Dikenin üzerinden az farkla geçiş: dikenin bulunduğu karonun sonunu geçerken yükseklik farkı küçükse.
func _check_graze() -> void:
	var x: int = state[RunnerCourse.X]
	var i := x / RunnerCourse.TILE
	if i != _last_spike_tile and course.tile_at(x) == RunnerCourse.SPIKE and state[RunnerCourse.GR] == 0:
		var clear: int = int(state[RunnerCourse.Y]) - RunnerCourse.SPIKE_H
		if clear >= 0 and clear < NEAR_CLEAR:
			_last_spike_tile = i
			near_misses += 1
			near_miss.emit({"tick": _tick, "pos": Vector2(0.3, 0.5), "ratio": 0.95, "severity": 0.7, "label": "Sıyırdın"})


func produce_score() -> Dictionary:
	var p := progress_permille()
	var sc := p + near_misses * 20 + (500 if completed else 0)
	return {"score": sc, "stats": {"progress_permille": p, "completed": 1 if completed else 0,
		"near_misses": near_misses, "jumps": jumps}}


func state_hash() -> int:
	var h := DetHash.start()
	for v in state:
		h = DetHash.add(h, int(v))
	for v in [jumps, near_misses, 1 if completed else 0, course.tiles.size(), course.attempts_used]:
		h = DetHash.add(h, v)
	return h


# --- Çizim (greybox): oyuncu ekranın %25'inde sabit, parkur kayar ---
func _draw() -> void:
	var r := get_viewport_rect().size
	var px := r.x * 0.25
	var gy := r.y * 0.62
	var ppu := r.x / 900_000.0          # piksel / birim (~9 karo görünür)
	var x: int = state[RunnerCourse.X]
	var first := x / RunnerCourse.TILE - 3
	for i in range(first, first + 12):
		if i < 0 or i >= course.tiles.size():
			continue
		var sx := px + (i * RunnerCourse.TILE - x) * ppu
		var tw := RunnerCourse.TILE * ppu
		var tv := course.tiles[i]
		if tv != RunnerCourse.PIT:
			draw_rect(Rect2(sx, gy, tw, 30.0), Color(0.35, 0.35, 0.4))
		if tv == RunnerCourse.SPIKE:
			var a := Vector2(sx + RunnerCourse.SPIKE_L * ppu, gy)
			var b := Vector2(sx + RunnerCourse.SPIKE_R * ppu, gy)
			var c := Vector2((a.x + b.x) * 0.5, gy - RunnerCourse.SPIKE_H * ppu)
			draw_colored_polygon(PackedVector2Array([a, b, c]), Color(0.9, 0.4, 0.4))
	var py: float = gy - int(state[RunnerCourse.Y]) * ppu - RunnerCourse.PLAYER_W * ppu
	draw_rect(Rect2(px, py, RunnerCourse.PLAYER_W * ppu, RunnerCourse.PLAYER_W * ppu), Color(0.95, 0.95, 0.9))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.12), "%%%d" % (progress_permille() / 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 64)
	draw_rect(Rect2(r.x * 0.06, r.y * 0.15, r.x * 0.88 * progress_permille() / 1000.0, 10.0), Color(0.5, 0.9, 0.55))
	draw_string(font, Vector2(r.x * 0.06, r.y * 0.9), "Prototip · Aday 2. Zıplamak için dokun.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.45))
