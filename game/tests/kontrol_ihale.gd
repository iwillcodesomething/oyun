extends SceneTree
## Yıkım İhalesi kontrolü: bir ihaleyi bot oynar. Tank her hedefin önüne konur, bota göre nişan alır.
##   iyi:      zemin katın ortasına, sonra hedefin iç yarısına (komşudan uzak) ateş eder
##   savurgan: hedefin üst katlarına durmadan ateş eder (eski oyunun "hep ateş" taktiği)
##   usta:     binayı yanındaki hedefin üstüne (yoksa korunandan uzağa) devirir: en az mermi
##   devir:    korunan komşu tarafındaki köşe kolonunu vurur; bina komşuya devrilmeli, ceza yazılmalı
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
var _sinif_yazildi := false
var gercek := false
var _takili_t := 0.0
var _son_uzak := INF
var _kacis := 0
var sezon_t := -1
var sezon_d: Dictionary = {}
var resim := ""
var _kart_kare := -1
var _ilk_atis_kare := -1
var bitti := false
var sonuc := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var gun := -1
	if a.size() > 0:
		if a[0].begins_with("s"):
			# s<tohum>[:<tur>[:<madde,madde>]]
			no = -1
			var p := a[0].substr(1).split(":")
			sezon_t = int(p[0])
			if p.size() > 1:
				sezon_d = MeydanIhale.sezon_yeni(sezon_t)
				sezon_d["tur"] = int(p[1])
				if p.size() > 2 and p[2] != "":
					sezon_d["maddeler"] = Array(p[2].split(","))
		elif a[0].begins_with("g"):
			gun = int(a[0].substr(1))
			no = 0
		else:
			no = int(a[0])
	if a.size() > 1: strateji = a[1]
	if strateji.ends_with("+"):
		# Gerçekçi oyun: tank ışınlanmaz, joystickle sürülür; her atıştan önce nişan için ~0,75 sn
		gercek = true
		strateji = strateji.trim_suffix("+")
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
	m.ihale_gun = gun
	m.sezon_tohum = sezon_t
	m.sezon_zorla = sezon_d
	root.add_child(m)
	r.begin(m, 42, {})


func _bitti(res: Dictionary) -> void:
	bitti = true
	sonuc = res


func _hedef() -> Node3D:
	var hs: Array = m.ihale["hedef"].duplicate()
	if strateji == "usta":
		# Önce yüksek bina: devrilince alçak komşusunu da ezer
		hs.sort_custom(func(a, c): return _kat(a) > _kat(c))
	while hedef_i < hs.size():
		var n := m._ihale_bina(String(hs[hedef_i]))
		if n != null and m._ayakta(n):
			return n
		hedef_i += 1
		atis_bu_hedef = 0
	return null


