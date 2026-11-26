class_name KuralModule
extends RoundModule
## "Kural Dışı" his prototipi: tur yuvası + görünüm + oyun hissi.
## Mantık KuralSim'dedir (headless test edilebilir). Bu sınıf yalnızca olayları
## görsel ve işitsel geri bildirime çevirir: sarsıntı, parçacık, enkaz, ses, yüzen puan.
## Ağır çekim YOK (Sprint 2 testi). Kıl payı: kalp atışı + kızaran ekran kenarı.

const TILES := preload("res://assets/kenney/gfx/tiles.png")
const CHARS := preload("res://assets/kenney/gfx/characters.png")
const PUFF := preload("res://assets/kenney/gfx/puff.png")
const STAR := preload("res://assets/kenney/gfx/star.png")
const T := 64

# Atlas bölgeleri (tilesheet_complete.png, 64 px ızgara)
const R_GRASS := Rect2(0, 0, 64, 64)
const R_PAVE := Rect2(6 * T, 0, 64, 64)
const R_CRATE := Rect2(20 * T, 4 * T, 64, 64)
const R_BARREL := Rect2(20 * T, 11 * T, 64, 64)
const R_ORANGE := Rect2(18 * T, 11 * T, 64, 64)
const R_POT := Rect2(25 * T, 4 * T, 64, 64)
const R_BUSH := Rect2(18 * T, 6 * T, 128, 128)
const R_BUSH_S := Rect2(20 * T, 6 * T, 64, 64)
const R_WOOD := Rect2(22 * T, 9 * T, 64, 64)
const R_PLANK := Rect2(21 * T, 9 * T, 64, 64)
const R_GLASS := Rect2(20 * T, 10 * T, 64, 64)
const R_BRICK := Rect2(19 * T, 10 * T, 64, 64)
const R_LEAF := Rect2(20 * T, 7 * T, 64, 64)
const R_SPLAT := Rect2(22 * T, 11 * T, 64, 64)
const R_TABLE := Rect2(1280, 1024, 192, 64)
const R_SOFA := Rect2(896, 1024, 192, 64)
const C_PLAYER := Rect2(369, 264, 33, 43)
const C_GUARD := [Rect2(300, 440, 36, 43), Rect2(296, 396, 36, 43)]

const SFX := ["crate1", "crate2", "wood_heavy", "glass1", "glass2", "metal1", "metal2", "heart", "soft",
	"fruit1", "fruit2", "caught", "bush", "woosh", "bank", "alert", "chase", "coin", "tick", "flap", "start", "end"]

const COL_TEXT := Color(1, 0.97, 0.9)
const COL_LAW := Color(0.98, 0.42, 0.18)
const COL_BANK := Color(0.45, 0.9, 0.5)
const COL_DANGER := Color(0.95, 0.2, 0.18)

var sim := KuralSim.new()
var runner_ref: RoundRunner
var _audio: Array = []
var _streams := {}
var _parts: Array = []      # {kind, region/tex, pos, z, vz, vel, rot, spin, life, max, scale, color}
var _texts: Array = []      # {text, pos, life, max, color, size}
var _splats: Array = []     # kalıcı lekeler [pos, rot, scale, color]
var _trauma := 0.0
var _time := 0.0
var _heart_t := 0.0
var _last_sec := -1
var _squash := 0.0
var _bank_flash := 0.0
var _caught_flash := 0.0
var _shown_banked := 0.0
var _guard_marks := {}      # g → {"t": "?"|"!", "life": float}
var _hud: KuralHud
var _font: Font


func module_id() -> String:
	return "kural"


func attach_runner(r: RoundRunner) -> void:
	runner_ref = r


func _on_start() -> void:
	sim.setup(seed_value, int(rules.get(RULE_DURATION_SECONDS, 60)))
	_parts.clear(); _texts.clear(); _splats.clear()
	_trauma = 0.0; _time = 0.0; _last_sec = -1; _shown_banked = 0.0
	if is_inside_tree():
		_play("start", -4.0, 0.0)


