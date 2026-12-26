extends SceneTree
## Ayarlar turdan tura kalmalı:
##  - SES: KAPALI iken TEKRAR DENE ile yeni tur başlayınca ses kapalı kalmalı (eski modülün
##    _exit_tree'si yeni modülün sesini geri açmamalı).
##  - SARSINTI · FLAŞ menüden açılınca kaydedilmeli; yeni turda yine açık olmalı.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_ayar.gd
var main: Node
var kare := 0
var hatalar := PackedStringArray()


func _initialize() -> void:
	MeydanModule.test_mod = "ihale"


func _process(_d: float) -> bool:
	kare += 1
	if kare == 1:
		var sv := root.get_node("Save")
		sv.set_setting("meydan_ses", 0)
		sv.set_setting("meydan_his", false)
		sv.set_setting(MeydanIhale.K_NO, 1)
		sv.set_setting(MeydanIhale.K_SEZON, {})
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		return false
	var m = main.get("current_module")
	if kare == 40:
		if not AudioServer.is_bus_mute(0):
			hatalar.append("ilk tur: SES KAPALI iken ses açık")
		m.hud.menu_ac()
	elif kare == 43:
		# Menü çizildi: düğmeler sırasıyla YENİDEN KUR, GRAFİK, SARSINTI · FLAŞ
		var hits: Array = m.hud._hits
		(hits[2][1] as Callable).call()
		if not m.his_acik:
			hatalar.append("SARSINTI · FLAŞ düğmesi ayarı açmadı")
		m.hud.menu_kapat()
		main.call("_start", main.get("mode"))   # tur sonu kartındaki TEKRAR DENE ile aynı yol
	elif kare == 80:
		if not AudioServer.is_bus_mute(0):
			hatalar.append("ikinci tur: SES KAPALI iken ses açıldı (mute %s, %.1f dB)" % [AudioServer.is_bus_mute(0), AudioServer.get_bus_volume_db(0)])
		if not m.his_acik:
			hatalar.append("ikinci tur: SARSINTI · FLAŞ yine KAPALI (kaydedilmemiş)")
		for h in hatalar:
			push_error("AYAR KONTROL: " + h)
		print("AYAR KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
		quit(0 if hatalar.is_empty() else 1)
		return true
	return false
