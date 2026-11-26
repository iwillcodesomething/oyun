class_name KuralHud
extends Control
## Kural Dışı tur içi göstergesi: süre, kasa, kombo, günün yasası, tehlike kenarı.
## HUD yalnızca süre, skor ve kombo gösterir (ROADMAP 5.2); yasa kartı ilk 2,5 sn büyük, sonra küçük.

const LAW_TITLE := "Günün yasası"
const LAW_TEXT := "Güvercinleri korkutmak suçtur."

var mod: KuralModule
var pulse := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	pulse = maxf(0.0, pulse - delta * 3.0)


func _draw() -> void:
	if mod == null:
		return
	var sim := mod.sim
	var font := ThemeDB.fallback_font
	var vs := get_viewport_rect().size
	var heat := sim.heat()
	# Tehlike: kızaran ekran kenarı (kalp atışıyla nabız)
	if heat > 0.05:
		var a := (0.18 + 0.35 * pulse) * heat
		for i in 8:
			var w := 10.0 + i * 9.0
			var c := Color(0.85, 0.05, 0.05, a * (1.0 - i / 8.0) * 0.5)
			draw_rect(Rect2(0, 0, w, vs.y), c); draw_rect(Rect2(vs.x - w, 0, w, vs.y), c)
			draw_rect(Rect2(0, 0, vs.x, w), c); draw_rect(Rect2(0, vs.y - w, vs.x, w), c)
	if mod._caught_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.9, 0.1, 0.1, 0.35 * mod._caught_flash))
	if mod._bank_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.4, 1.0, 0.5, 0.18 * mod._bank_flash))
	# Üst şerit
	draw_rect(Rect2(0, 0, vs.x, 138), Color(0.09, 0.08, 0.11, 0.88))
	# Süre
	var left := sim.time_left_ticks() / 60.0
	var urgent := left <= 10.0
	var tcol := Color(1, 0.3, 0.25) if urgent else Color(1, 0.97, 0.9)
	var tsize := 64 + (int(10.0 * (1.0 - fmod(left, 1.0))) if urgent else 0)
	_txt(font, "%d" % int(ceil(left)), Vector2(70, 96), tcol, tsize, HORIZONTAL_ALIGNMENT_CENTER)
	# Kasa
	_txt(font, "Kasa", Vector2(vs.x - 32, 44), Color(1, 1, 1, 0.55), 24, HORIZONTAL_ALIGNMENT_RIGHT)
	var bk := KuralModule._fmt(int(round(mod._shown_banked)))
	_txt(font, bk, Vector2(vs.x - 32, 104), Color(0.45, 0.9, 0.5), 56 + int(12 * mod._bank_flash), HORIZONTAL_ALIGNMENT_RIGHT)
	# Yasa (küçük hap) + kombo
	_txt(font, LAW_TEXT, Vector2(vs.x / 2, 56), Color(0.98, 0.55, 0.3), 24, HORIZONTAL_ALIGNMENT_CENTER)
	if sim.combo > 0:
		var m := sim.combo_mult()
		var ms := ("×%.1f" % m).replace(".", ",")
		var fade := 1.0 - clampf(float(sim.tick - sim.last_chaos_tick) / KuralSim.COMBO_WINDOW, 0.0, 1.0)
		_txt(font, "Kombo %s" % ms, Vector2(vs.x / 2, 106), Color(1, 0.85, 0.3, 0.4 + 0.6 * fade), 34 + sim.combo * 2, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(vs.x / 2 - 90, 120, 180 * fade, 6), Color(1, 0.85, 0.3, 0.8))
	# Açılış kartı: günün yasası
	var t := sim.tick / 60.0
	if t < 2.6:
		var k := clampf(minf(t / 0.25, (2.6 - t) / 0.35), 0.0, 1.0)
		var y := vs.y * 0.42 + (1.0 - k) * 40.0
		draw_rect(Rect2(40, y - 110, vs.x - 80, 210), Color(0.09, 0.08, 0.11, 0.9 * k))
		draw_rect(Rect2(40, y - 110, vs.x - 80, 8), Color(0.98, 0.42, 0.18, k))
		_txt(font, LAW_TITLE, Vector2(vs.x / 2, y - 40), Color(1, 1, 1, 0.6 * k), 30, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(font, LAW_TEXT, Vector2(vs.x / 2, y + 20), Color(1, 0.97, 0.9, k), 40, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(font, "Sürükle, bırak, fırla. Çalıda kasaya koy.", Vector2(vs.x / 2, y + 72), Color(1, 1, 1, 0.55 * k), 24, HORIZONTAL_ALIGNMENT_CENTER)


func _txt(font: Font, s: String, at: Vector2, c: Color, size: int, align: HorizontalAlignment) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= w / 2
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= w
	draw_string_outline(font, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0.06, 0.05, 0.08, c.a))
	draw_string(font, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
