extends SceneTree
## Yıkım İhalesi kontrolü: bir ihaleyi bot oynar. Tank her hedefin önüne konur, bota göre nişan alır.
##   iyi:      zemin katın ortasına, sonra hedefin iç yarısına (komşudan uzak) ateş eder
##   savurgan: hedefin üst katlarına durmadan ateş eder (eski oyunun "hep ateş" taktiği)
## Çıktı: "İHALE <no> <strateji> · mermi · ceza · kâr · yıldız · saniye". Çıkış 1: tur bitmedi ya da
## (iyi) bot 2 yıldızın altında kaldı / (savurgan) bot iyi botu geçti (test.sh ikisini karşılaştırır).
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_ihale.gd -- <no> <iyi|savurgan> [resim_klasoru]
## Resim klasörü verilirse (xvfb ile, --headless olmadan): açılış ve hakediş makbuzu kartı kaydedilir.
var r: RoundRunner
var m: MeydanModule
var kare := 0
var no := 1
var strateji := "iyi"
var hedef_i := 0
var atis_bu_hedef := 0
var hazirlik := 0
var resim := ""
var _kart_kare := -1
var bitti := false
var sonuc := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: no = int(a[0])
	if a.size() > 1: strateji = a[1]
	if a.size() > 2: resim = a[2]
	seed(42)
	var sv := root.get_node_or_null("/root/Save")
	if sv:
		var kayit := {}
		for x in MeydanIhale.LISTE:
			kayit[str(int(x["no"]))] = 3   # bütün ihaleler açık olsun
		sv.set_setting(MeydanIhale.K_YILDIZ, kayit)
		sv.set_setting(MeydanIhale.K_NO, no)
	r = RoundRunner.new()
	root.add_child(r)
	r.round_finished.connect(_bitti)
	m = MeydanModule.new()
	m.mod_zorla = "ihale"
	m.ihale_zorla = no
	root.add_child(m)
	r.begin(m, 42, {})


func _bitti(res: Dictionary) -> void:
	bitti = true
	sonuc = res


func _hedef() -> Node3D:
	var hs: Array = m.ihale["hedef"]
	while hedef_i < hs.size():
		var n := m._ihale_bina(String(hs[hedef_i]))
		if n != null and m._ayakta(n):
			return n
		hedef_i += 1
		atis_bu_hedef = 0
	return null


func _process(_d: float) -> bool:
	kare += 1
	if kare > 60 * 200:
		print("İHALE %d %s · ZAMAN AŞIMI" % [no, strateji])
		quit(1)
		return true
	if resim != "" and kare == 25:
		_cek("ihale-acilis.png")
	if bitti and resim != "" and _kart_kare < 0:
		_kart_kare = kare
		m.tur_sonu_goster(sonuc, {}, func(): pass)
	if bitti and resim != "" and kare - _kart_kare < 50:
		if kare - _kart_kare == 45:
			_cek("ihale-makbuz.png")
		return false
	if bitti:
		var h: Dictionary = m.ihale_hesap
		var y := MeydanIhale.yildiz(m.ihale, h)
		print("İHALE %d %s · mermi %d · ceza ₺%s · kâr %s · yıldız %d · %.0f sn · cezalar %s" % [no, strateji, m.atis_sayisi, MeydanHud.para(int(h["ceza"])), MeydanIhale.para_isaretli(int(h["kar"])), y, m._ticks / 60.0, str(m.ihale_cezalar)])
		var kod := 0
		if strateji == "iyi" and y < 2:
			kod = 1
		quit(kod)
		return true
	if m.tank == null or not m.ihale_mi() or kare < 20:
		return false
	var t := _hedef()
	if t == null:
		return false
	if not m.tank.hazir():
		return false
	# Tank hedefin önünde, meydanın içinde
	var on := -t.global_basis.z if t is MeydanBina else (m.tank.global_position - t.global_position).normalized()
	if t is MeydanBina:
		on = t.global_basis.z
		var b := t as MeydanBina
		var yer := t.global_position + on * (b.derin * MeydanBina.P / 2.0 + 18.0)
		yer.x = clampf(yer.x, -26.0, 26.0); yer.z = clampf(yer.z, -26.0, 26.0); yer.y = 0.05
		m.tank.global_position = yer
		var W := b.genis * MeydanBina.P
		var yx := 0.0
		var yy := 1.0
		if strateji == "iyi":
			# Ortadan başla, sonra iç yarıda dolaş (kenardan 3,5 m içeride kal)
			# Korunan komşu hangi yandaysa ondan uzak yarıya nişan al (dikkatli oyuncu gibi)
			var kac := 0.0
			for ka in m.ihale["korunan"]:
				var kn := m._ihale_bina(String(ka))
				if kn != null and kn.global_position.distance_to(b.global_position) < W + 16.0:
					kac -= signf((b.global_transform.affine_inverse() * kn.global_position).x)
			var sira := [0.0, 0.2, -0.2, 0.1, -0.1, 0.3, -0.3]
			var fx := float(sira[atis_bu_hedef % sira.size()])
			if kac != 0.0:
				fx = absf(fx) * signf(kac) + 0.08 * signf(kac)
			yx = clampf(fx * W, -W / 2.0 + 3.0, W / 2.0 - 3.0)
		else:
			yx = randf_range(-W / 2.0, W / 2.0)
			yy = randf_range(4.0, b.kat * MeydanBina.P * MeydanBina.SIRA_KAT)
		m.bot_nisan = b.global_transform * Vector3(yx, yy, b.derin * MeydanBina.P / 2.0 + 0.3)
	else:
		m.tank.global_position = t.global_position + Vector3(0, 0, 16).rotated(Vector3.UP, 0.4)
		m.bot_nisan = t.global_position + Vector3(0, 3.0, 0)
	m.tank.look_at(Vector3(m.bot_nisan.x, m.tank.global_position.y, m.bot_nisan.z), Vector3.UP)
	# Konum ve nişan bu karede kurulur; namlu ve nişan bir sonraki fizik karesinde güncellenir, ateş sonra.
	hazirlik += 1
	if hazirlik < 4:
		return false
	hazirlik = 0
	m.tank.nisan = m.bot_nisan
	m.ates_bas()
	atis_bu_hedef += 1
	return false


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(resim.path_join(ad))
