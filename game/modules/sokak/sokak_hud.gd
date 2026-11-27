class_name SokakHud
extends Control
## Kural Dışı 3D · Absürdiye göstergesi ve dokunmatik kontroller (A2.1 yeniden tasarım).
## - Fiziksel ölçek: ekran dpi'ına göre büyür; telefonda da parmak büyüklüğünde düğmeler.
## - Solda sabit büyük joystick. Sağda TEK bağlamsal ana düğme (TUT/AT/BİN/KORNA/ATEŞ) + ZIPLA/İN + küçük DANS.
## - Siyasi tek hap (ADAY OL / DARBE / YÖNETİM). Ayarlar (dişli): POV, rehberi yeniden başlat.
## - Tek hedef oku (rehber, darbe). Darbe adım adım anlatılır. Paneller elle çizilir.

const FONT := preload("res://assets/fonts/LuckiestGuy-Regular.ttf")
const UI := "res://assets/kenney/ui/"
const C_TEXT := Color(1, 0.98, 0.92)
const C_LIVE := Color(1, 0.25, 0.25)
const C_GOLD := Color(1, 0.82, 0.2)
const C_INK := Color(0.07, 0.06, 0.1)
const C_BLUE := Color(0.55, 0.7, 1.0)
const BASE_MM := 13.0      # 1.0 ölçekte 1 mm = 13 birim (S25+ dikey)

var mod: SokakModule
var joy := Vector2.ZERO
var panel := ""            # "" | "vote" | "result" | "admin" | "settings" | "card"
var last_look_t := -99.0
var dpi_override := 0.0    # test: telefon dpi'ını taklit et
var ui_scale := 1.0
var safe_top := 0.0
var safe_side := 0.0
var card_title := ""
var card_body := ""

var _tex := {}
var _joy_idx := -1
var _joy_pos := Vector2.ZERO
var _look_idx := -1
var _look_last := Vector2.ZERO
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
var _selected: Array = []
var _hits: Array = []      # [Rect2, Callable] (sanal koordinat)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in ["blue", "green", "yellow", "red", "grey"]:
		_tex["round_" + c] = load(UI + "round_%s.png" % c)
		var sb := StyleBoxTexture.new()
		sb.texture = load(UI + "rect_%s.png" % c)
		sb.texture_margin_left = 22; sb.texture_margin_right = 22
		sb.texture_margin_top = 22; sb.texture_margin_bottom = 30
		_tex["rect_" + c] = sb
	for n in ["target", "exit", "arrowUp", "musicOn", "gear", "exclamation", "star", "car", "fightFist", "flag", "pointer", "question"]:
		_tex["ic_" + n] = load(UI + "ic_%s.png" % n)
	_update_scale()


# --- Ölçek ve güvenli alan ------------------------------------------------------------------
func _update_scale() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport_rect().size
	if win.x <= 0 or vp.x <= 0:
		return
	var dpi := dpi_override if dpi_override > 0.0 else float(DisplayServer.screen_get_dpi())
	var mm := dpi / 25.4 * (vp.x / win.x)
	ui_scale = clampf(mm / BASE_MM, 0.85, 2.2)
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var wr := Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
	if safe.size.x > 0:
		var inner := safe.intersection(wr)
		var k := vp / wr.size
		safe_top = maxf(0.0, (inner.position.y - wr.position.y) * k.y)
		safe_side = maxf(0.0, maxf(inner.position.x - wr.position.x, wr.end.x - inner.end.x) * k.x)


func _off() -> Vector2:
	return Vector2(safe_side, safe_top)


## Sanal (ölçeklenmiş) çizim alanı.
func _vs() -> Vector2:
	return (get_viewport_rect().size - Vector2(safe_side * 2.0, safe_top)) / ui_scale


func _to_local(p: Vector2) -> Vector2:
	return (p - _off()) / ui_scale


# --- Düzen -------------------------------------------------------------------------------------
func _joy_center(vs: Vector2) -> Vector2:
	return Vector2(160, vs.y - 175)


const JOY_R := 115.0


