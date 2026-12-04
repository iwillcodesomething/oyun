extends SceneTree
## A7-G görsel kapı (G12): 1080×2340'ta aynı açıdan önce/sonra ×2 + yıkım anı ×2.
##   xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --rendering-method mobile \
##     --resolution 1080x2340 --script res://tests/shot_meydan.gd -- <klasör>
## Zamanlama oyun zamanıyla (yazılım Vulkan yavaş olsa da fizik aynı ilerler).
var m: MeydanModule
var out := "/tmp"
var t := 0.0
var adim := 0
var t0 := 0.0
var fails: Array = []
var kareler := 0
var kare_t := 0.0
var xf_a: Transform3D
var xf_b := Transform3D()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 1   # yavaş render'da fizik adımı kare başına sabit: oyun zamanı = kare × 1/60
	m = MeydanModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 42, {})


func _snap(tag: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, tag])
	print("ÇEKİM %s · t=%.2f · puan %d · aktif parça %d · toplam parça %d" % [tag, t, m.puan, m._aktif_sayisi(), m._parca.size()])


func _nisan(p: Vector3) -> void:
	m._nisan_t = 9999.0
	m.tank.nisan = p


func _process(d: float) -> bool:
	# Oyun zamanı: fizik kare başına bir adım → 1/60 sn
	t += 1.0 / 60.0
	kareler += 1
	kare_t += d
	match adim:
		0:
			if t > 2.5:
				print("RENDERER: %s · sarsıntı açık=%s · HUD öğe sınırı 3" % [m.renderer_adi(), m.his_acik])
				if m.his_acik: fails.append("sarsıntı varsayılan açık")
				print("KARE: ortalama %.1f ms (yazılım Vulkan, telefon ölçümü değil)" % (kare_t / kareler * 1000.0))
				xf_a = m.cam.global_transform
				m.foto_xf = xf_a
				m.foto_aktif = true
				_snap("1_A_once")
				m.ates_bas()
				t0 = t
				adim = 1
		1:
			if t - t0 > 1.35:
				_snap("2_A_yikim_ani")
				adim = 2
		2:
			if t - t0 > 9.0:
				_snap("3_A_sonra")
				var bel: MeydanBina = m.binalar[1]
				print("BELEDİYE çöktü=%s · sağlam panel oranı %.2f" % [bel.cokuk, bel.canli_oran()])
				if not bel.cokuk: fails.append("ilk atışta belediye çökmedi")
				# B sahnesi: doğu (pazar tezgâhları + Otel Absürt), farklı açı
				m.tank.global_position = Vector3(-2, 0.1, 10)
				m.tank.rotation.y = -PI / 2.0 + 0.2
				m._cam_yaw = m.tank.rotation.y
				xf_b = Transform3D.IDENTITY.looking_at(Vector3(30, 2.5, -9) - Vector3(-8, 7.5, 18), Vector3.UP)
				xf_b.origin = Vector3(-8, 7.5, 18)
				m.foto_xf = xf_b
				_nisan(Vector3(20, 1.0, -6.6))
				t0 = t
				adim = 3
		3:
			if t - t0 > 1.5:
				_snap("4_B_once")
				m.ates_bas()
				t0 = t
				adim = 4
		4:
			if t - t0 > 1.4:
				_nisan(Vector3(43.7, 1.6, 2.5))
			if t - t0 > 2.2:
				m.ates_bas()
				t0 = t
				adim = 5
		5:
			if t - t0 > 0.9:
				_nisan(Vector3(43.7, 1.6, -3.0))
			if t - t0 > 1.4:
				m.ates_bas()
				t0 = t
				adim = 6
		6:
			if t - t0 > 1.2:
				_snap("5_B_yikim_ani")
				adim = 7
		7:
			if t - t0 > 9.0:
				_snap("6_B_sonra")
				var otel: MeydanBina = m.binalar[4]
				print("OTEL çöktü=%s · araba %d · heykel %d · eşya %d · puan %d · atış %d" % [otel.cokuk, m.stats["araba"], m.stats["heykel"], m.stats["esya"], m.puan, m.atis_sayisi])
				print("SONUÇ: %s" % ("GEÇTİ" if fails.is_empty() else "KALDI: " + ", ".join(fails)))
				quit(0 if fails.is_empty() else 1)
	return false
