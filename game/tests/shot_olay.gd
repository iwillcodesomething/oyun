extends SceneTree
## A5.1 dönem olayları + şöhret özeti doğrulaması (telefon 1080x2340).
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
			m.player.global_position = Vector3(-6, 0.3, -20)
			print("takvim: ", m.olaylar)
		20:
			m.olay_baslat("kriz")
			print("kriz karpuz fiyatı: ", m.economy.urun_fiyati("karpuz"))
		50: _snap("olay_kriz")
		52:
			m.hud._cards.clear()
			var kh := m._spawn_house(3, Vector3(-30, 0, 60), 0.0, "a", true, -1, 0.0)
			m.olay_baslat("deprem")
			print("deprem: kaçak ev yıkıldı mı ", m.houses[kh]["node"] == null)
		70: _snap("olay_deprem")
		72:
			m.hud._cards.clear()
			m.olay_baslat("karpuz")
		110: _snap("olay_karpuz_yagmuru")
		112:
			m.views = 40000
			m._career_i = 5
			m._on_finish()
			print("ÖZET:\n", m.produce_score()["stats"]["summary"])
			quit(0)
			return true
	return false
