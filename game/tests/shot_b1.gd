extends SceneTree
## A6.1 + B1 telefon doğrulaması (1080x2340, dpi 505).
##   xvfb-run -a godot --path game --resolution 1080x2340 --script res://tests/shot_b1.gd -- <klasör>
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0
var fails: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 42, {})


func _snap(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _process(_d: float) -> bool:
	frame += 1
	match frame:
		2:
			m.hud.dpi_override = 505.0
			m.hud._update_scale()
			m.tutorial_skip()
			m.politics.actors[0]["nufuz"] = 32.0
			m.politics.actors[0]["para"] = 120.0
			m.politics.op_cd = 41.0
			m.player.global_position = Vector3(4, 0.3, 5)
			# Ulaşım bekleme: tüm duraklarda en yakın aracın tahmini varışı
			var top := 0.0
			var n := 0
			var en := 0.0
			for id in m.transit.lines:
				for si in m.transit.lines[id]["stops"].size():
					var e: float = m.transit.eta(id, si)
					top += e; n += 1; en = maxf(en, e)
			print("ULAŞIM bekleme: ortalama %.1f sn, en çok %.1f sn (%d durak)" % [top / n, en, n])
			if top / n > 10.0: fails.append("ortalama bekleme > 10 sn")
			print("HİS: sarsıntı açık=%s · GRAFİK düşük=%s" % [m.his_acik, m.dusuk_grafik])
			if m.his_acik: fails.append("sarsıntı varsayılan açık")
		4:
			m.politics._rakip_dusun()
			print("RAKİP: %s · %s" % [m.politics.actor(m.politics.rakip)["name"], m.politics.rakip_plan])
			if m.politics.rakip < 0: fails.append("rakip yok")
		70:
			_snap("oyun_rakip")
			m.hud.panel = "settings"
		76:
			_snap("ayarlar")
			m.hud.panel = "menu"
		82:
			_snap("menu")
			m.hud.panel = "oda"
		88:
			_snap("oda")
			m.hud.oda_giris = true
			m.hud.oda_kod = "1023"
		94:
			_snap("oda_kod")
			m.hud.oda_giris = false
			if not m.oda_ac(): fails.append("oda açılamadı")
		100:
			_snap("oda_acik")
			m.hud.panel = ""
		106:
			_snap("oyun_online")
			m.grafik_ayarla(true)
		130:
			_snap("dusuk_grafik")
			m.grafik_ayarla(false)
			m.oda_ayril()
			print("SONUÇ: ", "GEÇTİ" if fails.is_empty() else "KALDI " + str(fails))
			return true
	return false