func _ready() -> void:
	_font = ThemeDB.fallback_font
	for n in SFX:
		_streams[n] = load("res://assets/kenney/sfx/%s.ogg" % n)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_audio.append(p)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_hud = KuralHud.new()
	_hud.mod = self
	layer.add_child(_hud)
	_play("start", -4.0, 0.0)


func _on_step(tick: int, actions: int) -> void:
	sim.step(actions)
	var evts := sim.events.duplicate()
	sim.events.clear()
	for e in evts:
		if e["t"] == "near" or (e["t"] == "bank" and e["escape"]):
			near_miss.emit({"tick": tick, "pos": Vector2(e["pos"].x / KuralSim.W, e["pos"].y / KuralSim.H),
				"ratio": float(e.get("ratio", 0.95)), "severity": 0.8, "label": String(e.get("label", "Kıl payı"))})
		if is_inside_tree():
			_juice(e)
	if sim.done:
		finish()


func _on_finish() -> void:
	if is_inside_tree():
		_play("end", -3.0, 0.0)


func produce_score() -> Dictionary:
	var r := sim.result()
	var s: Dictionary = r["stats"]
	var lines := PackedStringArray()
	lines.append("Kasaya giren %s" % _fmt(int(s["banked"])))
	if int(s["lost_caught"]) > 0:
		lines.append("Yakalanınca giden %s" % _fmt(int(s["lost_caught"])))
	if int(s["lost_end"]) > 0:
		lines.append("Kaçamadan biten %s" % _fmt(int(s["lost_end"])))
	lines.append("Güvercin %d · En uzun kombo %d" % [s["pigeons"], int(s["max_combo"]) + 1])
	s["summary"] = "\n".join(lines)
	return r


func state_hash() -> int:
	return sim.state_hash()


static func _fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


# --- Ses -------------------------------------------------------------------------------------
func _play(name: String, db: float = 0.0, pitch_var: float = 0.08) -> void:
	if not _streams.has(name):
		return
	for p in _audio:
		var ap: AudioStreamPlayer = p
		if not ap.playing:
			ap.stream = _streams[name]
			ap.volume_db = db
			ap.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			ap.play()
			return


