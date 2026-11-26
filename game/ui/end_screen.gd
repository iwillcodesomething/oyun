class_name EndScreen
extends Control
## Tur sonu ekranı iskeleti: skor, kırılan rekor katmanı, kıl payı özeti, "Tekrar" ve "Meta".
## Görsel kimlik Sprint 4'te; burada yalnızca yerleşim ve bilgi akışı vardır.
## Metinler: docs/TURKCE-METIN-KURALLARI.md (kısa, sayı odaklı, en fazla bir ünlem).

signal retry
signal menu
signal meta
signal share

var _title: Label
var _score: Label
var _tier: Label
var _near: Label
var _best: Label
var _meta_info: Label
var _share_btn: Button
var _notif_btn: Button
var _share_status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.07, 0.08, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 48; box.offset_right = -48; box.offset_top = 160; box.offset_bottom = -80
	box.add_theme_constant_override("separation", 20)
	add_child(box)
	_title = _label(box, 32, Color(1, 1, 1, 0.6))
	_score = _label(box, 96, Color(1, 1, 1))
	_tier = _label(box, 40, Color(0.98, 0.75, 0.3))
	_near = _label(box, 32, Color(1, 1, 1, 0.85))
	_best = _label(box, 26, Color(1, 1, 1, 0.55))
	_meta_info = _label(box, 30, Color(0.5, 0.9, 0.55))
	box.add_child(DailyCountdown.new(24))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var again := _button(box, "Tekrar", 44)
	again.pressed.connect(func(): retry.emit())
	_share_btn = _button(box, "Paylaş", 36)
	_share_btn.pressed.connect(func(): share.emit())
	_share_status = _label(box, 24, Color(1, 1, 1, 0.55))
	# Bildirim izni bağlam içinde: seri başladıktan sonra, bir kez sorulur (ROADMAP 3.2, [K22]).
	_notif_btn = _button(box, "Seri bitmeden haber ver", 28)
	_notif_btn.visible = false
	_notif_btn.pressed.connect(func():
		Save.set_setting("notif_asked", true)
		NotificationService.request_permission()
		_notif_btn.visible = false
		set_share_status("Bildirimler: günde en fazla 2, 22.00–09.00 arası sessiz."))
	var meta_btn := _button(box, "Üretime dön", 30)
	meta_btn.pressed.connect(func(): meta.emit())


func show_result(result: Dictionary, rec: Dictionary, near: Dictionary, title: String, meta_res: Dictionary = {}) -> void:
	_title.text = title
	_score.text = _fmt(int(result.get("score", 0)))
	match String(rec.get("tier", "none")):
		RecordBook.TIER_ALL: _tier.text = "Tüm zamanların en iyisi"
		RecordBook.TIER_WEEK: _tier.text = "Haftanın en iyisi"
		RecordBook.TIER_DAY: _tier.text = "Günün en iyisi"
		_:
			var gap := int(rec.get("gap", 0))
			_tier.text = "Günün rekoruna %s puan kaldı" % _fmt(gap) if gap > 0 else "Günün rekoruna eşit"
	var detail := String((result.get("stats", {}) as Dictionary).get("summary", ""))
	if detail != "":
		_near.text = detail   # modülün kendi tur özeti (ör. Kural Dışı: kasaya giren / kaybedilen)
	elif int(near.get("count", 0)) > 0:
		_near.text = "Kıl payı: %d kez · en yakın %%%d" % [near["count"], near["best_percent"]]
	else:
		_near.text = ""
	_best.text = "Gün %s · Hafta %s · Tüm zamanlar %s" % [_fmt(int(rec.get("day_best", 0))), _fmt(int(rec.get("week_best", 0))), _fmt(int(rec.get("all_best", 0)))]
	_meta_info.text = meta_lines(meta_res)
	# İ5: günlük sonuç, aynı içeriği oynayanlarla kıyaslanabilir; paylaşım yalnızca günlük turda.
	_share_btn.visible = bool(result.get("daily", false))
	_share_status.text = ""
	var st: Dictionary = meta_res.get("streak", {})
	_notif_btn.visible = not st.is_empty() and NotificationService.permission_state() == "denied" and not bool(Save.setting("notif_asked", false))
	visible = true


func set_share_status(text: String) -> void:
	_share_status.text = text


## Tur → meta bağlantısını görünür kılar (İ3): ödül, çarpan değişimi, hedef ve görevler.
static func meta_lines(m: Dictionary) -> String:
	if m.is_empty():
		return ""
	var lines := PackedStringArray()
	lines.append("+%s üretim" % (m["reward"] as BigNum).format())
	var mult: Dictionary = m.get("multiplier", {})
	if mult.get("raised", false):
		lines.append("Günlük çarpan %s → %s" % [UiKit.mult_text(mult["previous"]), UiKit.mult_text(mult["value"])])
	if float(m.get("diminishing", 1.0)) < 1.0:
		lines.append("Bugünkü %d. tur: ödül %%%d" % [m["rounds_today"], int(float(m["diminishing"]) * 100.0)])
	for gl in m.get("new_goals", []):
		lines.append("Prestij hedefi: %s ✓" % gl)
	for tl in m.get("new_tasks", []):
		lines.append("Görev: %s ✓" % tl)
	var st: Dictionary = m.get("streak", {})
	if not st.is_empty() and not st.get("already", false):
		var sl := "Seri %d gün" % int(st["current"])
		if int(st.get("used_freezes", 0)) > 0:
			sl += " (dondurucu kullanıldı)"
		if st.get("ring_completed", false):
			sl += " · halka tamam, +1 dondurucu"
		lines.append(sl)
	if m.get("can_prestige", false):
		lines.append("Prestij açık.")
	if m.get("celebrate", false):
		lines.append("Bugünü tamamladın. Yarın yeni tur var.")
	return "\n".join(lines)


## Binlik ayırıcı nokta (Türkçe yazım): 3420 → 3.420
static func _fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 112)
	b.add_theme_font_size_override("font_size", size)
	parent.add_child(b)
	return b
