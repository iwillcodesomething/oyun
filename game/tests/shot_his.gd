extends SceneTree
## A6 · Q3 doğrulaması: EYLEM satırı, miting, afiş, araba devirme; hit-stop üst üste binince zaman ölçeği geri döner.
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0
var fails: Array = []
var t0 := 0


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
	match frame:
		2:
			m.hud.dpi_override = 505.0
			m.hud._update_scale()
			m.tutorial_skip()
			m.politics.bot_free_for_test()
			m.politics.actors[0]["para"] = 500.0
			m.player.global_position = Vector3(2.4, 0.3, 14)   # park etmiş sedanın yanı
		20:
			m.hud.eylem_acik_t = 3.5
			var L := m.eylemler()
			print("eylemler: ", L.map(func(e): return e[0]))
			if L[0][0] != "devir": fails.append("arabanın yanında DEVİR yok")
		26: _snap("eylem_satiri")
		28:
			m.hit_stop(0.12)
			t0 = Time.get_ticks_msec()
		30:
			m.hit_stop(0.05)   # ~30 ms sonra ikinci duraklama
		60:
			if absf(Engine.time_scale - 1.0) > 0.001: fails.append("hit-stop sonrası zaman ölçeği %.3f" % Engine.time_scale)
			m.eylem("devir")
		75: _snap("devir")
		110:
			if int(m.stats["flips"]) < 1: fails.append("araba devrilmedi")
			m.eylem("miting")
			m.eylem("afis")
		140: _snap("miting_afis")
		150:
			print("HIS SONUC: ", "TAMAM" if fails.is_empty() else "HATA " + str(fails))
			quit(0 if fails.is_empty() else 1)
			return true
	return false
