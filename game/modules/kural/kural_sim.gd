class_name KuralSim
extends RefCounted
## "Kural Dışı" his prototipi: oyun mantığı (görünümden bağımsız, sahne ağacı gerektirmez).
##
## Çekirdek döngü (docs/KONSEPT-KURAL-DISI.md, teşhis B):
##   - Oyuncu sürükle-bırak ile kendini fırlatır; çarptığı her şey zincirleme hareket eder.
##   - Kaos puanı önce "sabıka" olarak birikir. Çalıya girince kasaya geçer (banked).
##   - Bekçi, sabıkası olan oyuncuyu görürse şüphelenir, şüphe dolunca kovalar.
##     Yakalanırsa birikmiş sabıka gider. Tur bitince kasaya girmemiş sabıka sayılmaz.
##   - Günün yasası (güvercin korkutmak) kat kat puan verir ve en çok gürültüyü çıkarır.
##
## Not (teknik borç): His prototipi kayan nokta fiziği kullanır. Aynı cihazda deterministiktir;
## cihazlar arası günlük sıralama için tamsayı fiziğe geçiş, mekanik onaylanırsa yapılır.

const W := 720.0
const H := 1280.0
const ARENA := Rect2(36, 150, 648, 1094)
const DT := 1.0 / 60.0

# Gövde türleri
const PLAYER := 0
const CRATE := 1
const BARREL := 2
const POT := 3
const FRUIT := 4

# Taban puanlar (sabıka)
const PTS_CRATE := 60
const PTS_POT := 40
const PTS_BARREL := 12
const PTS_FRUIT := 6
const PTS_SPILL := 50
const PTS_PIGEON := 100      # günün yasası: güvercin korkutmak
const COMBO_WINDOW := 66     # tick; bu sürede yeni olay gelirse kombo sürer
const COMBO_MAX := 6         # çarpan 1 + 0,5 × kombo → en fazla ×4

# Oyuncu
const PLAYER_R := 18.0
const LAUNCH_MIN := 260.0
const LAUNCH_MAX := 1000.0
const STUN_TICKS := 72

# Bekçi
const G_PATROL := 85.0
const G_INVESTIGATE := 150.0
const G_CHASE := 232.0
const G_RETURN := 120.0
const CATCH_R := 30.0
const LOSE_TICKS := 110      # görmeden bu kadar tick geçerse kovalamayı bırakır
const SEARCH_TICKS := 150    # sabıkalı oyuncunun saklandığı (kullanılmış) çalıyı arama süresi
const BUSH_COOLDOWN := 420   # kasaya geçiş sonrası çalının tekrar kullanılabilmesi (7 sn)

enum G { IDLE, LOOK, INVESTIGATE, CHASE, SEARCH, RETURN }

var rng: DetRng
var tick := 0
var duration_ticks := 3600
var done := false

var bodies: Array = []       # her öğe Dictionary; bodies[0] oyuncu
var pigeons: Array = []
var guards: Array = []
var bushes: Array = []
var circles: Array = []      # statik daire engeller [pos, r]
var rects: Array = []        # statik dikdörtgen engeller {rect, kind}
var stall_rect := Rect2()
var events: Array = []       # görünüm için olay kuyruğu (her adımda görünüm boşaltır)
var _noises: Array = []      # bu adımın gürültüleri [pos, radius]

var banked := 0
var unbanked := 0
var lost_caught := 0
var lost_end := 0
var combo := 0
var max_combo := 0
var last_chaos_tick := -999
var hidden_in := -1          # oyuncunun içinde bulunduğu çalı indeksi
var stun := 0
var stats := {"pigeons": 0, "breaks": 0, "banks": 0, "caught": 0, "escapes": 0, "launches": 0, "chases": 0}


func setup(seed_value: int, duration_seconds: int = 60) -> void:
	rng = DetRng.new(seed_value)
	duration_ticks = duration_seconds * 60
	tick = 0; done = false
	banked = 0; unbanked = 0; lost_caught = 0; lost_end = 0
	combo = 0; max_combo = 0; last_chaos_tick = -999; hidden_in = -1; stun = 0
	for k in stats: stats[k] = 0
	events.clear(); _noises.clear()
	bodies.clear(); pigeons.clear(); guards.clear(); bushes.clear(); circles.clear(); rects.clear()
	_build_square()


