extends SceneTree
## A6 · Q4 doğrulaması: sokak olayları (kavga, protesto, kaza, düğün) ve semt işi; ödül alınır mı?
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0
var fails: Array = []
var sira := ["protesto", "kaza", "dugun", "kavga"]
var i := 0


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
		m.player.global_position = Vector3(160, 0.3, 126)
		m.city.load_around_now()
	if frame >= 10 and (frame - 10) % 40 == 0 and i < sira.size():
		m._sokak_olay_bitir()
		m._sokak_olay_baslat(sira[i])
		m.player.global_position = (m.sokak_olay["pos"] as Vector3) + Vector3(0, 0.3, 8)
		i += 1
	if frame >= 10 and (frame - 10) % 40 == 20 and i <= sira.size():
		_snap("olay_" + sira[i - 1])
		var n0 := float(m.politics.actor(0)["nufuz"])
		m.player.global_position = (m.sokak_olay["pos"] as Vector3) + Vector3(0, 0.3, 1.5)
		for k in 400:
			m._sokak_frame(0.05)
			if m.sokak_olay.is_empty(): break
		if float(m.politics.actor(0)["nufuz"]) <= n0 and sira[i - 1] != "seyyar":
			fails.append("ödül yok: " + sira[i - 1])
	if frame == 200:
		m.player.global_position = Vector3(-420, 0.3, 594)
		m.city.load_around_now()
	if frame == 204:
		m._sokak_frame(0.05)
		if not m.semt_isi.has("gecekondu"): fails.append("gecekondu işi açılmadı")
	if frame == 230: _snap("semt_isi_gecekondu")
	if frame == 240:
		print("YASAM SONUC: ", "TAMAM" if fails.is_empty() else "HATA " + str(fails))
		quit(0 if fails.is_empty() else 1)
		return true
	return false
