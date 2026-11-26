class_name FakeModule
extends RoundModule
## SAHTE MODÜL. Tur yuvasının, altyapıya dokunmadan başka bir modülle değiştirilebildiğini
## doğrulamak için vardır. Skor = dokunuş sayısı. Varsayılan süre 5 saniye.

var taps: int = 0
var _end_tick: int = 0
var _tick: int = 0


func module_id() -> String:
	return "fake"


func _on_start() -> void:
	taps = 0
	_tick = 0
	_end_tick = SimClock.seconds_to_ticks(int(rules.get(RULE_DURATION_SECONDS, 5)))


func _on_step(tick: int, actions: int) -> void:
	_tick = tick
	if tick >= _end_tick:
		finish()
		return
	if actions & InputLog.ACTION_TAP:
		taps += 1
		if taps % 5 == 0:
			near_miss.emit({"tick": tick, "pos": Vector2(0.5, 0.5), "ratio": 0.9, "severity": 0.9, "label": "%90"})


func produce_score() -> Dictionary:
	return {"score": taps, "stats": {"taps": taps}}


func state_hash() -> int:
	return DetHash.add(DetHash.add(DetHash.start(), taps), _tick)


func _draw() -> void:
	var r := get_viewport_rect().size
	draw_string(ThemeDB.fallback_font, Vector2(r.x * 0.1, r.y * 0.5), "Sahte modül: %d dokunuş" % taps, HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
