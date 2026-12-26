extends SceneTree
## MENÜ → İHALE listesi: bütün ihaleler ad, yıldız ve kilitle görünür; listeyi açmak dünyayı kurmaz;
## kilitli ihale seçilemez; şu anki ihale yeniden seçilince dünya kurulmaz; başka ihale seçilince bir kez kurulur.
## Geri tuşu listeden MENÜ'ye döner.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_liste.gd
var r: RoundRunner
var m: MeydanModule
var kare := 0
var hatalar := PackedStringArray()
var k0 := 0


func _bekle(k: bool, h: String) -> void:
	if not k:
		hatalar.append(h)


func _process(_d: float) -> bool:
	kare += 1
	if kare == 1:
		var sv := root.get_node("Save")
		sv.set_setting(MeydanIhale.K_YILDIZ, {"1": 3, "2": 2})   # toplam 5: sezon (6) ve üst ihaleler kilitli
		sv.set_setting(MeydanIhale.K_NO, 1)
		sv.set_setting(MeydanIhale.K_SEZON, {})
		r = RoundRunner.new()
		root.add_child(r)
		m = MeydanModule.new()
		m.mod_zorla = "ihale"
		root.add_child(m)
		r.begin(m, 42, {})
		return false
	if kare == 40:
		k0 = m._kurulum_no
		m.hud.menu_ac()
		if not "liste_acik" in m.hud:
			hatalar.append("MENÜ'de ihale listesi yok (İHALE düğmesi ihaleleri sırayla geziyor)")
			return _bitir()
		m.hud.liste_acik = true
	elif kare == 43:
		var l: Array = m.ihale_listesi()
		_bekle(l.size() == MeydanIhale.LISTE.size() + 2, "listede %d satır var, %d bekleniyordu" % [l.size(), MeydanIhale.LISTE.size() + 2])
		var kilitli := 0
		for e in l:
			if not bool(e["acik"]):
				kilitli += 1
		_bekle(kilitli > 0, "toplam 5 yıldızla kilitli ihale görünmüyor")
		_bekle(m._kurulum_no == k0, "listeyi açmak dünyayı yeniden kurdu")
		_bekle(not m.ihale_sec(-1), "kilitli Taşeron Sezonu seçilebildi")
		_bekle(m._kurulum_no == k0, "kilitli ihaleye dokunmak dünyayı kurdu")
		_bekle(m.ihale_sec(1) and m._kurulum_no == k0, "şu anki ihale yeniden seçilince dünya kuruldu")
		m.geri()
		_bekle(m.hud.menu_acik and not m.hud.liste_acik, "geri tuşu listeden MENÜ'ye dönmedi")
		m.hud.liste_acik = true
	elif kare == 45 and OS.get_environment("LISTE_RESIM") != "":
		root.get_texture().get_image().save_png(OS.get_environment("LISTE_RESIM"))
	elif kare == 46:
		# Listede İhale 2 satırına dokunulur (düğmeler çizim sırasıyla: başlıktan sonra satır 2)
		var hits: Array = m.hud._hits
		_bekle(hits.size() >= 3, "listede dokunulacak satır yok")
		if hits.size() >= 3:
			(hits[1][1] as Callable).call()
		_bekle(int(m.ihale.get("no", 0)) == 2, "İhale 2 seçilmedi (şu an %s)" % str(m.ihale.get("no")))
		_bekle(m._kurulum_no == k0 + 1, "seçimde dünya bir kez kurulmadı (%d kurulum)" % (m._kurulum_no - k0))
		_bekle(not m.hud.menu_acik, "seçimden sonra menü açık kaldı")
		return _bitir()
	return false


func _bitir() -> bool:
	for h in hatalar:
		push_error("LİSTE KONTROL: " + h)
	print("LİSTE KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
	quit(0 if hatalar.is_empty() else 1)
	return true
