extends SceneTree
## V3b kontrolü: ÇARŞI mekânı kurulur (14 bina, saat kulesi, 10 tezgâh), ilk atış BEDESTEN'i yıkar,
## saat kulesi vurulunca devrilir, tank 30 sn sürüşte zeminde kalır. İsteğe bağlı görüntü: -- <klasör>
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_carsi.gd
var m: MeydanModule
var r: RoundRunner
var kare := 0
var hatalar := PackedStringArray()
var klasor := ""
var ymin := 99.0
var ymax := -99.0
var rng := RandomNumberGenerator.new()
var joy := Vector2(0, -1)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: klasor = args[0]
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	m.mekan_zorla = "ÇARŞI"
	root.add_child(m)
	r.begin(m, 42, {})
	rng.seed = 9


func _process(_d: float) -> bool:
	kare += 1
	if m.tank == null:
		return false
	if kare == 100 and klasor != "":
		root.get_texture().get_image().save_png(klasor.path_join("carsi-acilis.png"))
	if kare == 45:
		m.ates_bas()
	if kare == 400:
		var saat: MeydanYapi = null
		for y in m.yapilar:
			if (y as MeydanYapi).tur == "saat":
				saat = y
		if saat == null:
			hatalar.append("saat kulesi yok")
		else:
			m.patlama(saat.global_position + Vector3(1, 9, 1), 3.2, 9.0)
	if kare > 120:
		if kare % 240 == 0:
			joy = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		m.hud.joy = joy
	ymin = minf(ymin, m.tank.global_position.y)
	ymax = maxf(ymax, m.tank.global_position.y)
	if kare == 700 and klasor != "":
		m.kamera_sabitle(Vector3(-6, 16, 14), Vector3(6, 3, -22))
	if kare == 710 and klasor != "":
		root.get_texture().get_image().save_png(klasor.path_join("carsi-sonra.png"))
		quit(0)
		return true
	if kare < 1800:
		return false
	if m.mekan != "ÇARŞI":
		hatalar.append("mekân çarşı değil")
	if m.binalar.size() != 14:
		hatalar.append("bina sayısı %d" % m.binalar.size())
	if m.belediye == null or m.belediye.ad != "BEDESTEN":
		hatalar.append("ilk atış hedefi BEDESTEN değil")
	elif not m.belediye.cokuk:
		hatalar.append("BEDESTEN çökmedi")
	if not "SAAT KULESİ" in m.cokenler:
		hatalar.append("saat kulesi devrilmedi")
	if ymin < -0.02 or ymax > 0.02:
		hatalar.append("tank zeminden ayrıldı: %.2f … %.2f" % [ymin, ymax])
	if not m.hedef in MeydanModule.HEDEFLER_CARSI:
		hatalar.append("günün hedefi çarşı listesinde değil: %s" % m.hedef)
	print("ÇARŞI KONTROL bina %d · çöken %s · eşya %d · tank y %.3f…%.3f" % [m.binalar.size(), m.cokenler, m.esyalar.size(), ymin, ymax])
	if hatalar.is_empty():
		print("ÇARŞI KONTROL GEÇTİ")
		quit(0)
	else:
		for h in hatalar:
			push_error("ÇARŞI KONTROL: " + h)
		quit(1)
	return true
