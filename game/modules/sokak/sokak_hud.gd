class_name SokakHud
extends Control
## Kural Dışı 3D · Absürdiye göstergesi: "Manşet" tarzı (A3.1, kullanıcı seçimi C).
## Krem kâğıt, siyah mürekkep, kırmızı mühür. Ekranın mümkün olduğunca azını kaplar:
## üstte tek satırlık manşet şeridi + ince yasa bandı (~%9), gerisi oyun.
## Kontroller A2.1'deki gibi: fiziksel ölçek, sabit joystick, bağlamsal ana düğme (kırmızı mühür).

const F_HEAD := preload("res://assets/fonts/Anton-Regular.ttf")
const F_BODY := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const UI := "res://assets/kenney/ui/"
const PAPER := Color(0.953, 0.925, 0.867)
const INK := Color(0.07, 0.07, 0.07)
const RED := Color(0.70, 0.07, 0.12)
const GREEN := Color(0.12, 0.45, 0.22)
const GOLD := Color(0.85, 0.62, 0.05)
const BASE_MM := 13.0
const STRIP_H := 78.0
const BAND_H := 28.0
const JOY_R := 115.0

var mod: SokakModule
var joy := Vector2.ZERO
var panel := ""            # "" | "vote" | "result" | "admin" | "settings" | "card"
var last_look_t := -99.0
var dpi_override := 0.0
var ui_scale := 1.0
var safe_top := 0.0
var safe_side := 0.0
var card_title := ""
var card_body := ""
var trends_open := false
var kurum := ""            # açık kurum paneli
var ev_unlocked := false   # gizli oda şifresi girildi mi
var keypad := ""
var admin_tab := "yasa"

var _icons := {}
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
var _hits: Array = []
var _base := Transform2D.IDENTITY
var _tap_lp := Vector2.ZERO
var _cards: Array = []
var eylem_acik_t := 0.0
var gorev_acik_t := 6.0
var _last_gorev := ""
var map_sel := Vector3.INF          # tam haritada seçilen nokta
const MM := 200.0                   # mini harita boyu (UI birimi)
const MM_R := 150.0                 # mini harita yarıçapı (metre)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in ["target", "exit", "arrowUp", "musicOn", "gear", "exclamation", "star", "car", "fightFist", "flag", "pointer", "question"]:
		_icons[n] = load(UI + "ic_%s.png" % n)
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


func _vs() -> Vector2:
	return (get_viewport_rect().size - Vector2(safe_side * 2.0, safe_top)) / ui_scale


func _to_local(p: Vector2) -> Vector2:
	return (p - _off()) / ui_scale


func _top() -> float:
	return STRIP_H + BAND_H   # manşet + yasa bandının altı


# --- Düzen -------------------------------------------------------------------------------------
func _joy_center(vs: Vector2) -> Vector2:
	return Vector2(160, vs.y - 175)


func context() -> Dictionary:
	var p := mod.player if mod else null
	if p == null:
		return {"label": "TUT", "icon": "fightFist", "on": false}
	if mod.riding():
		return {"label": "İN", "icon": "exit", "on": mod.transit.can_exit()}
	if p.vehicle != null:
		var tank: bool = p.vehicle is SokakVehicle and (p.vehicle as SokakVehicle).kind == "tank"
		return {"label": "ATEŞ" if tank else "KORNA", "icon": "target" if tank else "exclamation", "on": true}
	if p.held != null:
		return {"label": "AT", "icon": "target", "on": true}
	var la := mod.location_action() if mod.politics.actors.size() > 0 and panel == "" else {}
	if not la.is_empty():
		var sh := String(la.get("short", String(la["label"]).split(" · ")[0]))
		return {"label": sh, "icon": "exclamation", "on": true, "pulse": true, "detail": String(la["label"])}
	if mod.nearby_vehicle() != null:
		return {"label": "BİN", "icon": "car", "on": true}
	return {"label": "TUT", "icon": "fightFist", "on": mod.nearby_holdable()}


func _buttons() -> Dictionary:
	var vs := _vs()
	var ctx := context()
	var b := {}
	b["main"] = {"c": Vector2(vs.x - 135, vs.y - 165), "r": 100.0, "label": ctx["label"], "icon": ctx["icon"], "on": ctx["on"], "seal": true,
		"pulse": ctx.get("pulse", false), "detail": ctx.get("detail", "")}
	var mr0 := _mm_rect(vs)
	var gy := mr0.end.y + 64
	var gx := vs.x - 36
	if _landscape(vs):   # yatay: ayar ve inşa haritanın solunda
		gy = mr0.position.y + 30
		gx = mr0.position.x - 40
	if mod != null and mod.riding():
		b["hizlan"] = {"c": Vector2(vs.x - 320, vs.y - 105), "r": 70.0, "label": "×8" if mod.transit.ride_hiz <= 1.0 else "YAVAŞ", "icon": "arrowUp", "on": true, "warn": mod.transit.ride_hiz > 1.0}
		return b
	var in_car: bool = mod != null and mod.player != null and mod.player.vehicle != null
	if in_car:
		b["ride"] = {"c": Vector2(vs.x - 320, vs.y - 105), "r": 70.0, "label": "İN", "icon": "exit", "on": true}
	else:
		b["jump"] = {"c": Vector2(vs.x - 320, vs.y - 105), "r": 70.0, "label": "ZIPLA", "icon": "arrowUp", "on": true}
		var law_d: bool = mod != null and mod.politics.actors.size() > 0 and mod.politics.law["id"] == "dans"
		if not ctx.get("pulse", false):   # konumdaki iş varken EYLEM gizlenir (detay bandına yer)
			b["dance"] = {"c": Vector2(vs.x - 300, vs.y - 250) if _landscape(vs) else Vector2(vs.x - 110, vs.y - 345), "r": 54.0, "label": "EYLEM", "icon": "star", "on": true, "warn": law_d or eylem_acik_t > 0.0}
	# A6 · Q2: ayar ve inşa MENÜ'de; burada düğme yok
	return b


func _politic_pill() -> Dictionary:
	if mod == null or mod.politics.actors.size() == 0 or mod.politics.actor(0)["jail"] > 0.0 or mod.tutorial_active():
		return {}
	var pol := mod.politics
	var r := Rect2(14, _top() + 118, 190, 62)
	if pol.is_president(0):
		return {"r": r, "label": "YÖNETİM", "id": "admin"}
	if pol.coup_actor == 0:
		return {}
	if pol.can_coup(0):
		return {"r": r, "label": "DARBE", "id": "coup"}
	if pol.can_candidate(0):
		return {"r": r, "label": "ADAY OL", "id": "cand"}
	return {}


func _trend_rect(vs: Vector2) -> Rect2:
	return Rect2(vs.x - 150, _top() + 10, 136, 40)


# --- Girdi -------------------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if mod == null or mod.is_finished() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		var lp := _to_local(e.position)
		if e.pressed:
			_tap_lp = lp
			if panel != "" and panel != "result":
				for h in _hits:
					if (h[0] as Rect2).has_point(lp):
						(h[1] as Callable).call()
						break
				get_viewport().set_input_as_handled()
				return
			for h in _hits:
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
			var in_joy := lp.x < vs.x * 0.5 and lp.y > vs.y * 0.35 and _joy_idx < 0
			if mod.in_tank() and not in_joy:
				mod.tank_tap(e.position)
				get_viewport().set_input_as_handled()
				return
			if in_joy:
				_joy_idx = e.index
				_joy_pos = lp
				_update_joy()
				get_viewport().set_input_as_handled()
			elif lp.x >= vs.x * 0.5 and lp.y > _top() + 60 and _look_idx < 0:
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


func _update_joy() -> void:
	var c := _joy_center(_vs())
	var v := (_joy_pos - c) / JOY_R
	if v.length() > 2.2:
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
		"hizlan": mod.hizlan()
		"dance":
			eylem_acik_t = 0.0 if eylem_acik_t > 0.0 else 3.5
		"ride": mod.toggle_vehicle()
		"cand": mod.player_candidate()
		"coup": mod.player_coup()
		"build": mod.toggle_build()
		"gear":
			panel = "settings"
			_release_joy()
		"admin":
			if mod.politics.is_president(0):
				panel = "admin"
				_selected.clear()
				_release_joy()


func _release_joy() -> void:
	joy = Vector2.ZERO
	_joy_idx = -1


# --- Dışarıdan çağrılanlar ----------------------------------------------------------------------
func toast(text: String, color: Color) -> void:
	_toasts.push_front({"text": text, "color": color, "life": 2.2})
	if _toasts.size() > 1:
		_toasts.resize(1)


func pop_number(pos: Vector3, v: int, law: bool, text := "") -> void:
	var tx := text if text != "" else "+" + SokakModule.fmt_views(v) + (" YASAK" if law else "")
	var col := Color(0.6, 1, 0.6) if text != "" else (Color(1, 0.45, 0.55) if law else Color(1, 0.98, 0.92))
	_pops.append({"pos": pos + Vector3(randf_range(-0.6, 0.6), 2.2, 0), "text": tx, "color": col, "life": 1.1, "size": 30 + mini(v / 1500, 24)})


## A6 · Q3: vuruş flaşı: 0,25 sn, ~%20 opak (game-feel: kısa, ışığa duyarlılık sınırının altında).
func flash_kisa(c: Color) -> void:
	if _flash_t > 0.3:
		return   # uzun manşet flaşını ezme
	_flash_t = 0.25
	_flash_c = c
	_flash_text = ""


func flash(c: Color, text: String) -> void:
	_flash_t = 1.6
	_flash_c = c
	_flash_text = text


## A5.1 · Z15: kartlar oyunu durdurmaz; altta küçük ve sıralı gösterilir.
func show_card(title: String, body: String) -> void:
	_cards.append({"title": title, "body": body, "life": 4.5})
	card_title = title
	card_body = body


func open_vote(cands: Array) -> void:
	_vote_cands = cands
	if mod.politics.actor(0)["jail"] > 0.0:
		toast("SEÇİM BAŞLADI · HAPİSTESİN, OY YOK", Color(1, 0.4, 0.3))
		return
	panel = "vote"
	_release_joy()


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
	gorev_acik_t = maxf(0.0, gorev_acik_t - delta)
	eylem_acik_t = maxf(0.0, eylem_acik_t - delta)
	if not _cards.is_empty():
		_cards[0]["life"] -= delta
		if _cards[0]["life"] <= 0.0:
			_cards.pop_front()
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
## Başlık yazısı (Anton). outline > 0: koyu kontur (harita üstünde okunurluk için).
func _h(s: String, at: Vector2, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0, oc := INK) -> void:
	_draw_text(F_HEAD, s, at, size, c, align, outline, oc)


## Küçük yazı (Barlow Condensed).
func _b(s: String, at: Vector2, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0, oc := INK) -> void:
	_draw_text(F_BODY, s, at, size, c, align, outline, oc)


