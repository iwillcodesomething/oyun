class_name MeydanHud
extends Control
## A7-G · HUD: en fazla 3 kalıcı öğe (G10): joystick (sol alt), ATEŞ (sağ alt), skor (üst orta;
## dokununca MENÜ). Manşet bandı geçicidir (3,5 sn). MENÜ: yeniden başla, grafik, sarsıntı/flaş, FPS.

const F_HEAD := preload("res://assets/fonts/Anton-Regular.ttf")
const F_BODY := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const KAGIT := Color(0.96, 0.94, 0.88)
const MUREKKEP := Color(0.06, 0.06, 0.07)
const KIRMIZI := Color(0.78, 0.1, 0.12)

var mod: Node
var olcek := 1.0
var menu_acik := false
var joy := Vector2.ZERO
var _joy_id := -1
var _joy_merkez := Vector2.ZERO
var _ates_id := -1
var _t := 0.0
var _manset := ""
var _manset_t := 0.0
var _hits: Array = []
var dpi_override := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _vs() -> Vector2:
	return get_viewport_rect().size / olcek


func _process(delta: float) -> void:
	_t += delta
	_manset_t = maxf(0.0, _manset_t - delta)
	var v := get_viewport_rect().size
	olcek = clampf(minf(v.x, v.y) / 420.0, 1.0, 3.2)
	queue_redraw()


func manset(t: String) -> void:
	_manset = t
	_manset_t = 3.5


func _joy_c() -> Vector2:
	var vs := _vs()
	return Vector2(110, vs.y - 150)


func _ates_c() -> Vector2:
	var vs := _vs()
	return Vector2(vs.x - 105, vs.y - 150)


func _skor_r() -> Rect2:
	var vs := _vs()
	var safe := 34.0
	return Rect2(vs.x / 2 - 150, safe, 300, 70)


func _input(event: InputEvent) -> void:
	if mod == null:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		var p := e.position / olcek
		if e.pressed:
			if menu_acik:
				for h in _hits:
					if (h[0] as Rect2).has_point(p):
						(h[1] as Callable).call()
						break
				get_viewport().set_input_as_handled()
				return
			if _skor_r().has_point(p):
				menu_acik = true
			elif p.distance_to(_ates_c()) < 95.0:
				_ates_id = e.index
				mod.ates_bas()
			elif p.x < _vs().x * 0.55 and p.y > _vs().y * 0.45:
				_joy_id = e.index
				_joy_merkez = p
				joy = Vector2.ZERO
			get_viewport().set_input_as_handled()
		else:
			if e.index == _joy_id:
				_joy_id = -1
				joy = Vector2.ZERO
			if e.index == _ates_id:
				_ates_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_id:
			var v := (d.position / olcek - _joy_merkez) / 70.0
			joy = v.limit_length(1.0)
			get_viewport().set_input_as_handled()