# --- Olay → his ------------------------------------------------------------------------------
func _juice(e: Dictionary) -> void:
	var p: Vector2 = e.get("pos", Vector2.ZERO)
	match String(e["t"]):
		"launch":
			_play("woosh", -6.0 + 6.0 * float(e["power"]), 0.15)
			_squash = 1.0
			for i in 5:
				_puff(p, Color(1, 1, 1, 0.55), 0.35, randf_range(0.25, 0.45))
		"hit":
			var spd: float = e["speed"]
			var k := clampf(spd / 700.0, 0.1, 1.0)
			match String(e["mat"]):
				"wood": _play(["crate1", "crate2"].pick_random(), -8.0 + 8.0 * k)
				"metal": _play(["metal1", "metal2"].pick_random(), -8.0 + 8.0 * k)
				"glass": _play("glass1", -8.0 + 6.0 * k)
				"fruit": _play(["fruit1", "fruit2"].pick_random(), -6.0 + 4.0 * k, 0.2)
				_: _play("soft", -8.0 + 8.0 * k)
			_add_trauma(0.12 * k)
			_puff(p, Color(1, 1, 1, 0.4), 0.3, 0.3)
		"break":
			var kind: int = e["kind"]
			var v: Vector2 = e.get("vel", Vector2.ZERO)
			if kind == KuralSim.CRATE:
				_play("wood_heavy", 0.0); _play("crate2", -2.0)
				for i in 7:
					_debris(p, [R_WOOD, R_PLANK, R_WOOD].pick_random(), v, 0.55)
				_add_trauma(0.45)
			else:
				_play("glass2", 0.0)
				for i in 5:
					_debris(p, [R_BRICK, R_GLASS, R_LEAF].pick_random(), v, 0.45)
				_splats.append([p, randf() * TAU, 0.7, Color(0.45, 0.3, 0.2, 0.55)])
				_add_trauma(0.3)
			for i in 6:
				_puff(p, Color(0.95, 0.9, 0.8, 0.7), 0.6, randf_range(0.4, 0.7))
		"spill":
			_play("crate1", 0.0); _play("fruit1", 0.0)
			_add_trauma(0.35)
		"chaos":
			var pts: int = e["pts"]
			var law: bool = e["why"] == "law"
			var c := COL_LAW if law else COL_TEXT
			var txt := "+%d" % pts
			if law:
				txt = "+%d YASAK" % pts
			_text(txt, p + Vector2(0, -30), c, 34 if law else 28 + mini(int(e["combo"]) * 3, 14))
		"pigeon":
			_play("flap", -2.0, 0.25)
			for i in 6:
				_feather(p)
		"land":
			pass
		"bush":
			_play("bush", 0.0, 0.2)
			for i in 6:
				_debris(p, R_LEAF, Vector2.ZERO, 0.3)
		"bank":
			_play("bank", 0.0, 0.0); _play("coin", -4.0, 0.0)
			_bank_flash = 1.0
			_text("+%s kasada" % _fmt(int(e["pts"])), p + Vector2(0, -70), COL_BANK, 40)
			for i in 14:
				_spark(p, COL_BANK)
			if e["escape"]:
				_text("Kıl payı", p + Vector2(0, -115), COL_TEXT, 34)
		"suspect":
			_guard_marks[int(e["g"])] = {"m": "?", "life": 1.2}
			_play("alert", -6.0, 0.0)
		"hear":
			_guard_marks[int(e["g"])] = {"m": "?", "life": 1.0}
		"chase":
			_play("chase", 0.0, 0.0)
			_add_trauma(0.25)
		"giveup":
			_guard_marks.erase(int(e["g"]))
		"near":
			_text(String(e["label"]), p + Vector2(0, -60), COL_TEXT, 32)
		"caught":
			_guard_marks.erase(int(e["g"]))
			_play("caught", 2.0, 0.0)
			_add_trauma(0.8)
			_caught_flash = 1.0
			if int(e["lost"]) > 0:
				_text("-%s" % _fmt(int(e["lost"])), p + Vector2(0, -50), COL_DANGER, 46)
			_text("Yakalandın", p + Vector2(0, -100), COL_TEXT, 36)
			for i in 10:
				_spark(p, Color(1, 0.9, 0.3))
		"end":
			if int(e["lost"]) > 0:
				_text("-%s" % _fmt(int(e["lost"])), sim.player()["pos"] + Vector2(0, -50), COL_DANGER, 46)


func _add_trauma(a: float) -> void:
	_trauma = minf(1.0, _trauma + a)


func _puff(p: Vector2, c: Color, sc: float, life: float) -> void:
	var a := randf() * TAU
	_parts.append({"tex": PUFF, "pos": p + Vector2(cos(a), sin(a)) * 8.0, "z": 0.0, "vz": 0.0,
		"vel": Vector2(cos(a), sin(a)) * randf_range(30, 120), "rot": randf() * TAU, "spin": randf_range(-2, 2),
		"life": life, "max": life, "scale": sc * 0.45 * randf_range(0.6, 1.1), "color": c, "grow": 1.2})


func _debris(p: Vector2, region: Rect2, v: Vector2, sc: float) -> void:
	var a := randf() * TAU
	var life := randf_range(0.9, 1.5)
	_parts.append({"region": region, "pos": p, "z": 0.0, "vz": randf_range(260, 520),
		"vel": Vector2(cos(a), sin(a)) * randf_range(80, 260) + v * 0.3, "rot": randf() * TAU,
		"spin": randf_range(-14, 14), "life": life, "max": life, "scale": sc * randf_range(0.7, 1.1),
		"color": Color.WHITE, "grow": 0.0})


func _feather(p: Vector2) -> void:
	var a := randf() * TAU
	var life := randf_range(0.6, 1.0)
	_parts.append({"tex": PUFF, "pos": p, "z": 6.0, "vz": randf_range(60, 160),
		"vel": Vector2(cos(a), sin(a)) * randf_range(40, 140), "rot": randf() * TAU, "spin": randf_range(-6, 6),
		"life": life, "max": life, "scale": 0.09, "color": Color(0.85, 0.86, 0.9), "grow": 0.0, "float": true})


