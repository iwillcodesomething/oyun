extends SceneTree
## İhale açılışı: tank ilk hedefe dönük başlamalı. Açılıştan ~3 sn sonra (kamera süzülüşü bitince),
## oyuncu hiçbir şeye dokunmadan nişan bir hedefin (ya da kolonunun) üstünde olmalı ve bütün
## hedeflerden en az biri ekranda görünmeli.
## DOKUN yalnız nişan hedefteyken görünür; tank hedeften çevrilince DOKUN kaybolur, ekran dışı hedef
## için kenarda yön oku çıkar.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_acilis.gd -- [ihale_no ...]
var r: RoundRunner
var m: MeydanModule
var kare := 0
var sira: Array = []
var i := 0
var hatalar := PackedStringArray()


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		for x in MeydanIhale.LISTE:
			sira.append(str(int(x["no"])))
		sira.append("g20815")
		sira.append("g20836")
		sira.append("s42")
	else:
		sira = Array(a)
	root.size = Vector2i(720, 1560)


func _ac(k: String) -> void:
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "ihale"
	if k.begins_with("g"):
		m.ihale_zorla = 0
		m.ihale_gun = int(k.substr(1))
	elif k.begins_with("s"):
		m.ihale_zorla = -1
		m.sezon_tohum = int(k.substr(1))
		m.sezon_zorla = MeydanIhale.sezon_yeni(int(k.substr(1)))
	else:
		m.ihale_zorla = int(k)
	root.add_child(m)
	r.begin(m, 42, {})


func _process(_d: float) -> bool:
	kare += 1
	if kare == 1:
		_ac(String(sira[i]))
		return false
	if kare == 178 and OS.get_environment("ACILIS_RESIM") != "":
		root.get_texture().get_image().save_png(OS.get_environment("ACILIS_RESIM").path_join("acilis-%s.png" % sira[i]))
	if kare == 238 and OS.get_environment("ACILIS_RESIM") != "":
		root.get_texture().get_image().save_png(OS.get_environment("ACILIS_RESIM").path_join("ters-%s.png" % sira[i]))
	if kare == 180:
		var gorunen := 0
		var vs := Vector2(m._sv.size)
		for ad in m.ihale["hedef"]:
			var n := m._ihale_bina(String(ad))
			if n == null:
				continue
			var p := n.global_position + Vector3(0, 4, 0)
			if not m.cam.is_position_behind(p):
				var sp := m.cam.unproject_position(p)
				if Rect2(Vector2.ZERO, vs).has_point(sp):
					gorunen += 1
		var tur := m.nisan_turu
		if OS.get_environment("ACILIS_AYRINTI") != "":
			for ad in m.ihale["hedef"]:
				var n := m._ihale_bina(String(ad))
				var b := n as MeydanBina
				var on := b.global_transform * Vector3(0, 0, b.derin * MeydanBina.P / 2.0)
				var tepe := b.global_transform * Vector3(0, b.kat * 3.0, b.derin * MeydanBina.P / 2.0)
				print("   %s uzaklık %.1f m, kat %d, ön-alt ekranda %s, ön-tepe %s, nişan noktası %s, ekran %s" % [ad, n.global_position.distance_to(m.tank.global_position), b.kat, str(m.cam.unproject_position(on)), str(m.cam.unproject_position(tepe)), str(Vector2(m._sv.size) * Vector2(0.5, 0.4)), str(m._sv.size)])
		print("AÇILIŞ %s · nişan %s · ekranda %d/%d hedef" % [sira[i], tur if tur != "" else "boş", gorunen, (m.ihale["hedef"] as Array).size()])
		# Nişan hedefte olmalı. Tek istisna: alçak ve uzak bir hedefte nişan çatının hemen üstünden boşluğa
		# gidebilir; o zaman hedef ekranın ortasında (tank ona dönük) olmalı ve nişan korunana/komşuya düşmemeli.
		if not tur in ["hedef", "kolon"]:
			var ortada := false
			if tur == "":
				for ad in m.ihale["hedef"]:
					var n := m._ihale_bina(String(ad))
					if n != null and not m.cam.is_position_behind(n.global_position):
						var sp := m.cam.unproject_position(n.global_position)
						if absf(sp.x - m._sv.size.x * 0.5) < m._sv.size.x * 0.12:
							ortada = true
			if ortada:
				print("   %s: nişan çatının üstünden boşluğa gidiyor, hedef ekranın ortasında; DOKUN görünmez" % sira[i])
			else:
				hatalar.append("%s: açılışta nişan hedefte değil (%s)" % [sira[i], tur])
		if gorunen == 0:
			hatalar.append("%s: açılışta hiçbir hedef ekranda değil" % sira[i])
		var dk = m.hud.get("dokun_acik")
		if dk == null:
			dk = m.atis_sayisi == 0   # eski kod: ilk atıştan önce her zaman
		if tur in ["hedef", "kolon"] and not dk:
			hatalar.append("%s: nişan hedefteyken DOKUN görünmüyor" % sira[i])
		# Tank hedeften tam ters yöne çevrilir (oyuncu joystickle döndü)
		m.tank.rotation.y += PI
		m._cam_yaw = m.tank.rotation.y
		m._kamera(1.0, true)
	if kare == 240:
		var dk = m.hud.get("dokun_acik")
		if dk == null:
			dk = m.atis_sayisi == 0
		var oklar = m.hud.get("yon_oklari")
		var n_ok: int = (oklar as Array).size() if oklar != null else 0
		print("AÇILIŞ %s ters · nişan %s · DOKUN %s · yön oku %d" % [sira[i], m.nisan_turu if m.nisan_turu != "" else "boş", "var" if dk else "yok", n_ok])
		if dk and not m.nisan_turu in ["hedef", "kolon"]:
			hatalar.append("%s: nişan hedefte değilken DOKUN yanıp sönüyor (%s)" % [sira[i], m.nisan_turu])
		if n_ok == 0:
			hatalar.append("%s: ekran dışındaki hedef için yön oku yok" % sira[i])
		r.running = false
		m.queue_free()
		r.queue_free()
		i += 1
		kare = 0
		if i >= sira.size():
			for h in hatalar:
				push_error("AÇILIŞ KONTROL: " + h)
			print("AÇILIŞ KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
			quit(0 if hatalar.is_empty() else 1)
			return true
	return false
