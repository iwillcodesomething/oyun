class_name RunnerCourse
extends RefCounted
## Aday 2 parkuru: tohumdan üretilir, her parkurun geçilebilirliği çözücüyle doğrulanır.
## Fizik tek bir yerde (step) tanımlıdır; modül ve çözücü aynı fonksiyonu kullanır.
## Tüm değerler tamsayıdır.

const TILE := 100_000
const SPEED := 10_000            # birim/tick → 10 tick/karo
const VY0 := 34_000              # havada ~31 tick (3,1 karo), 70k üstünde ~26 tick: çift diken aşılabilir
const GRAVITY := 2_200
const PLAYER_W := 60_000
const SPIKE_L := 20_000          # diken karonun içinde [20k, 80k]
const SPIKE_R := 80_000
const SPIKE_H := 70_000
const DEATH_Y := -120_000
const LEAD_TILES := 8
const TAIL_TILES := 6
const LENGTH_TILES := 400        # ~67 sn

const GROUND := 0
const SPIKE := 1
const PIT := 2

## Durum dizisi: [x, y, vy, grounded(0/1), dead(0/1)]
const X := 0
const Y := 1
const VY := 2
const GR := 3
const DEAD := 4


var tiles: PackedByteArray = PackedByteArray()
var attempts_used := 0
var fallback := false              # 50 aday da geçilemezse düz parkur (testler bunu hata sayar)


## Üretim + doğrulama masaüstünde ~0,35 sn sürer; aynı tohum için tekrar üretilmez (tekrar denemeler anında başlar).
static var _cache: Dictionary = {}


static func generate(seed_value: int) -> RunnerCourse:
	if _cache.has(seed_value):
		return _cache[seed_value]
	var c := _generate(seed_value)
	if _cache.size() > 8:
		_cache.clear()
	_cache[seed_value] = c
	return c


static func _generate(seed_value: int) -> RunnerCourse:
	var c := RunnerCourse.new()
	for k in 50:
		c.tiles = _candidate(seed_value ^ (k * 0x9E3779B1 & 0xFFFFFFFF))
		c.attempts_used = k + 1
		if not c.solve().is_empty():
			return c
	c.tiles = PackedByteArray()
	c.tiles.resize(LENGTH_TILES)   # hepsi zemin: her zaman geçilebilir yedek
	c.fallback = true
	push_warning("RunnerCourse: tohum %d için geçilebilir parkur üretilemedi; düz parkur kullanıldı" % seed_value)
	return c


static func _candidate(s: int) -> PackedByteArray:
	var rng := DetRng.new(s)
	var t := PackedByteArray()
	for i in LEAD_TILES:
		t.append(GROUND)
	while t.size() < LENGTH_TILES - TAIL_TILES:
		var d := float(t.size()) / LENGTH_TILES       # zorluk 0..1
		var flat := rng.range_int(3, maxi(3, 7 - int(d * 4)))
		for i in flat:
			t.append(GROUND)
		var pick := rng.range_int(0, 99)
		var chunk: Array
		if pick < 35: chunk = [SPIKE]
		elif pick < 55: chunk = [PIT]
		elif pick < 70 and d > 0.2: chunk = [SPIKE, SPIKE]
		elif pick < 82 and d > 0.35: chunk = [PIT, PIT]
		elif pick < 92 and d > 0.55: chunk = [SPIKE, GROUND, SPIKE]
		elif d > 0.7: chunk = [PIT, GROUND, GROUND, SPIKE]
		else: chunk = [SPIKE]
		for v in chunk:
			t.append(v)
	while t.size() < LENGTH_TILES:
		t.append(GROUND)
	return t


func length_units() -> int:
	return tiles.size() * TILE


func tile_at(x: int) -> int:
	var i := x / TILE
	if i < 0 or i >= tiles.size():
		return GROUND
	return tiles[i]


## Oyuncunun yatay aralığının herhangi bir kısmı zemin (veya diken altı zemin) üzerindeyse desteklenir.
func supported(x: int) -> bool:
	return tile_at(x) != PIT or tile_at(x + PLAYER_W - 1) != PIT


func spike_hit(x: int, y: int) -> bool:
	if y >= SPIKE_H:
		return false
	for xx: int in [x, x + PLAYER_W - 1]:
		if tile_at(xx) == SPIKE:
			var off: int = xx % TILE
			if off >= SPIKE_L and off <= SPIKE_R:
				return true
	# Oyuncu dikeni tamamen kapsıyorsa (diken iki kenarın arasında)
	var i0 := x / TILE
	var i1 := (x + PLAYER_W - 1) / TILE
	if i0 != i1 and tile_at(x) == SPIKE and (x % TILE) < SPIKE_L:
		return true
	return false


## Bir tick ilerletir. Dönüş: yeni durum. tap yalnızca yerdeyken zıplatır.
func step(s: Array, tap: bool) -> Array:
	var x: int = s[X]; var y: int = s[Y]; var vy: int = s[VY]; var gr: int = s[GR]
	if tap and gr == 1:
		vy = VY0; gr = 0
	x += SPEED
	if gr == 1:
		if not supported(x):
			gr = 0; vy = 0
	if gr == 0:
		y += vy
		vy -= GRAVITY
		if y <= 0 and supported(x) and y > -SPIKE_H:
			y = 0; vy = 0; gr = 1
	var dead := 1 if (y < DEATH_Y or spike_hit(x, y)) else 0
	return [x, y, vy, gr, dead]


static func start_state() -> Array:
	return [0, 0, 0, 1, 0]


## Geçilebilirlik çözücüsü. Karar yalnızca yerdeyken verilir (zıpla / zıplama); yerdeki durum yalnızca
## tick'e bağlıdır, bu yüzden erişilebilir yer tick'leri üzerinde BFS yeterlidir.
## Dönüş: geçilebiliyorsa dokunma tick'leri listesi (boş değil: [-1] zıplamasız bitiş), değilse [].
func solve() -> Array:
	var end_x := length_units()
	var parent := {0: [-1, false]}   # yer tick'i → [önceki yer tick'i, zıpladı mı]
	var queue := [0]
	var head := 0
	while head < queue.size():
		var t0: int = queue[head]; head += 1
		for tap in [false, true]:
			var s := [t0 * SPEED, 0, 0, 1, 0]
			var t := t0
			var first := true
			while true:
				s = step(s, tap and first)
				first = false
				t += 1
				if s[DEAD] == 1:
					break
				if s[X] >= end_x:
					return _path(parent, t0, tap)
				if s[GR] == 1:
					if not parent.has(t):
						parent[t] = [t0, tap]
						queue.append(t)
					break
				if t - t0 > 200:
					break
	return []


func _path(parent: Dictionary, last: int, last_tap: bool) -> Array:
	var taps := []
	if last_tap:
		taps.append(last)
	var t := last
	while t != 0:
		var p: Array = parent[t]
		if p[1]:
			taps.append(p[0])
		t = p[0]
	taps.reverse()
	return taps if not taps.is_empty() else [-1]