func _spark(p: Vector2, c: Color) -> void:
	var a := randf() * TAU
	var life := randf_range(0.4, 0.8)
	_parts.append({"tex": STAR, "pos": p, "z": 0.0, "vz": 0.0,
		"vel": Vector2(cos(a), sin(a)) * randf_range(160, 380), "rot": randf() * TAU, "spin": randf_range(-6, 6),
		"life": life, "max": life, "scale": randf_range(0.08, 0.16), "color": c, "grow": 0.0})


func _text(s: String, p: Vector2, c: Color, size: int) -> void:
	# Üst üste binmeyi azalt: yakındaki yazı sayısı kadar yukarı kaydır, hafif yatay sapma
	var near := 0
	for t in _texts:
		if (t["pos"] as Vector2).distance_to(p) < 60.0:
			near += 1
	p += Vector2(randf_range(-26, 26), -near * 34.0)
	_texts.append({"text": s, "pos": p, "life": 1.0, "max": 1.0, "color": c, "size": size})


# --- Kare döngüsü ----------------------------------------------------------------------------
func _process(delta: float) -> void:
	_time += delta
	# Sarsıntı (travma²)
	_trauma = maxf(0.0, _trauma - delta * 1.7)
	var s := _trauma * _trauma
	position = Vector2(sin(_time * 53.0) * 18.0 * s, cos(_time * 47.0) * 18.0 * s)
	rotation = sin(_time * 37.0) * 0.02 * s
	_squash = maxf(0.0, _squash - delta * 4.0)
	_bank_flash = maxf(0.0, _bank_flash - delta * 2.0)
	_caught_flash = maxf(0.0, _caught_flash - delta * 1.6)
	_shown_banked = lerpf(_shown_banked, float(sim.banked), minf(1.0, delta * 8.0))
	for i in range(_parts.size() - 1, -1, -1):
		var p: Dictionary = _parts[i]
		p["life"] = float(p["life"]) - delta
		if p["life"] <= 0.0:
			_parts.remove_at(i)
			continue
		p["pos"] = p["pos"] + p["vel"] * delta
		p["vel"] = p["vel"] * exp(-2.5 * delta)
		p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
		if p.get("float", false):
			p["vz"] = float(p["vz"]) - 120.0 * delta
		else:
			p["vz"] = float(p["vz"]) - 1500.0 * delta
		p["z"] = float(p["z"]) + float(p["vz"]) * delta
		if p["z"] < 0.0:
			p["z"] = 0.0
			p["vz"] = -float(p["vz"]) * 0.35
			p["spin"] = float(p["spin"]) * 0.5
		p["scale"] = float(p["scale"]) * (1.0 + float(p["grow"]) * delta)
	for i in range(_texts.size() - 1, -1, -1):
		var t: Dictionary = _texts[i]
		t["life"] = float(t["life"]) - delta
		t["pos"] = t["pos"] + Vector2(0, -50.0 * delta)
		if t["life"] <= 0.0:
			_texts.remove_at(i)
	for k in _guard_marks.keys():
		_guard_marks[k]["life"] = float(_guard_marks[k]["life"]) - delta
		if _guard_marks[k]["life"] <= 0.0:
			_guard_marks.erase(k)
	# Kalp atışı: tehlike arttıkça hızlanır
	var heat := sim.heat()
	if heat > 0.2 and not sim.done:
		_heart_t -= delta
		if _heart_t <= 0.0:
			_heart_t = lerpf(0.85, 0.36, heat)
			_play("heart", -10.0 + 10.0 * heat, 0.0)
			if _hud: _hud.pulse = 1.0
	# Son 10 saniye tik sesi
	var sec := int(ceil(sim.time_left_ticks() / 60.0))
	if sec != _last_sec and sec <= 10 and sec > 0 and not sim.done:
		_play("tick", -2.0, 0.0)
	_last_sec = sec
	queue_redraw()
	if _hud: _hud.queue_redraw()


