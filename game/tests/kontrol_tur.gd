extends SceneTree
## V2 kontrolü: ana sahne (Meydan) üç turu arka arkaya oynatır. Her turun sonunda gazete kartı açılmalı,
## "BİR TUR DAHA" tek dokunuşla yeni tur başlamalı (yeni dünya, puan sıfır, süre dolu). Başarısızsa çıkış 1.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_tur.gd
var main: Node
var kare := 0
var tur := 0
var asama := "bekle"
var bekle := 0
var hatalar := PackedStringArray()
var onceki: Node = null


func _initialize() -> void:
	# Bu kontrol eski serbest turu (günün hedefi) sınar; İhale modu kontrol_ihale.gd'de.
	MeydanModule.test_mod = "santiye"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _mod() -> Node:
	return main.get("current_module")


func _process(_d: float) -> bool:
	kare += 1
	var m := _mod()
	if kare > 6000:
		hatalar.append("zaman aşımı (aşama %s, tur %d)" % [asama, tur])
		return _bitir()
	if m == null or not is_instance_valid(m) or not m.get("_built"):
		return false
	match asama:
		"bekle":
			if m == onceki:
				return false
			tur += 1
			if int(m.get("puan")) != 0:
				hatalar.append("tur %d puanı sıfırdan başlamadı" % tur)
			if String(m.get("hedef")) == "":
				hatalar.append("tur %d günün hedefi yok" % tur)
			m.call("ates_bas")
			asama = "duraklat"
			bekle = 120
		"duraklat":
			# Uygulama arka plana gidince menü açılır, menü açıkken süre akmaz.
			var hud0 = m.get("hud")
			if bekle == 120:
				hud0.set("joy", Vector2(0, -1))   # parmak joystick'te iken uygulama arka plana gider
				hud0.set("_joy_id", 0)
				m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				if hud0.get("joy") != Vector2.ZERO:
					hatalar.append("tur %d arka plana gidince joystick sıfırlanmadı" % tur)
				if not hud0.get("menu_acik"):
					hatalar.append("tur %d arka plana gidince menü açılmadı" % tur)
				m.set_meta("_kalan", float(m.get("time_left")))
			bekle -= 1
			if bekle == 0:
				if absf(float(m.get("time_left")) - float(m.get_meta("_kalan"))) > 0.001:
					hatalar.append("tur %d menü açıkken süre aktı" % tur)
				hud0.set("menu_acik", false)
				asama = "bitir"
				bekle = 90
		"bitir":
			bekle -= 1
			if bekle == 0:
				m.set("_ticks", int(m.get("_duration_ticks")) - 2)   # turu hemen bitir
				asama = "kart"
				bekle = 60
		"kart":
			bekle -= 1
			var hud = m.get("hud")
			if hud and hud.get("kart_acik"):
				if int(m.get("puan")) <= 0:
					hatalar.append("tur %d atışa rağmen hasar sıfır" % tur)
				if int(m.get("cokus_sayisi")) < 1:
					hatalar.append("tur %d ilk atıştan sonra bina çökmedi (V5: ilk 30 sn'de ilk bina)" % tur)
				hud.set("_kart_t", 1.0)
				if tur >= 3:
					return _bitir()
				onceki = m
				(hud.get("_kart_cb") as Callable).call()   # "BİR TUR DAHA" düğmesinin yaptığı
				asama = "bekle"
			elif bekle <= 0:
				hatalar.append("tur %d sonunda kart açılmadı" % tur)
				return _bitir()
	return false


func _bitir() -> bool:
	print("TUR KONTROL %d tur" % tur)
	if hatalar.is_empty() and tur >= 3:
		print("TUR KONTROL GEÇTİ")
		quit(0)
	else:
		for h in hatalar:
			push_error("TUR KONTROL: " + h)
		quit(1)
	return true