func _process(_d: float) -> bool:
	kare += 1
	if OS.get_environment("HUD_GIZLI") != "" and m.hud:
		m.hud.visible = false   # tanıtım görseli için arayüzsüz görüntü
	if kare > 60 * 200:
		print("İHALE %d %s · ZAMAN AŞIMI" % [no, strateji])
		quit(1)
		return true
	if resim != "" and kare == 25:
		_cek("ihale-acilis.png")
	if resim != "" and m.atis_sayisi > 0:
		if _ilk_atis_kare < 0:
			_ilk_atis_kare = kare
		for d in [60, 110]:
			if kare - _ilk_atis_kare == d:
				_cek("ihale-cokus-%d.png" % d)
		if m._ihale_bitis_tick >= 0 and m._ticks - m._ihale_bitis_tick == 40:
			_cek("ihale-muhur.png")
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
		if no == -1:
			# Sezon: kart madde seçeneği göstermeli (kasa eksiye düşmediyse)
			m.tur_sonu_goster(sonuc, {}, func(): pass)
			var sec: Array = m.hud.kart.get("secenekler", [])
			print("SEZON kasa %s · seçenek %s" % [MeydanIhale.para_isaretli(int(m.sezon["kasa"]) + int(h["kar"])), str(sec)])
			if sec.size() != 3 and int(m.sezon["tur"]) < MeydanIhale.SEZON_TUR and int(m.sezon["kasa"]) + int(h["kar"]) >= 0:
				kod = 1
		if (strateji == "iyi" or strateji == "usta") and y < 2:
			kod = 1
		if strateji == "devir" and int(h["ceza"]) <= 0:
			print("İHALE KONTROL: korunana devrilen bina ceza yazdırmadı")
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
		if gercek:
			if not _sur(yer):
				return false
		else:
			m.tank.global_position = yer
		var W := b.genis * MeydanBina.P
		var yx := 0.0
		var yy := 1.0
		if strateji == "merkez":
			# Dikine indirme: zemin katın tam ortası, gerekirse ortanın iki yanı (köşe kolonlarına dokunmadan)
			var sira3 := [0.0, 0.17, -0.17, 0.08, -0.08]
			yx = float(sira3[atis_bu_hedef % sira3.size()]) * W
			yy = 1.0
		elif strateji == "domino" or strateji == "usta":
			# Usta: başka bir hedef yanındaysa binayı onun üstüne devirir; değilse korunandan uzağa devirir.
			var yan := 0.0
			for ha in m.ihale["hedef"]:
				var hn := m._ihale_bina(String(ha))
				if hn != null and hn != b and m._ayakta(hn) and hn.global_position.distance_to(b.global_position) < W + 12.0:
					yan = signf((b.global_transform.affine_inverse() * hn.global_position).x)
			var iki_yan := false
			if yan == 0.0:
				var toplam := 0.0
				var say := 0
				for ka in m.ihale["korunan"]:
					var kn := m._ihale_bina(String(ka))
					if kn != null and kn.global_position.distance_to(b.global_position) < W + 16.0:
						toplam -= signf((b.global_transform.affine_inverse() * kn.global_position).x)
						say += 1
				yan = signf(toplam) if toplam != 0.0 else 1.0
				iki_yan = say >= 2 and toplam == 0.0
			if iki_yan:
				# İki yanı da korunuyor: köşe kolonuna ateş komşuyu da vurur. Zemin katın ortası boşaltılır,
				# bina dikine (öne) çöker.
				var sira2 := [0.0, 0.2, -0.2, 0.1, -0.1]
				yx = clampf(float(sira2[atis_bu_hedef % sira2.size()]) * W, -W / 2.0 + 3.5, W / 2.0 - 3.5)
				yy = 1.0
				m.bot_nisan = b.global_transform * Vector3(yx, yy, b.derin * MeydanBina.P / 2.0 + 0.3)
				m.tank.look_at(Vector3(m.bot_nisan.x, m.tank.global_position.y, m.bot_nisan.z), Vector3.UP)
				return _ates()
			# O yandan içe doğru ilk sağlam kolona nişan al (bina o yana devrilir)
			var ks: Array = b.kolon_sut.duplicate()
			if yan > 0.0: ks.reverse()
			var hedef_sut: int = ks[0]
			for ksut in ks:
				if b.kolon_canli_mi(int(ksut)):
					hedef_sut = int(ksut)
					break
			yx = -W / 2.0 + MeydanBina.P * (hedef_sut + 0.5)
			yy = 0.7
		elif strateji == "devir":
			# Korunan komşu tarafındaki köşe kolonunu vurur: bina korunanın üstüne devrilmeli (ceza beklenir)
			var yan := 1.0
			for ka in m.ihale["korunan"]:
				var kn := m._ihale_bina(String(ka))
				if kn != null and kn.global_position.distance_to(b.global_position) < W + 16.0:
					yan = signf((b.global_transform.affine_inverse() * kn.global_position).x)
			yx = yan * (W / 2.0 - 0.75)
			yy = 0.6
		elif strateji == "iyi":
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
		var yer2 := t.global_position + Vector3(0, 0, 16).rotated(Vector3.UP, 0.4)
		if gercek:
			if not _sur(yer2):
				return false
		else:
			m.tank.global_position = yer2
		m.bot_nisan = t.global_position + Vector3(0, 3.0, 0)
	if not gercek:
		m.tank.look_at(Vector3(m.bot_nisan.x, m.tank.global_position.y, m.bot_nisan.z), Vector3.UP)
	if t is MeydanBina and not _sinif_yazildi:
		_sinif_yazildi = true
		print("NİŞAN %s → %s" % [t.ad, m.nisan_siniflandir(t as MeydanBina, m.bot_nisan - (t as MeydanBina).global_basis.z * 0.3)])
	return _ates()


## Joystickle hedef noktaya sürer (kamera çerçevesine göre). Vardıysa true; takılırsa bir süre yana kaçar.
func _sur(yer: Vector3) -> bool:
	var fark := yer - m.tank.global_position
	fark.y = 0.0
	var uzak := fark.length()
	if uzak < 3.0:
		m.hud.joy = Vector2.ZERO
		return true
	var dt := 1.0 / 60.0
	if uzak < _son_uzak - 0.02:
		_son_uzak = uzak
		_takili_t = 0.0
	else:
		_takili_t += dt
	var d := fark.normalized()
	if _kacis > 0:
		_kacis -= 1
		d = d.rotated(Vector3.UP, PI / 2.0)
	elif _takili_t > 1.2:
		_kacis = 50
		_takili_t = 0.0
		_son_uzak = INF
	var yaw: float = m._joy_yaw if m._joy_aktif else m._cam_yaw
	var ileri := Vector3(-sin(yaw), 0, -cos(yaw))
	var sag := Vector3(cos(yaw), 0, -sin(yaw))
	m.hud.joy = Vector2(d.dot(sag), -d.dot(ileri)).limit_length(1.0)
	hazirlik = 0
	return false


func _kat(ad: Variant) -> int:
	var n := m._ihale_bina(String(ad))
	return (n as MeydanBina).kat if n is MeydanBina else 0


func _ates() -> bool:
	# Konum ve nişan bu karede kurulur; namlu ve nişan bir sonraki fizik karesinde güncellenir, ateş sonra.
	hazirlik += 1
	if hazirlik < (45 if gercek else 4):
		return false
	_son_uzak = INF
	hazirlik = 0
	m.tank.nisan = m.bot_nisan
	m.ates_bas()
	atis_bu_hedef += 1
	return false


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(resim.path_join(ad))
