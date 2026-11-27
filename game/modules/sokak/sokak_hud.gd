class_name SokakHud
extends Control
## Kural Dışı 3D · Absürdiye göstergesi ve dokunmatik kontroller (Sprint 3A.1).
## Sol: yüzen joystick. Sağ: TUT/AT, ZIPLA, DANS. Sol orta: ADAY OL, DARBE, YÖNETİM.
## Üst: izlenme, canlı video, nüfuz, başkan + seçim sayacı, aranma, süre, gündem.
## Paneller (oy, sonuç, başkan paneli) elle çizilir ve aynı dokunmatik sistemle çalışır.

const FONT := preload("res://assets/fonts/LuckiestGuy-Regular.ttf")
const JOY_R := 120.0
const C_TEXT := Color(1, 0.98, 0.92)
const C_LIVE := Color(1, 0.25, 0.25)
const C_GOLD := Color(1, 0.82, 0.2)
const C_INK := Color(0.07, 0.06, 0.1)
const C_BLUE := Color(0.55, 0.7, 1.0)

var mod: SokakModule
var joy := Vector2.ZERO
var panel := ""            # "" | "vote" | "result" | "admin"
var _joy_idx := -1
var _look_idx := -1
var _look_last := Vector2.ZERO
var last_look_t := -99.0   # son kamera sürükleme anı (modülün saatine göre)
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _btn_down := {}
var _toasts: Array = []
var _pops: Array = []
var _t := 0.0
var _flash_t := 0.0
var _flash_c := Color.BLACK
var _flash_text := ""
var _vote_cands: Array = []
var _result: Array = []
var _result_t := 0.0
var _selected: Array = []  # başkan panelinde gözaltı seçimi
var _hits: Array = []      # panel tıklama alanları [Rect2, Callable]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _buttons() -> Dictionary:
	var vs := _vs()
	var b := {
		"grab": {"c": Vector2(vs.x - 125, vs.y - 150), "r": 92.0, "label": "TUT / AT", "col": Color(1, 0.8, 0.25)},
		"jump": {"c": Vector2(vs.x - 300, vs.y - 100), "r": 66.0, "label": "ZIPLA", "col": Color(0.5, 0.8, 1)},
		"dance": {"c": Vector2(vs.x - 100, vs.y - 330), "r": 58.0, "label": "DANS", "col": Color(1, 0.45, 0.75)},
		"pov": {"c": Vector2(vs.x - 70, 330), "r": 40.0, "label": "3P" if mod and mod.pov else "POV", "col": Color(0.75, 0.75, 0.8)},
	}
	var in_car: bool = mod != null and mod.player != null and mod.player.vehicle != null
	if in_car:
		b.erase("jump")
		b.erase("dance")
		var v: Node3D = mod.player.vehicle
		b["grab"]["label"] = "ATEŞ" if v is SokakVehicle and (v as SokakVehicle).kind == "tank" else "KORNA"
		b["grab"]["col"] = Color(1, 0.4, 0.3) if b["grab"]["label"] == "ATEŞ" else Color(1, 0.8, 0.25)
		b["ride"] = {"c": Vector2(vs.x - 300, vs.y - 120), "r": 66.0, "label": "İN", "col": Color(0.6, 0.9, 0.6)}
	elif mod and mod.nearby_vehicle() != null:
		b["ride"] = {"c": Vector2(vs.x - 290, vs.y - 270), "r": 60.0, "label": "BİN", "col": Color(0.6, 0.9, 0.6)}
	if mod and mod.politics.actors.size() > 0:
		var y := vs.y * 0.52
		if mod.politics.is_president(0):
			b["admin"] = {"c": Vector2(110, y), "r": 62.0, "label": "YÖNETİM", "col": C_GOLD}
		else:
			if mod.politics.can_candidate(0):
				b["cand"] = {"c": Vector2(110, y), "r": 58.0, "label": "ADAY OL", "col": C_BLUE}
			if mod.politics.can_coup(0):
				b["coup"] = {"c": Vector2(110, y + 140), "r": 58.0, "label": "DARBE", "col": Color(1, 0.35, 0.3)}
	return b