# --- Çizim -----------------------------------------------------------------------------------
func _draw() -> void:
	var A := KuralSim.ARENA
	# Zemin: çim + taş döşeme
	for y in range(-1, 21):
		for x in range(-1, 12):
			draw_texture_rect_region(TILES, Rect2(x * T, y * T, T, T), R_GRASS)
	for y in range(int(A.position.y / T), int(ceil(A.end.y / T))):
		for x in range(int(A.position.x / T), int(ceil(A.end.x / T))):
			var r := Rect2(x * T, y * T, T, T).intersection(A)
			if r.size.x > 0 and r.size.y > 0:
				draw_texture_rect_region(TILES, r, Rect2(R_PAVE.position + (r.position - Vector2(x * T, y * T)), r.size))
	draw_rect(A, Color(0.2, 0.25, 0.3, 0.6), false, 4.0)
	for sp in _splats:
		_draw_region(R_SPLAT, sp[0], sp[1], sp[2], sp[3])
	# Çeşme
	var fc: Vector2 = sim.circles[0][0]; var fr: float = sim.circles[0][1]
	draw_circle(fc + Vector2(0, 6), fr + 4, Color(0, 0, 0, 0.15))
	draw_circle(fc, fr, Color(0.36, 0.41, 0.47))
	draw_circle(fc, fr - 8, Color(0.62, 0.69, 0.74))
	draw_circle(fc, fr - 16, Color(0.2, 0.55, 0.85))
	for i in 3:
		var ph := fmod(_time * 0.6 + i / 3.0, 1.0)
		draw_arc(fc, 14 + ph * (fr - 32), 0, TAU, 32, Color(1, 1, 1, 0.35 * (1.0 - ph)), 2.0)
	draw_circle(fc, 14, Color(0.62, 0.69, 0.74))
	draw_circle(fc, 7, Color(0.85, 0.93, 1.0))
	# Tezgâh ve bank
	for rc in sim.rects:
		var rr: Rect2 = rc["rect"]
		draw_rect(Rect2(rr.position + Vector2(4, 6), rr.size), Color(0, 0, 0, 0.18))
		draw_texture_rect_region(TILES, rr.grow(4), R_TABLE if rc["kind"] == "stall" else R_SOFA)
	# Saklanma çalılarının altı (gölge)
	for b in sim.bushes:
		draw_circle(b["pos"] + Vector2(0, 8), float(b["r"]), Color(0, 0, 0, 0.18))
	# Gövdeler
	for b in sim.bodies:
		if not b["alive"] or int(b["kind"]) == KuralSim.PLAYER:
			continue
		var reg := R_CRATE
		match int(b["kind"]):
			KuralSim.BARREL: reg = R_BARREL
			KuralSim.POT: reg = R_POT
			KuralSim.FRUIT: reg = R_ORANGE
		var sc := float(b["r"]) * 2.3 / 64.0
		draw_circle(b["pos"] + Vector2(3, 5), float(b["r"]) * 0.95, Color(0, 0, 0, 0.16))
		_draw_region(reg, b["pos"], float(b["rot"]), sc, Color.WHITE)
	# Güvercinler
	for pg in sim.pigeons:
		if int(pg["state"]) == 2:
			continue
		_draw_pigeon(pg)
	# Bekçiler: görüş konisi + gövde
	for gi in sim.guards.size():
		_draw_guard(sim.guards[gi], gi)
	# Oyuncu
	var pl := sim.player()
	var pp: Vector2 = pl["pos"]
	var pv: Vector2 = pl["vel"]
	var hidden := sim.hidden_in >= 0
	draw_circle(pp + Vector2(3, 6), 16, Color(0, 0, 0, 0.2))
	var stretch := clampf(pv.length() / 900.0, 0.0, 0.35) + _squash * 0.25
	var ang: float = pv.angle() if pv.length() > 20.0 else float(pl["rot"])
	var alpha := 0.45 if hidden else 1.0
	if sim.stun > 0:
		alpha = 0.5 + 0.5 * sin(_time * 30.0)
	draw_set_transform(pp, ang, Vector2(1.0 + stretch, 1.0 - stretch * 0.6) * 1.25)
	draw_texture_rect_region(CHARS, Rect2(-C_PLAYER.size / 2, C_PLAYER.size), C_PLAYER, Color(1, 1, 1, alpha))
	draw_set_transform_matrix(Transform2D())
	# Taşınan sabıka çantası
	if sim.unbanked > 0:
		var bag := pp + Vector2(0, -38)
		var w := 18.0 + minf(sim.unbanked / 40.0, 26.0)
		draw_circle(bag, w * 0.55, Color(0.98, 0.78, 0.25))
		draw_arc(bag, w * 0.55, 0, TAU, 24, Color(0.4, 0.25, 0.05), 3.0)
		_label(_fmt(sim.unbanked), bag + Vector2(0, -w * 0.55 - 6), COL_TEXT, 26)
	# Çalılar (oyuncunun üstünde: saklanma hissi)
	for i in sim.bushes.size():
		var b: Dictionary = sim.bushes[i]
		var wig := sin(_time * 40.0) * 0.06 * float(b["shake"]) / 30.0
		var ready: bool = b["cool"] == 0
		var col := Color.WHITE if ready else Color(0.75, 0.75, 0.75, 0.9)
		var bs := float(b["r"]) * 2.2 / 128.0 * (1.0 + wig)
		_draw_region(R_BUSH, b["pos"], wig, bs, Color(col.r, col.g, col.b, 0.72 if (hidden and sim.hidden_in == i) else 1.0))
		if ready and sim.unbanked > 0:
			var k := 0.5 + 0.5 * sin(_time * 6.0)
			draw_arc(b["pos"], float(b["r"]) + 8 + k * 6, 0, TAU, 40, Color(COL_BANK.r, COL_BANK.g, COL_BANK.b, 0.5 + 0.4 * k), 4.0)
		elif not ready:
			var frac := 1.0 - float(b["cool"]) / KuralSim.BUSH_COOLDOWN
			draw_arc(b["pos"], float(b["r"]) + 8, -PI / 2, -PI / 2 + TAU * frac, 40, Color(1, 1, 1, 0.35), 4.0)
	# Nişan oku
	if runner_ref and sim.stun == 0 and not sim.done:
		var aim := runner_ref.aim()
		if aim.get("valid", false):
			var a: float = aim["angle"]; var pw: float = aim["power"]
			var dir := Vector2(cos(a), sin(a))
			var len := 50.0 + 170.0 * pw
			var col2 := Color(1, 1, 1, 0.85).lerp(COL_LAW, pw)
			for i in 7:
				var t := (i + 1) / 7.0
				draw_circle(pp + dir * len * t, 4.0 + 3.0 * t, Color(col2.r, col2.g, col2.b, 0.35 + 0.5 * t))
			var tip := pp + dir * (len + 18)
			draw_colored_polygon(PackedVector2Array([tip, tip - dir * 22 + dir.orthogonal() * 13, tip - dir * 22 - dir.orthogonal() * 13]), col2)
	# Parçacıklar
	for p in _parts:
		var k2: float = clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
		var c: Color = p["color"]
		c.a *= minf(1.0, k2 * 2.0)
		var pos: Vector2 = p["pos"] - Vector2(0, float(p["z"]))
		if p.has("region"):
			if float(p["z"]) > 1.0:
				draw_circle(p["pos"], 6, Color(0, 0, 0, 0.12 * k2))
			_draw_region(p["region"], pos, float(p["rot"]), float(p["scale"]), c)
		else:
			var tex: Texture2D = p["tex"]
			var sz := tex.get_size() * float(p["scale"])
			draw_set_transform(pos, float(p["rot"]), Vector2.ONE)
			draw_texture_rect(tex, Rect2(-sz / 2, sz), false, c)
			draw_set_transform_matrix(Transform2D())
	for t in _texts:
		var k3: float = clampf(float(t["life"]) / float(t["max"]), 0.0, 1.0)
		var pop := 1.0 + 0.4 * maxf(0.0, (k3 - 0.8) / 0.2)
		var c3: Color = t["color"]
		c3.a = minf(1.0, k3 * 2.5)
		_label(String(t["text"]), t["pos"], c3, int(float(t["size"]) * pop))


