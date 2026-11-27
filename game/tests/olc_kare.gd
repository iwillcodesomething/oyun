extends SceneTree
## A5.1 CPU kare süresi (başsız; GPU ölçülmez): semtler arası ışınlama = en kötü chunk yükleme.
## godot --headless --path game --script res://tests/olc_kare.gd
var m: SokakModule
var ms := PackedFloat64Array()
var last := 0
var frame := 0
var pts := [Vector3(20, 0.3, 20), Vector3(-120, 0.3, -300), Vector3(160, 0.3, 120), Vector3(-500, 0.3, 0),
	Vector3(600, 0.3, -100), Vector3(400, 0.3, 600), Vector3(-400, 0.3, 600), Vector3(300, 0.3, 960)]


func _initialize() -> void:
	OS.low_processor_usage_mode_sleep_usec = 0
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 42, {})


func _process(_d: float) -> bool:
	frame += 1
	if frame == 3:
		m.tutorial_skip()
		m.politics.bot_free_for_test()
	if frame < 60:
		last = Time.get_ticks_usec()
		return false
	var now := Time.get_ticks_usec()
	ms.append((now - last) / 1000.0)
	last = now
	if frame % 75 == 0:
		m.player.global_position = pts[(frame / 75) % pts.size()]
	if frame >= 60 + 600:
		ms.sort()
		var avg := 0.0
		for v in ms: avg += v / ms.size()
		print("KARE avg=%.2fms p95=%.2fms p99=%.2fms max=%.2fms (CPU, başsız)" % [avg, ms[int(ms.size() * 0.95)], ms[int(ms.size() * 0.99)], ms[-1]])
		quit()
		return true
	return false
