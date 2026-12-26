extends Node
## Dışa aktarılan paket denetimi (build-apk.sh, APK'dan sonra): bu dosya yalnız denetim paketine
## kendiliğinden yüklenen düğüm olarak eklenir, APK'ya girmez. Paket ana sahneyle açılır;
## 5 sn sonra Meydan dünyası gerçekten kurulmuş mu diye bakar; sonra 25 sn boyunca ateş edip tankı
## enkaza ve rastgele yönlere sürer, tankın zeminde kalıp kalmadığını ölçer. Çıkış kodu 0/1.
const SON := 1800
var kare := 0
var mod: Node = null
var ymin := 99.0
var ymax := -99.0
var rng := RandomNumberGenerator.new()
var joy := Vector2(0, -1)
var hatalar := PackedStringArray()


func _bul() -> Node:
	for n in get_tree().root.find_children("*", "", true, false):
		if n.get_script() and String(n.get_script().resource_path).ends_with("meydan_module.gd"):
			return n
	return null


func _physics_process(_d: float) -> void:
	kare += 1
	if kare < 300:
		return
	if kare == 300:
		rng.seed = 5
		mod = _bul()
		_dunya_denetle()
	if mod == null or mod.get("tank") == null:
		_bitir()
		return
	var tank := mod.get("tank") as Node3D
	if kare % 30 == 0 and kare < 1200:
		mod.call("ates_bas")
	if kare % 240 == 0:
		joy = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	var hud = mod.get("hud")
	if hud:
		hud.set("joy", joy)
	ymin = minf(ymin, tank.global_position.y)
	ymax = maxf(ymax, tank.global_position.y)
	if kare >= SON:
		if ymin < -0.02 or ymax > 0.02:
			hatalar.append("tank zeminden ayrıldı: y %.2f … %.2f" % [ymin, ymax])
		print("PAKET DENETİMİ sürüş: tank y %.2f … %.2f · çöken bina %d" % [ymin, ymax, int(mod.get("cokus_sayisi"))])
		_bitir()


func _dunya_denetle() -> void:
	var kok := get_tree().root
	if mod == null:
		hatalar.append("Meydan modülü açılmadı")
	var sabit := kok.find_children("*", "StaticBody3D", true, false).size()
	var kati := kok.find_children("*", "RigidBody3D", true, false).size()
	var bina := 0
	for n in kok.find_children("*", "Node3D", true, false):
		if n.get_script() and String(n.get_script().resource_path).ends_with("meydan_bina.gd"):
			bina += 1
	if sabit < 20: hatalar.append("sabit gövde az: %d" % sabit)
	if kati < 100: hatalar.append("eşya/parça az: %d" % kati)
	if bina < 12: hatalar.append("bina az: %d" % bina)
	print("PAKET DENETİMİ dünya: sabit gövde %d · eşya %d · bina %d" % [sabit, kati, bina])


func _bitir() -> void:
	set_physics_process(false)
	if hatalar.is_empty():
		print("PAKET DENETİMİ GEÇTİ")
		get_tree().quit(0)
	else:
		for h in hatalar:
			printerr("PAKET DENETİMİ: " + h)
		get_tree().quit(1)
