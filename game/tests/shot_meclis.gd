extends SceneTree
## A6 meclis doğrulaması (telefon 1080x2340): meclis paneli, teklif, oylama bandı, kanun panosu, ihlal, başkanlık sekmeleri.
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
			m.meclis._bot_t = 1e9
			for a in m.politics.actors:
				a["nufuz"] = 30.0
				if int(a["id"]) != 0: a["kind"] = "polis"   # kabul edilsin diye
			m.player.global_position = SokakModule.MECLIS_POS + Vector3(0, 0.3, 2)
		20:
			var la := m.location_action()
			if la.get("id", "") != "meclis": fails.append("meclis kapısında düğme yok: " + str(la))
			m.location_press("meclis")
		30: _snap("meclis_paneli")
		32:
			m.hud.panel = ""
			if not m.meclis_teklif(SokakMeclis.yap("herkes", "dans", "3dk", "yasak")): fails.append("teklif olmadı")
		40: _snap("oylama_bandi")
		42:
			m.meclis.oylama["kalan"] = 0.01
		60:
			if m.meclis.kanunlar.is_empty(): fails.append("kanun geçmedi")
			m.hud._cards.clear()
			m.player.global_position = Vector3(10, 0.3, -10)
		80: _snap("kanun_panosu")
		82:
			var h0 := m.heat
			m._kanun_eylem("dans")
			if m.heat <= h0: fails.append("yasak dans aranma vermedi")
		90:
			m.politics.president = 0
			m.hud.panel = "admin"
			m.hud.admin_tab = "ekstra"
		100: _snap("baskan_ekstra_kanun")
		102:
			m.hud.admin_tab = "eko"
			m.meclis.butce_ayarla(0, "polis", 40)
		110: _snap("baskan_butce")
		112:
			print("devriye: ", m.meclis.devriye(), " yeniden yapım: ", m.meclis.yeniden_yapim_carpani())
			print("MECLIS SONUC: ", "TAMAM" if fails.is_empty() else "HATA " + str(fails))
			quit(0 if fails.is_empty() else 1)
			return true
	return false
