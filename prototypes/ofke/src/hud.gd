extends Control
## ÖFKE arayüzü: az ve büyük. Solda joystick, sağda eylem düğmeleri, üstte HASAR / süre / aranma / can / ÖFKE.

var ana: Node
var _joy_i := -1
var _joy_merkez := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _bitis := false
var _t := 0.0
var _olcek := 1.0
var F := preload("res://assets/fonts/Anton-Regular.ttf")
var FB := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const KIRMIZI := Color(0.85, 0.08, 0.1)
const KAGIT := Color(0.96, 0.93, 0.86)
const SIYAH := Color(0.05, 0.05, 0.05)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _vs() -> Vector2:
	return get_viewport_rect().size / _olcek


func _process(delta: float) -> void:
	_t += delta
	_olcek = clampf(get_viewport_rect().size.x / 540.0, 1.0, 3.0) if get_viewport_rect().size.x < get_viewport_rect().size.y else clampf(get_viewport_rect().size.y / 540.0, 1.0, 3.0)
	queue_redraw()


func dugmeler() -> Dictionary:
	var vs := _vs()
	var d := {}
	d["vur"] = {"c": Vector2(vs.x - 90, vs.y - 110), "r": 72.0, "ad": "VUR", "renk": KIRMIZI}
	d["firlat"] = {"c": Vector2(vs.x - 215, vs.y - 75), "r": 46.0, "ad": "AT" if ana.tutulan else "KALDIR", "renk": KAGIT}
	d["molotof"] = {"c": Vector2(vs.x - 205, vs.y - 190), "r": 44.0, "ad": "MOLOTOF", "renk": Color(1, 0.55, 0.15)}
	d["bomba"] = {"c": Vector2(vs.x - 95, vs.y - 245), "r": 44.0, "ad": "BOMBA", "renk": Color(0.35, 0.35, 0.35)}
	d["saldir"] = {"c": Vector2(vs.x - 60, vs.y - 350), "r": 40.0, "ad": "SALDIR %d" % ana.isyancilar.size(), "renk": Color(0.95, 0.8, 0.2)}
	if ana.ofke >= 1.0:
		d["kiyamet"] = {"c": Vector2(vs.x / 2, vs.y - 300), "r": 62.0, "ad": "KIYAMET", "renk": Color(0.7, 0.05, 0.6)}
	return d


func _input(event: InputEvent) -> void:
	if ana == null:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		var p := e.position / _olcek
		if e.pressed:
			if _bitis:
				get_tree().reload_current_scene()
				return
			var d := dugmeler()
			for k in d:
				if p.distance_to(d[k]["c"]) < float(d[k]["r"]) * 1.2:
					ana.eylem(k)
					return
			if p.x < _vs().x * 0.5 and _joy_i < 0:
				_joy_i = e.index
				_joy_merkez = p
				_joy_pos = p
		elif e.index == _joy_i:
			_joy_i = -1
			ana.joy = Vector2.ZERO
	elif event is InputEventScreenDrag:
		var dd := event as InputEventScreenDrag
		if dd.index == _joy_i:
			_joy_pos = dd.position / _olcek
			var v := (_joy_pos - _joy_merkez) / 70.0
			ana.joy = v.limit_length(1.0)
	elif event is InputEventKey and event.pressed:
		match (event as InputEventKey).keycode:
			KEY_J: ana.eylem("vur")
			KEY_K: ana.eylem("firlat")
			KEY_L: ana.eylem("molotof")
			KEY_B: ana.eylem("bomba")
			KEY_N: ana.eylem("saldir")
			KEY_M: ana.eylem("kiyamet")


func tur_sonu() -> void:
	_bitis = true


func _yazi(f: Font, t: String, p: Vector2, s: int, c: Color, hiza := HORIZONTAL_ALIGNMENT_LEFT, _w := -1.0, kontur := 0) -> void:
	var gen := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var x := p.x
	if hiza == HORIZONTAL_ALIGNMENT_CENTER: x -= gen / 2.0
	elif hiza == HORIZONTAL_ALIGNMENT_RIGHT: x -= gen
	if kontur > 0:
		draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, kontur, SIYAH)
	draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


func _para(n: int) -> String:
	var s := str(n)
	var out := ""
	var k := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		k += 1
		if k % 3 == 0 and i > 0: out = "." + out
	return out


