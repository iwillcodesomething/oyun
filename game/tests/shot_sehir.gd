extends SceneTree
## A5.1 görsel doğrulama: 2×2 km ada şehri, semtler, chunk yükleme süresi.
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --resolution 1080x2340 --script res://tests/shot_sehir.gd -- <klasör>
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0
var stops := [
	["merkez", Vector3(20, 0.3, 20)],
	["gokdelen", Vector3(-120, 0.3, -300)],
	["carsi", Vector3(160, 0.3, 120)],
	["banliyo", Vector3(-500, 0.3, 0)],
	["liman", Vector3(600, 0.3, -100)],
	["rihtim", Vector3(905, 0.3, 200)],
	["sanayi", Vector3(400, 0.3, 600)],
	["gecekondu", Vector3(-400, 0.3, 600)],
	["cevreyolu", Vector3(300, 0.3, 960)],
]
var _i := -1
var _t0 := 0
var ov: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 42, {})


func _snap(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _process(_d: float) -> bool:
	frame += 1
	if frame == 2:
		m.hud.dpi_override = 505.0
		m.hud._update_scale()
		m.tutorial_skip()
		m.politics.bot_free_for_test()
	if frame >= 6 and (frame - 6) % 30 == 20 and _i >= 0:
		# kuşbakışı: semtin genel görünümü
		if ov == null:
			ov = Camera3D.new()
			ov.fov = 60.0
			ov.far = 400.0
			m.world.add_child(ov)
		var p: Vector3 = stops[_i][1]
		ov.global_position = p + Vector3(0, 90, 70)
		ov.look_at(p, Vector3.UP)
		ov.current = true
	if frame >= 6 and (frame - 6) % 30 == 0:
		if _i >= 0:
			_snap(stops[_i][0] + "_kus")
			ov.current = false
			m.cam.current = true
		_i += 1
		if _i >= stops.size():
			print("CHUNKS loaded_total=%d active=%d" % [m.city.loaded_count, m.city.chunks.size()])
			quit(0)
			return true
		m.player.global_position = stops[_i][1]
		m.player.velocity = Vector3.ZERO
		_t0 = Time.get_ticks_usec()
		m.city.load_around_now()
		print("SEMT %s: %s · yükleme %.1f ms · chunk %d" % [stops[_i][0], SokakCity.district_name(stops[_i][1]),
			(Time.get_ticks_usec() - _t0) / 1000.0, m.city.chunks.size()])
	return false