# --- Meydan yerleşimi -------------------------------------------------------------------------
func _build_square() -> void:
	_add_body(PLAYER, Vector2(360, 1200), PLAYER_R, 1.0, 2.6)
	# Çeşme (merkez) ve tezgâh, bank
	circles.append([Vector2(360, 700), 74.0])
	stall_rect = Rect2(110, 380, 180, 56)
	rects.append({"rect": stall_rect, "kind": "stall"})
	rects.append({"rect": Rect2(290, 1120, 140, 48), "kind": "bench"})
	# Meyveler tezgâhın üstünde
	for i in 7:
		var p := Vector2(128 + i * 24, 396 + (i % 2) * 22)
		var b := _add_body(FRUIT, p, 10.0, 0.25, 1.6)
		b["on_stall"] = true
	# Sandık yığını (sağ üst, gözcünün tarama alanının kenarı)
	for p in [Vector2(540, 330), Vector2(592, 330), Vector2(566, 284), Vector2(618, 286), Vector2(600, 380)]:
		_add_body(CRATE, p, 25.0, 1.4, 4.0)
	# Varil üçlüsü (sağ alt)
	for p in [Vector2(560, 990), Vector2(606, 1010), Vector2(582, 1050)]:
		_add_body(BARREL, p, 22.0, 1.1, 0.9)
	# Saksı sırası (sol alt)
	for i in 4:
		_add_body(POT, Vector2(96 + i * 52, 960), 18.0, 0.6, 5.0)
	# Saklanma çalıları
	for p in [Vector2(92, 232), Vector2(640, 650), Vector2(96, 1160)]:
		bushes.append({"pos": p, "r": 58.0, "cool": 0, "shake": 0})
	# Güvercinler: çeşme çevresinde
	for i in 14:
		pigeons.append(_new_pigeon(_pigeon_spot()))
	# Bekçiler
	guards.append(_new_guard("gozcu", Vector2(360, 236), PI * 0.5))
	var g2 := _new_guard("devriye", Vector2(200, 560), 0.0)
	g2["wps"] = [Vector2(200, 560), Vector2(520, 560), Vector2(520, 850), Vector2(200, 850)]
	guards.append(g2)


func _add_body(kind: int, p: Vector2, r: float, mass: float, damp: float) -> Dictionary:
	var b := {"kind": kind, "pos": p, "vel": Vector2.ZERO, "r": r, "m": mass, "damp": damp,
		"alive": true, "rot": float(rng.range_int(-20, 20)) * 0.01, "spin": 0.0, "cd": 0, "on_stall": false}
	bodies.append(b)
	return b


func _new_guard(kind: String, p: Vector2, facing: float) -> Dictionary:
	return {"kind": kind, "pos": p, "home": p, "facing": facing, "base": facing, "state": G.IDLE,
		"sus": 0.0, "target": p, "t": 0, "wp": 1, "unseen": 0, "bush": -1, "speed": 0.0}


func _pigeon_spot() -> Vector2:
	var a := float(rng.range_int(0, 6283)) * 0.001
	var d := float(rng.range_int(110, 230))
	return Vector2(360, 700) + Vector2(cos(a), sin(a)) * d


func _new_pigeon(p: Vector2) -> Dictionary:
	return {"pos": p, "state": 0, "t": rng.range_int(0, 60), "dir": float(rng.range_int(0, 6283)) * 0.001,
		"flee": Vector2.ZERO, "respawn": 0, "h": 0.0}


func player() -> Dictionary:
	return bodies[0]


func time_left_ticks() -> int:
	return maxi(0, duration_ticks - tick)


func combo_mult() -> float:
	return 1.0 + 0.5 * mini(combo, COMBO_MAX)


## 0..1 tehlike düzeyi (görünüm: kalp atışı, ekran kenarı)
func heat() -> float:
	var h := 0.0
	for g in guards:
		if g["state"] == G.CHASE or g["state"] == G.SEARCH:
			return 1.0
		h = maxf(h, float(g["sus"]))
	return h


