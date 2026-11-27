extends SceneTree
## A5.1 yön + arayüz doğrulaması (telefon 1080x2340): görev kartı, 3D hedef işareti, nabız atan ana düğme,
## engellemeyen kart, kompakt kurum paneli, Liman karaborsası, çaylak görev zinciri.
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --resolution 1080x2340 --script res://tests/shot_yon.gd -- <klasör>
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
			m.rookie = true
			m.politics.rookie = true
			m.politics.actors[0]["para"] = 2000.0
			m.player.global_position = Vector3(20, 0.3, 20)
		40:
			_snap("gorev_karti_karpuz")
			if m.career()["text"] != "1 KAOS ÇIKAR 0/1": fails.append("çaylak kaos hedefi 1 değil: " + str(m.career()["text"]))
		42:
			m._chaos_count = 1
			m.stats["uploads"] = 1
			m._career_i = 3   # takipçi sayısı her kare hesaplanır; zinciri doğrudan arsaya al
		50:
			print("görev: ", m.career())
			if m.career()["id"] != "arsa": fails.append("çaylak zincir arsaya gelmedi")
			m.player.global_position = Vector3(30, 0.3, -30)   # arsadan uzak: ok + işaret
		70: _snap("hedef_isareti_uzak")
		72:
			for k in m.plots.size():
				if m.plots[k]["owner"] < 0:
					m.player.global_position = (m.plots[k]["pos"] as Vector3) + Vector3(0, 0.3, -4)
					break
		90:
			var ctx := m.hud.context()
			print("ana düğme: ", ctx)
			if not ctx.get("pulse", false): fails.append("arsada ana düğme nabız atmıyor")
			_snap("ana_dugme_arsa_al")
		92:
			m.main_action()   # ARSA AL
			if m.my_plot() < 0: fails.append("ana düğme arsayı almadı")
		100:
			m.hud.show_card("KAÇAK EV", "Ucuz ve anında. Ama belediye yıkmaya gelir.\nKepçe gelince yanına koş: RÜŞVET VER.")
		110: _snap("kart_engellemiyor")
		112:
			m.player.global_position = m.vergi_pos + Vector3(0, 0.3, 0)
			m.hud._cards.clear()
		120:
			var la := m.location_action()
			if la.is_empty(): fails.append("vergi dairesinde konum işi yok")
			else: m.location_press(String(la["id"]))
		130: _snap("kurum_vergi_kompakt")
		132:
			m.hud.panel = ""
			m.player.global_position = SokakModule.LIMAN_KB + Vector3(0, 0.3, 3)
			m.city.load_around_now()
		150:
			var la2 := m.location_action()
			if la2.get("id", "") != "liman": fails.append("limanda karaborsa yok")
			else: m.location_press("liman")
		160: _snap("liman_karaborsa")
		162:
			var before := m.economy.para(0)
			m.buy_liman("fisek")
			if m.economy.para(0) != before - m.liman_fiyat("fisek"): fails.append("liman fiyatı yanlış")
			if not m._side_flags.has("liman"): fails.append("liman fırsat bayrağı yok")
			m.hud.panel = ""
		170:
			print("YON SONUC: ", "TAMAM" if fails.is_empty() else "HATA " + str(fails))
			quit(0 if fails.is_empty() else 1)
			return true
	return false
