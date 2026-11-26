class_name DailyCountdown
extends Label
## "Yeni günlük tura kalan süre" geri sayımı. Günlük tur UTC gece yarısında değişir (karar: UTC);
## kalan süre ve değişim saati cihazın yerel saatine göre gösterilir. Saniyede bir güncellenir.

var _acc := 1.0


func _init(font_size: int = 26) -> void:
	add_theme_font_size_override("font_size", font_size)
	add_theme_color_override("font_color", UiKit.C_DIM)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _process(delta: float) -> void:
	_acc += delta
	if _acc >= 1.0:
		_acc = 0.0
		text = countdown_text(int(Time.get_unix_time_from_system()), int(Time.get_time_zone_from_system().get("bias", 0)) * 60)


## Örnek: "Yeni günlük tur 3 sa 12 dk sonra · 03.00"
static func countdown_text(now: int, offset_s: int) -> String:
	var left := Streak.seconds_left_today(now)
	var reset_local := (now + left + offset_s) % 86400
	var hh := reset_local / 3600
	var mm := (reset_local % 3600) / 60
	var dur: String
	if left >= 3600:
		dur = "%d sa %d dk" % [left / 3600, (left % 3600) / 60]
	elif left >= 60:
		dur = "%d dk" % (left / 60)
	else:
		dur = "%d sn" % left
	return "Yeni günlük tur %s sonra · %02d.%02d" % [dur, hh, mm]
