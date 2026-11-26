class_name ShareCard
extends RefCounted
## Paylaşılabilir sonuç kartı (İ5; x-algorithm'de en yüksek pozitif ağırlık paylaşımdır).
## Mekanikten bağımsız alanlar: günlük numara, tarih, skor, kırılan rekor katmanı, kıl payı sayısı,
## tur zaman çizelgesi (emoji ızgarası). Spoiler yok: tur içeriği değil, yalnızca performansın şekli.

const GRID_CELLS := 10
const GAME_NAME := "Prototip"   # Oyun adı Sprint 3'te belirlenecek.


## Zaman çizelgesini 10 hücreye böler: 🟩 güçlü dilim, 🟨 zayıf dilim, ⬛ puansız, 🟧 kıl payı olan dilim.
static func grid(timeline: Array, near_ticks: Array, total_ticks: int) -> String:
	if timeline.is_empty():
		return ""
	var n := GRID_CELLS
	var gains := []
	var max_gain := 0
	for i in n:
		var a := int(floor(float(i) * timeline.size() / n))
		var b := int(floor(float(i + 1) * timeline.size() / n)) - 1
		b = clampi(b, a, timeline.size() - 1)
		var start_v := 0 if a == 0 else int(timeline[a - 1])
		var g := int(timeline[b]) - start_v
		gains.append(g)
		max_gain = maxi(max_gain, g)
	var near_cells := {}
	for tk in near_ticks:
		near_cells[clampi(int(float(tk) / maxi(1, total_ticks) * n), 0, n - 1)] = true
	var out := ""
	for i in n:
		if near_cells.has(i) and int(gains[i]) < max_gain * 0.6:
			out += "🟧"
		elif int(gains[i]) <= 0:
			out += "⬛"
		elif int(gains[i]) >= max_gain * 0.6:
			out += "🟩"
		else:
			out += "🟨"
	return out


static func tier_text(tier: String) -> String:
	match tier:
		RecordBook.TIER_ALL: return "Tüm zamanların en iyisi"
		RecordBook.TIER_WEEK: return "Haftanın en iyisi"
		RecordBook.TIER_DAY: return "Günün en iyisi"
	return ""


## Paylaşım metni (görsel olmadan da çalışır).
static func text(day: int, score: int, tier: String, near: Dictionary, grid_s: String) -> String:
	var lines := PackedStringArray()
	lines.append("%s #%d · %s" % [GAME_NAME, DailySeed.challenge_number(day), DailySeed.date_label(day)])
	var head := "%s puan" % EndScreen._fmt(score)
	if tier_text(tier) != "":
		head += " · " + tier_text(tier)
	lines.append(head)
	if grid_s != "":
		lines.append(grid_s)
	if int(near.get("count", 0)) > 0:
		lines.append("Kıl payı %d · en yakın %%%d" % [near["count"], near["best_percent"]])
	return "\n".join(lines)


## Kart görselini 1080×1350 (4:5) olarak çizer ve PNG kaydeder. Ağaca eklenmiş bir düğüm gerekir.
static func render(host: Node, day: int, score: int, tier: String, near: Dictionary, timeline: Array, path: String) -> Error:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1350)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.transparent_bg = false
	host.add_child(vp)
	var root := ColorRect.new()
	root.color = UiKit.C_BG
	root.size = Vector2(1080, 1350)
	vp.add_child(root)
	var box := VBoxContainer.new()
	box.position = Vector2(90, 140)
	box.size = Vector2(900, 1100)
	box.add_theme_constant_override("separation", 28)
	root.add_child(box)
	UiKit.label(box, "%s #%d" % [GAME_NAME, DailySeed.challenge_number(day)], 64, UiKit.C_DIM)
	UiKit.label(box, DailySeed.date_label(day), 44, UiKit.C_DIM)
	UiKit.label(box, EndScreen._fmt(score), 200, UiKit.C_TEXT)
	UiKit.label(box, tier_text(tier), 64, UiKit.C_ACCENT)
	var chart := _Chart.new()
	chart.timeline = timeline
	chart.custom_minimum_size = Vector2(900, 260)
	box.add_child(chart)
	if int(near.get("count", 0)) > 0:
		UiKit.label(box, "Kıl payı %d · en yakın %%%d" % [near["count"], near["best_percent"]], 52, UiKit.C_TEXT)
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	var img := vp.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	vp.queue_free()
	return err


## Skor zaman çizelgesi grafiği (mekanikten bağımsız).
class _Chart extends Control:
	var timeline: Array = []

	func _draw() -> void:
		if timeline.size() < 2:
			return
		var mx := maxf(1.0, float(timeline.max()))
		var pts := PackedVector2Array()
		for i in timeline.size():
			pts.append(Vector2(size.x * i / (timeline.size() - 1), size.y - size.y * float(timeline[i]) / mx))
		draw_polyline(pts, UiKit.C_GOOD, 8.0, true)
