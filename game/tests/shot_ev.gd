extends SceneTree
## A5.1 ev içi doğrulaması (telefon 1080x2340): 3D iç mekân, düzenleme, gizli oda açılması, dışarıdan görülen baskın.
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
			m.politics.bot_free_for_test()
			m.politics.actors[0]["para"] = 2000.0
			for k in m.plots.size():
				if m.plots[k]["owner"] < 0:
					m.buy_plot(k)
					var hi := m._spawn_house(0, m.plots[k]["pos"], m.plots[k]["yaw"], "c", false, k, 0.0)
					m.plots[k]["house"] = hi
					break
		6:
			m.player.global_position = m.house_door(m.my_house()) + Vector3(0, 0.3, 0)
		10:
			m.enter_house()
			if not m.in_house: fails.append("eve girilemedi")
			m.hud._cards.clear()
		30: _snap("ev_ici")
		32:
			m.ev_toggle_edit()
			m.player.global_position = SokakEv.ORIGIN + Vector3(3, 0.3, 2)
			m.player.facing = Vector3(0, 0, -1)
			m.ev_sel = SokakEv.MOBILYA.find("loungeSofa")
		40:
			var n0 := m.ev.layout.size()
			m.ev_koy()
			if m.ev.layout.size() != n0 + 1: fails.append("eşya konmadı")
		50: _snap("ev_duzenle")
		52:
			m.ev_toggle_edit()
			m.economy.gizli_oda_yap(0, "5831")
			m.economy.sakla(0, 300.0)
			m.player.global_position = m.ev.bookcase_front() + Vector3(0, 0.3, 0)
		60:
			var la := m.location_action()
			print("kitaplık: ", la)
			if la.get("id", "") != "gizli": fails.append("kitaplıkta gizli oda düğmesi yok")
			m.hud.ev_unlocked = true
		90: _snap("gizli_oda_acik")
		92:
			m.hud.ev_unlocked = false
			m.player.global_position = m.ev.door_pos() + Vector3(0, 0.3, 0)
		96:
			var la2 := m.location_action()
			if la2.get("id", "") != "ev_cik": fails.append("kapıda ÇIK yok")
			m.location_press("ev_cik")
			if m.in_house: fails.append("evden çıkılamadı")
		110:
			m._baskin_baslat({"buldu": true, "miktar": 150})
			if not m.baskin_kamera(): fails.append("dışarıdayken baskın kamerası yok")
		150: _snap("baskin_yurur")
		200: _snap("baskin_buldu")
		260:
			if m.baskin_kamera(): fails.append("baskın bitmedi")
			var d := m.ev.to_data()
			var e2 := SokakEv.new()
			e2.from_data(d)
			if e2.layout.size() != m.ev.layout.size(): fails.append("düzen kaydı/yüklemesi bozuk")
			e2.free()
			print("EV SONUC: ", "TAMAM" if fails.is_empty() else "HATA " + str(fails))
			quit(0 if fails.is_empty() else 1)
			return true
	return false
