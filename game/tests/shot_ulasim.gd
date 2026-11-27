extends SceneTree
## A5.1 ulaşım doğrulaması (telefon 1080x2340): mini harita, trafik, tam harita, taksi, tramvay.
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --resolution 1080x2340 --script res://tests/shot_ulasim.gd -- <klasör>
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0
var phase := "basla"
var t_phase := 0
var fails: Array = []
var taxi_start := Vector3.ZERO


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


func _go(p: String) -> void:
	phase = p
	t_phase = frame
	print("FAZ ", p, " @", frame)


func _process(_d: float) -> bool:
	frame += 1
	var el := frame - t_phase
	match phase:
		"basla":
			if frame == 2:
				m.hud.dpi_override = 505.0
				m.hud._update_scale()
				m.tutorial_skip()
				m.politics.bot_free_for_test()
				m.politics.actors[0]["para"] = 2000.0
				m.player.global_position = Vector3(20, 0.3, 82)
			if frame == 40:
				print("trafik araç sayısı: ", m.transit.cars.size())
				if m.transit.cars.size() < 4: fails.append("trafik az")
				_snap("minimap_trafik")
				_go("harita")
		"harita":
			if el == 1:
				m.hud.panel = "harita"
				m.hud.map_sel = Vector3(600, 0, -100)
			if el == 6:
				_snap("harita_liman")
				m.hud.panel = ""
				taxi_start = m.player.global_position
				if not m.call_taxi(Vector3(600, 0, -100)): fails.append("taksi çağrılamadı")
				Engine.time_scale = 3.0
				_go("taksi_bekle")
		"taksi_bekle":
			if el == 20: _snap("taksi_geliyor")
			if m.riding():
				print("taksiye binildi: ", m.player.global_position.round(), " rota ", m.transit.taxi.get("path"))
				_go("taksi_yolda")
			elif el > 1200:
				fails.append("taksi gelmedi"); _go("tramvay")
		"taksi_yolda":
			if el == 60: _snap("taksi_yolculuk")
			if not m.riding():
				var d := m.player.global_position.distance_to(Vector3(600, 0, -100))
				print("taksi vardı, hedefe uzaklık %.1f m, süre %d kare, oyuncu %s, taksi aşaması %s" % [d, el, str(m.player.global_position.round()), str(m.transit.taxi.get("phase"))])
				if d > 30.0: fails.append("taksi hedefe varmadı")
				_snap("taksi_vardi")
				_go("tramvay")
			elif el > 4000:
				fails.append("taksi yolculuğu bitmedi"); _go("tramvay")
		"tramvay":
			if el == 1:
				m.player.global_position = Vector3(6.5, 0.3, 300)   # ÇARŞI durağı
				m.city.load_around_now()
			if el > 5:
				var b := m.transit.boardable()
				if not b.is_empty() and b["line"] == "tramvay":
					_snap("tramvay_durak")
					m.board_line(b)
					_go("tramvay_yolda")
				elif el > 6000:
					fails.append("tramvay gelmedi"); _go("bitir")
		"tramvay_yolda":
			if el == 30: _snap("tramvay_icinde")
			if el > 60 and m.transit.can_exit():
				var stop := m.transit.ride_stop_name()
				m.ride_exit()
				print("tramvaydan inildi: ", stop, " · konum ", m.player.global_position)
				_snap("tramvay_indi")
				_go("bitir")
			elif el > 6000:
				fails.append("tramvay durağa varmadı"); _go("bitir")
		"bitir":
			Engine.time_scale = 1.0
			print("ULASIM SONUC: ", "TAMAM" if fails.is_empty() else "HATA " + str(fails))
			quit(0 if fails.is_empty() else 1)
			return true
	return false
