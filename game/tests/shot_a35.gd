extends SceneTree
## A3–A5 görsel doğrulama: şehir, arsa, inşa, imar izni, ev + gizli oda, kurum, meslek, başkan ekonomi, kepçe.
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0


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
			m.player.global_position = Vector3(-14, 0.3, 54)   # güney banliyö, boş arsalardan birine yakın
		14:
			for k in m.plots.size():
				if m.plots[k]["owner"] < 0:
					m.player.global_position = (m.plots[k]["pos"] as Vector3) + Vector3(0, 0.3, -4)
					break
		24: _snap("arsa")
		26:
			var la := m.location_action()
			if not la.is_empty(): m.location_press(la["id"])
		30:
			m.toggle_build()
		38: _snap("insa_yasal")
		40: m.confirm_build()
		48: _snap("imar_izni")
		50:
			var hi := m.my_house()
			m.houses[hi]["permit_t"] = 0.01
		70:
			m.player.global_position = m.house_door(m.my_house()) + Vector3(0, 0.3, 0)
		74:
			m.enter_house()
			m.hud.keypad = "58"
		80: _snap("ev_gizli_oda")
		82:
			m.economy.gizli_oda_yap(0, "5831")
			m.hud.ev_unlocked = true
		86: _snap("ev_acik")
		88:
			m.exit_house()
			m.player.global_position = m.vergi_pos + Vector3(0, 0.3, 0)
		96:
			m.hud.kurum = "vergi"
			m.hud.panel = "kurum"
		102: _snap("vergi_dairesi")
		104:
			m.hud.panel = ""
			m.economy.ise_gir(0, "esnaf")
		118: _snap("meslek_gorevi")
		120:
			m.politics.president = 0
			m.hud.panel = "admin"
			m.hud.admin_tab = "eko"
		126: _snap("baskan_ekonomi")
		128:
			m.hud.panel = ""
			m.politics.president = 7
			m.player.global_position = Vector3(-28, 0.3, 4)
			m._send_kepce(0 if m.houses[0]["kacak"] else 2)
		200: _snap("kepce")
		202: return true
	return false
