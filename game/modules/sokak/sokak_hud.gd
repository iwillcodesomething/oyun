class_name SokakHud
extends Control
## Kural Dışı 3D göstergesi ve dokunmatik kontroller.
## Sol: yüzen joystick (başparmağın değdiği yerde açılır). Sağ: TUT/AT, ZIPLA, DANS.
## Üst: izlenme, canlı video, aranma yıldızları, süre, günün gündemi.

const FONT := preload("res://assets/fonts/LuckiestGuy-Regular.ttf")
const JOY_R := 120.0
const C_TEXT := Color(1, 0.98, 0.92)
const C_LIVE := Color(1, 0.25, 0.25)
const C_GOLD := Color(1, 0.82, 0.2)
const C_INK := Color(0.07, 0.06, 0.1)

var mod: SokakModule
var joy := Vector2.ZERO
var _joy_idx := -1
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _btn_down := {}        # ad → parmak indeksi
var _toasts: Array = []    # {text, color, life}
var _pops: Array = []      # {pos3d, text, color, life}
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _buttons() -> Dictionary:
	var vs := get_viewport_rect().size
	return {
		# Sağ başparmağın doğal yayı: ana düğme köşede, diğerleri onun çevresinde
		"grab": {"c": Vector2(vs.x - 125, vs.y - 150), "r": 92.0, "label": "TUT / AT"},
		"jump": {"c": Vector2(vs.x - 300, vs.y - 100), "r": 66.0, "label": "ZIPLA"},
		"dance": {"c": Vector2(vs.x - 100, vs.y - 330), "r": 58.0, "label": "DANS"},
	}


func _input(event: InputEvent) -> void:
	if mod == null or mod.is_finished() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			for k in _buttons():
				var b: Dictionary = _buttons()[k]
				if e.position.distance_to(b["c"]) < float(b["r"]) * 1.25:
					_btn_down[k] = e.index
					_press(k)
					get_viewport().set_input_as_handled()
					return
			if e.position.x < get_viewport_rect().size.x * 0.6 and e.position.y > 260 and _joy_idx < 0:
				_joy_idx = e.index
				_joy_origin = e.position
				_joy_pos = e.position
				joy = Vector2.ZERO
				get_viewport().set_input_as_handled()
		else:
			if e.index == _joy_idx:
				_joy_idx = -1
				joy = Vector2.ZERO
			for k in _btn_down.keys():
				if _btn_down[k] == e.index:
					_btn_down.erase(k)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_idx:
			_joy_pos = d.position
			var v := (_joy_pos - _joy_origin) / JOY_R
			joy = v.limit_length(1.0)
			if v.length() > 1.4:   # parmak çok uzaklaşınca joystick merkezi peşinden gelir
				_joy_origin = _joy_pos - v.normalized() * JOY_R * 1.4
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_E: _press("grab")
			KEY_SPACE: _press("jump")
			KEY_Q: _press("dance")


func _press(k: String) -> void:
	if mod == null or mod.player == null:
		return
	match k:
		"grab": mod.player.grab_or_throw(mod.props)
		"jump": mod.player.try_jump()
		"dance": mod.player.toggle_dance()


func toast(text: String, color: Color) -> void:
	_toasts.push_front({"text": text, "color": color, "life": 2.2})
	if _toasts.size() > 3:
		_toasts.resize(3)


func pop_number(pos: Vector3, v: int, law: bool) -> void:
	_pops.append({"pos": pos + Vector3(randf_range(-0.6, 0.6), 2.2, 0), "text": "+" + SokakModule.fmt_views(v) + (" YASAK" if law else ""),
		"color": Color(1, 0.55, 0.85) if law else C_TEXT, "life": 1.1, "size": 34 + mini(v / 1500, 26)})


func _process(delta: float) -> void:
	_t += delta
	for i in range(_toasts.size() - 1, -1, -1):
		_toasts[i]["life"] -= delta
		if _toasts[i]["life"] <= 0.0: _toasts.remove_at(i)
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i]["life"] -= delta
		_pops[i]["pos"] += Vector3(0, 2.2 * delta, 0)
		if _pops[i]["life"] <= 0.0: _pops.remove_at(i)
	queue_redraw()


func _txt(s: String, at: Vector2, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 10) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= w / 2
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= w
	draw_string_outline(FONT, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(C_INK, c.a))
	draw_string(FONT, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, C_INK, 4.0)