# --- Adım ---------------------------------------------------------------------------------------
func step(actions: int) -> void:
	if done:
		return
	_noises.clear()
	var pl := player()
	if stun > 0:
		stun -= 1
	elif actions & InputLog.ACTION_LAUNCH:
		var ang := InputLog.launch_angle(actions)
		var pw := InputLog.launch_power(actions)
		pl["vel"] = Vector2(cos(ang), sin(ang)) * lerpf(LAUNCH_MIN, LAUNCH_MAX, pw)
		pl["rot"] = ang
		stats["launches"] += 1
		events.append({"t": "launch", "pos": pl["pos"], "power": pw})
	_integrate()
	_collide()
	_update_bushes()
	_update_pigeons()
	_update_guards()
	if tick - last_chaos_tick > COMBO_WINDOW and combo > 0:
		combo = 0
		events.append({"t": "combo_end"})
	for b in bushes:
		if b["cool"] > 0: b["cool"] -= 1
	tick += 1
	if tick >= duration_ticks:
		lost_end = unbanked
		unbanked = 0
		done = true
		events.append({"t": "end", "lost": lost_end})


func _integrate() -> void:
	for b in bodies:
		if not b["alive"]:
			continue
		var v: Vector2 = b["vel"]
		var damp: float = b["damp"]
		if b["kind"] == PLAYER and hidden_in >= 0:
			damp = 9.0   # çalıya dalınca yavaşla
		v *= exp(-damp * DT)
		if v.length_squared() < 16.0:
			v = Vector2.ZERO
		b["vel"] = v
		b["pos"] = b["pos"] + v * DT
		if b["kind"] != PLAYER:
			b["rot"] = float(b["rot"]) + float(b["spin"]) * DT
			b["spin"] = float(b["spin"]) * exp(-3.0 * DT)
		if b["cd"] > 0:
			b["cd"] -= 1


func _collide() -> void:
	var n := bodies.size()
	for i in n:
		var a: Dictionary = bodies[i]
		if not a["alive"]:
			continue
		# gövde ↔ gövde
		for j in range(i + 1, n):
			var b: Dictionary = bodies[j]
			if not b["alive"]:
				continue
			var d: Vector2 = b["pos"] - a["pos"]
			var rr: float = a["r"] + b["r"]
			var dist2 := d.length_squared()
			if dist2 >= rr * rr or dist2 < 0.0001:
				continue
			# Tezgâhtaki meyveler birbirine çarpmaz (dizili dursunlar)
			if a["on_stall"] and b["on_stall"]:
				continue
			var dist := sqrt(dist2)
			var nrm := d / dist
			var rel: float = (a["vel"] - b["vel"]).dot(nrm)
			var ma: float = a["m"]; var mb: float = b["m"]
			var pen := rr - dist
			a["pos"] = a["pos"] - nrm * pen * mb / (ma + mb)
			b["pos"] = b["pos"] + nrm * pen * ma / (ma + mb)
			if rel > 0.0:
				var e := 0.55
				var jimp := (1.0 + e) * rel / (1.0 / ma + 1.0 / mb)
				a["vel"] = a["vel"] - nrm * jimp / ma
				b["vel"] = b["vel"] + nrm * jimp / mb
				a["spin"] = float(a["spin"]) + rel * 0.01 * (1 if i % 2 == 0 else -1)
				b["spin"] = float(b["spin"]) - rel * 0.012
				if a["on_stall"]: a["on_stall"] = false
				if b["on_stall"]: b["on_stall"] = false
				_impact(a, b, rel, a["pos"] + nrm * float(a["r"]))
		# gövde ↔ statik daire
		for c in circles:
			var cp: Vector2 = c[0]; var cr: float = c[1]
			var d2: Vector2 = a["pos"] - cp
			var rr2: float = cr + a["r"]
			if d2.length_squared() < rr2 * rr2:
				var dl := maxf(d2.length(), 0.01)
				var nn := d2 / dl
				a["pos"] = cp + nn * rr2
				var vn: float = a["vel"].dot(nn)
				if vn < 0.0:
					a["vel"] = a["vel"] - nn * vn * 1.6
					_static_hit(a, -vn, a["pos"] - nn * float(a["r"]), "fountain")
		# gövde ↔ dikdörtgen
		for rc in rects:
			var r: Rect2 = rc["rect"]
			if a["on_stall"] and rc["kind"] == "stall":
				continue
			var p: Vector2 = a["pos"]
			var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
			var dv := p - q
			var ar: float = a["r"]
			if dv.length_squared() < ar * ar:
				var dl2 := dv.length()
				var nn2 := dv / dl2 if dl2 > 0.01 else Vector2.UP
				a["pos"] = q + nn2 * ar
				var vn2: float = a["vel"].dot(nn2)
				if vn2 < 0.0:
					a["vel"] = a["vel"] - nn2 * vn2 * 1.5
					_static_hit(a, -vn2, q, rc["kind"])
		# duvarlar (meydan kenarı)
		var pp: Vector2 = a["pos"]; var vv: Vector2 = a["vel"]; var rad: float = a["r"]
		var hitw := 0.0
		if pp.x < ARENA.position.x + rad: pp.x = ARENA.position.x + rad; hitw = maxf(hitw, -vv.x); vv.x = absf(vv.x) * 0.6
		if pp.x > ARENA.end.x - rad: pp.x = ARENA.end.x - rad; hitw = maxf(hitw, vv.x); vv.x = -absf(vv.x) * 0.6
		if pp.y < ARENA.position.y + rad: pp.y = ARENA.position.y + rad; hitw = maxf(hitw, -vv.y); vv.y = absf(vv.y) * 0.6
		if pp.y > ARENA.end.y - rad: pp.y = ARENA.end.y - rad; hitw = maxf(hitw, vv.y); vv.y = -absf(vv.y) * 0.6
		a["pos"] = pp; a["vel"] = vv
		if hitw > 200.0 and a["cd"] == 0:
			a["cd"] = 8
			events.append({"t": "hit", "pos": pp, "mat": _material(a["kind"]), "speed": hitw})


