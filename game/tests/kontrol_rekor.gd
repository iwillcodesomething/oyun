extends SceneTree
## İhale kârı ile şantiye hasarı ayrı rekor defterine yazılır: kârlı bir ihaleden sonra ilk şantiye turu
## "YENİ REKOR" der; daha düşük şantiye turunda fark şantiye rekoruna göre yazılır. Gerçek ana sahne, skorlar elle.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_rekor.gd
var main: Node
var kare := 0
var hatalar := PackedStringArray()
var sv: Node


func _initialize() -> void:
	MeydanModule.test_mod = "ihale"


## Ana sahnenin tur sonu yolunu çalıştırır; skoru elle verir. Dönüş: açılan kart.
func _tur_bitir(m, skor: int) -> Dictionary:
	m.puan = skor
	var r: Dictionary = main.get("runner")._result()
	r["score"] = skor
	main._on_round_finished(r)
	return m.hud.kart


func _process(_d: float) -> bool:
	kare += 1
	if kare == 1:
		sv = root.get_node("Save")
		sv.set_setting(MeydanIhale.K_NO, 1)
		sv.set_setting(MeydanIhale.K_SEZON, {})
		# Temiz rekor kaydı: bütün defterler boş
		for k in sv.records.keys():
			sv.records[k] = RecordBook.new()
		sv.store.data["records"] = {}
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		return false
	if kare == 60:
		var m = main.get("current_module")
		if m == null or not m.ihale_mi():
			hatalar.append("İhale açılmadı")
			return _bitir()
		_tur_bitir(m, 9500000)
		m.hud.kart_acik = false
		# Şantiyeye geç
		m.mod_zorla = "santiye"
		m.yeniden_kur()
		return false
	if kare == 90:
		var m = main.get("current_module")
		if m.ihale_mi():
			hatalar.append("Şantiyeye geçilemedi")
			return _bitir()
		var k := _tur_bitir(m, 6000000)
		_bekle(String(k.get("rekor", "")) == "YENİ REKOR", "ihaleden sonra ilk şantiye turu YENİ REKOR demiyor (rekor '%s', alt '%s', %s)" % [String(k.get("rekor", "")), String(k.get("alt", "")), String(k.get("en_iyi", ""))])
		_bekle(String(k.get("en_iyi", "")) == "En iyi ₺6.000.000", "şantiye en iyisi ihale kârını gösteriyor (%s)" % String(k.get("en_iyi", "")))
		m.hud.kart_acik = false
		m.yeniden_kur()
		return false
	if kare == 120:
		var m = main.get("current_module")
		var k := _tur_bitir(m, 4000000)
		_bekle(String(k.get("rekor", "")) == "", "daha düşük şantiye turu rekor yazıyor (%s)" % String(k.get("rekor", "")))
		_bekle(String(k.get("alt", "")) == "Rekora ₺2.000.000 kaldı", "fark şantiye rekoruna göre değil (%s)" % String(k.get("alt", "")))
		_bekle(String(k.get("en_iyi", "")) == "En iyi ₺6.000.000", "şantiye en iyisi yanlış (%s)" % String(k.get("en_iyi", "")))
		m.hud.kart_acik = false
		return _bitir()
	return false


func _bekle(kosul: bool, mesaj: String) -> void:
	if not kosul:
		hatalar.append(mesaj)


func _bitir() -> bool:
	for h in hatalar:
		push_error("REKOR KONTROL: " + h)
	print("REKOR KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
	quit(0 if hatalar.is_empty() else 1)
	return true
