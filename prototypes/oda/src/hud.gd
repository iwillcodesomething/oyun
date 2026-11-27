extends Control
## ODA arayüzü: altta makine düğmeleri, üstte sayaçlar ve olay. Dokunmalar düğme dışında oyuna geçer.

var ana: Node
var _t := 0.0
var _olcek := 1.0
var F := preload("res://assets/fonts/Anton-Regular.ttf")
var FB := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const KAGIT := Color(0.95, 0.92, 0.85)
const SIYAH := Color(0.04, 0.04, 0.04)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _vs() -> Vector2:
	return get_viewport_rect().size / _olcek


func _process(delta: float) -> void:
	_t += delta
	var v := get_viewport_rect().size
	_olcek = clampf(minf(v.x, v.y) / 540.0, 1.0, 3.0)
	queue_redraw()


func dugmeler() -> Array:
	var vs := _vs()
	var ad := [["pres", "PRES", Color(0.85, 0.65, 0.1)], ["elektrik", "ELEKTRİK", Color(0.35, 0.6, 0.95)],
		["top", "TOP", Color(0.35, 0.35, 0.38)], ["getir", "GETİR", Color(0.7, 0.12, 0.12)]]
	var out: Array = []
	var w := (vs.x - 20.0 - 8.0 * 3) / 4.0
	for i in ad.size():
		out.append({"id": ad[i][0], "ad": ad[i][1], "renk": ad[i][2], "r": Rect2(10 + i * (w + 8), vs.y - 92, w, 72)})
	return out


func _input(event: InputEvent) -> void:
	if ana == null:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var p := (event as InputEventScreenTouch).position / _olcek
		for b in dugmeler():
			if (b["r"] as Rect2).has_point(p):
				ana.makine(b["id"])
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventKey and event.pressed:
		match (event as InputEventKey).keycode:
			KEY_P: ana.makine("pres")
			KEY_E: ana.makine("elektrik")
			KEY_T: ana.makine("top")
			KEY_G: ana.makine("getir")


func _yazi(f: Font, t: String, p: Vector2, s: int, c: Color, orta := false, kontur := 0) -> void:
	var x := p.x - (f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x / 2.0 if orta else 0.0)
	if kontur > 0:
		draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, kontur, SIYAH)
	draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


func _draw() -> void:
	if ana == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_olcek, _olcek))
	var vs := _vs()
	var s: Dictionary = ana.sayac
	draw_rect(Rect2(0, 0, vs.x, 58), Color(0, 0, 0, 0.55))
	var satir := "EZİLEN %d   KOPAN %d   YANAN %d   ÖLEN %d" % [s["ezilen"], s["kopan"], s["yanan"], s["olen"]]
	_yazi(FB, satir, Vector2(vs.x / 2, 38), 24, KAGIT, true)
	if ana.son_olay_t > 0.0:
		var al := clampf(ana.son_olay_t / 0.4, 0.0, 1.0)
		_yazi(F, ana.son_olay, Vector2(vs.x / 2, vs.y * 0.22), 46, Color(0.9, 0.1, 0.1, al), true, 10)
	_yazi(FB, "TUT · SÜRÜKLE · AT   ·   İKİ PARMAK: DÖNDÜR / YAKINLAŞ", Vector2(vs.x / 2, vs.y - 104), 16, Color(1, 1, 1, 0.55), true)
	for b in dugmeler():
		var r: Rect2 = b["r"]
		var c: Color = b["renk"]
		var pasif: bool = (b["id"] == "pres" and ana.pres_durum != "ust") or (b["id"] == "elektrik" and ana.elektrik_t > 0.0)
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.5))
		draw_rect(r, c.darkened(0.45) if pasif else c)
		draw_rect(r, SIYAH, false, 3.0)
		_yazi(F, b["ad"], Vector2(r.get_center().x, r.get_center().y + 11), 30, KAGIT, true, 6)
	_yazi(FB, "FPS %d" % Engine.get_frames_per_second(), Vector2(8, 76), 14, Color(1, 1, 1, 0.5))