func _draw_region(reg: Rect2, at: Vector2, rot: float, sc: float, c: Color) -> void:
	draw_set_transform(at, rot, Vector2(sc, sc))
	draw_texture_rect_region(TILES, Rect2(-reg.size / 2, reg.size), reg, c)
	draw_set_transform_matrix(Transform2D())


func _label(s: String, at: Vector2, c: Color, size: int) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w / 2, -size * 0.35)
	draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0.08, 0.06, 0.1, c.a))
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _draw_pigeon(pg: Dictionary) -> void:
	var p: Vector2 = pg["pos"]
	var h: float = pg["h"]
	var flying := int(pg["state"]) == 1
	var dir: float = (pg["flee"] as Vector2).angle() if flying else float(pg["dir"])
	var sc := 1.4 + h * 0.8
	draw_circle(p + Vector2(4, 6 + h * 30), 8, Color(0, 0, 0, 0.18 * (1.0 - h * 0.6)))
	var body := p - Vector2(0, h * 36)
	draw_set_transform(body, dir, Vector2(sc, sc))
	if flying:
		var flap := sin(_time * 45.0) * 0.8
		for s in [-1, 1]:
			draw_set_transform(body, dir, Vector2(sc, sc))
			var wing := PackedVector2Array([Vector2(4, 0), Vector2(-6, s * (16 + 6 * flap)), Vector2(-12, s * (10 + 4 * flap))])
			draw_colored_polygon(wing, Color(0.55, 0.58, 0.66))
	var peck := 0.0 if flying else maxf(0.0, sin(float(pg["t"]) * 0.4)) * 3.0
	draw_set_transform(body, dir, Vector2(sc, sc * 0.8))
	draw_circle(Vector2(-2, 0), 10, Color(0.25, 0.27, 0.32))
	draw_circle(Vector2(-2, 0), 8.5, Color(0.62, 0.65, 0.72))
	draw_circle(Vector2(8 + peck, 0), 6, Color(0.25, 0.27, 0.32))
	draw_circle(Vector2(8 + peck, 0), 5, Color(0.42, 0.5, 0.55))
	draw_colored_polygon(PackedVector2Array([Vector2(12 + peck, -2), Vector2(17 + peck, 0), Vector2(12 + peck, 2)]), Color(0.95, 0.6, 0.2))
	draw_set_transform_matrix(Transform2D())