func _draw() -> void:
	if ana == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_olcek, _olcek))
	var vs := _vs()
	# kırmızı kenar: can azaldıkça
	if ana.can < 60.0:
		var a: float = (1.0 - float(ana.can) / 60.0) * 0.5
		draw_rect(Rect2(0, 0, 14, vs.y), Color(0.8, 0, 0, a)); draw_rect(Rect2(vs.x - 14, 0, 14, vs.y), Color(0.8, 0, 0, a))
	# üst şerit
	draw_rect(Rect2(0, 0, vs.x, 76), Color(0, 0, 0, 0.55))
	_yazi(FB, "HASAR", Vector2(12, 22), 16, Color(1, 0.6, 0.5))
	_yazi(F, "₺" + _para(ana.hasar), Vector2(12, 62), 36, KAGIT)
	_yazi(F, "%d:%02d" % [int(ana.kalan) / 60, int(ana.kalan) % 60], Vector2(vs.x - 12, 50), 30, KAGIT, HORIZONTAL_ALIGNMENT_RIGHT, -1)
	for i in 4:
		var c := Vector2(vs.x - 150 + i * 24, 66)
		draw_circle(c, 8, KIRMIZI if i < ana.seviye else Color(1, 1, 1, 0.18))
	# can ve ÖFKE
	draw_rect(Rect2(12, 84, 150, 10), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(12, 84, 150 * ana.can / 100.0, 10), Color(0.2, 0.85, 0.3))
	draw_rect(Rect2(12, 100, vs.x - 24, 16), Color(0, 0, 0, 0.55))
	var ok: float = ana.ofke
	var oc := Color(0.75, 0.05, 0.6) if ok >= 1.0 else Color(0.95, 0.25, 0.1)
	draw_rect(Rect2(12, 100, (vs.x - 24) * ok, 16), oc.lerp(Color.WHITE, 0.3 * absf(sin(_t * 8.0))) if ok >= 1.0 else oc)
	_yazi(FB, "ÖFKE" if ok < 1.0 else "ÖFKE DOLU · KIYAMET!", Vector2(18, 114), 15, KAGIT)
	# olay bandı
	if ana._son_olay_t > 0.0 and not _bitis:
		var al := clampf(ana._son_olay_t / 0.4, 0.0, 1.0)
		_yazi(F, ana.son_olay, Vector2(vs.x / 2, vs.y * 0.3), 34, Color(1, 0.85, 0.3, al), HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
	if ana.gozalti > 0.0 and not _bitis:
		draw_rect(Rect2(0, vs.y * 0.45, vs.x, 70), Color(0, 0, 0, 0.7))
		_yazi(F, "GÖZALTI · %d" % int(ceil(ana.gozalti)), Vector2(vs.x / 2, vs.y * 0.45 + 50), 38, KAGIT, HORIZONTAL_ALIGNMENT_CENTER)
	# joystick
	if _joy_i >= 0:
		draw_circle(_joy_merkez, 70, Color(1, 1, 1, 0.12))
		draw_arc(_joy_merkez, 70, 0, TAU, 40, Color(1, 1, 1, 0.5), 3.0)
		draw_circle(_joy_merkez + ana.joy * 70.0, 32, Color(1, 1, 1, 0.55))
	else:
		var jc := Vector2(110, vs.y - 130)
		draw_arc(jc, 70, 0, TAU, 40, Color(1, 1, 1, 0.3), 3.0)
		draw_circle(jc, 32, Color(1, 1, 1, 0.25))
	# düğmeler
	var d := dugmeler()
	for k in d:
		var b: Dictionary = d[k]
		var c: Vector2 = b["c"]
		var r: float = b["r"]
		if k == "kiyamet":
			r *= 1.0 + 0.08 * sin(_t * 9.0)
			draw_circle(c, r + 10, Color(1, 0.2, 0.8, 0.3))
		var bekle: float = ana._cd.get(k, 0.0)
		draw_circle(c + Vector2(3, 4), r, Color(0, 0, 0, 0.45))
		draw_circle(c, r, (b["renk"] as Color).darkened(0.4) if bekle > 0.0 else b["renk"])
		draw_arc(c, r, 0, TAU, 40, SIYAH, 3.0)
		var yc := SIYAH if (b["renk"] as Color).get_luminance() > 0.5 else KAGIT
		var fs := int(clampf(r * 0.42, 14, 30))
		_yazi(F, String(b["ad"]), c + Vector2(0, fs * 0.36), fs, yc, HORIZONTAL_ALIGNMENT_CENTER, -1)
	_yazi(FB, "FPS %d" % Engine.get_frames_per_second(), Vector2(8, vs.y - 8), 14, Color(1, 1, 1, 0.5))
	if _bitis:
		_tur_sonu_ciz(vs)


func _tur_sonu_ciz(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.1, 0.0, 0.0, 0.82))
	var y := vs.y * 0.2
	_yazi(F, "ÖFKE BOŞALDI", Vector2(vs.x / 2, y), 44, Color(1, 0.4, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
	_yazi(F, "%%%d" % ana.ofke_bosaldi(), Vector2(vs.x / 2, y + 110), 110, KAGIT, HORIZONTAL_ALIGNMENT_CENTER)
	var st: Dictionary = ana.istatistik
	var satirlar := [
		"HASAR  ₺" + _para(ana.hasar),
		"YIKILAN BİNA  %d" % st["yikilan_bina"],
		"PATLAYAN ARABA  %d" % st["patlayan_arac"],
		"İSYANA KATILAN  %d" % st["isyanci"],
		"KIYAMET  %d" % st["kiyamet"],
		"EN YÜKSEK ARANMA  %d/4" % ana.seviye,
	]
	for i in satirlar.size():
		_yazi(FB, satirlar[i], Vector2(vs.x / 2, y + 190 + i * 40), 30, KAGIT, HORIZONTAL_ALIGNMENT_CENTER)
	_yazi(F, "DOKUN · TEKRAR", Vector2(vs.x / 2, vs.y * 0.85), 36, Color(1, 0.85, 0.3, 0.6 + 0.4 * sin(_t * 4.0)), HORIZONTAL_ALIGNMENT_CENTER)