func _material(kind: int) -> String:
	match kind:
		CRATE: return "wood"
		BARREL: return "metal"
		POT: return "glass"
		FRUIT: return "fruit"
	return "soft"


## İki gövde çarpıştı: kırılma, puan, ses olayı.
func _impact(a: Dictionary, b: Dictionary, speed: float, at: Vector2) -> void:
	for x in [a, b]:
		var k: int = x["kind"]
		if k == CRATE and speed > 300.0:
			_break(x, PTS_CRATE)
		elif k == POT and speed > 160.0:
			_break(x, PTS_POT)
	if speed < 110.0:
		return
	var loud := a if int(a["kind"]) != PLAYER and int(a["kind"]) != FRUIT else b
	if int(loud["cd"]) > 0:
		return
	loud["cd"] = 10
	var mat := _material(loud["kind"])
	events.append({"t": "hit", "pos": at, "mat": mat, "speed": speed})
	if loud["alive"]:
		match int(loud["kind"]):
			BARREL:
				if speed > 180.0:
					_chaos(PTS_BARREL, at, "metal")
					_noise(at, 300.0)
			FRUIT:
				_chaos(PTS_FRUIT, at, "fruit")
				_noise(at, 140.0)
			CRATE:
				_noise(at, 200.0)


func _static_hit(a: Dictionary, speed: float, at: Vector2, kind: String) -> void:
	if kind == "stall" and int(a["kind"]) == PLAYER and speed > 220.0:
		var spilled := 0
		for f in bodies:
			if f["on_stall"]:
				f["on_stall"] = false
				var dir: Vector2 = (f["pos"] - at).normalized()
				if dir == Vector2.ZERO: dir = Vector2.UP
				var jitter := float(rng.range_int(-40, 40)) * 0.01
				f["vel"] = dir.rotated(jitter) * float(rng.range_int(260, 520))
				f["spin"] = float(rng.range_int(-12, 12))
				spilled += 1
		if spilled > 0:
			events.append({"t": "spill", "pos": at, "count": spilled})
			_chaos(PTS_SPILL, at, "spill")
			_noise(at, 320.0)
			return
	if int(a["kind"]) == CRATE and speed > 340.0:
		_break(a, PTS_CRATE)
		return
	if int(a["kind"]) == POT and speed > 170.0:
		_break(a, PTS_POT)
		return
	if speed > 160.0 and a["cd"] == 0:
		a["cd"] = 8
		events.append({"t": "hit", "pos": at, "mat": "stone" if kind == "fountain" else "wood", "speed": speed})


func _break(x: Dictionary, pts: int) -> void:
	if not x["alive"]:
		return
	x["alive"] = false
	stats["breaks"] += 1
	events.append({"t": "break", "pos": x["pos"], "kind": x["kind"], "vel": x["vel"]})
	_chaos(pts, x["pos"], "break")
	_noise(x["pos"], 380.0)