func _draw_guard(g: Dictionary, gi: int) -> void:
	var gp: Vector2 = g["pos"]
	var f: float = g["facing"]
	var st: int = g["state"]
	var chase := st == KuralSim.G.CHASE or st == KuralSim.G.SEARCH
	var sus: float = 1.0 if chase else float(g["sus"])
	var rng_v := 360.0 if g["kind"] == "gozcu" else 300.0
	var half := 0.55 if g["kind"] == "gozcu" else 0.62
	var pts := PackedVector2Array([gp])
	for i in 17:
		var a := f - half + 2.0 * half * i / 16.0
		pts.append(gp + Vector2(cos(a), sin(a)) * rng_v)
	var base := Color(1.0, 0.92, 0.45).lerp(COL_DANGER, sus)
	draw_colored_polygon(pts, Color(base.r, base.g, base.b, 0.13 + 0.17 * sus))
	draw_polyline(pts + PackedVector2Array([gp]), Color(base.r, base.g, base.b, 0.35 + 0.3 * sus), 2.0)
	draw_circle(gp + Vector2(3, 6), 17, Color(0, 0, 0, 0.2))
	var bob := sin(_time * 14.0) * 0.06 if float(g["speed"]) > 0.0 else 0.0
	draw_set_transform(gp, f + bob, Vector2(1.3, 1.3))
	var reg: Rect2 = C_GUARD[gi % 2]
	draw_texture_rect_region(CHARS, Rect2(-reg.size / 2, reg.size), reg)
	draw_set_transform_matrix(Transform2D())
	# Şüphe göstergesi
	if sus > 0.0 and not chase:
		draw_arc(gp + Vector2(0, -44), 15, -PI / 2, -PI / 2 + TAU * sus, 24, Color(1.0, 0.85, 0.3), 5.0)
		_label("?", gp + Vector2(0, -44), Color(1.0, 0.85, 0.3), 28)
	elif chase:
		var k := 1.0 + 0.15 * sin(_time * 20.0)
		_label("!", gp + Vector2(0, -46), COL_DANGER, int(40 * k))
	elif _guard_marks.has(gi):
		_label(String(_guard_marks[gi]["m"]), gp + Vector2(0, -44), Color(1, 1, 1, 0.8), 28)
