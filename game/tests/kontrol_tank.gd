extends SceneTree
## Tank fizik kontrolü (gerçek fizik, sahne ağacında). scripts/test.sh çalıştırır; başarısızsa çıkış 1.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_tank.gd
## Senaryo: belediyeye arka arkaya ateş (binalar çöker, yüzlerce enkaz parçası), sonra tank
## enkazın içine ve rastgele yönlere (harita kenarları dahil) sürülür. 2026-12-15 telefon testinde
## tank enkaza tırmanıp 200 m havaya fırlıyor, üstüne düşen parçalarla zeminin altına batıyordu.
## Ölçüt: tank her karede zeminde (|y| < 0,02) ve harita sınırında kalır; dünya ayakta.
const KARE := 3600
var m: MeydanModule
var r: RoundRunner
var frame := 0
var ymin := 99.0
var ymax := -99.0
var xzmax := 0.0
var rng := RandomNumberGenerator.new()
var joy := Vector2(0, -1)
var yaw_a := 0.0
var yaw_donus := -1.0


func _initialize() -> void:
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	root.add_child(m)
	r.begin(m, 42, {})
	rng.seed = 5


func _process(_d: float) -> bool:
	frame += 1
	if m.tank == null:
		return false
	if frame % 30 == 0 and frame < 1800:
		m.ates_bas()
	if frame > 300 and frame % 240 == 0 and (frame < 1800 or frame >= 2160):
		joy = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	# Joystick yana basılı (1800–2160): tank dönüp düz gitmeli, daire çizmemeli.
	if frame == 1800:
		joy = Vector2(1, 0)
	if frame == 2040:
		yaw_a = m.tank.rotation.y
	if frame == 2160:
		yaw_donus = absf(angle_difference(yaw_a, m.tank.rotation.y))
	if frame > 120:
		m.hud.joy = joy
	var p := m.tank.global_position
	ymin = minf(ymin, p.y)
	ymax = maxf(ymax, p.y)
	xzmax = maxf(xzmax, maxf(absf(p.x), absf(p.z)))
	if frame < KARE:
		return false
	var hatalar := PackedStringArray()
	if ymin < -0.02 or ymax > 0.02:
		hatalar.append("tank zeminden ayrıldı: y %.2f … %.2f" % [ymin, ymax])
	if xzmax > MeydanTank.SINIR + 0.01:
		hatalar.append("tank harita dışına çıktı: %.1f m" % xzmax)
	if yaw_donus > 0.1:
		hatalar.append("joystick yana basılıyken tank dönmeyi sürdürüyor: son 2 sn'de %.2f rad" % yaw_donus)
	if m.cokus_sayisi < 1:
		hatalar.append("hiç bina çökmedi (senaryo geçersiz)")
	if m._parcalar.size() < 100:
		hatalar.append("enkaz parçası az: %d" % m._parcalar.size())
	print("TANK KONTROL y %.3f … %.3f · en uzak %.1f m · yana sürüşte dönüş %.2f rad · çöken %d · parça %d" % [ymin, ymax, xzmax, yaw_donus, m.cokus_sayisi, m._parcalar.size()])
	if hatalar.is_empty():
		print("TANK KONTROL GEÇTİ")
		quit(0)
	else:
		for h in hatalar:
			push_error("TANK KONTROL: " + h)
		quit(1)
	return true
