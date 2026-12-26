extends SceneTree
## Açılış manşetleri:
##  - İhale ilk 4 saniyede değiştirilirse eski ihalenin notu (ve 9 sn ipucu zamanlayıcısı) yeni ihalede çıkmamalı.
##  - Büyük harf Türkçe olmalı: "OTELİN TERSİNE DEVİR", "OTELIN" değil.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_manset.gd
var main: Node
var kare := 0
var hatalar := PackedStringArray()
var mansetler := PackedStringArray()
var son := ""


func _initialize() -> void:
	MeydanModule.test_mod = "ihale"


func _process(_d: float) -> bool:
	kare += 1
	if kare == 1:
		var sv := root.get_node("Save")
		var kayit := {}
		for x in MeydanIhale.LISTE:
			kayit[str(int(x["no"]))] = 3
		sv.set_setting(MeydanIhale.K_YILDIZ, kayit)
		sv.set_setting(MeydanIhale.K_NO, 1)
		sv.set_setting(MeydanIhale.K_SEZON, {})
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		return false
	var m = main.get("current_module")
	if m == null:
		return false
	var mt := String(m.hud._manset)
	if mt != son:
		son = mt
		mansetler.append("%d:%d:%s" % [kare, int(m.ihale.get("no", 0)), mt])
	if kare == 60:
		m.ihale_degistir()   # İhale 1 → İhale 2, ilk 4 saniye dolmadan
	elif kare == 60 + 60 * 11:
		var ilk_not := "OTEL"
		for s in mansetler:
			var p := s.split(":", true, 2)
			if int(p[0]) > 62 and String(p[2]).to_upper().contains("TERSINE") or (int(p[0]) > 62 and String(p[2]).contains("TERSİNE")):
				hatalar.append("İhale 2'de İhale 1'in notu çıktı: %s" % p[2])
		var not2_bulundu := false
		for s in mansetler:
			if s.contains("BANKAYI KIRAATHANENİN"):
				not2_bulundu = true
			if s.contains("BANKAYI KIRAATHANENIN") or s.contains("TERSINE"):
				hatalar.append("büyük harf Türkçe değil: %s" % s)
		if not not2_bulundu:
			hatalar.append("İhale 2'nin notu manşette görünmedi (Türkçe büyük harfle)")
		for h in hatalar:
			push_error("MANŞET KONTROL: " + h)
		if not hatalar.is_empty():
			print("\n".join(mansetler))
		print("MANŞET KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
		quit(0 if hatalar.is_empty() else 1)
		return true
	return false