func _draw_text(f: Font, s: String, at: Vector2, size: int, c: Color, align: HorizontalAlignment, outline: int, oc: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= w / 2
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= w
	if outline > 0:
		draw_string_outline(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(oc, c.a))
	draw_string(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _w(f: Font, s: String, size: int) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _star(c: Vector2, r: float, col: Color, outline := INK) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, outline, 2.0)


## Döndürülmüş çizim (mühür ve damgalar için).
func _rot(center: Vector2, ang: float) -> void:
	draw_set_transform_matrix(_base * Transform2D(ang, center) * Transform2D(0.0, -center))


func _unrot() -> void:
	draw_set_transform_matrix(_base)


## Gazete kupürü: krem kâğıt, siyah çerçeve, kayık gölge.
func _clip(r: Rect2, shadow := 5.0) -> void:
	draw_rect(Rect2(r.position + Vector2(shadow, shadow), r.size), Color(INK, 0.85))
	draw_rect(r, PAPER)
	draw_rect(r, INK, false, 2.5)


## Düğme: "ink" siyah dolgu, "red" kırmızı dolgu, "paper" krem dolgu (siyah çerçeve).
func _pill(r: Rect2, text: String, style: String, enabled: bool, on_tap: Callable, size := 26) -> void:
	var fill := PAPER
	var fg := INK
	match style:
		"red": fill = RED; fg = PAPER
		"ink": fill = INK; fg = PAPER
		"green": fill = GREEN; fg = PAPER
	if not enabled:
		fill = fill.lerp(Color(0.6, 0.6, 0.6), 0.55)
		fg = Color(fg, 0.6)
	draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Color(INK, 0.7 if enabled else 0.25))
	draw_rect(r, fill)
	draw_rect(r, INK, false, 2.5)
	var tw := _w(F_HEAD, text, size)
	var sz := size if tw < r.size.x - 16 else int(size * (r.size.x - 16) / tw)
	_h(text, Vector2(r.get_center().x, r.get_center().y + sz * 0.36), sz, fg, HORIZONTAL_ALIGNMENT_CENTER)
	if enabled:
		_hits.append([r, on_tap])


func _icon(name: String, c: Vector2, size: float, col: Color) -> void:
	var it: Texture2D = _icons.get(name)
	if it:
		draw_texture_rect(it, Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size)), false, col)