func _chaos(base: int, at: Vector2, why: String) -> void:
	if tick - last_chaos_tick <= COMBO_WINDOW:
		combo += 1
	else:
		combo = 0
	last_chaos_tick = tick
	max_combo = maxi(max_combo, combo)
	var pts := int(round(base * combo_mult()))
	unbanked += pts
	events.append({"t": "chaos", "pos": at, "pts": pts, "why": why, "combo": combo})


func _noise(at: Vector2, radius: float) -> void:
	_noises.append([at, radius])


# --- Çalılar (saklanma + kasaya geçiş) ----------------------------------------------------------
func _update_bushes() -> void:
	var pl := player()
	var was := hidden_in
	hidden_in = -1
	for i in bushes.size():
		var b: Dictionary = bushes[i]
		if (pl["pos"] as Vector2).distance_to(b["pos"]) < float(b["r"]) * 0.72:
			hidden_in = i
			break
	if hidden_in >= 0 and was != hidden_in:
		var b2: Dictionary = bushes[hidden_in]
		b2["shake"] = 30
		events.append({"t": "bush", "pos": b2["pos"]})
		if unbanked > 0 and b2["cool"] == 0:
			var chased := heat() >= 1.0
			banked += unbanked
			events.append({"t": "bank", "pos": b2["pos"], "pts": unbanked, "escape": chased})
			unbanked = 0
			b2["cool"] = BUSH_COOLDOWN
			stats["banks"] += 1
			if chased:
				stats["escapes"] += 1
			combo = 0
	for b in bushes:
		if b["shake"] > 0: b["shake"] -= 1


# --- Güvercinler (günün yasası) -----------------------------------------------------------------
func _update_pigeons() -> void:
	var pl := player()
	for pg in pigeons:
		match int(pg["state"]):
			0:   # yerde gagalıyor
				pg["t"] = int(pg["t"]) + 1
				if int(pg["t"]) % 50 == 0:
					pg["dir"] = float(pg["dir"]) + float(rng.range_int(-120, 120)) * 0.01
				if int(pg["t"]) % 50 < 18:
					var np: Vector2 = pg["pos"] + Vector2(cos(pg["dir"]), sin(pg["dir"])) * 0.7
					if ARENA.grow(-30).has_point(np) and np.distance_to(Vector2(360, 700)) > 90.0:
						pg["pos"] = np
				if _pigeon_scared(pg, pl):
					pg["state"] = 1
					pg["t"] = 0
					var away: Vector2 = pg["pos"] - pl["pos"]
					if away.length() < 1.0: away = Vector2.UP
					pg["flee"] = away.normalized().rotated(float(rng.range_int(-50, 50)) * 0.01)
					stats["pigeons"] += 1
					events.append({"t": "pigeon", "pos": pg["pos"]})
					_chaos(PTS_PIGEON, pg["pos"], "law")
					_noise(pg["pos"], 260.0)
			1:   # havalanıp kaçıyor
				pg["t"] = int(pg["t"]) + 1
				pg["pos"] = pg["pos"] + pg["flee"] * 430.0 * DT
				pg["h"] = minf(1.0, float(pg["t"]) / 30.0)
				if int(pg["t"]) > 70:
					pg["state"] = 2
					pg["respawn"] = rng.range_int(330, 520)
			2:   # yok; bir süre sonra başka yere konar
				pg["respawn"] = int(pg["respawn"]) - 1
				if int(pg["respawn"]) <= 0:
					var spot := _pigeon_spot()
					if spot.distance_to(pl["pos"]) > 160.0:
						var fresh := _new_pigeon(spot)
						for k in fresh: pg[k] = fresh[k]
						events.append({"t": "land", "pos": spot})
					else:
						pg["respawn"] = 30


func _pigeon_scared(pg: Dictionary, pl: Dictionary) -> bool:
	var p: Vector2 = pg["pos"]
	var pv: Vector2 = pl["vel"]
	if p.distance_to(pl["pos"]) < 84.0 and pv.length() > 90.0:
		return true
	for b in bodies:
		if b["alive"] and int(b["kind"]) != PLAYER and (b["vel"] as Vector2).length() > 170.0 and p.distance_to(b["pos"]) < 56.0:
			return true
	for nz in _noises:
		if p.distance_to(nz[0]) < minf(110.0, float(nz[1]) * 0.4):
			return true
	return false


