extends SceneTree
## A6.2 telefon doğrulaması (1080x2340, dpi 505): bot kaosu oyuncunun gözü önünde.
##   xvfb-run -a godot --path game --resolution 1080x2340 --script res://tests/shot_a62.gd -- <klasör>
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
	if root.get_texture().get_image() == null:
		return
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _process(_d: float) -> bool:
	frame += 1
	if frame == 2:
		m.hud.dpi_override = 505.0
		m.hud._update_scale()
		m.tutorial_skip()
		m.politics.bot_free_for_test()
		m.player.global_position = Vector3(4, 0.3, 5)
	# Eylem anlarında görüntü al (en fazla 6)
	if frame > 120 and shots < 6 and frame % 45 == 0:
		var aktif := m.bots.filter(func(b): return (b as SokakBot).state == SokakBot.S.ACT and (b as SokakBot).global_position.distance_to(m.player.global_position) < 22.0)
		if not aktif.is_empty():
			_snap("kaos_" + (aktif[0] as SokakBot).act)
	if m._t >= 47.0:
		var top := 0
		for v in m.bot_kaos_sayac.values(): top += int(v)
		print("KAOS oyun süresi: %s toplam=%d → %s" % [m.bot_kaos_sayac, top, "GEÇTİ" if top >= 12 else "KALDI"])
		return true
	return false
