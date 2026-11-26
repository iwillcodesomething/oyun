extends RefCounted
var t


func test_grid_shapes() -> bool:
	# 30 sn: ilk yarı hızlı skor, sonra durgun; 22. saniyede kıl payı
	var tl := []
	for s in 30:
		tl.append(s * 100 if s < 15 else 1400 + (s - 15) * 10)
	var g := ShareCard.grid(tl, [22 * 60], 1800)
	t.eq(g.length(), 10, "10 hücre")
	t.ok(g.begins_with("🟩"), "güçlü başlangıç yeşil")
	t.ok(g.contains("🟧"), "kıl payı dilimi turuncu")
	t.eq(ShareCard.grid([], [], 0), "", "boş zaman çizelgesi")
	return true


func test_text_content() -> bool:
	var txt := ShareCard.text(20783, 1740, RecordBook.TIER_WEEK, {"count": 3, "best_percent": 94}, "🟩🟨")
	t.ok(txt.begins_with("Prototip #1 · 2026-11-26"), "başlık ve numara")
	t.ok(txt.contains("1.740 puan · Haftanın en iyisi"), "skor ve katman")
	t.ok(txt.contains("Kıl payı 3 · en yakın %94"), "kıl payı")
	t.ok(not txt.contains("!"), "ünlem yok (metin kuralları)")
	return true


func test_runner_timeline() -> bool:
	var r := RoundRunner.new()
	var m := TestBarModule.new()
	r.begin(m, 5, {RoundModule.RULE_DURATION_SECONDS: 3})
	for i in 200:
		if r.running:
			r._step_once()
	t.eq(r.timeline.size(), 4, "3 sn tur = 0,1,2,3. saniye örnekleri")
	m.free(); r.free()
	return true