## Ana düğmenin şu anki işlevi.
func context() -> Dictionary:
	var p := mod.player if mod else null
	if p == null:
		return {"id": "grab", "label": "TUT", "icon": "fightFist", "col": "yellow", "on": false}
	if p.vehicle != null:
		var tank: bool = p.vehicle is SokakVehicle and (p.vehicle as SokakVehicle).kind == "tank"
		return {"id": "main", "label": "ATEŞ" if tank else "KORNA", "icon": "target" if tank else "exclamation", "col": "red" if tank else "yellow", "on": true}
	if p.held != null:
		return {"id": "main", "label": "AT", "icon": "target", "col": "red", "on": true}
	if mod.nearby_vehicle() != null:
		return {"id": "main", "label": "BİN", "icon": "car", "col": "green", "on": true}
	return {"id": "main", "label": "TUT", "icon": "fightFist", "col": "yellow", "on": mod.nearby_holdable()}


func _buttons() -> Dictionary:
	var vs := _vs()
	var b := {}
	var ctx := context()
	b["main"] = {"c": Vector2(vs.x - 135, vs.y - 165), "r": 100.0, "label": ctx["label"], "icon": ctx["icon"], "col": ctx["col"], "on": ctx["on"]}
	var in_car: bool = mod != null and mod.player != null and mod.player.vehicle != null
	if in_car:
		b["ride"] = {"c": Vector2(vs.x - 320, vs.y - 105), "r": 70.0, "label": "İN", "icon": "exit", "col": "green", "on": true}
	else:
		b["jump"] = {"c": Vector2(vs.x - 320, vs.y - 105), "r": 70.0, "label": "ZIPLA", "icon": "arrowUp", "col": "blue", "on": true}
		b["dance"] = {"c": Vector2(vs.x - 110, vs.y - 345), "r": 54.0, "label": "DANS", "icon": "musicOn", "col": "red" if mod and mod.politics.actors.size() > 0 and mod.politics.law["id"] == "dans" else "blue", "on": true}
	b["gear"] = {"c": Vector2(vs.x - 44, 268), "r": 30.0, "label": "", "icon": "gear", "col": "grey", "on": true}
	return b


## Siyasi hap (sol, istatistiklerin altı).
func _politic_pill() -> Dictionary:
	if mod == null or mod.politics.actors.size() == 0 or mod.politics.actor(0)["jail"] > 0.0 or mod.tutorial_active():
		return {}
	var pol := mod.politics
	var r := Rect2(24, 300, 250, 78)
	if pol.is_president(0):
		return {"r": r, "label": "YÖNETİM", "col": "yellow", "id": "admin"}
	if pol.coup_actor == 0:
		return {}
	if pol.can_coup(0):
		return {"r": r, "label": "DARBE", "col": "red", "id": "coup"}
	if pol.can_candidate(0):
		return {"r": r, "label": "ADAY OL", "col": "blue", "id": "cand"}
	return {}


# --- Girdi -------------------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if mod == null or mod.is_finished() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		var lp := _to_local(e.position)
		if e.pressed:
			if panel != "" and panel != "result":
				for h in _hits:
					if (h[0] as Rect2).has_point(lp):
						(h[1] as Callable).call()
						break
				get_viewport().set_input_as_handled()
				return
			for h in _hits:   # rehber ATLA vb. ekran üstü düğmeler
				if (h[0] as Rect2).has_point(lp):
					(h[1] as Callable).call()
					get_viewport().set_input_as_handled()
					return
			var pp := _politic_pill()
			if not pp.is_empty() and (pp["r"] as Rect2).grow(10).has_point(lp):
				_press(pp["id"])
				get_viewport().set_input_as_handled()
				return
			var bs := _buttons()
			for k in bs:
				var b: Dictionary = bs[k]
				if lp.distance_to(b["c"]) < float(b["r"]) * 1.25:
					_btn_down[k] = e.index
					_press(k)
					get_viewport().set_input_as_handled()
					return
			var vs := _vs()
			# Tankta: joystick bölgesi dışındaki her dokunuş = oraya ateş
			if mod.in_tank() and not (lp.x < vs.x * 0.5 and lp.y > vs.y * 0.35 and _joy_idx < 0):
				mod.tank_tap(e.position)
				get_viewport().set_input_as_handled()
				return
			if lp.x < vs.x * 0.5 and lp.y > vs.y * 0.35 and _joy_idx < 0:
				_joy_idx = e.index
				_joy_pos = lp
				_update_joy()
				get_viewport().set_input_as_handled()
			elif lp.x >= vs.x * 0.5 and lp.y > 240 and _look_idx < 0:
				_look_idx = e.index
				_look_last = lp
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
		var lp2 := _to_local(d.position)
		if d.index == _joy_idx:
			_joy_pos = lp2
			_update_joy()
			get_viewport().set_input_as_handled()
		elif d.index == _look_idx and panel == "":
			mod.look((lp2.x - _look_last.x) * ui_scale, (lp2.y - _look_last.y) * ui_scale)
			_look_last = lp2
			last_look_t = mod._t
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_E: _press("main")
			KEY_SPACE: _press("jump")
			KEY_Q: _press("dance")
			KEY_F: _press("ride")
			KEY_Y: _press("admin")


