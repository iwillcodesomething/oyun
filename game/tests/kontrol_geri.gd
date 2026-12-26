extends SceneTree
## Android geri tuşu/hareketi: Meydan'da tur silinmemeli, eski prototip ekranları (üretim, ayarlar) açılmamalı.
## Oyunda geri → MENÜ; menü açıkken geri → menü kapanır; tur sonu kartı açıkken geri → kart kalır.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_geri.gd
var main: Node
var kare := 0
var hatalar := PackedStringArray()
var mod0: Node = null


func _initialize() -> void:
	MeydanModule.test_mod = "ihale"


func _ac() -> void:
	# Önceki sınamaların kaydı (ör. bekleyen sezon kartı) bu sınamayı etkilemesin: İhale 1'den başla.
	var sv := root.get_node("Save")
	sv.set_setting(MeydanIhale.K_NO, 1)
	sv.set_setting(MeydanIhale.K_SEZON, {})
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _geri() -> void:
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _durum(etiket: String, menu_bekle: bool) -> void:
	var m = main.get("current_module")
	if m == null or not is_instance_valid(m) or m != mod0:
		hatalar.append("%s: tur silindi (modül yok ya da değişti)" % etiket)
		return
	if main.get("meta_screen").visible or main.get("menu").visible:
		hatalar.append("%s: eski prototip ekranı açıldı" % etiket)
	if bool(m.hud.menu_acik) != menu_bekle:
		hatalar.append("%s: MENÜ %s bekleniyordu" % [etiket, "açık" if menu_bekle else "kapalı"])


func _process(_d: float) -> bool:
	kare += 1
	if kare == 1:
		_ac()
		return false
	var m = main.get("current_module")
	if kare == 60:
		mod0 = m
		if m == null:
			hatalar.append("Meydan açılmadı")
			return _bitir()
		_geri()
	elif kare == 62:
		_durum("oyunda geri", true)
		if not hatalar.is_empty(): return _bitir()
		_geri()
	elif kare == 64:
		_durum("menüde geri", false)
		if not hatalar.is_empty(): return _bitir()
		m.hud.kart_ac({"baslik": "DENEME"}, func(): pass)
		_geri()
	elif kare == 66:
		_durum("kartta geri", false)
		if not m.hud.kart_acik:
			hatalar.append("kartta geri: tur sonu kartı kapandı")
		return _bitir()
	return false


func _bitir() -> bool:
	for h in hatalar:
		push_error("GERİ KONTROL: " + h)
	print("GERİ KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
	quit(0 if hatalar.is_empty() else 1)
	return true
