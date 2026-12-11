extends SceneTree
## A7-G görsel kapı (G12): Meydan'ı telefon çözünürlüğünde açar, ilk atışı yapar, 4 görüntü alır.
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --fixed-fps 60 --resolution 1080x2340 \
##   --script res://tests/shot_meydan.gd -- <klasör> [kapi|bak]
## kapi: 1-once.png (atış öncesi) · 2-an-1.png (çarpma + 0,35 sn) · 3-an-2.png (+1,6 sn, çöküş sürerken)
##       · 4-sonra.png (aynı açı, toz dağıldıktan sonra). 1 ile 4 aynı kamera açısındandır.
## bak:  tek görüntü (varsayılan oyun kamerası), görsel ayar için.
var m: MeydanModule
var r: RoundRunner
var out := "/tmp"
var mod := "kapi"
var frame := 0
var _ates_kare := -1
var _carpma_t := -1.0
var _cekilen := {}
var _t := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: mod = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1080, 2340)
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	root.add_child(m)
	r.begin(m, 42, {})
	print("renderer: ", RenderingServer.get_current_rendering_method(), " / ", RenderingServer.get_current_rendering_driver_name())


func _process(delta: float) -> bool:
	frame += 1
	_t = Engine.get_physics_frames() / 60.0   # benzetim zamanı (yavaş yazılım çiziciden bağımsız)
	if frame == 10:
		_kamera_kapi()
	if mod == "gunes" and frame >= 12:
		# Gökyüzündeki güneş, DirectionalLight'ın geldiği yönde görünmeli (sky_rotation doğrulaması).
		var adaylar := [Vector3(0.448, 0, -0.894), Vector3(-0.448, 0, 0.894), Vector3(-0.448, 0, -0.894)]
		var i := (frame - 12) / 8
		if i >= adaylar.size():
			return true
		if (frame - 12) % 8 == 0:
			var d: Vector3 = adaylar[i] * cos(deg_to_rad(37.0)) + Vector3(0, sin(deg_to_rad(37.0)), 0)
			m.kamera_sabitle(Vector3(0, 40, 0), Vector3(0, 40, 0) + d * 10.0)
			m.cam.fov = 60.0
		if (frame - 12) % 8 == 6:
			_cek("gunes_%d.png" % i)
		return false
	if mod == "bak_test" and frame == 11:
		m._sun.light_energy = 5.0
		m._env.ambient_light_energy = 0.3
		var deg := OS.get_environment("DEG")
		if "adj" in deg: m._env.adjustment_enabled = false
		if "fog" in deg: m._env.fog_enabled = false
		if "glow" in deg: m._env.glow_enabled = false
		if "ton" in deg: m._env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		if "refl" in deg: m._env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		print("sun ", m._sun.global_basis.z, " visible ", m._sun.is_visible_in_tree(), " shadow ", m._sun.shadow_enabled)
	if mod == "bak_golgesiz" and frame == 11:
		m._sun.shadow_enabled = false
	if mod.begins_with("bak"):
		if frame == int(OS.get_environment("KARE")) if OS.get_environment("KARE") != "" else frame == 40:
			_cek("bak.png")
			return true
		return false
	if frame == 40:
		_cek("1-once.png")
	if frame == 45:
		m.ates_bas()
		_ates_kare = frame
	# Mermi çarpınca _mermiler boşalır
	if _ates_kare > 0 and _carpma_t < 0.0 and m._mermiler.is_empty() and frame > _ates_kare + 1:
		_carpma_t = _t
		print("carpma kare ", frame)
	if _carpma_t >= 0.0:
		var dt := _t - _carpma_t
		if dt >= 0.35 and not _cekilen.has("an1"):
			_cekilen["an1"] = true
			_cek("2-an-1.png")
		if dt >= 1.6 and not _cekilen.has("an2"):
			_cekilen["an2"] = true
			_cek("3-an-2.png")
		if dt >= 7.0 and not _cekilen.has("sonra"):
			_cekilen["sonra"] = true
			_cek("4-sonra.png")
			print("puan ", m.puan, " cokus ", m.cokus_sayisi, " parca ", m._parcalar.size())
			return true
	if frame > 3000:
		push_error("zaman aşımı")
		return true
	return false


## Oyun kamerasının kendisi: tankın arkasından, belediyeye bakan açı. Atış öncesi ve sonrası aynı kalsın
## diye sabitlenir (oyunda kamera tankı izler; tank bu sırada hareket etmez).
func _kamera_kapi() -> void:
	m._kamera(1.0)
	m.kamera_sabitle(m.cam.global_position, m.cam.global_position + (-m.cam.global_basis.z) * 30.0)


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(ad))
	print("kaydedildi ", ad, " fps ", Engine.get_frames_per_second())
