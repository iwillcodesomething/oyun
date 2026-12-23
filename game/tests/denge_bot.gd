extends SceneTree
## Denge botu: tank yerinde durur, önce günün hedefine, sonra en yakın ayakta binaya ateş eder.
## Bir turda hedef kaç saniyede yıkılıyor, kaç bina çöküyor, hasar ne oluyor? (cihaz gerektirmez)
## Çıkış 1: tur bitmedi, günün hedefi yıkılamadı ya da dümdüz ödülü çalışmadı (test.sh içinde).
##   godot --headless --path game --fixed-fps 60 --script res://tests/denge_bot.gd -- <MEYDAN|ÇARŞI> <gün>
var r: RoundRunner
var m: MeydanModule
var kare := 0
var hedef_sn := -1.0
var hedef_nesne: Node3D = null
var son_cokus := 0
var zamanlar := PackedStringArray()


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	m.mekan_zorla = a[0] if a.size() > 0 else "MEYDAN"
	root.add_child(m)
	r.begin(m, 42, {})


func _ayakta(n: Node) -> bool:
	if n is MeydanBina:
		return not (n as MeydanBina).cokuk
	if n is MeydanYapi:
		return not (n as MeydanYapi).yikildi
	return false


func _hedef_bul() -> Node3D:
	if not m.hedef_yikildi:
		for b in m.binalar + m.yapilar:
			if b.ad == m.hedef and _ayakta(b):
				return b
	var en: Node3D = null
	var d := INF
	for b in m.binalar + m.yapilar:
		if _ayakta(b):
			var u := (b as Node3D).global_position.distance_to(m.tank.global_position)
			if u < d:
				d = u
				en = b
	return en


func _process(_d: float) -> bool:
	kare += 1
	if m.tank == null:
		return false
	var a := OS.get_cmdline_user_args()
	if kare == 2 and a.size() > 1:
		m.hedef = MeydanModule.gunun_hedefi(int(a[1]), m.mekan)
	if m.atis_sayisi == 0:
		# İlk atış oyuncudaki gibi: nişan belediyeye kilitli (bot_nisan boş).
		if m.tank.hazir() and kare > 30:
			m.ates_bas()
		return false
	if kare < 300:
		return false   # ilk çöküşü bekle (oyuncu da izler)
	if hedef_nesne == null or not _ayakta(hedef_nesne):
		hedef_nesne = _hedef_bul()
	if hedef_nesne:
		var p := hedef_nesne.global_position + Vector3(0, 3.0, 0)
		if hedef_nesne is MeydanBina:
			var b := hedef_nesne as MeydanBina
			# Oyuncu gibi cephe boyunca tarar: zemin katında soldan sağa.
			var W := b.genis * MeydanBina.P
			var x := -W / 2.0 + 0.75 + fposmod(m.atis_sayisi * 1.5, maxf(1.5, W - 1.5))
			p = b.global_transform * Vector3(x, 1.5, b.derin * MeydanBina.P / 2.0)
		if hedef_nesne is MeydanYapi and (hedef_nesne as MeydanYapi).tur == "kule" and not OS.has_environment("DENGE_KULE_ALT"):
			p = hedef_nesne.global_position + Vector3(0, 9.5, 0)   # oyuncu su deposuna nişan alır
		m.bot_nisan = p
		if kare % 600 == 0 and OS.has_environment("DENGE_AYRINTI"):
			var q := PhysicsRayQueryParameters3D.create(m.tank.namlu_ucu.global_position, p, 0xFFFFFFFF)
			q.exclude = [m.tank.get_rid()]
			var hit := m.world.get_world_3d().direct_space_state.intersect_ray(q)
			var co: Object = hit.get("collider")
			print("DENGE  ışın: %s %s @%s · bina konum %s yaw %.2f · panel canlı %d/%d" % [co, (co as Node).name if co else "", hit.get("position"), hedef_nesne.global_position, hedef_nesne.global_rotation.y,
				(hedef_nesne as MeydanBina).hucre.filter(func(h): return h["canli"]).size() if hedef_nesne is MeydanBina else 0, (hedef_nesne as MeydanBina).hucre.size() if hedef_nesne is MeydanBina else 0])
			print("DENGE  t=%d sn hedef %s uzaklık %.0f çöken %d" % [kare / 60, hedef_nesne.ad, p.distance_to(m.tank.global_position), m.cokus_sayisi])
		if m.tank.hazir() and kare % 2 == 0:
			m.ates_bas()
	if m.cokus_sayisi != son_cokus:
		son_cokus = m.cokus_sayisi
		zamanlar.append("%d@%.0f" % [son_cokus, m._ticks / 60.0])
	if m.hedef_yikildi and hedef_sn < 0:
		hedef_sn = m._ticks / 60.0
		print("DENGE hedef yıkıldı: kare %d, tur saniyesi %.1f, çökenler %s" % [kare, hedef_sn, m.cokenler])
	if m.is_finished() or kare > 60 * 170:
		print("DENGE %s · hedef %s %s · çöken %d · atış %d · hasar ₺%s" % [m.mekan, m.hedef,
			("%.0f sn'de yıkıldı" % hedef_sn) if hedef_sn >= 0 else "YIKILMADI", m.cokus_sayisi, m.atis_sayisi, MeydanHud.para(m.puan)])
		print("DENGE  çöküş zamanları (adet@sn): %s · tur bitti %s, kalan süre %.0f sn · dümdüz ödülü ₺%s" % [" ".join(zamanlar), m.is_finished(), m.time_left, MeydanHud.para(m.dumduz_odul)])
		var hata := ""
		if not m.is_finished():
			hata = "tur bitmedi"
		elif m.dumduz_mu() and m.dumduz_odul <= 0:
			hata = "bütün binalar çöktü ama dümdüz ödülü yok"
		elif m.dumduz_mu() and m._ticks - m._dumduz_tick > 200:
			hata = "dümdüzden sonra tur 3 sn içinde bitmedi"
		elif hedef_sn < 0:
			hata = "günün hedefi yıkılamadı"
		for ins in m.insanlar:
			var ip := (ins as Node3D).global_position
			if absf(ip.x) > 32.5 or absf(ip.z) > 32.5:
				hata = "yaya binaların arasına kaçtı: %s" % ip
		var om := m.olcum_metni()
		if m.dumduz_mu() and not om.contains("DÜMDÜZ, turun"):
			hata = "ölçüm metninde dümdüz anı yok"
		if hata == "":
			print("DENGE KONTROL GEÇTİ")
		else:
			push_error("DENGE KONTROL: " + hata)
		quit(0 if hata == "" else 1)
		return true
	return false