# --- Bekçiler ---------------------------------------------------------------------------------
func _sees(g: Dictionary, target: Vector2) -> bool:
	if hidden_in >= 0:
		return false
	var rng_v := 360.0 if g["kind"] == "gozcu" else 300.0
	var half := 0.55 if g["kind"] == "gozcu" else 0.62
	var gp: Vector2 = g["pos"]
	var d := target - gp
	if d.length() > rng_v:
		return false
	if absf(angle_difference(float(g["facing"]), d.angle())) > half:
		return false
	# Çeşme görüşü keser
	for c in circles:
		var cp: Vector2 = c[0]
		var t := clampf((cp - gp).dot(d) / d.length_squared(), 0.0, 1.0)
		if (gp + d * t).distance_to(cp) < float(c[1]) - 6.0:
			return false
	return true


func _update_guards() -> void:
	var pl := player()
	var pp: Vector2 = pl["pos"]
	for g in guards:
		var st: int = g["state"]
		var gp: Vector2 = g["pos"]
		var sees := _sees(g, pp)
		var dist := gp.distance_to(pp)
		# Şüphe yalnızca sabıka varken birikir
		if st != G.CHASE and st != G.SEARCH:
			if sees and unbanked > 0 and stun == 0:
				var rng_v := 360.0 if g["kind"] == "gozcu" else 300.0
				var before: float = g["sus"]
				g["sus"] = minf(1.0, before + DT * (1.25 + 1.6 * (1.0 - dist / rng_v)))
				if before == 0.0:
					events.append({"t": "suspect", "pos": gp, "g": guards.find(g)})
				if g["sus"] >= 1.0:
					g["state"] = G.CHASE
					g["unseen"] = 0
					stats["chases"] += 1
					events.append({"t": "chase", "pos": gp, "g": guards.find(g)})
					st = G.CHASE
			else:
				var before2: float = g["sus"]
				g["sus"] = maxf(0.0, before2 - DT * 0.55)
				if before2 > 0.7 and g["sus"] <= 0.0:
					events.append({"t": "near", "pos": pp, "label": "Görmedi", "ratio": before2})
		# Gürültü
		if st == G.IDLE or st == G.RETURN or st == G.LOOK or st == G.INVESTIGATE:
			for nz in _noises:
				if gp.distance_to(nz[0]) < float(nz[1]) + (120.0 if g["kind"] == "devriye" else 60.0):
					g["target"] = nz[0]
					g["t"] = 0
					g["state"] = G.INVESTIGATE if g["kind"] == "devriye" else G.LOOK
					st = g["state"]
					events.append({"t": "hear", "pos": gp, "g": guards.find(g)})
					break
		match st:
			G.IDLE:
				g["t"] = int(g["t"]) + 1
				if g["kind"] == "gozcu":
					_face_toward(g, float(g["base"]) + _sweep(int(g["t"])), 2.2)
				else:
					var wps: Array = g["wps"]
					var tgt: Vector2 = wps[int(g["wp"])]
					if _walk(g, tgt, G_PATROL):
						g["wp"] = (int(g["wp"]) + 1) % wps.size()
			G.LOOK:
				g["t"] = int(g["t"]) + 1
				_face_toward(g, (g["target"] - gp).angle(), 5.0)
				if int(g["t"]) > 100:
					g["state"] = G.IDLE
					g["t"] = 0
			G.INVESTIGATE:
				if _walk(g, g["target"], G_INVESTIGATE):
					g["t"] = int(g["t"]) + 1
					g["facing"] = float(g["facing"]) + 2.4 * DT
					if int(g["t"]) > 90:
						g["state"] = G.RETURN
			G.CHASE:
				if unbanked == 0:
					_give_up(g, false)
					continue
				if hidden_in >= 0:
					g["state"] = G.SEARCH
					g["bush"] = hidden_in
					g["t"] = 0
					continue
				if sees or dist < 120.0:
					g["target"] = pp
					g["unseen"] = 0
				else:
					g["unseen"] = int(g["unseen"]) + 1
				_walk(g, g["target"], G_CHASE)
				if dist < CATCH_R + PLAYER_R and stun == 0:
					_caught(g)
				elif int(g["unseen"]) > LOSE_TICKS:
					_give_up(g, true)
			G.SEARCH:
				var bp: Vector2 = bushes[int(g["bush"])]["pos"]
				if unbanked == 0:
					_give_up(g, false)
					continue
				if hidden_in != int(g["bush"]):
					# oyuncu çalıdan çıktı: kovalamaya dön
					g["state"] = G.CHASE
					g["unseen"] = 0
					continue
				if _walk(g, bp + (gp - bp).normalized() * 60.0, G_INVESTIGATE):
					g["t"] = int(g["t"]) + 1
					_face_toward(g, (bp - gp).angle(), 6.0)
					if int(g["t"]) > SEARCH_TICKS:
						_caught(g)
			G.RETURN:
				var home: Vector2 = g["home"]
				if g["kind"] == "devriye":
					home = (g["wps"] as Array)[int(g["wp"])]
				if _walk(g, home, G_RETURN):
					g["state"] = G.IDLE
					g["t"] = 0


