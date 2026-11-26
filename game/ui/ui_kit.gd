class_name UiKit
extends RefCounted
## Geçici arayüz yardımcıları (görsel kimlik Sprint 4'te). Tüm ekranlar aynı ölçüleri kullanır.

const C_TEXT := Color(1, 1, 1)
const C_DIM := Color(1, 1, 1, 0.55)
const C_ACCENT := Color(0.98, 0.75, 0.3)
const C_GOOD := Color(0.5, 0.9, 0.55)
const C_BG := Color(0.07, 0.07, 0.08)


static func label(parent: Node, text: String, size: int, color: Color = C_TEXT, center: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, size: int = 32, height: int = 96) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	parent.add_child(b)
	return b


static func full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func duration_text(seconds: int) -> String:
	var h := seconds / 3600
	var m := (seconds % 3600) / 60
	if h > 0:
		return "%d sa %d dk" % [h, m]
	return "%d dk" % maxi(1, m)


static func mult_text(v: float) -> String:
	return ("×%.1f" % v).replace(".", ",")