func _input(event: InputEvent) -> void:
	if mod == null or mod.is_finished() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if panel != "":
				for h in _hits:
					if (h[0] as Rect2).has_point((e.position - _off())):
						(h[1] as Callable).call()
						break
				get_viewport().set_input_as_handled()
				return
			var bs := _buttons()
			for k in bs:
				var b: Dictionary = bs[k]
				if (e.position - _off()).distance_to(b["c"]) < float(b["r"]) * 1.2:
					_btn_down[k] = e.index
					_press(k)
					get_viewport().set_input_as_handled()
					return
			if (e.position - _off()).x < _vs().x * 0.5 and (e.position - _off()).y > 300 and _joy_idx < 0:
				_joy_idx = e.index
				_joy_origin = (e.position - _off())
				_joy_pos = (e.position - _off())
				joy = Vector2.ZERO
				get_viewport().set_input_as_handled()
			elif (e.position - _off()).x >= _vs().x * 0.5 and (e.position - _off()).y > 260 and _look_idx < 0:
				_look_idx = e.index
				_look_last = (e.position - _off())
				get_viewport().set_input_as_handled()
		else:
			if e.index == _joy_idx:
				_joy_idx = -1
				joy = Vector2.ZERO
			if e.index == _look_idx:
				_look_idx = -1
			for k in _btn_down.keys():
				if _btn_down[k] == e.index:
					_btn_down.erase(k)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _look_idx and panel == "":
			mod.look((d.position - _off()).x - _look_last.x, (d.position - _off()).y - _look_last.y)
			last_look_t = mod._t
			_look_last = (d.position - _off())
			get_viewport().set_input_as_handled()
		elif d.index == _joy_idx and panel == "":
			_joy_pos = (d.position - _off())
			var v := (_joy_pos - _joy_origin) / JOY_R
			joy = v.limit_length(1.0)
			if v.length() > 1.4:
				_joy_origin = _joy_pos - v.normalized() * JOY_R * 1.4
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_E: _press("grab")
			KEY_SPACE: _press("jump")
			KEY_Q: _press("dance")
			KEY_Y: _press("admin")
			KEY_F: _press("ride")


func _press(k: String) -> void:
	if mod == null or mod.player == null:
		return
	match k:
		"grab": mod.main_action()
		"ride": mod.toggle_vehicle()
		"jump": mod.player.try_jump()
		"dance": mod.player.toggle_dance()
		"pov": mod.toggle_pov()
		"cand": mod.player_candidate()
		"coup": mod.player_coup()
		"admin":
			if mod.politics.is_president(0):
				panel = "admin"
				_selected.clear()
				joy = Vector2.ZERO
				_joy_idx = -1


# --- Dışarıdan çağrılanlar --------------------------------------------------------------------
func toast(text: String, color: Color) -> void:
	_toasts.push_front({"text": text, "color": color, "life": 2.6})
	if _toasts.size() > 3:
		_toasts.resize(3)


func pop_number(pos: Vector3, v: int, law: bool, text := "") -> void:
	var tx := text if text != "" else "+" + SokakModule.fmt_views(v) + (" YASAK" if law else "")
	var col := Color(0.6, 1, 0.6) if text != "" else (Color(1, 0.55, 0.85) if law else C_TEXT)
	_pops.append({"pos": pos + Vector3(randf_range(-0.6, 0.6), 2.2, 0), "text": tx,
		"color": col, "life": 1.1, "size": 34 + mini(v / 1500, 26)})


func flash(c: Color, text: String) -> void:
	_flash_t = 1.6
	_flash_c = c
	_flash_text = text


func open_vote(cands: Array) -> void:
	_vote_cands = cands
	if mod.politics.actor(0)["jail"] > 0.0:
		toast("SEÇİM BAŞLADI · HAPİSTESİN, OY YOK", Color(1, 0.4, 0.3))
		return
	panel = "vote"
	joy = Vector2.ZERO
	_joy_idx = -1


func show_result(res: Array, _winner: int) -> void:
	_result = res
	_result_t = 4.5
	panel = "result"


