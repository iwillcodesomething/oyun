class_name DebugOverlay
extends CanvasLayer
## Ölçüm ekranı (ROADMAP 6.0 performans tablosu): FPS, %1 en düşük kare, bellek, açılış süresi,
## grafik arka ucu, cihaz bilgisi ve telefonda determinizm kontrolü.
## S25+ ölçümleri "ön test"tir; performans kabulü orta segment cihazda verilir.

const WINDOW_FRAMES := 3600   # ~60 sn @ 60 FPS

var startup_ms: int = 0
var _label: Label
var _det: Label
var _frames := PackedFloat32Array()
var _cursor := 0
var _peak_mem := 0.0
var _accum := 0.0


func _ready() -> void:
	layer = 100
	_frames.resize(WINDOW_FRAMES)
	# Ekranın altına yerleşir; oyun alanının üst kısmını (skor) kapatmaz.
	var holder := VBoxContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.offset_left = 12; holder.offset_right = -12; holder.offset_bottom = -12
	holder.alignment = BoxContainer.ALIGNMENT_END
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.modulate.a = 0.85
	holder.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 20)
	box.add_child(_label)
	var btn := Button.new()
	btn.text = "Determinizm kontrolü"
	btn.add_theme_font_size_override("font_size", 22)
	btn.pressed.connect(_run_determinism)
	box.add_child(btn)
	var exp := Button.new()
	exp.text = "Analitiği panoya kopyala (CSV)"
	exp.add_theme_font_size_override("font_size", 22)
	exp.pressed.connect(func():
		DisplayServer.clipboard_set(Analytics.tracker.to_csv())
		_det.text = "Analitik CSV panoya kopyalandı.")
	box.add_child(exp)
	_det = Label.new()
	_det.add_theme_font_size_override("font_size", 20)
	box.add_child(_det)


func _process(delta: float) -> void:
	_frames[_cursor % WINDOW_FRAMES] = delta
	_cursor += 1
	_peak_mem = maxf(_peak_mem, Performance.get_monitor(Performance.MEMORY_STATIC))
	_accum += delta
	if _accum >= 0.25:
		_accum = 0.0
		_refresh()


func _refresh() -> void:
	var n := mini(_cursor, WINDOW_FRAMES)
	var arr := _frames.slice(0, n)
	arr.sort()
	var p99 := arr[int(n * 0.99) - 1] if n >= 100 else 0.0
	var low1 := (1.0 / p99) if p99 > 0.0 else 0.0
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vmem := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	_label.text = "\n".join([
		"ÖN TEST (performans kabulü orta segment cihazda)",
		"FPS %d · %%1 en düşük %.0f (son %d kare)" % [Engine.get_frames_per_second(), low1, n],
		"Kare süresi %.1f ms" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		"Bellek %.0f MB (en yüksek %.0f) · Video %.0f MB" % [mem, _peak_mem / 1048576.0, vmem],
		"Açılış → ilk sahne %d ms" % startup_ms,
		"Arka uç %s · %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()],
		"%s · %s %s · Godot %s" % [OS.get_model_name(), OS.get_name(), OS.get_version(), Engine.get_version_info()["string"]],
		_analytics_line(),
	])


func _analytics_line() -> String:
	var a: Dictionary = Analytics.summary()
	return "Bugün: %d oturum · %.1f dk oyun · %d tur · 7 gün ort. %.1f dk/gün" % [a["sessions"], a["play_min"], a["rounds"], a["avg7_play_min"]]


func _run_determinism() -> void:
	var r := DeterminismCheck.run()
	_det.text = "%s · skor %d · karma %d (beklenen %d / %d)" % [
		"EŞLEŞTİ" if r["match"] else "FARKLI", r["score"], r["hash"],
		DeterminismCheck.EXPECTED_SCORE, DeterminismCheck.EXPECTED_HASH]