## Yuvarlak düğme: ana düğme kırmızı mühür; diğerleri krem kâğıt + siyah çerçeve.
func _round_btn(b: Dictionary, down: bool) -> void:
	var c: Vector2 = b["c"]
	var r: float = b["r"] * (0.93 if down else 1.0)
	var on: bool = b["on"]
	var label: String = b["label"]
	if b.get("seal", false):
		if b.get("pulse", false):
			var k := fmod(_t * 1.6, 1.0)
			draw_arc(c, r + 6 + k * 34, 0, TAU, 64, Color(RED, 1.0 - k), 8.0 * (1.0 - k) + 2.0)
		var det := String(b.get("detail", ""))
		if det != "":
			var dw := _w(F_HEAD, det, 22) + 26
			var dx := minf(c.x - dw / 2, _vs().x - dw - 10)
			draw_rect(Rect2(dx, c.y - r - 64, dw, 38), INK)
			_h(det, Vector2(dx + dw / 2, c.y - r - 36), 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		draw_circle(c + Vector2(4, 5), r, Color(INK, 0.6))
		draw_circle(c, r, RED if on else RED.lerp(Color(0.55, 0.5, 0.5), 0.6))
		draw_arc(c, r - 9, 0, TAU, 64, PAPER, 3.0)
		draw_arc(c, r - 15, 0, TAU, 64, Color(PAPER, 0.6), 1.5)
		_icon(b["icon"], c + Vector2(0, -r * 0.14), r * 0.82, PAPER)
		var ls := int(r * 0.3)
		if _w(F_HEAD, label, ls) > r * 1.5:
			ls = int(ls * r * 1.5 / _w(F_HEAD, label, ls))
		_h(label, c + Vector2(0, r * 0.58), ls, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var warn: bool = b.get("warn", false)
	draw_circle(c + Vector2(3, 4), r, Color(INK, 0.55))
	draw_circle(c, r, PAPER)
	draw_arc(c, r - 1.5, 0, TAU, 48, RED if warn else INK, 4.0)
	var has_label := label != ""
	_icon(b["icon"], c + Vector2(0, -r * 0.14 if has_label else 0.0), r * (0.8 if has_label else 1.05), RED if warn else INK)
	if has_label:
		_b(label, c + Vector2(0, r * 0.62), int(clampf(r * 0.34, 15, 26)), RED if warn else INK, HORIZONTAL_ALIGNMENT_CENTER)


func _mmss(sec: float) -> String:
	var s := int(ceil(maxf(sec, 0.0)))
	return "%d:%02d" % [s / 60, s % 60]


func _project(wp: Vector3) -> Vector2:
	return _to_local(mod.cam.unproject_position(wp))


# --- Çizim ---------------------------------------------------------------------------------------
func _draw() -> void:
	if mod == null:
		return
	_hits.clear()
	var vs := _vs()
	var pol := mod.politics
	var have_pol := pol.actors.size() > 0
	var full := get_viewport_rect().size
	# Kovalanırken kızaran kenar (ölçeksiz)
	if mod.stars > 0:
		var a := 0.12 + 0.1 * sin(_t * 8.0) + mod.stars * 0.05
		for i in 8:
			var w := 8.0 + i * 10.0
			var c := Color(0.85, 0.05, 0.05, a * (1.0 - i / 8.0) * 0.5)
			draw_rect(Rect2(0, 0, w, full.y), c); draw_rect(Rect2(full.x - w, 0, w, full.y), c)
	# Manşet şeridi ve yasa bandı (tam genişlik, çentik payı dahil)
	var sh := (STRIP_H + BAND_H) * ui_scale + safe_top
	draw_rect(Rect2(0, 0, full.x, safe_top + STRIP_H * ui_scale), PAPER)
	draw_rect(Rect2(0, safe_top + STRIP_H * ui_scale, full.x, BAND_H * ui_scale), INK)
	draw_rect(Rect2(0, sh, full.x, 2.0 * ui_scale), Color(INK, 0.35))
	_base = Transform2D(0.0, Vector2(ui_scale, ui_scale), 0.0, _off())
	draw_set_transform_matrix(_base)
	_masthead(vs, have_pol)
	# Yasa bandı
	if have_pol:
		var kn := mod.meclis.kanunlar.size()
		_h("YASA: " + String(pol.law["text"]).to_upper() + (" · +%d KANUN" % kn if kn > 0 else ""), Vector2(vs.x / 2, STRIP_H + 21), 17, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	# Şeridin altı: canlı video, nüfuz/takipçi çipi, gündem, siyasi damga
	_under_strip(vs, have_pol)
	if have_pol: _rakip_satiri(vs)
	_online_cip(vs)
	# Açılış: gazetenin ilk sayısı
	var el: float = mod._t   # modülün kendi saati: yalnızca oyunun ilk 4 saniyesi
	if el < 4.0 and have_pol and not mod.tutorial_active():
		_front_page(vs, clampf(minf(el / 0.3, (4.0 - el) / 0.4), 0.0, 1.0))
	# Hedef oku, darbe rehberi, hapis, rehber
	var obj := mod.objective()
	if not obj.is_empty() and mod.cam:
		_objective_arrow(obj["pos"], obj["label"], vs)
	if panel == "" and mod.player and not mod.tutorial_active() and not mod.in_house and not mod.baskin_kamera():
		_minimap(vs)
	_transit_info(vs)
	if mod.politics.actors.size() > 0:
		_oylama_bandi(vs)
	if have_pol and pol.coup_actor == 0:
		_coup_guide(vs)
	if have_pol and pol.actor(0)["jail"] > 0.0:
		draw_rect(Rect2(0, vs.y * 0.6, vs.x, 70), INK)
		_h("NEZARETHANEDESİN · " + _mmss(pol.actor(0)["jail"]), Vector2(vs.x / 2, vs.y * 0.6 + 47), 30, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if mod.tutorial_active() and panel == "":
		_tutorial_box(vs)
	elif panel == "" and not _cards.is_empty():
		_card_strip(vs)
	# Uyarılar (siyah bant üstünde krem yazı)
	var ty := _top() + _mms(vs) + 120
	for t2 in _toasts:
		var al := clampf(float(t2["life"]) / 0.4, 0.0, 1.0)
		var tx: String = t2["text"]
		var tw := _w(F_HEAD, tx, 24) + 28
		var r := Rect2(vs.x / 2 - tw / 2, ty - 28, tw, 38)
		draw_rect(r, Color(INK, 0.85 * al))
		draw_rect(Rect2(r.position, Vector2(6, r.size.y)), Color(t2["color"], al))
		_h(tx, Vector2(vs.x / 2 + 3, ty), 24, Color(PAPER, al), HORIZONTAL_ALIGNMENT_CENTER)
		ty += 46
	# Yüzen sayılar
	if mod.cam:
		for p in _pops:
			var wp: Vector3 = p["pos"]
			if mod.cam.is_position_behind(wp):
				continue
			var al2 := clampf(float(p["life"]) / 0.4, 0.0, 1.0)
			_h(p["text"], _project(wp), int(p["size"]), Color(p["color"], al2), HORIZONTAL_ALIGNMENT_CENTER, 8)
	# Otomatik nişan
	if mod.player and mod.player.auto_target != null and is_instance_valid(mod.player.auto_target) and mod.cam:
		var tp: Vector3 = mod.player.auto_target.global_position + Vector3(0, 1.0, 0)
		if not mod.cam.is_position_behind(tp):
			var sp2 := _project(tp)
			var rr := 24.0 + 4.0 * sin(_t * 10.0)
			draw_arc(sp2, rr, 0, TAU, 32, RED, 4.0)
			draw_arc(sp2, rr - 7, 0, TAU, 32, Color(PAPER, 0.8), 2.0)
	# Tank: dokunulan hedef
	if mod.in_tank() and mod.cam:
		if mod._tap_mark_t > 0.0 and not mod.cam.is_position_behind(mod.tap_mark):
			var mp := _project(mod.tap_mark)
			var k4 := mod._tap_mark_t / 1.2
			draw_arc(mp, 30.0 + (1.0 - k4) * 20.0, 0, TAU, 32, Color(RED, k4), 5.0)
			draw_line(mp + Vector2(-16, -16), mp + Vector2(16, 16), Color(RED, k4), 5.0)
			draw_line(mp + Vector2(-16, 16), mp + Vector2(16, -16), Color(RED, k4), 5.0)
		_b("VURMAK İSTEDİĞİN YERE DOKUN", Vector2(vs.x / 2, _top() + 120), 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 6)
	if mod.pov and panel == "":
		draw_circle(vs / 2, 5, PAPER)
		draw_arc(vs / 2, 16, 0, TAU, 32, Color(PAPER, 0.7), 3.0)
	# Joystick ve düğmeler
	if panel == "" or panel == "result":
		var jc := _joy_center(vs)
		draw_circle(jc, JOY_R, Color(PAPER, 0.35))
		draw_arc(jc, JOY_R, 0, TAU, 56, INK, 4.0)
		draw_arc(jc, JOY_R - 10, 0, TAU, 56, Color(INK, 0.35), 1.5)
		draw_circle(jc + joy * JOY_R * 0.75 + Vector2(3, 4), 44, Color(INK, 0.4))
		draw_circle(jc + joy * JOY_R * 0.75, 44, INK if _joy_idx >= 0 else Color(INK, 0.75))
		var bs := _buttons()
		for k in bs:
			_round_btn(bs[k], _btn_down.has(k))
		if eylem_acik_t > 0.0 and bs.has("dance"):
			_eylem_satiri(vs, bs["dance"]["c"])
	_b("FPS %d" % Engine.get_frames_per_second(), Vector2(18, vs.y - 12), 15, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_LEFT, 4)
	if _flash_t > 0.0:
		var fa := clampf(_flash_t / 0.6, 0.0, 1.0)
		if mod.his_acik:
			draw_rect(Rect2(Vector2(-200, -200), vs + Vector2(400, 400)), Color(_flash_c, 0.5 * fa))
		var fw := _w(F_HEAD, _flash_text, 48) + 50
		draw_rect(Rect2(vs.x / 2 - fw / 2, vs.y * 0.42, fw, 70), Color(INK, fa))
		_h(_flash_text, Vector2(vs.x / 2, vs.y * 0.42 + 55), 48, Color(PAPER, fa), HORIZONTAL_ALIGNMENT_CENTER)
	match panel:
		"vote": _draw_vote(vs)
		"result": _draw_result(vs)
		"admin": _draw_admin(vs)
		"settings": _draw_settings(vs)
		"card": _draw_card(vs)
		"ev": _draw_ev(vs)
		"kurum": _draw_kurum(vs)
		"harita": _draw_harita(vs)
		"menu": _draw_menu(vs)
		"oda": _draw_oda(vs)
		"meclis": _draw_meclis(vs)
	draw_set_transform(Vector2.ZERO)


## Tek satırlık manşet: izlenme | başkan + seçim | süre + yıldız.
func _masthead(vs: Vector2, have_pol: bool) -> void:
	_b("İZLENME", Vector2(14, 22), 15, RED)
	_h(SokakModule.fmt_views(mod.views), Vector2(14, 64), 38, INK)
	_h(_mmss(mod.time_left), Vector2(vs.x - 14, 46), 32, RED if mod.time_left <= 30 else INK, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		var filled := i < mod.stars
		_star(Vector2(vs.x - 70 + i * 22, 62), 8.5 * (1.0 + (0.15 * sin(_t * 10.0) if filled else 0.0)), RED if filled else Color(INK, 0.12), INK if filled else Color(INK, 0.35))
	if not have_pol:
		return
	var pol := mod.politics
	var cx := vs.x / 2
	_b("BAŞKAN", Vector2(cx, 20), 14, Color(INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	var pname := "SEN" if pol.is_president(0) else pol.president_name().to_upper()
	_h(pname, Vector2(cx, 48), 24, RED if pol.is_president(0) else INK, HORIZONTAL_ALIGNMENT_CENTER)
	var to_el := pol.next_election - pol.elapsed
	var etxt := "SEÇİME " + _mmss(to_el) if not pol.voting else "OYLAMA · " + _mmss(pol.vote_t)
	_b(etxt, Vector2(cx, 70), 16, RED if to_el < SokakPolitics.ANNOUNCE_BEFORE or pol.voting else Color(INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	# İnce dikey ayraçlar
	draw_line(Vector2(cx - 120, 12), Vector2(cx - 120, STRIP_H - 10), Color(INK, 0.25), 1.5)
	draw_line(Vector2(cx + 120, 12), Vector2(cx + 120, STRIP_H - 10), Color(INK, 0.25), 1.5)


var _kart_alt := 0.0


## A6.1 · S14: "SANA KARŞI: <rakip> · <plan>" (görev kartının altında, kırmızı şerit).
func _rakip_satiri(vs: Vector2) -> void:
	var pol := mod.politics
	if pol == null or pol.rakip < 0 or pol.rakip_plan == "" or mod.tutorial_active():
		return
	var y := maxf(_kart_alt, _top() + 48) + 8
	var maxw := vs.x - _mms(vs) - 48 - (60.0 if _landscape(vs) else 0.0)
	var tx := "SANA KARŞI: %s · %s" % [String(pol.actor(pol.rakip)["name"]).to_upper(), pol.rakip_plan]
	var fs := 19
	if _w(F_HEAD, tx, fs) > maxw - 24: fs = int(fs * (maxw - 24) / _w(F_HEAD, tx, fs))
	var w := minf(maxw, _w(F_HEAD, tx, fs) + 24)
	draw_rect(Rect2(14, y, w, 32), Color(RED, 0.92))
	_h(tx, Vector2(26, y + 23), fs, PAPER)


## B1 · Online oda paneli: aç, kodla katıl (tuş takımı), oyuncular, ayrıl.
var oda_giris := false
var oda_kod := ""


func _draw_oda(vs: Vector2) -> void:
	var pw := minf(vs.x - 40.0, 560.0)
	var px := (vs.x - pw) / 2
	var d := mod.net_durum()
	var h := 600.0 if oda_giris else 470.0
	var r := Rect2(px, minf(_top() + 30, vs.y - h - 20), pw, h)
	_sheet(r, "ONLINE ODA")
	var y := r.position.y + 96
	var bw := (pw - 58) / 2.0
	if oda_giris and d in ["", "hata"]:
		_b("ARKADAŞININ EKRANINDAKİ ODA KODU", Vector2(px + pw / 2, y), 18, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
		_h(oda_kod if oda_kod != "" else "····", Vector2(px + pw / 2, y + 62), 56, RED if oda_kod != "" else Color(INK, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
		y += 86
		var kw := (pw - 48 - 2 * 10) / 3.0
		var tuslar := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "SİL", "0", "."]
		for i in tuslar.size():
			var tx: String = tuslar[i]
			var rr := Rect2(px + 24 + (i % 3) * (kw + 10), y + (i / 3) * 62, kw, 54)
			_pill(rr, tx, "paper", true, func():
				if tx == "SİL": oda_kod = oda_kod.left(maxi(0, oda_kod.length() - 1))
				elif oda_kod.length() < 15: oda_kod += tx, 28)
		y += 4 * 62 + 6
		_pill(Rect2(px + 24, y, bw, 58), "GERİ", "ink", true, func(): oda_giris = false, 22)
		_pill(Rect2(px + 34 + bw, y, bw, 58), "BAĞLAN", "red", oda_kod.length() >= 3, func():
			mod.oda_katil(oda_kod)
			oda_giris = false, 24)
		return
	match d:
		"", "hata":
			if d == "hata":
				_b(mod.net.son_hata, Vector2(px + pw / 2, y), 19, RED, HORIZONTAL_ALIGNMENT_CENTER)
			_b("AYNI WI-FI'DAKİ ARKADAŞLARINLA AYNI ŞEHİR", Vector2(px + pw / 2, y + 34), 18, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
			_b("BOŞ KOLTUKLARI BOTLAR DOLDURUR", Vector2(px + pw / 2, y + 62), 18, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
			y += 90
			_pill(Rect2(px + 24, y, pw - 48, 72), "ODA AÇ", "red", true, func(): mod.oda_ac(), 30)
			y += 84
			_pill(Rect2(px + 24, y, pw - 48, 72), "ODAYA KATIL (KOD)", "paper", true, func():
				oda_giris = true
				oda_kod = "", 26)
		"baglaniyor":
			_h("BAĞLANIYOR" + ".".repeat(int(_t * 2.0) % 4), Vector2(px + pw / 2, y + 60), 36, INK, HORIZONTAL_ALIGNMENT_CENTER)
			_b("KOD " + mod.net.kod, Vector2(px + pw / 2, y + 100), 20, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
			y += 170
			_pill(Rect2(px + 24, y, pw - 48, 64), "İPTAL", "ink", true, func(): mod.oda_ayril(), 24)
		"host", "istemci":
			_b("ODA KODU" if d == "host" else "ODADASIN · KOD", Vector2(px + pw / 2, y), 18, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
			_h(mod.net.kod, Vector2(px + pw / 2, y + 66), 64, RED, HORIZONTAL_ALIGNMENT_CENTER)
			y += 96
			if d == "host":
				_b("ARKADAŞIN: MENÜ → ONLINE ODA → ODAYA KATIL", Vector2(px + pw / 2, y), 17, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
			y += 30
			var ol: Array = mod.net.oyuncular()
			_b("OYUNCULAR (%d) · KALANI BOT" % ol.size(), Vector2(px + 24, y), 17, RED)
			for o in ol:
				y += 28
				_b("● " + String(o), Vector2(px + 24, y), 19, GREEN)
			_pill(Rect2(px + 24, r.end.y - 84, bw, 60), "ODAYI KAPAT" if d == "host" else "AYRIL", "red", true, func(): mod.oda_ayril(), 22)
	_pill(Rect2(px + 34 + bw, r.end.y - 84, bw, 60), "KAPAT", "ink", true, func(): panel = "", 22)


## Online iken küçük yeşil çip: kaç kişi, kod.
func _online_cip(vs: Vector2) -> void:
	var d := mod.net_durum()
	if not d in ["host", "istemci"]:
		return
	var tx := "ONLINE · %d KİŞİ · KOD %s" % [mod.net.oyuncular().size(), mod.net.kod]
	var w := _w(F_BODY, tx, 16) + 20
	var y := vs.y - 44.0
	var x := (vs.x - w) / 2.0
	draw_rect(Rect2(x, y, w, 26), Color(GREEN, 0.9))
	_b(tx, Vector2(x + 10, y + 19), 16, PAPER)


## Şeridin hemen altındaki küçük kupürler.
func _under_strip(vs: Vector2, have_pol: bool) -> void:
	_kart_alt = 0.0
	var y := _top() + 10
	var x := 14.0
	if mod.live > 0:
		var tx := "CANLI +" + SokakModule.fmt_views(mod.live)
		var w := _w(F_HEAD, tx, 18) + 34
		draw_rect(Rect2(x, y, w, 30), RED)
		draw_circle(Vector2(x + 13, y + 15), 5, Color(PAPER, 0.5 + 0.5 * sin(_t * 9.0)))
		_h(tx, Vector2(x + 24, y + 23), 18, PAPER)
		var k := clampf(mod.calm / SokakModule.CALM_SECONDS, 0.0, 1.0)
		draw_rect(Rect2(x, y + 30, w * k, 4), GREEN)
		x += w + 8
	if have_pol:
		var me := mod.politics.actor(0)
		var tx2 := "NÜFUZ %d · TAKİPÇİ %d · %d P" % [int(me["nufuz"]), int(mod.followers.get(0, 0)), int(me["para"])]
		if me["kayyum"] > 0.0:
			tx2 += " · KAYYUM " + _mmss(me["kayyum"])
		var w2 := _w(F_BODY, tx2, 18) + 16
		draw_rect(Rect2(x, y, w2, 30), Color(PAPER, 0.9))
		draw_rect(Rect2(x, y, w2, 30), INK, false, 1.5)
		_b(tx2, Vector2(x + 8, y + 22), 18, RED if me["kayyum"] > 0.0 else INK)
		# nüfuz çizgisi: 40 aday, 70 darbe
		var nf := clampf(float(me["nufuz"]) / 100.0, 0.0, 1.0)
		draw_rect(Rect2(x, y + 30, w2 * nf, 4), INK)
		for mark in [SokakPolitics.CANDIDATE_AT, SokakPolitics.COUP_AT]:
			draw_rect(Rect2(x + w2 * mark / 100.0 - 1, y + 28, 2, 8), RED)
	# Gündem: küçük damga; dokununca açılır
	var tr := _trend_rect(vs)
	_pill(tr, "MENÜ", "paper", true, func():
		panel = "menu"
		_release_joy(), 20)
	# Görev zinciri ve meslek görevi
	if have_pol and not mod.tutorial_active():
		var cy := _top() + 48
		var car := mod.career() if _cards.is_empty() else {}   # manşet bandı varken görev kartı gizli
		if not car.is_empty():
			var maxw := vs.x - _mms(vs) - 48 - (60.0 if _landscape(vs) else 0.0)
			var ct := "%s %d/%d · %s" % [car["tur"], car["n"], car["of"], car["text"]]
			var hs := 28
			if _w(F_HEAD, ct, hs) > maxw - 20: hs = int(hs * (maxw - 20) / _w(F_HEAD, ct, hs))
			if String(car["text"]) != _last_gorev:
				_last_gorev = String(car["text"])
				gorev_acik_t = 6.0
			var acik := gorev_acik_t > 0.0
			var lines := _wrap(String(car.get("nasil", "")), 21, maxw - 24) if acik else PackedStringArray()
			if not acik:
				hs = mini(hs, 22)
			var ch := (44 if acik else 34) + lines.size() * 25
			_clip(Rect2(14, cy, maxw, ch), 4)
			draw_rect(Rect2(14, cy, 6, ch), RED if car["tur"] == "GÖREV" else GOLD)
			_h(ct, Vector2(28, cy + (33 if acik else 26)), hs, INK)
			for i in lines.size():
				_b(lines[i], Vector2(28, cy + 58 + i * 25), 21, Color(INK, 0.8))
			_hits.append([Rect2(14, cy, maxw, ch), func(): gorev_acik_t = 0.0 if gorev_acik_t > 0.0 else 6.0])
			_kart_alt = cy + ch
			cy += ch + 8
		if not mod.job_task.is_empty():
			var jm := String(mod.politics.actor(0)["is"])
			var jt := "İŞ · %s: %s" % [String(SokakEconomy.MESLEKLER[jm]["ad"]), String(mod.job_task.get("text", ""))]
			var jw := _w(F_BODY, jt, 18) + 18
			draw_rect(Rect2(14, cy, jw, 28), INK)
			_b(jt, Vector2(23, cy + 21), 18, PAPER)
			cy += 34
		# Süren dönem olayı (kriz, festival): kalan süre, görev kartının altında
		if not mod.olay_aktif.is_empty():
			var oid: String = mod.olay_aktif.keys()[0]
			var ot := "%s · %s" % [String(SokakSohret.OLAYLAR[oid]["baslik"]), _mmss(float(mod.olay_aktif[oid]))]
			var ow := _w(F_HEAD, ot, 20) + 22
			draw_rect(Rect2(14, cy, ow, 32), RED)
			_h(ot, Vector2(25, cy + 25), 20, PAPER)
	# Konum düğmesi (ARSA AL, EVE GİR, kurumlar, rüşvet)
	if mod.build_mode and panel == "":
		_build_ui(vs)
	if mod.in_house and panel == "":
		_ev_ui(vs)
	# Siyasi damga (kırmızı, eğik)
	var pp := _politic_pill()
	if not pp.is_empty() and panel == "":
		var r: Rect2 = pp["r"]
		var c := r.get_center()
		_rot(c, -0.07 + 0.02 * sin(_t * 4.0))
		draw_rect(r, Color(PAPER, 0.92))
		draw_rect(r, RED, false, 4.0)
		draw_rect(r.grow(-7), RED, false, 1.5)
		_h(pp["label"], Vector2(c.x, c.y + 11), 30, RED, HORIZONTAL_ALIGNMENT_CENTER)
		_unrot()


func _front_page(vs: Vector2, k: float) -> void:
	var pw := minf(vs.x - 50.0, 620.0)
	var r := Rect2((vs.x - pw) / 2, vs.y * 0.28, pw, 250)
	draw_set_transform_matrix(_base * Transform2D(0.0, Vector2(1, 1), 0.0, Vector2(0, (1.0 - k) * 30)))
	draw_rect(Rect2(r.position + Vector2(6, 6), r.size), Color(INK, 0.8 * k))
	draw_rect(r, Color(PAPER, k))
	draw_rect(r, Color(INK, k), false, 3.0)
	_h(SokakPolitics.COUNTRY.to_upper() + " GAZETESİ", Vector2(vs.x / 2, r.position.y + 44), 22, Color(RED, k), HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(r.position.x + 20, r.position.y + 58, pw - 40, 3), Color(INK, k))
	draw_rect(Rect2(r.position.x + 20, r.position.y + 64, pw - 40, 1), Color(INK, k))
	_b("GÜNÜN YASASI", Vector2(vs.x / 2, r.position.y + 100), 18, Color(INK, 0.6 * k), HORIZONTAL_ALIGNMENT_CENTER)
	var law := String(mod.politics.law["text"]).to_upper()
	var ls := 40 if _w(F_HEAD, law, 40) < pw - 40 else int(40 * (pw - 40) / _w(F_HEAD, law, 40))
	_h(law, Vector2(vs.x / 2, r.position.y + 156), ls, Color(INK, k), HORIZONTAL_ALIGNMENT_CENTER)
	_b("ŞÖHRET SEVİYE %d · %s" % [mod.sohret_sv, SokakSohret.unvan(mod.sohret_sv)], Vector2(vs.x / 2, r.position.y + 210), 20, Color(RED, k), HORIZONTAL_ALIGNMENT_CENTER)
	_unrot()


func _tutorial_box(vs: Vector2) -> void:
	var st := mod.tutorial_step()
	var pw := minf(vs.x - 40.0, 600.0)
	var y := vs.y * 0.56 if vs.y > vs.x else _top() + 56
	var r := Rect2((vs.x - pw) / 2, y, pw, 96)
	_clip(r)
	_b("REHBER %d/%d" % [st["n"], st["of"]], Vector2(r.position.x + 14, r.position.y + 24), 17, RED)
	_h(String(st["text"]), Vector2(r.get_center().x, r.position.y + 70), 28, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(r.end.x - 92, r.position.y + 8, 82, 30), "ATLA", "paper", true, func(): mod.tutorial_skip(), 16)


func _coup_guide(vs: Vector2) -> void:
	var pol := mod.politics
	var inside := mod.in_palace(mod.player)
	var left := maxf(0.0, SokakPolitics.COUP_HOLD - pol.coup_progress)
	draw_rect(Rect2(0, _top() + 2, vs.x, 40), RED)
	var t := "DARBE 2/2 · ÇEMBERDE KAL %d SN" % int(ceil(left)) if inside else "DARBE 1/2 · OKU İZLE, SARAYDAKİ ALTIN ÇEMBERE GİT"
	_h(t, Vector2(vs.x / 2, _top() + 31), 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if inside:
		var c := vs / 2 + Vector2(0, -40)
		var k := pol.coup_progress / SokakPolitics.COUP_HOLD
		draw_circle(c, 76, Color(PAPER, 0.85))
		draw_arc(c, 88, 0, TAU, 64, INK, 6.0)
		draw_arc(c, 88, -PI / 2, -PI / 2 + TAU * k, 64, RED, 14.0)
		_h("%d" % int(ceil(left)), c + Vector2(0, 26), 72, RED, HORIZONTAL_ALIGNMENT_CENTER)


func _objective_arrow(world_pos: Vector3, label: String, vs: Vector2) -> void:
	var behind := mod.cam.is_position_behind(world_pos)
	var sp := _project(world_pos)
	var margin := Rect2(70, _top() + 190, vs.x - _mms(vs) - 110, maxf(80.0, vs.y - _top() - 520))   # görev kartı ve mini harita dışı
	var lw := _w(F_HEAD, label, 20) + 16
	if not behind and margin.has_point(sp):
		var tip := sp + Vector2(0, -24 + sin(_t * 6.0) * 10.0)
		var tri := PackedVector2Array([tip, tip + Vector2(-26, -42), tip + Vector2(26, -42)])
		draw_colored_polygon(tri, RED)
		tri.append(tri[0])
		draw_polyline(tri, INK, 3.0)
		draw_rect(Rect2(tip.x - lw / 2, tip.y - 76, lw, 28), INK)
		_h(label, Vector2(tip.x, tip.y - 55), 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var dir := sp - vs / 2
	if behind: dir = -dir
	if dir.length() < 1.0: dir = Vector2.UP
	dir = dir.normalized()
	var tx := (margin.size.x / 2) / maxf(absf(dir.x), 0.001)
	var ty := (margin.size.y / 2) / maxf(absf(dir.y), 0.001)
	var p := margin.get_center() + dir * minf(tx, ty)
	var perp := Vector2(-dir.y, dir.x)
	var tri2 := PackedVector2Array([p + dir * 36, p - dir * 12 + perp * 26, p - dir * 12 - perp * 26])
	draw_colored_polygon(tri2, RED)
	tri2.append(tri2[0])
	draw_polyline(tri2, INK, 3.0)
	var lp := p - dir * 58
	draw_rect(Rect2(lp.x - lw / 2, lp.y - 14, lw, 28), INK)
	_h(label, Vector2(lp.x, lp.y + 7), 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER)


# --- Paneller: gazete sayfası --------------------------------------------------------------------
func _sheet(r: Rect2, title: String) -> void:
	draw_rect(Rect2(r.position + Vector2(7, 7), r.size), Color(INK, 0.85))
	draw_rect(r, PAPER)
	draw_rect(r, INK, false, 3.0)
	_h(title, Vector2(r.get_center().x, r.position.y + 50), 32, RED, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(r.position.x + 18, r.position.y + 64, r.size.x - 36, 3), INK)
	draw_rect(Rect2(r.position.x + 18, r.position.y + 70, r.size.x - 36, 1), INK)


func _draw_card(vs: Vector2) -> void:
	var pw := minf(vs.x - 50.0, 600.0)
	var lines := card_body.split("\n")
	var r := Rect2((vs.x - pw) / 2, vs.y * 0.26, pw, 190 + lines.size() * 36)
	_sheet(r, card_title)
	for i in lines.size():
		_b(lines[i], Vector2(vs.x / 2, r.position.y + 110 + i * 36), 24, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(vs.x / 2 - 110, r.end.y - 80, 220, 60), "TAMAM", "red", true, func(): panel = "", 28)


func _draw_settings(vs: Vector2) -> void:
	var pw := minf(vs.x - 50.0, 540.0)
	var r := Rect2((vs.x - pw) / 2, vs.y * 0.2, pw, 492)
	_sheet(r, "AYARLAR")
	_pill(Rect2(r.position.x + 26, r.position.y + 244, pw - 52, 64), "SARSINTI · FLAŞ: " + ("AÇIK" if mod.his_acik else "KAPALI"), "paper", true, func(): mod.his_degistir(), 24)
	_pill(Rect2(r.position.x + 26, r.position.y + 320, pw - 52, 64), "GRAFİK: " + ("DÜŞÜK (AKICI)" if mod.dusuk_grafik else "YÜKSEK"), "paper", true, func(): mod.grafik_ayarla(not mod.dusuk_grafik), 24)
	_pill(Rect2(r.position.x + 26, r.position.y + 92, pw - 52, 64), "KAMERA: " + ("BİRİNCİ ŞAHIS" if mod.pov else "ÜÇÜNCÜ ŞAHIS"), "paper", true, func(): mod.toggle_pov(), 24)
	_pill(Rect2(r.position.x + 26, r.position.y + 168, pw - 52, 64), "REHBERİ YENİDEN BAŞLAT", "paper", true, func():
		mod.tutorial_restart()
		panel = "", 22)
	_pill(Rect2(vs.x / 2 - 100, r.end.y - 82, 200, 60), "KAPAT", "ink", true, func(): panel = "", 26)


func _draw_vote(vs: Vector2) -> void:
	var pw := minf(vs.x - 50.0, 600.0)
	var px := (vs.x - pw) / 2.0
	var pol := mod.politics
	var r := Rect2(px, vs.y * 0.2, pw, 110 + _vote_cands.size() * 84)
	_sheet(r, "SANDIK · " + _mmss(pol.vote_t))
	var y := r.position.y + 88
	for id in _vote_cands:
		var a := pol.actor(id)
		var label := ("SEN" if id == 0 else String(a["name"]).to_upper()) + ("  (BAŞKAN)" if pol.is_president(id) else "")
		var chosen: bool = pol.player_vote == id
		_pill(Rect2(px + 22, y, pw - 44, 68), label + ("  · MÜHÜRLENDİ" if chosen else ""), "red" if chosen else "paper", true, func(): pol.vote(id), 26)
		y += 84


func _draw_result(vs: Vector2) -> void:
	var pw := minf(vs.x - 50.0, 600.0)
	var px := (vs.x - pw) / 2.0
	var total := 0
	for r in _result:
		total += int(r["votes"])
	var rr := Rect2(px, vs.y * 0.2, pw, 110 + _result.size() * 64)
	_sheet(rr, "SEÇİM SONUÇLARI")
	var y := rr.position.y + 88
	var k := clampf((4.5 - _result_t) / 1.2, 0.0, 1.0)
	for i in _result.size():
		var r: Dictionary = _result[i]
		var frac := float(r["votes"]) / maxf(1.0, total)
		draw_rect(Rect2(px + 22, y, (pw - 44) * frac * k, 46), RED if i == 0 else Color(INK, 0.8))
		draw_rect(Rect2(px + 22, y, pw - 44, 46), INK, false, 1.5)
		var nm := "SEN" if int(r["id"]) == 0 else String(r["name"]).to_upper()
		_h("%s  %%%d" % [nm, int(round(frac * 100))], Vector2(px + 34, y + 34), 24, PAPER if frac * k > 0.3 else INK, HORIZONTAL_ALIGNMENT_LEFT, 5 if frac * k > 0.3 else 0, RED if i == 0 else INK)
		y += 64


func _draw_admin(vs: Vector2) -> void:
	var pol := mod.politics
	var wide := vs.x > vs.y
	var pw := minf(vs.x - 30.0, 1100.0 if wide else 680.0)
	var px := (vs.x - pw) / 2.0
	var top := _top() + 6
	_sheet(Rect2(px, top, pw, vs.y - top - 24), "BAŞKANLIK MAKAMI")
	var tw3 := (pw - 60) / 3.0
	_pill(Rect2(px + 20, top + 78, tw3, 40), "YASA · OPERASYON", "ink" if admin_tab == "yasa" else "paper", true, func(): admin_tab = "yasa", 16)
	_pill(Rect2(px + 30 + tw3, top + 78, tw3, 40), "EKONOMİ · BÜTÇE", "ink" if admin_tab == "eko" else "paper", true, func(): admin_tab = "eko", 16)
	_pill(Rect2(px + 40 + tw3 * 2, top + 78, tw3, 40), "EKSTRA KANUN", "ink" if admin_tab == "ekstra" else "red", true, func(): admin_tab = "ekstra", 16)
	top += 50
	if admin_tab == "eko":
		_admin_eko(vs, px, top, pw)
		return
	if admin_tab == "ekstra":
		var y3 := top + 92
		if wide:
			_yururluk(px, y3, pw / 2)
			_kanun_kurucu(px + pw / 2, y3 - 10, pw / 2 - 10)
		else:
			y3 += _yururluk(px, y3, pw)
			_kanun_kurucu(px, y3 + 6, pw)
		_kapat(vs)
		return
	var colw := (pw - 60) / 2.0 if wide else pw - 40
	var x1 := px + 20
	var y := top + 100
	_b("GÜNÜN YASASI" + ("" if pol.law_cd <= 0.0 else " · " + _mmss(pol.law_cd)), Vector2(x1, y), 18, RED)
	y += 10
	for i in SokakPolitics.LAWS.size():
		var lw: Dictionary = SokakPolitics.LAWS[i]
		var cur: bool = String(lw["id"]) == String(pol.law["id"])
		_pill(Rect2(x1, y, colw, 50), String(lw["text"]).to_upper(), "ink" if cur else "paper", pol.law_cd <= 0.0 and not cur, func(): pol.set_law(0, i), 18)
		y += 58
	var x2 := (px + 40 + colw) if wide else x1
	var y2 := (top + 100) if wide else y + 12
	_b("ŞAFAK OPERASYONU (EN FAZLA 3)" + ("" if pol.op_cd <= 0.0 else " · " + _mmss(pol.op_cd)), Vector2(x2, y2), 18, RED)
	y2 += 10
	for a in pol.actors:
		var id: int = a["id"]
		if id == 0:
			continue
		var sel: bool = _selected.has(id)
		var jailed: bool = a["jail"] > 0.0
		var info := "%s · N%d" % [String(a["name"]).to_upper(), int(a["nufuz"])]
		if jailed: info += " · İÇERİDE"
		_pill(Rect2(x2, y2, colw - 150, 46), info, "ink" if sel else "paper", not jailed and pol.op_cd <= 0.0, func():
			if _selected.has(id): _selected.erase(id)
			elif _selected.size() < 3: _selected.append(id), 17)
		_pill(Rect2(x2 + colw - 142, y2, 142, 46), "KAYYUM" + ("" if pol.kayyum_cd <= 0.0 else " " + _mmss(pol.kayyum_cd)), "red", pol.kayyum_cd <= 0.0 and a["kayyum"] <= 0.0, func(): pol.kayyum(0, id), 17)
		y2 += 52
	_pill(Rect2(x2, y2 + 6, colw, 58), "OPERASYONU BAŞLAT (%d/3)" % _selected.size(), "red", not _selected.is_empty() and pol.op_cd <= 0.0, func():
		pol.dawn_op(0, _selected.duplicate())
		_selected.clear(), 22)
	_kapat(vs)



# --- A3–A5 arayüzü ---------------------------------------------------------------------------------
func _build_ui(vs: Vector2) -> void:
	var pw := minf(vs.x - 40.0, 560.0)
	var x := (vs.x - pw) / 2
	var y := vs.y - 470 if vs.y > vs.x else vs.y - 250
	_clip(Rect2(x, y, pw, 150), 5)
	var tip: String = mod.ev_tipleri()[mod.build_tip]
	_pill(Rect2(x + 12, y + 12, 60, 46), "<", "paper", true, func(): mod.build_cycle(-1), 26)
	_h("EV TİPİ %s" % tip.to_upper(), Vector2(x + pw / 2, y + 46), 26, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(x + pw - 72, y + 12, 60, 46), ">", "paper", true, func(): mod.build_cycle(1), 26)
	var hint := "BURAYA KURULAMAZ (YOL / BİNA / SINIR)"
	var col := RED
	if mod._ghost_ok and mod._ghost_legal:
		hint = "ARSANDA · YASAL · İMAR İZNİ GEREKİR"
		col = GREEN
	elif mod._ghost_ok:
		hint = "ARSA DIŞI · KAÇAK · YIKILABİLİR"
		col = GOLD
	_b(hint, Vector2(x + pw / 2, y + 84), 18, col, HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(x + 12, y + 96, pw - 150, 44), "KUR · %d P" % mod.build_price(), "red", mod._ghost_ok, func(): mod.confirm_build(), 22)
	_pill(Rect2(x + pw - 128, y + 96, 116, 44), "İPTAL", "ink", true, func(): mod.toggle_build(), 20)


func _keypad(x: float, y: float, w: float, on_ok: Callable) -> void:
	var bw := (w - 20) / 3.0
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "SİL", "0", "TAMAM"]
	for i in keys.size():
		var k: String = keys[i]
		var r := Rect2(x + (i % 3) * (bw + 10), y + (i / 3) * 58, bw, 50)
		if k == "SİL":
			_pill(r, k, "paper", true, func(): keypad = keypad.substr(0, maxi(0, keypad.length() - 1)), 20)
		elif k == "TAMAM":
			_pill(r, k, "red", keypad.length() == 4, on_ok, 20)
		else:
			_pill(r, k, "paper", keypad.length() < 4, func(): keypad += k, 24)


func _draw_ev(vs: Vector2) -> void:
	var eco := mod.economy
	var me := mod.politics.actor(0)
	var pw := minf(vs.x - 40.0, 560.0)
	var px := (vs.x - pw) / 2
	var top := _top() + 16
	var r := Rect2(px, top, pw, vs.y - top - 30)
	_sheet(r, "EVİN")
	var hi := mod.my_house()
	var st := "YASAL"
	if hi >= 0 and bool(mod.houses[hi]["kacak"]):
		st = "KAÇAK · İMAR AFFIYLA YASAL" if eco.imar_affi else "KAÇAK · BELEDİYE YIKABİLİR"
	_b("DURUM: " + st, Vector2(px + 24, top + 100), 20, RED if st.ends_with("YIKABİLİR") else INK)
	_b("Evdeyken polis seni yakalayamaz, aranman hızla düşer.", Vector2(px + 24, top + 128), 18, Color(INK, 0.75))
	draw_rect(Rect2(px + 20, top + 142, pw - 40, 2), INK)
	var y := top + 176
	_h("GİZLİ ODA", Vector2(px + 24, y), 24, RED)
	_b("Kayyum ve vergi gizli odadaki parayı göremez. Ev aramasında zayıf şifre çözülür.", Vector2(px + 24, y + 26), 16, Color(INK, 0.75))
	y += 44
	var kw := minf(pw - 48, 360.0)
	var kx := px + (pw - kw) / 2
	if String(me["kod"]) == "":
		_b("ŞİFRE BELİRLE (%d P): %s" % [SokakEconomy.FIYAT["gizli_oda"], (keypad + "____").substr(0, 4)], Vector2(px + pw / 2, y + 20), 24, INK, HORIZONTAL_ALIGNMENT_CENTER)
		_keypad(kx, y + 36, kw, func():
			if eco.gizli_oda_yap(0, keypad):
				toast("GİZLİ ODA HAZIR", Color(0.6, 1, 0.6))
				ev_unlocked = true
			keypad = "")
	elif not ev_unlocked:
		_b("ŞİFRE: %s" % ("*".repeat(keypad.length()) + "____").substr(0, 4), Vector2(px + pw / 2, y + 20), 26, INK, HORIZONTAL_ALIGNMENT_CENTER)
		_keypad(kx, y + 36, kw, func():
			if eco.kod_dogru(0, keypad):
				ev_unlocked = true
			else:
				toast("YANLIŞ ŞİFRE", Color(1, 0.4, 0.3))
			keypad = "")
	else:
		_h("GİZLİ ODADA %d P · CEBİNDE %d P" % [int(me["gizli"]), int(me["para"])], Vector2(px + pw / 2, y + 26), 24, INK, HORIZONTAL_ALIGNMENT_CENTER)
		var bw := (pw - 58) / 2
		_pill(Rect2(px + 24, y + 46, bw, 50), "+50 SAKLA", "paper", float(me["para"]) > 0.0, func(): eco.sakla(0, 50.0), 20)
		_pill(Rect2(px + 34 + bw, y + 46, bw, 50), "HEPSİNİ SAKLA", "red", float(me["para"]) > 0.0, func(): eco.sakla(0, float(me["para"])), 20)
		_pill(Rect2(px + 24, y + 104, bw, 50), "−50 AL", "paper", float(me["gizli"]) > 0.0, func(): eco.cikar(0, 50.0), 20)
		_pill(Rect2(px + 34 + bw, y + 104, bw, 50), "HEPSİNİ AL", "ink", float(me["gizli"]) > 0.0, func(): eco.cikar(0, float(me["gizli"])), 20)
		_pill(Rect2(px + 24, y + 162, pw - 48, 44), "ŞİFREYİ DEĞİŞTİR / KİLİTLE", "paper", true, func():
			ev_unlocked = false
			me["kod"] = ""
			keypad = "", 18)
	_pill(Rect2(px + pw / 2 - 110, r.end.y - 76, 220, 58), "KAPAT", "ink", true, func(): panel = "", 24)


## A5.1 · Z15: kurum paneli kompakt alt sayfa. Tek satır açıklama, en fazla iki işlem satırı + KAPAT.
func _draw_kurum(vs: Vector2) -> void:
	var eco := mod.economy
	var me := mod.politics.actor(0)
	var pw := minf(vs.x - 40.0, 600.0)
	var px := (vs.x - pw) / 2
	var h := 400.0
	var r := Rect2(px, vs.y - h - 24, pw, h)
	if kurum == "liman":
		_sheet(r, "LİMAN KARABORSASI")
		_b("Burada yasak yok: her şey 2 kat fiyat, kimse görmez.", Vector2(px + pw / 2, r.position.y + 104), 20, INK, HORIZONTAL_ALIGNMENT_CENTER)
		var bw := (pw - 68) / 3
		var i := 0
		for u in SokakEconomy.URUNLER:
			var uu: String = u
			_pill(Rect2(px + 24 + i * (bw + 10), r.position.y + 140, bw, 60), "%s %d" % [String(SokakEconomy.URUNLER[uu]["ad"]), mod.liman_fiyat(uu)], "red", true, func(): mod.buy_liman(uu), 18)
			i += 1
		_pill(Rect2(px + pw / 2 - 100, r.end.y - 72, 200, 54), "KAPAT", "ink", true, func(): panel = "", 24)
		return
	var info: Dictionary = SokakEconomy.KURUMLAR[kurum]
	var meslek: String = info["meslek"]
	var md: Dictionary = SokakEconomy.MESLEKLER[meslek]
	_sheet(r, String(info["ad"]))
	var y := r.position.y + 84
	var cur := String(me["is"])
	# 1. satır: iş
	if cur == meslek:
		_pill(Rect2(px + 24, y, pw - 48, 56), "ÇALIŞIYORSUN · İSTİFA ET", "paper", true, func(): eco.istifa(0), 22)
	else:
		_pill(Rect2(px + 24, y, pw - 48, 56), "İŞE GİR: %s · %d P / 10 SN" % [md["ad"], md["maas"]], "red", true, func(): eco.ise_gir(0, meslek), 22)
	y += 72
	# 2. satır: kurumun tek işi + tek satır açıklama
	match kurum:
		"belediye":
			var has: bool = bool(me["torpil"])
			_pill(Rect2(px + 24, y, pw - 48, 56), "TANIDIĞIN VAR" if has else "TANIDIK EDİN · %d P" % SokakEconomy.FIYAT["torpil"], "ink" if has else "paper", not has, func():
				eco.torpil_al(0), 22)
			_b("Torpil: imar izni anında, %15 soruşturma riski.", Vector2(px + pw / 2, y + 86), 18, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
		"vergi":
			var bw2 := (pw - 68) / 3
			var opts := [[1.0, "TAM"], [0.5, "YARISI"], [0.0, "HİÇ"]]
			for i in 3:
				var o: Array = opts[i]
				_pill(Rect2(px + 24 + i * (bw2 + 10), y, bw2, 56), o[1], "ink" if absf(float(me["beyan"]) - float(o[0])) < 0.01 else "paper", true, func():
					eco.beyan(0, float(o[0]))
					mod.side_flag("beyan")
					toast("BEYAN: " + String(o[1]), Color(1, 0.85, 0.3)), 22)
			_b("Vergin %d P · Eksik beyanda denetim: 2 kat ceza + hapis." % int(float(me["gelir"]) * eco.vergi_orani), Vector2(px + pw / 2, y + 86), 18, RED, HORIZONTAL_ALIGNMENT_CENTER)
		"carsi":
			var bw3 := (pw - 68) / 3
			var i2 := 0
			for u in SokakEconomy.URUNLER:
				var uu2: String = u
				var ban := eco.yasakli.has(uu2)
				_pill(Rect2(px + 24 + i2 * (bw3 + 10), y, bw3, 56), "%s %d" % [String(SokakEconomy.URUNLER[uu2]["ad"]), eco.urun_fiyati(uu2)], "red" if ban else "paper", true, func(): mod.buy_item(uu2), 18)
				i2 += 1
			_b("Yasaklı (kırmızı) ürün 3 kat fiyat ve aranırsın.", Vector2(px + pw / 2, y + 86), 18, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
		"karakol":
			_b("Polis olarak isyancı botları yakala.", Vector2(px + pw / 2, y + 30), 20, INK, HORIZONTAL_ALIGNMENT_CENTER)
		"tv":
			_b("Muhabir olarak olay yerine git, 4 sn çek.", Vector2(px + pw / 2, y + 30), 20, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(px + pw / 2 - 100, r.end.y - 72, 200, 54), "KAPAT", "ink", true, func(): panel = "", 24)


func _admin_eko(vs: Vector2, px: float, top: float, pw: float) -> void:
	var eco := mod.economy
	var y := top + 96
	_b("VERGİ ORANI (%%%d) · HAZİNE %d P" % [int(round(eco.vergi_orani * 100)), int(eco.hazine)], Vector2(px + 24, y), 18, RED)
	var bw := (pw - 68) / 3
	var rates := [0.0, 0.2, 0.4]
	for i in 3:
		var rt: float = rates[i]
		_pill(Rect2(px + 24 + i * (bw + 10), y + 12, bw, 50), "%%%d" % int(rt * 100), "ink" if absf(eco.vergi_orani - rt) < 0.01 else "paper", true, func(): eco.vergi_belirle(0, rt), 22)
	y += 92
	_b("ÜRÜN YASAĞI (KIRMIZI = YASAK, KARABORSAYA DÜŞER)", Vector2(px + 24, y), 18, RED)
	y += 12
	var ui := 0
	for u in SokakEconomy.URUNLER:
		var uu: String = u
		_pill(Rect2(px + 24 + ui * (bw + 10), y, bw, 50), String(SokakEconomy.URUNLER[uu]["ad"]), "red" if eco.yasakli.has(uu) else "paper", true, func(): eco.yasakla(0, uu, not eco.yasakli.has(uu)), 18)
		ui += 1
	y += 70
	# A6 · M5: bütçe
	var mc := mod.meclis
	_b("BÜTÇE (VERGİ GELİRİ NEREYE?)", Vector2(px + 24, y), 18, RED)
	y += 12
	var etki := {"polis": "DEVRİYE %d ARABA" % mc.devriye(), "belediye": "YENİDEN YAPIM ×%.1f" % (1.0 / mc.yeniden_yapim_carpani()), "tv": "PROPAGANDA +%.0f NÜFUZ/DK" % mc.propaganda()}
	for kalem in ["polis", "belediye", "tv"]:
		var kl: String = kalem
		_h("%s %%%d" % [{"polis": "POLİS", "belediye": "BELEDİYE", "tv": "TV"}[kl], int(mc.butce[kl])], Vector2(px + 24, y + 34), 22, INK)
		_b(etki[kl], Vector2(px + 200, y + 32), 17, Color(INK, 0.7))
		_pill(Rect2(px + pw - 154, y, 60, 46), "−", "paper", true, func(): mc.butce_ayarla(0, kl, -10), 24)
		_pill(Rect2(px + pw - 84, y, 60, 46), "+", "paper", true, func(): mc.butce_ayarla(0, kl, 10), 24)
		y += 54
	y += 6
	_pill(Rect2(px + 24, y, pw - 48, 56), "İMAR AFFI ÇIKARILDI" if eco.imar_affi else "İMAR AFFI ÇIKAR", "ink" if eco.imar_affi else "red", not eco.imar_affi, func(): eco.imar_affi_cikar(0), 22)
	_kapat(vs)


# =================================================================================================
# A5.1: mini harita, tam harita (taksi, işaretle), yolculuk bilgisi
# =================================================================================================
func _mms(vs: Vector2) -> float:
	return 160.0 if vs.y > vs.x else 140.0   # A6 · Q2: küçük mini harita


func _landscape(vs: Vector2) -> bool:
	return vs.x > vs.y


func _mm_rect(vs: Vector2) -> Rect2:
	var sz := _mms(vs)
	return Rect2(vs.x - 14 - sz, _top() + 58, sz, sz)


## Eksen hizalı bir dikdörtgene parça kırpma (Liang–Barsky). Boş dizi: tamamen dışarıda.
static func clip_seg(a: Vector2, b: Vector2, r: Rect2) -> PackedVector2Array:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	var p := [-d.x, d.x, -d.y, d.y]
	var q := [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y]
	for i in 4:
		if absf(p[i]) < 0.00001:
			if q[i] < 0.0:
				return PackedVector2Array()
		else:
			var t: float = q[i] / p[i]
			if p[i] < 0.0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
	if t0 > t1:
		return PackedVector2Array()
	return PackedVector2Array([a + d * t0, a + d * t1])


func _seg(a: Vector2, b: Vector2, r: Rect2, c: Color, w: float) -> void:
	var cs := clip_seg(a, b, r)
	if cs.size() == 2:
		draw_line(cs[0], cs[1], c, w)


func _sea() -> Color:
	return Color(0.4, 0.62, 0.8)


func _minimap(vs: Vector2) -> void:
	var r := _mm_rect(vs)
	var pp: Vector3 = mod.player.global_position
	var k := r.size.x / (MM_R * 2.0)
	var c0 := r.get_center()
	draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Color(INK, 0.7))
	draw_rect(r, _sea())
	# semt hücreleri (40 m)
	var x0 := floorf((pp.x - MM_R) / 40.0) * 40.0
	var z0 := floorf((pp.z - MM_R) / 40.0) * 40.0
	var cx := x0
	while cx < pp.x + MM_R:
		var cz := z0
		while cz < pp.z + MM_R:
			var cell := Rect2(c0 + Vector2(cx - pp.x, cz - pp.z) * k, Vector2(40, 40) * k).intersection(r)
			if cell.has_area():
				var ctr := Vector3(cx + 20, 0, cz + 20)
				var col: Color = _sea()
				if SokakCity.on_island(ctr):
					col = (SokakCity.DISTRICTS[SokakCity.district(ctr)]["renk"] as Color).lightened(0.25)
				draw_rect(cell, col)
			cz += 40.0
		cx += 40.0
	# yollar
	var lim := SokakCity.RING
	var rx := ceilf((pp.x - MM_R) / 40.0) * 40.0
	while rx <= pp.x + MM_R:
		if absf(rx) <= lim:
			_seg(c0 + Vector2(rx - pp.x, -lim - pp.z) * k, c0 + Vector2(rx - pp.x, lim - pp.z) * k, r, Color(0.97, 0.97, 0.95), 3.0)
		rx += 40.0
	var rz := ceilf((pp.z - MM_R) / 40.0) * 40.0
	while rz <= pp.z + MM_R:
		if absf(rz) <= lim:
			_seg(c0 + Vector2(-lim - pp.x, rz - pp.z) * k, c0 + Vector2(lim - pp.x, rz - pp.z) * k, r, Color(0.97, 0.97, 0.95), 3.0)
		rz += 40.0
	# hatlar: tramvay (kırmızı, x=0), dolmuş (sarı, z=0)
	_seg(c0 + Vector2(-pp.x, -880 - pp.z) * k, c0 + Vector2(-pp.x, 880 - pp.z) * k, r, RED, 2.5)
	_seg(c0 + Vector2(-880 - pp.x, -pp.z) * k, c0 + Vector2(880 - pp.x, -pp.z) * k, r, GOLD, 2.5)
	# GPS rotası
	if mod.gps_pts.size() > 0:
		var prev := c0
		for gp in mod.gps_pts:
			var sp := c0 + Vector2(gp.x - pp.x, gp.z - pp.z) * k
			_seg(prev, sp, r, Color(0.85, 0.08, 0.12), 5.0)
			prev = sp
	# A6 · Q4: sokak olayı ve semt işleri (sarı noktalar)
	for sp0 in mod.harita_noktalari():
		var hp := c0 + Vector2((sp0 as Vector3).x - pp.x, (sp0 as Vector3).z - pp.z) * k
		var inner0 := r.grow(-7)
		hp = Vector2(clampf(hp.x, inner0.position.x, inner0.end.x), clampf(hp.y, inner0.position.y, inner0.end.y))
		draw_circle(hp, 7, GOLD)
		draw_arc(hp, 7, 0, TAU, 16, INK, 2.0)
	# hedef
	var tg: Vector3 = mod.gps_target()
	if tg != Vector3.INF:
		var tp := c0 + Vector2(tg.x - pp.x, tg.z - pp.z) * k
		var inner := r.grow(-9)
		var tpc := Vector2(clampf(tp.x, inner.position.x, inner.end.x), clampf(tp.y, inner.position.y, inner.end.y))
		draw_circle(tpc, 9, RED)
		draw_arc(tpc, 9, 0, TAU, 20, INK, 2.5)
	# oyuncu oku
	var f: Vector3 = mod.player.facing if mod.player.facing.length() > 0.1 else Vector3(0, 0, -1)
	var fd := Vector2(f.x, f.z).normalized()
	var pr := Vector2(-fd.y, fd.x)
	var tri := PackedVector2Array([c0 + fd * 13, c0 - fd * 8 + pr * 9, c0 - fd * 8 - pr * 9])
	draw_colored_polygon(tri, INK)
	tri.append(tri[0])
	draw_polyline(tri, PAPER, 2.0)
	draw_rect(r, INK, false, 3.0)
	# alt yazı: semt + hedef mesafesi
	var t := SokakCity.district_name(pp)
	if tg != Vector3.INF and mod.gps_pts.size() > 0:
		t += " · %d m" % int(SokakCity.route_length(mod.gps_pts))
	var tw := _w(F_HEAD, t, 18) + 14
	draw_rect(Rect2(r.get_center().x - tw / 2, r.end.y + 4, tw, 28), INK)
	_h(t, Vector2(r.get_center().x, r.end.y + 25), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_hits.append([r, func():
		panel = "harita"
		map_sel = Vector3.INF
		_release_joy()])


## Yolculuk bandı ve durak bilgisi.
func _transit_info(vs: Vector2) -> void:
	if mod.transit == null or panel != "":
		return
	var tr := mod.transit
	var t := ""
	if mod.riding():
		var kind := String(tr.ride["kind"])
		var ad: String = {"tramvay": "TRAMVAY", "dolmus": "DOLMUŞ", "taksi": "TAKSİ"}[kind]
		if kind == "taksi":
			t = "TAKSİ · HEDEFE GİDİYOR · İSTERSEN İN"
		elif tr.can_exit():
			t = ad + " · DURAK: " + tr.ride_stop_name() + " · İNMEK İÇİN İN"
		else:
			t = ad + " · SONRAKİ DURAĞA GİDİYOR"
	elif tr.taxi_waiting():
		t = "TAKSİ GELİYOR · YOLDA BEKLE"
	else:
		var ns := tr.near_stop()
		if not ns.is_empty() and tr.boardable().is_empty():
			t = "%s · %s · %d SN" % ["TRAMVAY" if ns["line"] == "tramvay" else "DOLMUŞ", String(ns["name"]), int(ns["eta"])]
	if t == "":
		return
	var w := _w(F_HEAD, t, 22) + 30
	var y := vs.y - 470.0     # düğmelerin üstü: üst şeritteki çiplerle çakışmaz
	draw_rect(Rect2(vs.x / 2 - w / 2, y, w, 38), INK)
	draw_rect(Rect2(vs.x / 2 - w / 2, y, 6, 38), GOLD)
	_h(t, Vector2(vs.x / 2 + 3, y + 28), 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)


func _map_to_screen(w: Vector3, mr: Rect2) -> Vector2:
	var k := mr.size.x / 2080.0
	return mr.get_center() + Vector2(w.x, w.z) * k


func _draw_harita(vs: Vector2) -> void:
	var pw := minf(minf(vs.x - 30.0, 680.0), vs.y - _top() - 280.0)
	var r := Rect2((vs.x - pw) / 2, _top() + 14, pw, pw + 250)
	_sheet(r, "ABSÜRDİYE HARİTASI")
	var mr := Rect2(r.position.x + 16, r.position.y + 84, pw - 32, pw - 32)
	var k := mr.size.x / 2080.0
	draw_rect(mr, _sea())
	draw_rect(Rect2(_map_to_screen(Vector3(-1000, 0, -1000), mr), Vector2(2000, 2000) * k), Color(0.86, 0.8, 0.62))
	var cx := -1000.0
	while cx < 1000.0:
		var cz := -1000.0
		while cz < 1000.0:
			var ctr := Vector3(cx + 40, 0, cz + 40)
			if maxf(absf(ctr.x), absf(ctr.z)) < SokakCity.RING + 20:
				draw_rect(Rect2(_map_to_screen(Vector3(cx, 0, cz), mr), Vector2(80, 80) * k), (SokakCity.DISTRICTS[SokakCity.district(ctr)]["renk"] as Color).lightened(0.2))
			cz += 80.0
		cx += 80.0
	var lim := SokakCity.RING
	var l := -lim
	while l <= lim:
		var w := 2.0 if absf(l) == lim else 0.8
		draw_line(_map_to_screen(Vector3(l, 0, -lim), mr), _map_to_screen(Vector3(l, 0, lim), mr), Color(1, 1, 1, 0.8), w)
		draw_line(_map_to_screen(Vector3(-lim, 0, l), mr), _map_to_screen(Vector3(lim, 0, l), mr), Color(1, 1, 1, 0.8), w)
		l += 80.0
	draw_line(_map_to_screen(Vector3(0, 0, -880), mr), _map_to_screen(Vector3(0, 0, 880), mr), RED, 3.0)
	draw_line(_map_to_screen(Vector3(-880, 0, 0), mr), _map_to_screen(Vector3(880, 0, 0), mr), GOLD, 3.0)
	for st in SokakTransit.TRAM_STOPS:
		draw_circle(_map_to_screen(Vector3(0, 0, st[0]), mr), 4.5, RED)
	for st in SokakTransit.DOLMUS_STOPS:
		draw_circle(_map_to_screen(Vector3(st[0], 0, 0), mr), 4.5, GOLD)
	for lb in [["GÖKDELENLER", Vector3(-250, 0, -600)], ["ÇARŞI", Vector3(200, 0, 200)], ["BANLİYÖ", Vector3(-660, 0, -200)],
			["LİMAN", Vector3(660, 0, -250)], ["SANAYİ", Vector3(480, 0, 650)], ["GECEKONDU", Vector3(-480, 0, 650)], ["MERKEZ", Vector3(0, 0, -30)]]:
		_b(lb[0], _map_to_screen(lb[1], mr), 16, INK, HORIZONTAL_ALIGNMENT_CENTER, 5, PAPER)
	# evim, hedef, seçili nokta, oyuncu
	var mh := mod.my_house()
	if mh >= 0:
		var hp := _map_to_screen(mod.houses[mh]["pos"], mr)
		draw_rect(Rect2(hp - Vector2(6, 6), Vector2(12, 12)), GREEN)
	var tg: Vector3 = mod.gps_target()
	if tg != Vector3.INF:
		draw_circle(_map_to_screen(tg, mr), 7, RED)
	if map_sel != Vector3.INF:
		var ms := _map_to_screen(map_sel, mr)
		draw_arc(ms, 12, 0, TAU, 24, INK, 3.0)
		draw_line(ms + Vector2(-16, 0), ms + Vector2(16, 0), INK, 2.0)
		draw_line(ms + Vector2(0, -16), ms + Vector2(0, 16), INK, 2.0)
	var pp: Vector3 = mod.player.global_position
	var ps := _map_to_screen(pp, mr)
	draw_circle(ps, 8, INK)
	draw_arc(ps, 8, 0, TAU, 20, PAPER, 2.5)
	draw_rect(mr, INK, false, 2.5)
	_hits.append([mr, func():
		var wv := (_tap_lp - mr.get_center()) / k
		map_sel = Vector3(clampf(wv.x, -940, 940), 0, clampf(wv.y, -940, 940))])
	# alt: seçim bilgisi + en fazla 3 düğme
	var by := r.end.y - 150
	if map_sel != Vector3.INF:
		var d := SokakCity.route_length(SokakCity.route(pp, map_sel))
		_b("%s · YOLDAN %d m" % [SokakCity.district_name(map_sel), int(d)], Vector2(vs.x / 2, by + 6), 22, INK, HORIZONTAL_ALIGNMENT_CENTER)
		var fare := mod.taxi_fare(map_sel)
		var bw := (pw - 48) / 2.0
		_pill(Rect2(r.position.x + 16, by + 20, bw, 58), "TAKSİ · %d P" % fare, "red", not mod.riding(), func():
			if mod.call_taxi(map_sel):
				panel = "", 24)
		_pill(Rect2(r.position.x + 32 + bw, by + 20, bw, 58), "İŞARETLE", "paper", true, func():
			mod.waypoint = map_sel
			panel = "", 24)
	else:
		_b("GİTMEK İSTEDİĞİN YERE DOKUN", Vector2(vs.x / 2, by + 50), 22, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_pill(Rect2(vs.x / 2 - 100, r.end.y - 66, 200, 54), "KAPAT", "ink", true, func(): panel = "", 24)


func _wrap(text: String, size: int, maxw: float) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for wd in text.split(" "):
		var t := wd if cur == "" else cur + " " + wd
		if _w(F_BODY, t, size) > maxw and cur != "":
			out.append(cur)
			cur = wd
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


## A6 · Q2: kart = 4,5 sn'lik manşet bandı (yasa bandının altında, tam genişlik). Dokununca geçer.
func _card_strip(vs: Vector2) -> void:
	var c: Dictionary = _cards[0]
	var al := clampf(float(c["life"]) / 0.4, 0.0, 1.0)
	var first := String(c["body"]).split("\n")[0]
	var r := Rect2(0, _top() + 2, vs.x, 58)
	draw_rect(r, Color(PAPER, 0.97 * al))
	draw_rect(Rect2(0, r.end.y - 3, vs.x, 3), Color(RED, al))
	_h(String(c["title"]), Vector2(14, r.position.y + 26), 22, Color(RED, al))
	var bs := 18
	var avail := vs.x - 28
	if _w(F_BODY, first, bs) > avail: bs = int(bs * avail / _w(F_BODY, first, bs))
	_b(first, Vector2(14, r.position.y + 48), bs, Color(INK, al))
	_hits.append([r, func(): if not _cards.is_empty(): _cards.pop_front()])


## A5.1 · Z11: evde DÜZENLE düğmesi ve düzenleme araç çubuğu.
func _ev_ui(vs: Vector2) -> void:
	if not mod.ev_edit:
		_pill(Rect2(14, _top() + 250, 230, 58), "EVİ DÜZENLE", "paper", true, func(): mod.ev_toggle_edit(), 24)
		return
	var pw := minf(vs.x - 40.0, 620.0)
	var px := (vs.x - pw) / 2
	var y := vs.y - 640.0
	var r := Rect2(px, y, pw, 250)
	_clip(r, 5)
	var m: String = SokakEv.MOBILYA[mod.ev_sel]
	_pill(Rect2(px + 14, y + 14, 70, 58), "<", "paper", true, func(): mod.ev_cycle(-1), 26)
	_pill(Rect2(r.end.x - 84, y + 14, 70, 58), ">", "paper", true, func(): mod.ev_cycle(1), 26)
	_h(String(SokakEv.AD.get(m, m)), Vector2(px + pw / 2, y + 54), 26, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var bw := (pw - 48) / 3.0
	_pill(Rect2(px + 14, y + 86, bw, 58), "KOY", "red", true, func(): mod.ev_koy(), 24)
	_pill(Rect2(px + 24 + bw, y + 86, bw, 58), "ÇEVİR", "paper", true, func(): mod.ev_rot = (mod.ev_rot + 1) % 4, 24)
	_pill(Rect2(px + 34 + bw * 2, y + 86, bw, 58), "SİL", "paper", true, func(): mod.ev_sil(), 24)
	var bw2 := (pw - 38) / 2.0
	_pill(Rect2(px + 14, y + 158, bw2, 58), "GİZLİ DUVAR: " + String(SokakEv.DUVAR_AD[mod.ev.gizli_duvar]), "paper", true, func(): mod.ev_duvar_degistir(), 20)
	_pill(Rect2(px + 24 + bw2, y + 158, bw2, 58), "BİTTİ", "ink", true, func(): mod.ev_toggle_edit(), 24)
	_b("Yürü, kırmızı kare eşyanın yeri.", Vector2(px + pw / 2, y + 240), 18, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)


## A6 · Q2: MENÜ: gündem, harita, inşa, ayarlar. Ekrandaki küçük düğmelerin yerini alır.
func _draw_menu(vs: Vector2) -> void:
	var pw := minf(vs.x - 40.0, 560.0)
	var px := (vs.x - pw) / 2
	var n := mod.trends.size()
	var h := 398.0 + n * 34.0
	var r := Rect2(px, minf(_top() + 40, vs.y - h - 20), pw, h)
	_sheet(r, "MENÜ")
	var y := r.position.y + 100
	_b("GÜNDEM", Vector2(px + 24, y), 18, RED)
	for t in mod.trends:
		y += 32
		var dn: bool = t["done"]
		_b(("[X] " if dn else "[ ] ") + String(t["text"]).to_upper(), Vector2(px + 24, y), 18, GREEN if dn else INK)
	y += 24
	var bw := (pw - 58) / 2.0
	_pill(Rect2(px + 24, y, bw, 56), "HARİTA", "paper", true, func():
		panel = "harita"
		map_sel = Vector3.INF, 22)
	var can_build: bool = not mod.riding() and mod.player.vehicle == null and mod.my_house() < 0 and not mod.tutorial_active() and not mod.in_house
	_pill(Rect2(px + 34 + bw, y, bw, 56), "İNŞA ET", "paper", can_build, func():
		panel = ""
		mod.toggle_build(), 22)
	y += 68
	_pill(Rect2(px + 24, y, bw, 56), "AYARLAR", "paper", true, func(): panel = "settings", 22)
	var on := mod.net_durum() in ["host", "istemci"]
	_pill(Rect2(px + 34 + bw, y, bw, 56), "ONLINE ODA" + (" ●" if on else ""), "green" if on else "red", true, func():
		panel = "oda"
		oda_giris = false, 22)
	y += 68
	_pill(Rect2(px + 24, y, pw - 48, 56), "KAPAT", "ink", true, func(): panel = "", 22)


# =================================================================================================
# A6 · Meclis paneli, Ekstra kanun kurucu, oylama bandı, bütçe
# =================================================================================================
var k_sec := {"kim": 0, "ne": 0, "sure": 1, "yaptirim": 0}


func _k_listesi(alan: String) -> Array:
	match alan:
		"kim": return SokakMeclis.KIM.keys()
		"ne": return SokakMeclis.NE.keys()
		"sure": return SokakMeclis.SURE.keys()
	return SokakMeclis.YAPTIRIM.keys()


func _k_tablo(alan: String) -> Dictionary:
	match alan:
		"kim": return SokakMeclis.KIM
		"ne": return SokakMeclis.NE
		"sure": return SokakMeclis.SURE
	return SokakMeclis.YAPTIRIM


func secili_kanun() -> Dictionary:
	return SokakMeclis.yap(_k_listesi("kim")[k_sec["kim"]], _k_listesi("ne")[k_sec["ne"]], _k_listesi("sure")[k_sec["sure"]], _k_listesi("yaptirim")[k_sec["yaptirim"]])


## [KİM] → [NE] → [SÜRE] → [YAPTIRIM] cümle kurucu + MECLİSE GÖNDER. Dönüş: kullanılan yükseklik.
func _kanun_kurucu(px: float, y: float, pw: float) -> float:
	var mc := mod.meclis
	var y0 := y
	var rh := 44.0 if _landscape(_vs()) else 58.0
	for alan in ["kim", "ne", "sure", "yaptirim"]:
		var L := _k_listesi(alan)
		var ad := String(_k_tablo(alan)[L[k_sec[alan]]]["ad"])
		var etiket: String = {"kim": "KİM", "ne": "NE", "sure": "SÜRE", "yaptirim": "YAPTIRIM"}[alan]
		_b(etiket, Vector2(px + 24, y + 34), 17, Color(INK, 0.6))
		var al: String = alan
		_pill(Rect2(px + 110, y, 60, rh - 8), "<", "paper", true, func(): k_sec[al] = (int(k_sec[al]) - 1 + _k_listesi(al).size()) % _k_listesi(al).size(), 24)
		_h(ad, Vector2(px + 110 + (pw - 200) / 2.0, y + rh * 0.62), 22, INK, HORIZONTAL_ALIGNMENT_CENTER)
		_pill(Rect2(px + pw - 84, y, 60, rh - 8), ">", "paper", true, func(): k_sec[al] = (int(k_sec[al]) + 1) % _k_listesi(al).size(), 24)
		y += rh
	var k := secili_kanun()
	var t := String(k["metin"])
	var fs := 20
	if _w(F_HEAD, t, fs) > pw - 48: fs = int(fs * (pw - 48) / _w(F_HEAD, t, fs))
	_h(t, Vector2(px + pw / 2, y + 26), fs, RED, HORIZONTAL_ALIGNMENT_CENTER)
	y += 40
	var ok := mc.teklif_edebilir(0)
	var neden := "" if ok else ("OYLAMA SÜRÜYOR" if not mc.oylama.is_empty() else ("NÜFUZ %d GEREKİR" % int(SokakMeclis.MV_NUFUZ) if not mc.vekil_mi(0) else "BİRAZ BEKLE"))
	_pill(Rect2(px + 24, y, pw - 48, rh), "MECLİSE GÖNDER" if ok else neden, "red", ok, func():
		if mod.meclis_teklif(secili_kanun()):
			toast("TEKLİF MECLİSTE · 20 SN", Color(0.6, 0.85, 1)), 24)
	return y + 66 - y0


func _yururluk(px: float, y: float, pw: float) -> float:
	var mc := mod.meclis
	_b("YÜRÜRLÜKTEKİ KANUNLAR (EN FAZLA %d)" % SokakMeclis.EN_FAZLA_KANUN, Vector2(px + 24, y), 17, RED)
	y += 8
	if mc.kanunlar.is_empty():
		y += 26
		_b("Yok.", Vector2(px + 24, y), 18, Color(INK, 0.6))
	for k in mc.kanunlar:
		y += 28
		var kal := float(k["kalan"])
		_b(String(k["metin"]) + ("" if kal > 3000.0 else " · " + _mmss(kal)), Vector2(px + 24, y), 18, INK)
	return y + 18


func _draw_meclis(vs: Vector2) -> void:
	var mc := mod.meclis
	var wide := _landscape(vs)
	var pw := minf(vs.x - 30.0, 1100.0 if wide else 640.0)
	var px := (vs.x - pw) / 2
	var top := _top() + 10
	_sheet(Rect2(px, top, pw, vs.y - top - 24), "MECLİS")
	if wide and mc.vekil_mi(0):
		_kanun_kurucu(px + pw / 2, top + 84, pw / 2 - 10)
		pw = pw / 2
	var y := top + 96
	var vek := mc.vekiller()
	var adlar := PackedStringArray()
	for id in vek:
		adlar.append("SEN" if id == 0 else String(mod.politics.actor(id)["name"]).to_upper())
	var vl := _wrap("VEKİLLER (%d/8): %s" % [vek.size(), ", ".join(adlar)], 17, pw - 48)
	for i in vl.size():
		_b(vl[i], Vector2(px + 24, y + i * 22), 17, INK)
	y += 12 + vl.size() * 22
	y += _yururluk(px, y, pw)
	draw_rect(Rect2(px + 20, y, pw - 40, 2), INK)
	y += 14
	if _landscape(vs) and mc.vekil_mi(0):
		pass
	elif mc.vekil_mi(0):
		_kanun_kurucu(px, y, pw)
	else:
		_b("Nüfuzun %d olunca milletvekili olursun:" % int(SokakMeclis.MV_NUFUZ), Vector2(px + 24, y + 30), 20, INK)
		_b("kanun teklif eder, oylamaya katılırsın.", Vector2(px + 24, y + 56), 20, INK)
	_kapat(vs)


## Oylama bandı: oyunu durdurmaz. Vekilsen EVET / HAYIR.
func _oylama_bandi(vs: Vector2) -> void:
	var mc := mod.meclis
	if mc.oylama.is_empty() or panel != "":
		return
	var oy_var: bool = (mc.oylama["oylar"] as Dictionary).has(0)
	var vekil := mc.vekil_mi(0)
	var r := Rect2(14, vs.y - 600, vs.x - 28, 96 if vekil and not oy_var else 50)
	draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Color(INK, 0.6))
	draw_rect(r, PAPER)
	draw_rect(r, INK, false, 2.5)
	var t := "MECLİS %d SN · %s" % [int(ceil(float(mc.oylama["kalan"]))), String(mc.oylama["kanun"]["metin"])]
	var fs := 18
	if _w(F_HEAD, t, fs) > r.size.x - 24: fs = int(fs * (r.size.x - 24) / _w(F_HEAD, t, fs))
	_h(t, Vector2(r.position.x + 12, r.position.y + 32), fs, INK)
	if vekil and not oy_var:
		var bw := (r.size.x - 36) / 2
		_pill(Rect2(r.position.x + 12, r.position.y + 44, bw, 42), "EVET", "green", true, func(): mc.oy_ver(0, true), 20)
		_pill(Rect2(r.position.x + 24 + bw, r.position.y + 44, bw, 42), "HAYIR", "red", true, func(): mc.oy_ver(0, false), 20)


## A6 · Q3: EYLEM satırı (3,5 sn açık): DEVİR (arabanın yanında), DANS, MİTİNG, AFİŞ, FİŞEK.
func _eylem_satiri(vs: Vector2, c: Vector2) -> void:
	var L: Array = mod.eylemler()
	var w := 168.0
	var h := 54.0
	var y := c.y - 80.0 - L.size() * (h + 8)
	var x := minf(c.x - w / 2, vs.x - w - 10)
	var yatay := _landscape(vs)
	for i in L.size():
		var e: Array = L[i]
		var id: String = e[0]
		var rr := Rect2(c.x - 70 - (L.size() - i) * (w + 8), c.y - h / 2, w, h) if yatay else Rect2(x, y + i * (h + 8), w, h)
		_pill(rr, e[1], "red" if id == "devir" else "paper", e[2], func():
			mod.eylem(id)
			eylem_acik_t = 0.0, 20)


## KAPAT düğmesi: dikeyde altta ortada; yatayda sağ üstte (alttaki düğmelerle çakışmasın).
func _kapat(vs: Vector2) -> void:
	var r := Rect2(vs.x - 190, _top() + 18, 160, 46) if _landscape(vs) else Rect2(vs.x / 2 - 100, vs.y - 96, 200, 56)
	_pill(r, "KAPAT", "ink", true, func(): panel = "", 22)