func _sweep(t: int) -> float:
	# 7 sn döngü: sola dön (2 sn) · bekle (1,5 sn) · sağa dön (2 sn) · bekle (1,5 sn)
	var c := t % 420
	var amp := 1.15
	if c < 120: return lerpf(-amp, amp, c / 120.0)
	if c < 210: return amp
	if c < 330: return lerpf(amp, -amp, (c - 210) / 120.0)
	return -amp


func _face_toward(g: Dictionary, ang: float, rate: float) -> void:
	var f: float = g["facing"]
	var d := angle_difference(f, ang)
	g["facing"] = f + clampf(d, -rate * DT, rate * DT)


## Hedefe yürür; vardıysa true.
func _walk(g: Dictionary, tgt: Vector2, speed: float) -> bool:
	var gp: Vector2 = g["pos"]
	var d := tgt - gp
	g["speed"] = 0.0
	if d.length() < 6.0:
		return true
	var step_v := d.normalized() * minf(speed * DT, d.length())
	var np := gp + step_v
	# çeşmenin etrafından dolan
	for c in circles:
		var cp: Vector2 = c[0]; var cr: float = c[1] + 20.0
		if np.distance_to(cp) < cr:
			var nn := (np - cp).normalized()
			np = cp + nn * cr + nn.orthogonal() * speed * DT * 0.6
	g["pos"] = np
	g["speed"] = speed
	_face_toward(g, d.angle(), 7.0)
	return false


func _give_up(g: Dictionary, lost_sight: bool) -> void:
	g["state"] = G.RETURN
	g["sus"] = 0.0
	g["t"] = 0
	if lost_sight:
		stats["escapes"] += 1
		events.append({"t": "near", "pos": player()["pos"], "label": "Kaçtın", "ratio": 0.9})
	events.append({"t": "giveup", "pos": g["pos"], "g": guards.find(g)})


func _caught(g: Dictionary) -> void:
	var pl := player()
	lost_caught += unbanked
	events.append({"t": "caught", "pos": pl["pos"], "lost": unbanked, "g": guards.find(g)})
	unbanked = 0
	combo = 0
	stats["caught"] += 1
	stun = STUN_TICKS
	var away: Vector2 = pl["pos"] - g["pos"]
	pl["vel"] = (away.normalized() if away.length() > 1.0 else Vector2.DOWN) * 380.0
	if hidden_in >= 0:
		# saklandığı çalıdan dışarı itilir
		pl["pos"] = g["pos"] + (pl["pos"] - g["pos"]).normalized() * 40.0
	for x in guards:
		x["sus"] = 0.0
		if x["state"] == G.CHASE or x["state"] == G.SEARCH:
			x["state"] = G.RETURN
			x["t"] = 0


# --- Sonuç ------------------------------------------------------------------------------------
func result() -> Dictionary:
	var s := stats.duplicate()
	s["banked"] = banked
	s["unbanked"] = unbanked
	s["lost_caught"] = lost_caught
	s["lost_end"] = lost_end
	s["max_combo"] = max_combo
	return {"score": banked, "stats": s}


func state_hash() -> int:
	var h := DetHash.start()
	var pl := player()
	for v in [tick, banked, unbanked, lost_caught, lost_end, int(pl["pos"].x * 16.0), int(pl["pos"].y * 16.0)]:
		h = DetHash.add(h, int(v))
	for g in guards:
		h = DetHash.add(h, int(g["pos"].x * 16.0))
		h = DetHash.add(h, int(g["state"]))
	for b in bodies:
		h = DetHash.add(h, 1 if b["alive"] else 0)
	return h