func _yazi(f: Font, t: String, p: Vector2, s: int, c: Color, hiza := HORIZONTAL_ALIGNMENT_CENTER, kontur := 0) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var x := p.x - (w / 2.0 if hiza == HORIZONTAL_ALIGNMENT_CENTER else (w if hiza == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	if kontur > 0:
		draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, kontur, MUREKKEP)
	draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


static func para(n: int) -> String:
	var s := str(n)
	var out := ""
	var k := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		k += 1
		if k % 3 == 0 and i > 0:
			out = "." + out
	return out


func _draw() -> void:
	if mod == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(olcek, olcek))
	_hits.clear()
	var vs := _vs()
	# 1) Skor (dokun → MENÜ)
	var r := _skor_r()
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Color(KAGIT, 0.93))
	draw_rect(Rect2(r.position, Vector2(8, r.size.y)), KIRMIZI)
	_yazi(F_BODY, "HASAR ₺", Vector2(r.position.x + 22, r.position.y + 24), 17, Color(MUREKKEP, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
	_yazi(F_HEAD, para(int(mod.puan)), Vector2(r.position.x + 22, r.position.y + 60), 34, MUREKKEP, HORIZONTAL_ALIGNMENT_LEFT)
	_yazi(F_HEAD, mod.sure_metni(), Vector2(r.end.x - 14, r.position.y + 32), 22, KIRMIZI, HORIZONTAL_ALIGNMENT_RIGHT)
	_yazi(F_BODY, "≡ MENÜ", Vector2(r.end.x - 14, r.position.y + 58), 15, Color(MUREKKEP, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	# 2) Joystick
	var jc := _joy_c() if _joy_id < 0 else _joy_merkez
	draw_circle(jc, 70.0, Color(1, 1, 1, 0.14))
	draw_arc(jc, 70.0, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
	draw_circle(jc + joy * 60.0, 30.0, Color(1, 1, 1, 0.55))
	# 3) ATEŞ (ilk atıştan önce nabız + "DOKUN")
	var ac := _ates_c()
	var ilk: bool = mod.atis_sayisi == 0
	var nb := 1.0 + (0.08 * sin(_t * 7.0) if ilk else 0.0)
	var hazir: bool = mod.tank != null and mod.tank.hazir()
	draw_circle(ac + Vector2(3, 5), 82.0 * nb, Color(0, 0, 0, 0.35))
	draw_circle(ac, 82.0 * nb, KIRMIZI if hazir else KIRMIZI.darkened(0.45))
	draw_arc(ac, 82.0 * nb, 0, TAU, 48, MUREKKEP, 4.0)
	_yazi(F_HEAD, "ATEŞ", ac + Vector2(0, 14), 40, KAGIT, HORIZONTAL_ALIGNMENT_CENTER, 6)
	if ilk:
		_yazi(F_HEAD, "DOKUN!", ac + Vector2(0, -105 - 6 * sin(_t * 7.0)), 30, KAGIT, HORIZONTAL_ALIGNMENT_CENTER, 8)
	# Geçici manşet
	if _manset_t > 0.0:
		# İki satır: büyük başlık + küçük alt satır (" · " ile ayrılır); ekrana sığacak kadar küçülür.
		var a := clampf(_manset_t / 0.4, 0.0, 1.0)
		var parca := _manset.split(" · ", true, 1)
		var bas: String = parca[0]
		var alt: String = parca[1] if parca.size() > 1 else ""
		var en := vs.x - 48.0
		var s1 := 30
		while s1 > 16 and F_HEAD.get_string_size(bas, HORIZONTAL_ALIGNMENT_LEFT, -1, s1).x > en - 32:
			s1 -= 1
		var s2 := 20
		while s2 > 12 and F_BODY.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x > en - 32:
			s2 -= 1
		var w := maxf(F_HEAD.get_string_size(bas, HORIZONTAL_ALIGNMENT_LEFT, -1, s1).x, F_BODY.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x) + 32
		var h := s1 + 22 + (s2 + 8 if alt != "" else 0)
		var mr := Rect2(vs.x / 2 - w / 2, r.end.y + 16, w, h)
		draw_rect(mr, Color(MUREKKEP, 0.9 * a))
		draw_rect(Rect2(mr.position, Vector2(6, h)), Color(KIRMIZI, a))
		_yazi(F_HEAD, bas, Vector2(vs.x / 2, mr.position.y + 10 + s1), s1, Color(KAGIT, a))
		if alt != "":
			_yazi(F_BODY, alt, Vector2(vs.x / 2, mr.position.y + 18 + s1 + s2), s2, Color(KAGIT.darkened(0.12), a))
	if menu_acik:
		_menu(vs)


func _dugme(r: Rect2, t: String, birincil: bool, cb: Callable) -> void:
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.4))
	draw_rect(r, KIRMIZI if birincil else KAGIT)
	draw_rect(r, MUREKKEP, false, 2.5)
	_yazi(F_HEAD, t, Vector2(r.get_center().x, r.get_center().y + 10), 24, KAGIT if birincil else MUREKKEP)
	_hits.append([r, cb])


func _menu(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.45))
	var w := minf(vs.x - 40, 440.0)
	var r := Rect2(vs.x / 2 - w / 2, vs.y * 0.2, w, 470)
	draw_rect(r, KAGIT)
	draw_rect(r, MUREKKEP, false, 3.0)
	_yazi(F_HEAD, "MENÜ", Vector2(vs.x / 2, r.position.y + 48), 34, MUREKKEP)
	var y := r.position.y + 78
	var bw := w - 40
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "YENİDEN KUR", true, func():
		menu_acik = false
		mod.yeniden_kur())
	y += 70
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "GRAFİK: " + ("DÜŞÜK" if mod.dusuk_grafik else "YÜKSEK"), false, func(): mod.grafik_ayarla(not mod.dusuk_grafik))
	y += 70
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "SARSINTI · FLAŞ: " + ("AÇIK" if mod.his_acik else "KAPALI"), false, func(): mod.his_acik = not mod.his_acik)
	y += 74
	_yazi(F_BODY, "FPS %d · %s" % [Engine.get_frames_per_second(), mod.renderer_adi()], Vector2(vs.x / 2, y + 18), 19, Color(MUREKKEP, 0.7))
	y += 40
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "KAPAT", false, func(): menu_acik = false)
