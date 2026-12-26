extends SceneTree
## V3 kontrolü: su kulesi vurulunca devrilip yere iner ve su sıçratır; üst geçidin tabliyesi düşer.
## İsteğe bağlı görüntü: -- <klasör> (sonra.png). Başarısızsa çıkış 1.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_yapi.gd
var m: MeydanModule
var r: RoundRunner
var kare := 0
var hatalar := PackedStringArray()
var klasor := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: klasor = args[0]
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	root.add_child(m)
	r.begin(m, 42, {})


func _process(_d: float) -> bool:
	kare += 1
	if kare == 60:
		var kule: MeydanYapi = m.yapilar[0]
		m.patlama(kule.global_position + Vector3(-1.5, 10.5, -1.5), 3.2, 9.0)
		var gecit: MeydanYapi = m.yapilar[1]
		m.patlama(gecit.global_position + Vector3(0, 5.8, 0), 3.2, 9.0)
		if klasor != "":
			m.kamera_sabitle(Vector3(10, 14, 12), Vector3(26, 4, 26))
	if kare == 420 and klasor != "":
		root.get_texture().get_image().save_png(klasor.path_join("yapi-kule.png"))
		m.kamera_sabitle(Vector3(-14, 9, 10), Vector3(-28, 3, 0))
	if kare == 430 and klasor != "":
		root.get_texture().get_image().save_png(klasor.path_join("yapi-gecit.png"))
	if kare < 440:
		return false
	var kule: MeydanYapi = m.yapilar[0]
	var govde := kule.parcalar[0] as RigidBody3D
	var egim := rad_to_deg(govde.global_basis.y.angle_to(Vector3.UP))
	if egim < 60.0:
		hatalar.append("su kulesi devrilmedi (eğim %.0f°)" % egim)
	if not kule.get("_yere_carpti"):
		hatalar.append("su kulesi yere çarpmadı (su sıçraması yok)")
	var gecit: MeydanYapi = m.yapilar[1]
	var en_yuksek := 0.0
	for pr in gecit.parcalar:
		en_yuksek = maxf(en_yuksek, (pr as Node3D).global_position.y)
	if en_yuksek > 4.0:
		hatalar.append("üst geçit tabliyesi düşmedi (en yüksek parça %.1f m)" % en_yuksek)
	for y in m.yapilar:
		for pr in (y as MeydanYapi).parcalar:
			var py := (pr as Node3D).global_position.y
			if py < -2.0 or py > 30.0:
				hatalar.append("%s parçası dünya dışına çıktı (y %.1f)" % [(y as MeydanYapi).ad, py])
	if not ("SU KULESİ" in m.cokenler and "ÜST GEÇİT" in m.cokenler):
		hatalar.append("manşet/çöken listesi eksik: %s" % [m.cokenler])
	print("YAPI KONTROL kule eğimi %.0f° · geçit en yüksek %.1f m · puan %d" % [egim, en_yuksek, m.puan])
	if hatalar.is_empty():
		print("YAPI KONTROL GEÇTİ")
		quit(0)
	else:
		for h in hatalar:
			push_error("YAPI KONTROL: " + h)
		quit(1)
	return true
