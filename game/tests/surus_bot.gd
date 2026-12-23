extends SceneTree
## Sürüş botu: tank joystick'le meydanın dört bir yanına sürülür; bir noktaya 15 sn'de varamaz ya da
## 6 sn boyunca yaklaşamazsa (yana sapmaya rağmen) "takıldı" sayılır. İsteğe bağlı: önce bütün binalar çökertilir (enkaz alanı).
##   godot --headless --path game --fixed-fps 60 --script res://tests/surus_bot.gd -- <MEYDAN|ÇARŞI> [enkaz]
var r: RoundRunner
var m: MeydanModule
var kare := 0
var noktalar: Array[Vector3] = []
var i := 0
var bas_kare := 0
var en_yakin := INF
var son_iyilesme := 0
var sonuc := PackedStringArray()
var takilan := 0
var enkaz := false
var ic_ice := 0
var kapali := 0   # kamera ile tank arasında bina olan kare   # tankla iç içe geçen yaya karesi


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	m.mekan_zorla = a[0] if a.size() > 0 else "MEYDAN"
	enkaz = a.size() > 1 and a[1] == "enkaz"
	root.add_child(m)
	r.begin(m, 42, {})
	for p in [Vector3(-7, 0, 13), Vector3(0, 0, 0), Vector3(-18, 0, -14), Vector3(18, 0, -14), Vector3(22, 0, 8),
			Vector3(-22, 0, 8), Vector3(0, 0, 22), Vector3(28, 0, 28), Vector3(-28, 0, -22), Vector3(0, 0, -20), Vector3(-7, 0, 13)]:
		noktalar.append(p)


func _process(_d: float) -> bool:
	kare += 1
	if m.tank == null:
		return false
	if kare == 5 and enkaz:
		for b in m.binalar:
			(b as MeydanBina).cok()
	if kare < 240:
		return false
	m._duration_ticks = 1 << 30   # tur bitmesin
	var hedef: Vector3 = noktalar[i]
	var tp := m.tank.global_position
	var d := Vector3(hedef.x - tp.x, 0, hedef.z - tp.z)
	var u := d.length()
	if u < en_yakin - 0.5:
		en_yakin = u
		son_iyilesme = kare
	var gecen := kare - bas_kare
	if u < 2.0 or gecen > 15 * 60 or (kare - son_iyilesme > 360 and gecen > 60):
		var ok := u < 2.0
		if not ok:
			takilan += 1
		sonuc.append("%s→%s %s (%.1f sn, kalan %.1f m)" % [str(Vector2(tp.x, tp.z).round()), str(Vector2(hedef.x, hedef.z)), "VARDI" if ok else "TAKILDI", gecen / 60.0, u])
		i += 1
		bas_kare = kare
		en_yakin = INF
		son_iyilesme = kare
		m.hud.joy = Vector2.ZERO
		if i >= noktalar.size():
			for s in sonuc:
				print("SÜRÜŞ  " + s)
			print("SÜRÜŞ %s%s · %d noktadan %d takıldı · tankla iç içe yaya karesi %d · kameranın önü binayla kapalı kare %d" % [m.mekan, " (enkaz)" if enkaz else "", noktalar.size(), takilan, ic_ice, kapali])
			quit(0 if takilan == 0 and ic_ice < 10 and kapali < 10 else 1)
			return true
		return false
	for ins in m.insanlar:
		var n := ins as Node3D
		if n.get("durum") != "yerde" and Vector2(n.global_position.x - tp.x, n.global_position.z - tp.z).length() < 1.6:
			ic_ice += 1
	var cq := PhysicsRayQueryParameters3D.create(m.cam.global_position, tp + Vector3(0, 1.5, 0), MeydanModule.KATMAN_DUNYA)
	cq.exclude = [m.tank.get_rid()]
	var ch := m.world.get_world_3d().direct_space_state.intersect_ray(cq)
	if not ch.is_empty() and (ch["collider"] as Object).has_meta("bina"):
		kapali += 1
	var yon := d.normalized()
	# Oyuncu gibi engelden (ağaç, lamba) kaçınır: 1 sn ilerleyemezse 1 sn yana sürer, sonra tekrar dener.
	if kare - son_iyilesme > 60 and (kare - son_iyilesme) % 120 < 60:
		yon = yon.cross(Vector3.UP) * (1.0 if (i % 2) == 0 else -1.0)
	var yaw: float = m._joy_yaw if m._joy_aktif else m._cam_yaw
	var ileri := Vector3(-sin(yaw), 0, -cos(yaw))
	var sag := Vector3(cos(yaw), 0, -sin(yaw))
	m.hud.joy = Vector2(yon.dot(sag), -yon.dot(ileri)).limit_length(1.0)
	return false