## Sabit tabanlı joystick: parmak nereye dokunursa dokunsun, taban merkezine göre okunur.
func _update_joy() -> void:
	var c := _joy_center(_vs())
	var v := (_joy_pos - c) / JOY_R
	if v.length() > 2.2:   # çok uzağa dokunduysa o noktadan yön al (yüzen davranış)
		v = v.normalized()
	joy = v.limit_length(1.0)
	if joy.length() < 0.12:
		joy = Vector2.ZERO


func _press(k: String) -> void:
	if mod == null or mod.player == null:
		return
	match k:
		"main": mod.main_action()
		"jump": mod.player.try_jump()
		"dance": mod.player.toggle_dance()
		"ride": mod.toggle_vehicle()
		"cand": mod.player_candidate()
		"coup": mod.player_coup()
		"gear":
			panel = "settings"
			joy = Vector2.ZERO
			_joy_idx = -1
		"admin":
			if mod.politics.is_president(0):
				panel = "admin"
				_selected.clear()
				joy = Vector2.ZERO
				_joy_idx = -1


# --- Dışarıdan çağrılanlar ----------------------------------------------------------------------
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


func show_card(title: String, body: String) -> void:
	card_title = title
	card_body = body
	panel = "card"
	joy = Vector2.ZERO
	_joy_idx = -1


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
	if Engine.get_process_frames() % 30 == 0:
		_update_scale()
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


# --- Çizim yardımcıları ------------------------------------------------------------------------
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