func _process(delta: float) -> void:
	_t += delta
	_flash_t = maxf(0.0, _flash_t - delta)
	for i in range(_toasts.size() - 1, -1, -1):
		_toasts[i]["life"] -= delta
		if _toasts[i]["life"] <= 0.0: _toasts.remove_at(i)
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i]["life"] -= delta
		_pops[i]["pos"] += Vector3(0, 2.2 * delta, 0)
		if _pops[i]["life"] <= 0.0: _pops.remove_at(i)
	if panel == "vote" and mod and (not mod.politics.voting or mod.politics.actor(0)["jail"] > 0.0):
		panel = ""
	if panel == "result":
		_result_t -= delta
		if _result_t <= 0.0:
			panel = ""
	if panel == "admin" and mod and not mod.politics.is_president(0):
		panel = ""
	queue_redraw()


# --- Çizim yardımcıları -----------------------------------------------------------------------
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


func _pill(r: Rect2, text: String, col: Color, enabled: bool, on_tap: Callable, size := 30) -> void:
	draw_rect(r, Color(col, 0.9 if enabled else 0.25))
	draw_rect(r, C_INK, false, 4.0)
	_txt(text, Vector2(r.get_center().x, r.get_center().y + size * 0.38), size, C_TEXT if enabled else Color(C_TEXT, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if enabled:
		_hits.append([r, on_tap])


func _mmss(sec: float) -> String:
	var s := int(ceil(maxf(sec, 0.0)))
	return "%d:%02d" % [s / 60, s % 60]


## Güvenli alan (çentik, yuvarlak köşe): üst ve yan boşluklar UI biriminde.
var safe_top := 0.0
var safe_side := 0.0


func _update_safe() -> void:
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var win := Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
	if win.size.x <= 0 or safe.size.x <= 0:
		return
	var inner := safe.intersection(win)
	var k := get_viewport_rect().size / win.size
	safe_top = maxf(0.0, (inner.position.y - win.position.y) * k.y)
	safe_side = maxf(0.0, maxf(inner.position.x - win.position.x, win.end.x - inner.end.x) * k.x)


func _draw() -> void:
	if mod == null:
		return
	_hits.clear()
	if Engine.get_process_frames() % 30 == 0:
		_update_safe()
	draw_set_transform(Vector2(safe_side, safe_top))
	var vs := _vs()
	var pol := mod.politics
	var have_pol := pol.actors.size() > 0
	# Kovalanırken kızaran kenar
	if mod.stars > 0:
		var a := 0.12 + 0.1 * sin(_t * 8.0) + mod.stars * 0.05
		for i in 8:
			var w := 8.0 + i * 10.0
			var c := Color(0.9, 0.05, 0.05, a * (1.0 - i / 8.0) * 0.5)
			draw_rect(Rect2(0, 0, w, vs.y), c); draw_rect(Rect2(vs.x - w, 0, w, vs.y), c)
	for i in 14:
		draw_rect(Rect2(0, i * 24, vs.x, 24), Color(C_INK, 0.55 * (1.0 - i / 14.0)))
	# Sol üst: izlenme, canlı, nüfuz
	_txt("İZLENME", Vector2(28, 56), 26, Color(C_TEXT, 0.7))
	_txt(SokakModule.fmt_views(mod.views), Vector2(28, 116), 60, C_TEXT)
	var y := 150.0
	if mod.live > 0:
		var blink := 0.6 + 0.4 * sin(_t * 9.0)
		draw_circle(Vector2(42, y), 11, Color(C_LIVE, blink))
		_txt("CANLI +" + SokakModule.fmt_views(mod.live), Vector2(62, y + 13), 34, C_LIVE)
		var k := clampf(mod.calm / SokakModule.CALM_SECONDS, 0.0, 1.0)
		draw_rect(Rect2(28, y + 24, 260, 8), Color(C_INK, 0.6))
		draw_rect(Rect2(28, y + 24, 260 * k, 8), Color(0.45, 0.95, 0.5))
		y += 52
	if have_pol:
		var me := pol.actor(0)
		var nf: float = me["nufuz"]
		_txt("NÜFUZ %d" % int(nf), Vector2(28, y + 26), 28, C_BLUE if me["kayyum"] <= 0.0 else Color(0.6, 0.6, 0.6))
		var bw := 260.0
		draw_rect(Rect2(28, y + 36, bw, 12), Color(C_INK, 0.6))
		draw_rect(Rect2(28, y + 36, bw * clampf(nf / 100.0, 0, 1), 12), C_BLUE)
		for mark in [SokakPolitics.CANDIDATE_AT, SokakPolitics.COUP_AT]:
			draw_rect(Rect2(28 + bw * mark / 100.0 - 2, y + 32, 4, 20), C_GOLD)
		if me["kayyum"] > 0.0:
			_txt("KAYYUM %s" % _mmss(me["kayyum"]), Vector2(28, y + 80), 24, Color(1, 0.5, 0.4))
		_txt("PARA %d" % int(me["para"]), Vector2(200, y + 26), 22, Color(C_TEXT, 0.6))
		_txt("TAKİPÇİ %d" % int(mod.followers.get(0, 0)), Vector2(28, y + 80 + (26 if me["kayyum"] > 0.0 else 0)), 26, Color(0.6, 1, 0.6))
	# Orta üst: başkan + seçim
	if have_pol:
		_txt("BAŞKAN", Vector2(vs.x / 2, 40), 20, Color(C_TEXT, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
		var pname := "SEN" if pol.is_president(0) else pol.president_name().to_upper()
		_txt(pname, Vector2(vs.x / 2, 74), 30, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		var to_el := pol.next_election - pol.elapsed
		var etxt := "SEÇİM " + _mmss(to_el) if not pol.voting else "OYLAMA " + _mmss(pol.vote_t)
		_txt(etxt, Vector2(vs.x / 2, 106), 24, C_BLUE if to_el > SokakPolitics.ANNOUNCE_BEFORE else Color(1, 0.6, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
		if pol.coup_actor >= 0:
			var k2 := pol.coup_progress / SokakPolitics.COUP_HOLD
			_txt("DARBE: %s" % String(pol.actor(pol.coup_actor)["name"]).to_upper(), Vector2(vs.x / 2, 140), 24, Color(1, 0.4, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
			draw_rect(Rect2(vs.x / 2 - 110, 150, 220, 10), Color(C_INK, 0.6))
			draw_rect(Rect2(vs.x / 2 - 110, 150, 220 * k2, 10), Color(1, 0.4, 0.3))
	# Sağ üst: yıldızlar, süre, gündem
	for i in 3:
		var filled := i < mod.stars
		var col := C_GOLD if filled else Color(1, 1, 1, 0.18)
		var pulse := 1.0 + (0.12 * sin(_t * 10.0) if filled else 0.0)
		_star(Vector2(vs.x - 170 + i * 56, 50), 23 * pulse, col)
	var tl := mod.time_left
	_txt(_mmss(tl), Vector2(vs.x - 28, 122), 44, Color(1, 0.35, 0.3) if tl <= 30 else C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	var gy := 160.0
	for t in mod.trends:
		gy += 32
		var done: bool = t["done"]
		_txt(String(t["text"]).to_upper(), Vector2(vs.x - 58, gy), 20, Color(0.5, 1, 0.55) if done else C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 7)
		draw_circle(Vector2(vs.x - 38, gy - 8), 9, Color(0.5, 1, 0.55) if done else Color(1, 1, 1, 0.25))
	# Açılış: ülke + günün yasası (ve her yasa değişiminde kısa hatırlatma)
	var el := 900.0 - mod.time_left
	if el < 4.0 and have_pol:
		var k3 := clampf(minf(el / 0.3, (4.0 - el) / 0.4), 0.0, 1.0)
		var cy := vs.y * 0.4
		draw_rect(Rect2(30, cy - 140, vs.x - 60, 270), Color(C_INK, 0.88 * k3))
		draw_rect(Rect2(30, cy - 140, vs.x - 60, 10), Color(0.6, 0.25, 0.8, k3))
		_txt(SokakPolitics.COUNTRY.to_upper(), Vector2(vs.x / 2, cy - 76), 30, Color(1, 0.6, 0.2, k3), HORIZONTAL_ALIGNMENT_CENTER)
		_txt("GÜNÜN YASASI", Vector2(vs.x / 2, cy - 30), 26, Color(C_TEXT, 0.7 * k3), HORIZONTAL_ALIGNMENT_CENTER)
		_txt(String(pol.law["text"]).to_upper(), Vector2(vs.x / 2, cy + 18), 32, Color(1, 0.55, 0.85, k3), HORIZONTAL_ALIGNMENT_CENTER)
		_txt("KAOS ÇIKAR · NÜFUZ TOPLA · BAŞKAN OL", Vector2(vs.x / 2, cy + 80), 26, Color(C_TEXT, k3), HORIZONTAL_ALIGNMENT_CENTER)
	elif have_pol:
		_txt("YASA: " + String(pol.law["text"]).to_upper(), Vector2(vs.x / 2, vs.y - 24), 20, Color(1, 0.55, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 6)
	# Kenar okları: saray (darbe yapabiliyorsan / darbedeysen), darbeci (başkansan)
	if have_pol and mod.cam and pol.actor(0)["jail"] <= 0.0:
		if pol.can_coup(0) or pol.coup_actor == 0:
			_edge_arrow(mod.palace_pos + Vector3(0, 2, 0), C_GOLD, "SARAY", vs)
		if pol.coup_actor > 0 and pol.is_president(0):
			var cb := mod._bot_node(pol.coup_actor)
			if cb: _edge_arrow(cb.global_position + Vector3(0, 2, 0), Color(1, 0.35, 0.3), "DARBECİ", vs)
	# Hapis
	if have_pol and pol.actor(0)["jail"] > 0.0:
		draw_rect(Rect2(0, vs.y * 0.62, vs.x, 90), Color(C_INK, 0.75))
		_txt("NEZARETHANEDESİN " + _mmss(pol.actor(0)["jail"]), Vector2(vs.x / 2, vs.y * 0.62 + 58), 38, Color(0.75, 0.8, 1), HORIZONTAL_ALIGNMENT_CENTER)
	# Uyarılar
	var ty := vs.y * 0.27
	for t2 in _toasts:
		var al := clampf(float(t2["life"]) / 0.4, 0.0, 1.0)
		var sc := 1.0 + maxf(0.0, (float(t2["life"]) - 2.3) / 0.3) * 0.35
		_txt(t2["text"], Vector2(vs.x / 2, ty), int(34 * sc), Color(t2["color"], al), HORIZONTAL_ALIGNMENT_CENTER, 11)
		ty += 48
	# Yüzen sayılar
	if mod.cam:
		for p in _pops:
			var wp: Vector3 = p["pos"]
			if mod.cam.is_position_behind(wp):
				continue
			var al2 := clampf(float(p["life"]) / 0.4, 0.0, 1.0)
			_txt(p["text"], mod.cam.unproject_position(wp), int(p["size"]), Color(p["color"], al2), HORIZONTAL_ALIGNMENT_CENTER)
	# Otomatik nişan: hedefin üstünde kırmızı halka
	if mod.player and mod.player.auto_target != null and is_instance_valid(mod.player.auto_target) and mod.cam:
		var tp: Vector3 = mod.player.auto_target.global_position + Vector3(0, 1.0, 0)
		if not mod.cam.is_position_behind(tp):
			var sp2 := mod.cam.unproject_position(tp)
			var rr := 26.0 + 4.0 * sin(_t * 10.0)
			draw_arc(sp2, rr, 0, TAU, 32, Color(1, 0.3, 0.25, 0.9), 4.0)
			draw_line(sp2 + Vector2(-rr - 8, 0), sp2 + Vector2(-rr + 6, 0), Color(1, 0.3, 0.25), 3.0)
			draw_line(sp2 + Vector2(rr - 6, 0), sp2 + Vector2(rr + 8, 0), Color(1, 0.3, 0.25), 3.0)
	# Radar (R19)
	if panel == "":
		_draw_radar(vs)
	# FPS (T8: telefonda ölçüm için)
	_txt("FPS %d" % Engine.get_frames_per_second(), Vector2(24, vs.y - 18), 18, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 4)
	# POV nişangâhı
	if mod.pov and panel == "":
		var c0 := vs / 2
		draw_circle(c0, 6, Color(1, 1, 1, 0.85))
		draw_arc(c0, 18, 0, TAU, 32, Color(1, 1, 1, 0.5), 3.0)
	# Joystick ve düğmeler
	if panel == "":
		if _joy_idx >= 0:
			draw_circle(_joy_origin, JOY_R, Color(1, 1, 1, 0.12))
			draw_arc(_joy_origin, JOY_R, 0, TAU, 48, Color(1, 1, 1, 0.35), 4.0)
			draw_circle(_joy_origin + joy * JOY_R, 52, Color(1, 1, 1, 0.55))
		else:
			var hint := Vector2(190, vs.y - 200)
			draw_arc(hint, JOY_R * 0.8, 0, TAU, 48, Color(1, 1, 1, 0.15), 4.0)
			draw_circle(hint, 40, Color(1, 1, 1, 0.12))
		var bs := _buttons()
		for k in bs:
			var b: Dictionary = bs[k]
			var down := _btn_down.has(k)
			var active: bool = (k == "grab" and mod.player and mod.player.held != null) or (k == "dance" and mod.player and mod.player.dancing)
			var r: float = b["r"] * (0.92 if down else 1.0)
			var pulse2 := 1.0 + (0.06 * sin(_t * 7.0) if k in ["cand", "coup", "admin"] else 0.0)
			draw_circle(b["c"], r * pulse2, Color(b["col"], 0.85 if active or k in ["cand", "coup", "admin"] else 0.55))
			draw_arc(b["c"], r * pulse2, 0, TAU, 48, C_INK, 5.0)
			var lab: String = b["label"]
			if k == "grab" and mod.player and mod.player.held and mod.player.vehicle == null:
				lab = "AT"
			_txt(lab, b["c"] + Vector2(0, 11), 28 if k == "grab" else 22, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 8)
	# Tam ekran flaş (şafak operasyonu, başkanlık)
	if _flash_t > 0.0:
		var fa := clampf(_flash_t / 0.6, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, vs), Color(_flash_c, 0.55 * fa))
		_txt(_flash_text, Vector2(vs.x / 2, vs.y * 0.46), 58, Color(C_TEXT, fa), HORIZONTAL_ALIGNMENT_CENTER, 14)
	# Paneller
	match panel:
		"vote": _draw_vote(vs)
		"result": _draw_result(vs)
		"admin": _draw_admin(vs)


func _draw_vote(vs: Vector2) -> void:
	var pw := minf(vs.x - 80.0, 680.0)
	var px := (vs.x - pw) / 2.0
	var pol := mod.politics
	draw_rect(Rect2(px, vs.y * 0.3, pw, 120 + _vote_cands.size() * 100), Color(C_INK, 0.92))
	_txt("OY VER · " + _mmss(pol.vote_t), Vector2(vs.x / 2, vs.y * 0.3 + 70), 40, C_BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	var y := vs.y * 0.3 + 100
	for id in _vote_cands:
		var a := pol.actor(id)
		var label := ("SEN" if id == 0 else String(a["name"]).to_upper()) + ("  (BAŞKAN)" if pol.is_president(id) else "")
		var chosen: bool = pol.player_vote == id
		_pill(Rect2(px + 30, y, pw - 60, 84), label + ("  · OYUN" if chosen else ""), C_GOLD if chosen else C_BLUE, true, func(): pol.vote(id), 30)
		y += 100


func _draw_result(vs: Vector2) -> void:
	var pw := minf(vs.x - 80.0, 680.0)
	var px := (vs.x - pw) / 2.0
	var total := 0
	for r in _result:
		total += int(r["votes"])
	draw_rect(Rect2(px, vs.y * 0.3, pw, 110 + _result.size() * 76), Color(C_INK, 0.92))
	_txt("SEÇİM SONUCU", Vector2(vs.x / 2, vs.y * 0.3 + 64), 40, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var y := vs.y * 0.3 + 96
	var k := clampf((4.5 - _result_t) / 1.2, 0.0, 1.0)
	for i in _result.size():
		var r: Dictionary = _result[i]
		var frac := float(r["votes"]) / maxf(1.0, total)
		draw_rect(Rect2(px + 30, y, (pw - 60) * frac * k, 56), C_GOLD if i == 0 else C_BLUE)
		var nm := "SEN" if int(r["id"]) == 0 else String(r["name"]).to_upper()
		_txt("%s  %%%d" % [nm, int(round(frac * 100))], Vector2(px + 44, y + 42), 28, C_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 8)
		y += 76


func _draw_admin(vs: Vector2) -> void:
	var pw := minf(vs.x - 80.0, 680.0)
	var px := (vs.x - pw) / 2.0
	var pol := mod.politics
	draw_rect(Rect2(px - 16, 150, pw + 32, vs.y - 300), Color(C_INK, 0.94))
	_txt("BAŞKANLIK MAKAMI", Vector2(vs.x / 2, 210), 40, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	# Yasa
	_txt("GÜNÜN YASASI" + ("" if pol.law_cd <= 0.0 else " · " + _mmss(pol.law_cd)), Vector2(px + 10, 262), 24, Color(C_TEXT, 0.7))
	var y := 278.0
	for i in SokakPolitics.LAWS.size():
		var lw: Dictionary = SokakPolitics.LAWS[i]
		var cur: bool = String(lw["id"]) == String(pol.law["id"])
		_pill(Rect2(px + 10, y, pw - 20, 58), String(lw["text"]).to_upper(), Color(1, 0.45, 0.75) if cur else Color(0.45, 0.3, 0.5), pol.law_cd <= 0.0 and not cur, func(): pol.set_law(0, i), 22)
		y += 66
	# Kişiler: gözaltı seçimi ve kayyum
	y += 16
	_txt("ŞAFAK OPERASYONU (EN FAZLA 3)" + ("" if pol.op_cd <= 0.0 else " · " + _mmss(pol.op_cd)), Vector2(px + 10, y), 22, Color(C_TEXT, 0.7))
	y += 14
	for a in pol.actors:
		var id: int = a["id"]
		if id == 0:
			continue
		var sel: bool = _selected.has(id)
		var jailed: bool = a["jail"] > 0.0
		var info := "%s · N%d · P%d" % [String(a["name"]).to_upper(), int(a["nufuz"]), int(a["para"])]
		if jailed: info += " · İÇERİDE"
		_pill(Rect2(px + 10, y, pw - 220, 56), info, C_BLUE if sel else Color(0.25, 0.3, 0.45), not jailed and pol.op_cd <= 0.0, func():
			if _selected.has(id): _selected.erase(id)
			elif _selected.size() < 3: _selected.append(id), 20)
		_pill(Rect2(px + pw - 200, y, 190, 56), "KAYYUM" + ("" if pol.kayyum_cd <= 0.0 else " " + _mmss(pol.kayyum_cd)), Color(0.75, 0.45, 0.2), pol.kayyum_cd <= 0.0 and a["kayyum"] <= 0.0, func(): pol.kayyum(0, id), 20)
		y += 62
	y += 10
	_pill(Rect2(px + 10, y, pw - 20, 72), "OPERASYONU BAŞLAT (%d/3)" % _selected.size(), Color(0.3, 0.45, 0.95), not _selected.is_empty() and pol.op_cd <= 0.0, func():
		pol.dawn_op(0, _selected.duplicate())
		_selected.clear(), 28)
	_pill(Rect2(vs.x / 2 - 130, vs.y - 230, 260, 64), "KAPAT", Color(0.4, 0.4, 0.45), true, func(): panel = "", 28)


## Hedef ekrandaysa üstünde, değilse ekran kenarında ok + yazı.
func _edge_arrow(world_pos: Vector3, col: Color, label: String, vs: Vector2) -> void:
	var behind := mod.cam.is_position_behind(world_pos)
	var sp := mod.cam.unproject_position(world_pos)
	var center := vs / 2
	var margin := Rect2(60, 260, vs.x - 120, vs.y - 520)
	if not behind and margin.has_point(sp):
		var bob := sin(_t * 6.0) * 8.0
		var tip := sp + Vector2(0, -20 + bob)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-22, -36), tip + Vector2(22, -36)]), col)
		_txt(label, tip + Vector2(0, -46), 24, col, HORIZONTAL_ALIGNMENT_CENTER, 8)
		return
	var dir := (sp - center)
	if behind: dir = -dir
	if dir.length() < 1.0: dir = Vector2.UP
	dir = dir.normalized()
	# kenara izdüşür
	var tx := (margin.size.x / 2) / maxf(absf(dir.x), 0.001)
	var ty := (margin.size.y / 2) / maxf(absf(dir.y), 0.001)
	var p := margin.get_center() + dir * minf(tx, ty)
	var perp := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([p + dir * 30, p - dir * 10 + perp * 22, p - dir * 10 - perp * 22]), col)
	_txt(label, p - dir * 50 + Vector2(0, 8), 22, col, HORIZONTAL_ALIGNMENT_CENTER, 8)


func _off() -> Vector2:
	return Vector2(safe_side, safe_top)


func _vs() -> Vector2:
	return get_viewport_rect().size - Vector2(safe_side * 2.0, safe_top)



## Radar: yukarı = kameranın baktığı yön. 40 m menzil.
func _draw_radar(vs: Vector2) -> void:
	if mod.player == null:
		return
	var r := 84.0
	var c := Vector2(vs.x - r - 22, vs.y * 0.43)
	var rng := 40.0
	draw_circle(c, r, Color(0.05, 0.06, 0.1, 0.6))
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	draw_arc(c, r * 0.5, 0, TAU, 32, Color(1, 1, 1, 0.12), 2.0)
	var center: Vector3 = mod.player.global_position
	var yaw: float = mod.cam_yaw
	var pts: Array = []   # [pos3, color, size, shape]
	pts.append([mod.palace_pos, C_GOLD, 9.0, "kare"])
	pts.append([mod.cell_pos, C_BLUE, 6.0, "kare"])
	for u in mod.units:
		if not is_instance_valid(u): continue
		if u is SokakVehicle:
			pts.append([(u as Node3D).global_position, Color(1, 0.25, 0.2) if (u as SokakVehicle).kind == "tank" else C_BLUE, 8.0 if (u as SokakVehicle).kind == "tank" else 6.0, "kare"])
		else:
			pts.append([(u as Node3D).global_position, C_BLUE, 4.0, "nokta"])
	for b in mod.bots:
		if not is_instance_valid(b): continue
		var bt := b as SokakBot
		var col := C_GOLD if mod.politics.is_president(bt.id) else Color(1, 0.5, 0.8)
		if mod.politics.coup_actor == bt.id:
			col = Color(1, 0.2, 0.2) if int(_t * 4.0) % 2 == 0 else Color(1, 1, 1)
		pts.append([bt.global_position, col, 5.0, "nokta"])
	for rd in mod.rides:
		if is_instance_valid(rd):
			pts.append([(rd as Node3D).global_position, Color(0.6, 0.95, 0.6), 6.0, "kare"])
	for p in pts:
		var d: Vector3 = (p[0] as Vector3) - center
		var v := Vector2(d.x, d.z).rotated(yaw) / rng * r
		if v.length() > r - 6:
			v = v.normalized() * (r - 6)
		var q := c + v
		if p[3] == "kare":
			draw_rect(Rect2(q - Vector2.ONE * p[2] / 2.0, Vector2.ONE * p[2]), p[1])
		else:
			draw_circle(q, p[2], p[1])
	# Oyuncu: ortada, yukarıyı gösteren üçgen
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(-7, 7), c + Vector2(7, 7)]), Color(1, 1, 1))
