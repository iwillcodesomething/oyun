extends SceneTree
## Ölçüm: tek chunk üretimi kaç ms sürüyor (kare takılmasının ana adayı)?
## godot --headless --path game --script res://tests/olc_chunk.gd
var m: SokakModule
var frame := 0


func _initialize() -> void:
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 7, {})


func _process(_d: float) -> bool:
	frame += 1
	if frame == 10:
		var c: SokakCity = m.city
		var times: Array = []
		for x in range(-6, 6):
			var ci := Vector2i(x, 5)
			if c.chunks.has(ci):
				continue
			var t0 := Time.get_ticks_usec()
			c.load_chunk(ci)
			times.append((Time.get_ticks_usec() - t0) / 1000.0)
		times.sort()
		print("CHUNK ms: n=%d min=%.1f medyan=%.1f max=%.1f" % [times.size(), times[0], times[times.size() / 2], times[-1]])
		return true
	return false