## Kenney düğme dokusu ile hap/panel düğmesi.
func _pill(r: Rect2, text: String, col: Variant, enabled: bool, on_tap: Callable, size := 30) -> void:
	var key: String = "rect_" + (col if col is String else "blue")
	var sb: StyleBoxTexture = _tex.get(key, _tex["rect_blue"])
	draw_style_box(sb, r)
	if not enabled:
		draw_rect(r.grow(-4), Color(0.1, 0.1, 0.12, 0.55))
	_txt(text, Vector2(r.get_center().x, r.get_center().y + size * 0.32), size, C_TEXT if enabled else Color(C_TEXT, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if enabled:
		_hits.append([r, on_tap])


func _round_btn(c: Vector2, r: float, col: String, icon: String, label: String, on: bool, down: bool) -> void:
	var rr := r * (0.93 if down else 1.0)
	var tex: Texture2D = _tex["round_" + col]
	draw_texture_rect(tex, Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2), false, Color(1, 1, 1, 1.0 if on else 0.55))
	if icon != "":
		var it: Texture2D = _tex["ic_" + icon]
		var isz := rr * (1.0 if label == "" else 0.95)
		draw_texture_rect(it, Rect2(c - Vector2(isz, isz) * 0.5 + Vector2(0, -rr * 0.12 if label != "" else -rr * 0.05), Vector2(isz, isz)), false, Color(1, 1, 1, 1.0 if on else 0.6))
	if label != "":
		_txt(label, c + Vector2(0, rr * 0.62), int(clampf(rr * 0.3, 18, 30)), C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 7)


func _mmss(sec: float) -> String:
	var s := int(ceil(maxf(sec, 0.0)))
	return "%d:%02d" % [s / 60, s % 60]


func _project(wp: Vector3) -> Vector2:
	# 3D → ekran → sanal koordinat
	return _to_local(mod.cam.unproject_position(wp))


# --- Çizim ---------------------------------------------------------------------------------------
func _draw() -> void:
	if mod == null:
		return
	_hits.clear()
	var vs := _vs()
	var pol := mod.politics
	var have_pol := pol.actors.size() > 0
	# Kenar kızarması (tam ekran, ölçeksiz)
	var full := get_viewport_rect().size
	if mod.stars > 0:
		var a := 0.12 + 0.1 * sin(_t * 8.0) + mod.stars * 0.05
		for i in 8:
			var w := 8.0 + i * 10.0
			var c := Color(0.9, 0.05, 0.05, a * (1.0 - i / 8.0) * 0.5)
			draw_rect(Rect2(0, 0, w, full.y), c); draw_rect(Rect2(full.x - w, 0, w, full.y), c)
	for i in 14:
		draw_rect(Rect2(0, i * 22 * ui_scale, full.x, 22 * ui_scale), Color(C_INK, 0.5 * (1.0 - i / 14.0)))
	draw_set_transform(_off(), 0.0, Vector2(ui_scale, ui_scale))
	# Sol üst: izlenme, canlı, nüfuz, takipçi
	_txt("İZLENME", Vector2(24, 46), 24, Color(C_TEXT, 0.7))
	_txt(SokakModule.fmt_views(mod.views), Vector2(24, 100), 54, C_TEXT)
	var y := 130.0
	if mod.live > 0:
		var blink := 0.6 + 0.4 * sin(_t * 9.0)
		draw_circle(Vector2(36, y), 10, Color(C_LIVE, blink))
		_txt("CANLI +" + SokakModule.fmt_views(mod.live), Vector2(54, y + 12), 30, C_LIVE)
		var k := clampf(mod.calm / SokakModule.CALM_SECONDS, 0.0, 1.0)
		draw_rect(Rect2(24, y + 22, 240, 8), Color(C_INK, 0.6))
		draw_rect(Rect2(24, y + 22, 240 * k, 8), Color(0.45, 0.95, 0.5))
	y = 180.0
	if have_pol:
		var me := pol.actor(0)
		var nf: float = me["nufuz"]
		_txt("NÜFUZ %d" % int(nf), Vector2(24, y + 24), 26, C_BLUE if me["kayyum"] <= 0.0 else Color(0.6, 0.6, 0.6))
		var bw := 240.0
		draw_rect(Rect2(24, y + 34, bw, 12), Color(C_INK, 0.6))
		draw_rect(Rect2(24, y + 34, bw * clampf(nf / 100.0, 0, 1), 12), C_BLUE)
		for mark in [SokakPolitics.CANDIDATE_AT, SokakPolitics.COUP_AT]:
			draw_rect(Rect2(24 + bw * mark / 100.0 - 2, y + 30, 4, 20), C_GOLD)
		_txt("TAKİPÇİ %d" % int(mod.followers.get(0, 0)), Vector2(24, y + 80), 24, Color(0.6, 1, 0.6))
		if me["kayyum"] > 0.0:
			_txt("KAYYUM " + _mmss(me["kayyum"]), Vector2(170, y + 80), 22, Color(1, 0.5, 0.4))
	var pp := _politic_pill()
	if not pp.is_empty() and panel == "":
		var pulse := 1.0 + 0.04 * sin(_t * 6.0)
		var r: Rect2 = pp["r"]
		r = Rect2(r.get_center() - r.size * pulse / 2, r.size * pulse)
		draw_style_box(_tex["rect_" + String(pp["col"])], r)
		_txt(pp["label"], Vector2(r.get_center().x, r.get_center().y + 11), 32, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 8)
	# Orta üst: başkan + seçim
	if have_pol:
		_txt("BAŞKAN", Vector2(vs.x / 2, 36), 18, Color(C_TEXT, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
		var pname := "SEN" if pol.is_president(0) else pol.president_name().to_upper()
		_txt(pname, Vector2(vs.x / 2, 68), 28, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		var to_el := pol.next_election - pol.elapsed
		var etxt := "SEÇİM " + _mmss(to_el) if not pol.voting else "OYLAMA " + _mmss(pol.vote_t)
		_txt(etxt, Vector2(vs.x / 2, 98), 22, C_BLUE if to_el > SokakPolitics.ANNOUNCE_BEFORE else Color(1, 0.6, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
	# Sağ üst: yıldızlar, süre, gündem
	for i in 3:
		var filled := i < mod.stars
		_star(Vector2(vs.x - 160 + i * 52, 46), 21.0 * (1.0 + (0.12 * sin(_t * 10.0) if filled else 0.0)), C_GOLD if filled else Color(1, 1, 1, 0.18))
	var tl := mod.time_left
	_txt(_mmss(tl), Vector2(vs.x - 24, 112), 40, Color(1, 0.35, 0.3) if tl <= 30 else C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	var gy := 140.0
	for t in mod.trends:
		gy += 30
		var done: bool = t["done"]
		_txt(String(t["text"]).to_upper(), Vector2(vs.x - 50, gy), 19, Color(0.5, 1, 0.55) if done else C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 6)
		draw_circle(Vector2(vs.x - 34, gy - 7), 8, Color(0.5, 1, 0.55) if done else Color(1, 1, 1, 0.25))
	# Yasa (alt orta) ve açılış kartı
	var el := 900.0 - mod.time_left
	if el < 4.0 and have_pol and not mod.tutorial_active():
		var k3 := clampf(minf(el / 0.3, (4.0 - el) / 0.4), 0.0, 1.0)
		var pw := minf(vs.x - 60.0, 680.0)
		var cy := vs.y * 0.4
		draw_rect(Rect2((vs.x - pw) / 2, cy - 130, pw, 250), Color(C_INK, 0.88 * k3))
		_txt(SokakPolitics.COUNTRY.to_upper(), Vector2(vs.x / 2, cy - 72), 28, Color(1, 0.6, 0.2, k3), HORIZONTAL_ALIGNMENT_CENTER)
		_txt("GÜNÜN YASASI", Vector2(vs.x / 2, cy - 28), 24, Color(C_TEXT, 0.7 * k3), HORIZONTAL_ALIGNMENT_CENTER)
		_txt(String(pol.law["text"]).to_upper(), Vector2(vs.x / 2, cy + 16), 30, Color(1, 0.55, 0.85, k3), HORIZONTAL_ALIGNMENT_CENTER)
		_txt("KAOS ÇIKAR · NÜFUZ TOPLA · BAŞKAN OL", Vector2(vs.x / 2, cy + 72), 24, Color(C_TEXT, k3), HORIZONTAL_ALIGNMENT_CENTER)
	elif have_pol:
		_txt("YASA: " + String(pol.law["text"]).to_upper(), Vector2(vs.x / 2, vs.y - 14), 18, Color(1, 0.55, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 6)
	# Hedef oku (rehber / darbe)
	var obj := mod.objective()
	if not obj.is_empty() and mod.cam:
		_objective_arrow(obj["pos"], obj.get("col", C_GOLD), obj["label"], vs)
	# Darbe rehberi (W4)
	if have_pol and pol.coup_actor == 0:
		_coup_guide(vs)
	# Hapis
	if have_pol and pol.actor(0)["jail"] > 0.0:
		draw_rect(Rect2(0, vs.y * 0.6, vs.x, 84), Color(C_INK, 0.75))
		_txt("NEZARETHANEDESİN " + _mmss(pol.actor(0)["jail"]), Vector2(vs.x / 2, vs.y * 0.6 + 54), 34, Color(0.75, 0.8, 1), HORIZONTAL_ALIGNMENT_CENTER)
	# Rehber adımı
	if mod.tutorial_active() and panel == "":
		_tutorial_box(vs)
	# Uyarılar
	var ty := vs.y * 0.27
	for t2 in _toasts:
		var al := clampf(float(t2["life"]) / 0.4, 0.0, 1.0)
		var sc := 1.0 + maxf(0.0, (float(t2["life"]) - 2.3) / 0.3) * 0.35
		_txt(t2["text"], Vector2(vs.x / 2, ty), int(30 * sc), Color(t2["color"], al), HORIZONTAL_ALIGNMENT_CENTER, 10)
		ty += 44
	# Yüzen sayılar
	if mod.cam:
		for p in _pops:
			var wp: Vector3 = p["pos"]
			if mod.cam.is_position_behind(wp):
				continue
			var al2 := clampf(float(p["life"]) / 0.4, 0.0, 1.0)
			_txt(p["text"], _project(wp), int(p["size"]), Color(p["color"], al2), HORIZONTAL_ALIGNMENT_CENTER)
	# Otomatik nişan halkası
	if mod.player and mod.player.auto_target != null and is_instance_valid(mod.player.auto_target) and mod.cam:
		var tp: Vector3 = mod.player.auto_target.global_position + Vector3(0, 1.0, 0)
		if not mod.cam.is_position_behind(tp):
			var sp2 := _project(tp)
			var rr := 26.0 + 4.0 * sin(_t * 10.0)
			draw_arc(sp2, rr, 0, TAU, 32, Color(1, 0.3, 0.25, 0.9), 4.0)
	# Tank: dokunulan hedef işareti ve ipucu
	if mod.in_tank() and mod.cam:
		if mod._tap_mark_t > 0.0 and not mod.cam.is_position_behind(mod.tap_mark):
			var mp := _project(mod.tap_mark)
			var k4 := mod._tap_mark_t / 1.2
			draw_arc(mp, 30.0 + (1.0 - k4) * 20.0, 0, TAU, 32, Color(1, 0.3, 0.2, k4), 5.0)
			draw_line(mp + Vector2(-16, -16), mp + Vector2(16, 16), Color(1, 0.3, 0.2, k4), 5.0)
			draw_line(mp + Vector2(-16, 16), mp + Vector2(16, -16), Color(1, 0.3, 0.2, k4), 5.0)
		_txt("VURMAK İSTEDİĞİN YERE DOKUN", Vector2(vs.x / 2, vs.y * 0.24), 22, Color(1, 0.6, 0.5, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 6)
	# POV nişangâhı
	if mod.pov and panel == "":
		draw_circle(vs / 2, 6, Color(1, 1, 1, 0.85))
		draw_arc(vs / 2, 18, 0, TAU, 32, Color(1, 1, 1, 0.5), 3.0)
	# Joystick (sabit taban, her zaman görünür) ve düğmeler
	if panel == "" or panel == "result":
		var jc := _joy_center(vs)
		draw_circle(jc, JOY_R, Color(0.05, 0.06, 0.1, 0.35))
		draw_arc(jc, JOY_R, 0, TAU, 48, Color(1, 1, 1, 0.55), 5.0)
		draw_circle(jc + joy * JOY_R * 0.75, 50, Color(1, 1, 1, 0.75 if _joy_idx >= 0 else 0.4))
		var bs := _buttons()
		for k in bs:
			var b: Dictionary = bs[k]
			_round_btn(b["c"], b["r"], b["col"], b["icon"], b["label"], b["on"], _btn_down.has(k))
	# FPS (T8)
	_txt("FPS %d" % Engine.get_frames_per_second(), Vector2(20, vs.y - 16), 16, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 4)
	# Tam ekran flaş
	if _flash_t > 0.0:
		var fa := clampf(_flash_t / 0.6, 0.0, 1.0)
		draw_rect(Rect2(Vector2(-100, -100), vs + Vector2(200, 200)), Color(_flash_c, 0.55 * fa))
		_txt(_flash_text, Vector2(vs.x / 2, vs.y * 0.46), 52, Color(C_TEXT, fa), HORIZONTAL_ALIGNMENT_CENTER, 14)
	match panel:
		"vote": _draw_vote(vs)
		"result": _draw_result(vs)
		"admin": _draw_admin(vs)
		"settings": _draw_settings(vs)
		"card": _draw_card(vs)
	draw_set_transform(Vector2.ZERO)


## Rehber kutusu: büyük metin + ilerleme + ATLA.
func _tutorial_box(vs: Vector2) -> void:
	var st := mod.tutorial_step()
	var pw := minf(vs.x - 40.0, 640.0)
	var r := Rect2((vs.x - pw) / 2, vs.y * 0.56 if vs.y > vs.x else 118.0, pw, 120)   # yatayda üste: oyuncuyu kapatmasın
	draw_style_box(_tex["rect_grey"], r)
	draw_rect(r.grow(-6), Color(C_INK, 0.55))
	_txt("REHBER %d/%d" % [st["n"], st["of"]], Vector2(r.position.x + 22, r.position.y + 36), 20, Color(C_GOLD, 0.9))
	_txt(String(st["text"]), Vector2(r.get_center().x, r.position.y + 82), 30, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 8)
	_pill(Rect2(r.end.x - 120, r.position.y + 10, 108, 44), "ATLA", "grey", true, func(): mod.tutorial_skip(), 20)


## Darbe: 1/2 saraya git → 2/2 çemberde kal (büyük halka).
func _coup_guide(vs: Vector2) -> void:
	var pol := mod.politics
	var inside := mod.in_palace(mod.player)
	var left := maxf(0.0, SokakPolitics.COUP_HOLD - pol.coup_progress)
	var r := Rect2(vs.x / 2 - 260, 120, 520, 70)
	draw_style_box(_tex["rect_red"], r)
	var t := "DARBE 2/2 · ÇEMBERDE KAL %d SN" % int(ceil(left)) if inside else "DARBE 1/2 · OKU İZLE, SARAYA GİT"
	_txt(t, Vector2(vs.x / 2, 166), 26, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 8)
	if inside:
		var c := vs / 2 + Vector2(0, -40)
		var k := pol.coup_progress / SokakPolitics.COUP_HOLD
		draw_arc(c, 90, 0, TAU, 64, Color(C_INK, 0.6), 18.0)
		draw_arc(c, 90, -PI / 2, -PI / 2 + TAU * k, 64, C_GOLD, 18.0)
		_txt("%d" % int(ceil(left)), c + Vector2(0, 22), 64, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 12)
	else:
		_txt("ALTIN IŞIK SÜTUNUNUN DİBİNDEKİ ÇEMBER", Vector2(vs.x / 2, 220), 20, Color(C_TEXT, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 6)


## Hedef ekrandaysa üstünde zıplayan ok, değilse ekran kenarında ok.
func _objective_arrow(world_pos: Vector3, col: Color, label: String, vs: Vector2) -> void:
	var behind := mod.cam.is_position_behind(world_pos)
	var sp := _project(world_pos)
	var margin := Rect2(70, 250, vs.x - 140, vs.y - 520)
	if not behind and margin.has_point(sp):
		var bob := sin(_t * 6.0) * 10.0
		var tip := sp + Vector2(0, -24 + bob)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-30, -48), tip + Vector2(30, -48)]), col)
		draw_polyline(PackedVector2Array([tip, tip + Vector2(-30, -48), tip + Vector2(30, -48), tip]), C_INK, 4.0)
		_txt(label, tip + Vector2(0, -60), 26, col, HORIZONTAL_ALIGNMENT_CENTER, 8)
		return
	var dir := sp - vs / 2
	if behind: dir = -dir
	if dir.length() < 1.0: dir = Vector2.UP
	dir = dir.normalized()
	var tx := (margin.size.x / 2) / maxf(absf(dir.x), 0.001)
	var ty := (margin.size.y / 2) / maxf(absf(dir.y), 0.001)
	var p := margin.get_center() + dir * minf(tx, ty)
	var perp := Vector2(-dir.y, dir.x)
	var tri := PackedVector2Array([p + dir * 40, p - dir * 14 + perp * 30, p - dir * 14 - perp * 30])
	draw_colored_polygon(tri, col)
	tri.append(tri[0])
	draw_polyline(tri, C_INK, 4.0)
	_txt(label, p - dir * 64 + Vector2(0, 8), 22, col, HORIZONTAL_ALIGNMENT_CENTER, 8)


# --- Paneller ------------------------------------------------------------------------------------
func _panel_bg(r: Rect2) -> void:
	draw_style_box(_tex["rect_grey"], r)
	draw_rect(r.grow(-8), Color(C_INK, 0.82))


func _draw_card(vs: Vector2) -> void:
	var pw := minf(vs.x - 60.0, 640.0)
	var r := Rect2((vs.x - pw) / 2, vs.y * 0.28, pw, 330)
	_panel_bg(r)
	_txt(card_title, Vector2(vs.x / 2, r.position.y + 66), 34, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var lines := card_body.split("\n")
	for i in lines.size():
		_txt(lines[i], Vector2(vs.x / 2, r.position.y + 120 + i * 38), 24, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 7)
	_pill(Rect2(vs.x / 2 - 120, r.end.y - 92, 240, 72), "TAMAM", "green", true, func(): panel = "", 30)


func _draw_settings(vs: Vector2) -> void:
	var pw := minf(vs.x - 60.0, 560.0)
	var r := Rect2((vs.x - pw) / 2, vs.y * 0.25, pw, 380)
	_panel_bg(r)
	_txt("AYARLAR", Vector2(vs.x / 2, r.position.y + 62), 36, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(r.position.x + 30, r.position.y + 96, pw - 60, 76), "KAMERA: " + ("BİRİNCİ ŞAHIS" if mod.pov else "ÜÇÜNCÜ ŞAHIS"), "blue", true, func(): mod.toggle_pov(), 26)
	_pill(Rect2(r.position.x + 30, r.position.y + 184, pw - 60, 76), "REHBERİ YENİDEN BAŞLAT", "yellow", true, func():
		mod.tutorial_restart()
		panel = "", 24)
	_pill(Rect2(vs.x / 2 - 110, r.end.y - 96, 220, 72), "KAPAT", "grey", true, func(): panel = "", 28)


func _draw_vote(vs: Vector2) -> void:
	var pw := minf(vs.x - 60.0, 640.0)
	var px := (vs.x - pw) / 2.0
	var pol := mod.politics
	var r := Rect2(px, vs.y * 0.22, pw, 130 + _vote_cands.size() * 96)
	_panel_bg(r)
	_txt("OY VER · " + _mmss(pol.vote_t), Vector2(vs.x / 2, r.position.y + 64), 36, C_BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	var y := r.position.y + 96
	for id in _vote_cands:
		var a := pol.actor(id)
		var label := ("SEN" if id == 0 else String(a["name"]).to_upper()) + ("  (BAŞKAN)" if pol.is_president(id) else "")
		var chosen: bool = pol.player_vote == id
		_pill(Rect2(px + 26, y, pw - 52, 82), label + ("  · OYUN" if chosen else ""), "yellow" if chosen else "blue", true, func(): pol.vote(id), 28)
		y += 96


func _draw_result(vs: Vector2) -> void:
	var pw := minf(vs.x - 60.0, 640.0)
	var px := (vs.x - pw) / 2.0
	var total := 0
	for r in _result:
		total += int(r["votes"])
	var rr := Rect2(px, vs.y * 0.22, pw, 120 + _result.size() * 72)
	_panel_bg(rr)
	_txt("SEÇİM SONUCU", Vector2(vs.x / 2, rr.position.y + 60), 36, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var y := rr.position.y + 90
	var k := clampf((4.5 - _result_t) / 1.2, 0.0, 1.0)
	for i in _result.size():
		var r: Dictionary = _result[i]
		var frac := float(r["votes"]) / maxf(1.0, total)
		draw_rect(Rect2(px + 26, y, (pw - 52) * frac * k, 54), C_GOLD if i == 0 else C_BLUE)
		var nm := "SEN" if int(r["id"]) == 0 else String(r["name"]).to_upper()
		_txt("%s  %%%d" % [nm, int(round(frac * 100))], Vector2(px + 40, y + 40), 26, C_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 8)
		y += 72


func _draw_admin(vs: Vector2) -> void:
	var pol := mod.politics
	var wide := vs.x > vs.y
	var pw := minf(vs.x - 40.0, 1100.0 if wide else 680.0)
	var px := (vs.x - pw) / 2.0
	var top := 120.0
	_panel_bg(Rect2(px, top, pw, vs.y - top - 30))
	_txt("BAŞKANLIK MAKAMI", Vector2(vs.x / 2, top + 54), 34, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var colw := (pw - 60) / 2.0 if wide else pw - 40
	var x1 := px + 20
	var y := top + 90
	_txt("GÜNÜN YASASI" + ("" if pol.law_cd <= 0.0 else " · " + _mmss(pol.law_cd)), Vector2(x1, y), 20, Color(C_TEXT, 0.7))
	y += 10
	for i in SokakPolitics.LAWS.size():
		var lw: Dictionary = SokakPolitics.LAWS[i]
		var cur: bool = String(lw["id"]) == String(pol.law["id"])
		_pill(Rect2(x1, y, colw, 56), String(lw["text"]).to_upper(), "red" if cur else "blue", pol.law_cd <= 0.0 and not cur, func(): pol.set_law(0, i), 19)
		y += 62
	var x2 := (px + 40 + colw) if wide else x1
	var y2 := (top + 90) if wide else y + 12
	_txt("ŞAFAK OPERASYONU (EN FAZLA 3)" + ("" if pol.op_cd <= 0.0 else " · " + _mmss(pol.op_cd)), Vector2(x2, y2), 20, Color(C_TEXT, 0.7))
	y2 += 10
	for a in pol.actors:
		var id: int = a["id"]
		if id == 0:
			continue
		var sel: bool = _selected.has(id)
		var jailed: bool = a["jail"] > 0.0
		var info := "%s · N%d" % [String(a["name"]).to_upper(), int(a["nufuz"])]
		if jailed: info += " · İÇERİDE"
		_pill(Rect2(x2, y2, colw - 170, 52), info, "yellow" if sel else "blue", not jailed and pol.op_cd <= 0.0, func():
			if _selected.has(id): _selected.erase(id)
			elif _selected.size() < 3: _selected.append(id), 18)
		_pill(Rect2(x2 + colw - 160, y2, 160, 52), "KAYYUM" + ("" if pol.kayyum_cd <= 0.0 else " " + _mmss(pol.kayyum_cd)), "red", pol.kayyum_cd <= 0.0 and a["kayyum"] <= 0.0, func(): pol.kayyum(0, id), 18)
		y2 += 58
	_pill(Rect2(x2, y2 + 6, colw, 64), "OPERASYONU BAŞLAT (%d/3)" % _selected.size(), "blue", not _selected.is_empty() and pol.op_cd <= 0.0, func():
		pol.dawn_op(0, _selected.duplicate())
		_selected.clear(), 24)
	_pill(Rect2(vs.x / 2 - 110, vs.y - 110, 220, 64), "KAPAT", "grey", true, func(): panel = "", 26)