func _draw() -> void:
	if mod == null:
		return
	var vs := get_viewport_rect().size
	# Kovalanırken kızaran kenar
	if mod.stars > 0:
		var a := 0.12 + 0.1 * sin(_t * 8.0) + mod.stars * 0.05
		for i in 8:
			var w := 8.0 + i * 10.0
			var c := Color(0.9, 0.05, 0.05, a * (1.0 - i / 8.0) * 0.5)
			draw_rect(Rect2(0, 0, w, vs.y), c); draw_rect(Rect2(vs.x - w, 0, w, vs.y), c)
	# Üst okunurluk şeridi (yukarıdan aşağı koyulaşan)
	for i in 12:
		draw_rect(Rect2(0, i * 26, vs.x, 26), Color(C_INK, 0.5 * (1.0 - i / 12.0)))
	# İzlenme (sol üst)
	_txt("İZLENME", Vector2(28, 64), 30, Color(C_TEXT, 0.7))
	_txt(SokakModule.fmt_views(mod.views), Vector2(28, 132), 70, C_TEXT)
	if mod.live > 0:
		var blink := 0.6 + 0.4 * sin(_t * 9.0)
		draw_circle(Vector2(44, 168), 12, Color(C_LIVE, blink))
		_txt("CANLI  +" + SokakModule.fmt_views(mod.live), Vector2(66, 182), 40, C_LIVE)
		var k := clampf(mod.calm / SokakModule.CALM_SECONDS, 0.0, 1.0)
		draw_rect(Rect2(28, 196, 300, 10), Color(C_INK, 0.6))
		draw_rect(Rect2(28, 196, 300 * k, 10), Color(0.45, 0.95, 0.5))
		_txt("SAKİNLEŞ, YÜKLENSİN", Vector2(28, 236), 22, Color(C_TEXT, 0.6))
	# Yıldızlar + süre (sağ üst)
	for i in 3:
		var filled := i < mod.stars
		var col := C_GOLD if filled else Color(1, 1, 1, 0.18)
		var pulse := 1.0 + (0.12 * sin(_t * 10.0) if filled else 0.0)
		_star(Vector2(vs.x - 200 + i * 66, 62), 28 * pulse, col)
	var tl := int(ceil(mod.time_left))
	var tcol := Color(1, 0.35, 0.3) if tl <= 15 else C_TEXT
	_txt("%d:%02d" % [tl / 60, tl % 60], Vector2(vs.x - 28, 150), 52, tcol, HORIZONTAL_ALIGNMENT_RIGHT)
	# Gündem
	var y := 200.0
	_txt("GÜNDEM", Vector2(vs.x - 28, y), 24, Color(C_TEXT, 0.65), HORIZONTAL_ALIGNMENT_RIGHT)
	for t in mod.trends:
		y += 38
		var done: bool = t["done"]
		_txt(String(t["text"]).to_upper(), Vector2(vs.x - 64, y), 24, Color(0.5, 1, 0.55) if done else C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 8)
		draw_circle(Vector2(vs.x - 42, y - 9), 11, Color(0.5, 1, 0.55) if done else Color(1, 1, 1, 0.25))
	# Açılış: günün yasası
	var el := 180.0 - mod.time_left
	if el < 3.5:
		var k2 := clampf(minf(el / 0.3, (3.5 - el) / 0.4), 0.0, 1.0)
		var cy := vs.y * 0.4
		draw_rect(Rect2(30, cy - 120, vs.x - 60, 230), Color(C_INK, 0.88 * k2))
		draw_rect(Rect2(30, cy - 120, vs.x - 60, 10), Color(1, 0.45, 0.75, k2))
		_txt("GÜNÜN YASASI", Vector2(vs.x / 2, cy - 50), 34, Color(C_TEXT, 0.7 * k2), HORIZONTAL_ALIGNMENT_CENTER)
		_txt(SokakModule.LAW.to_upper(), Vector2(vs.x / 2, cy + 14), 34, Color(1, 0.55, 0.85, k2), HORIZONTAL_ALIGNMENT_CENTER)
		_txt("ÇİĞNE. ÇEKSİNLER. YAKALANMA.", Vector2(vs.x / 2, cy + 70), 28, Color(C_TEXT, k2), HORIZONTAL_ALIGNMENT_CENTER)
	# Uyarılar
	var ty := vs.y * 0.27
	for t2 in _toasts:
		var al := clampf(float(t2["life"]) / 0.4, 0.0, 1.0)
		var sc := 1.0 + maxf(0.0, (float(t2["life"]) - 1.9) / 0.3) * 0.4
		_txt(t2["text"], Vector2(vs.x / 2, ty), int(42 * sc), Color(t2["color"], al), HORIZONTAL_ALIGNMENT_CENTER, 12)
		ty += 56
	# Yüzen sayılar (3D konumdan ekrana)
	if mod.cam:
		for p in _pops:
			var wp: Vector3 = p["pos"]
			if mod.cam.is_position_behind(wp):
				continue
			var sp := mod.cam.unproject_position(wp)
			var al2 := clampf(float(p["life"]) / 0.4, 0.0, 1.0)
			_txt(p["text"], sp, int(p["size"]), Color(p["color"], al2), HORIZONTAL_ALIGNMENT_CENTER)
	# Joystick
	if _joy_idx >= 0:
		draw_circle(_joy_origin, JOY_R, Color(1, 1, 1, 0.12))
		draw_arc(_joy_origin, JOY_R, 0, TAU, 48, Color(1, 1, 1, 0.35), 4.0)
		draw_circle(_joy_origin + joy * JOY_R, 52, Color(1, 1, 1, 0.55))
	else:
		var hint := Vector2(200, vs.y - 220)
		draw_arc(hint, JOY_R * 0.8, 0, TAU, 48, Color(1, 1, 1, 0.15), 4.0)
		draw_circle(hint, 40, Color(1, 1, 1, 0.12))
	# Düğmeler
	for k in _buttons():
		var b: Dictionary = _buttons()[k]
		var down := _btn_down.has(k)
		var active: bool = (k == "grab" and mod.player and mod.player.held != null) or (k == "dance" and mod.player and mod.player.dancing)
		var base := Color(1, 0.45, 0.75) if k == "dance" else (Color(1, 0.8, 0.25) if k == "grab" else Color(0.5, 0.8, 1))
		var r: float = b["r"] * (0.92 if down else 1.0)
		draw_circle(b["c"], r, Color(base, 0.85 if active else 0.55))
		draw_arc(b["c"], r, 0, TAU, 48, C_INK, 5.0)
		var lab: String = b["label"]
		if k == "grab" and mod.player and mod.player.held:
			lab = "AT"
		_txt(lab, b["c"] + Vector2(0, 12), 30 if k == "grab" else 26, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 8)
