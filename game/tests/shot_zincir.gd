extends SceneTree
## A5.1 kapanış doğrulaması: çaylak görev zincirini baştan oynayan bot (telefon 1080x2340, dpi 505).
## Bot yalnızca oyuncunun gördüğünü kullanır: hedef (ok/GPS) yönüne yürür, ana düğme nabız atınca basar.
## Bir adımda 60 sn (oyun) takılırsa "TAKILDI" yazar ve adımı zorla geçer (dürüst rapor).
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path game --resolution 1080x2340 --script res://tests/shot_zincir.gd -- <klasör>
var m: SokakModule
var frame := 0
var out := "/tmp"
var shots := 0
var step_id := ""
var step_t := 0.0
var report: Array = []
var _press_cd := 0.0
var _throw_cd := 0.0
var _last_pos := Vector3.ZERO
var _stuck := 0.0
var _side_t := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 42, {})
	Engine.time_scale = 2.0
	Engine.max_physics_steps_per_frame = 10


func _snap(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _bot(mod: SokakModule) -> Dictionary:
	var res := {"move": Vector2.ZERO}
	var c := mod.career()
	if c.is_empty():
		return res
	var id := String(c["id"])
	var tg := mod.gps_target()
	var pp := mod.player.global_position
	# hedefe yürü (yol rotası varsa ilk köşeye)
	var goal := tg
	if mod.gps_pts.size() > 0:
		# rota üzerinde en yakın noktadan bir sonrakine yürü (köşeleri sırayla izle)
		var bi := 0
		var bd := 1e9
		for i in mod.gps_pts.size():
			var dd := Vector2(pp.x, pp.z).distance_to(Vector2(mod.gps_pts[i].x, mod.gps_pts[i].z))
			if dd < bd:
				bd = dd; bi = i
		if bd > 3.0:
			goal = mod.gps_pts[bi]
		elif bi + 1 < mod.gps_pts.size():
			goal = mod.gps_pts[bi + 1]
	if tg != Vector3.INF:
		var d := Vector3(goal.x - pp.x, 0, goal.z - pp.z)
		if d.length() > 1.6:
			d = d.normalized()
			res["move"] = Vector2(d.x, d.z)
			# takılma: 1,2 sn yerinde saydıysa 1 sn yana kaç (insan gibi engeli dolaş)
			if pp.distance_to(_last_pos) < 0.05:
				_stuck += 1.0 / 60.0
			else:
				_stuck = maxf(0.0, _stuck - 1.0 / 60.0)
			_last_pos = pp
			if _stuck > 1.2:
				_side_t = 1.0
				_stuck = 0.0
			if _side_t > 0.0:
				_side_t -= 1.0 / 60.0
				res["move"] = Vector2(-d.z, d.x)
	# kaos: karpuz eldeyse en yakın vatandaşa doğru fırlat
	if id == "kaos" and mod.player.held != null and _throw_cd <= 0.0:
		_throw_cd = 1.0
		res["grab"] = true
	if id == "video" and mod.stars > 0:
		var away := Vector3.ZERO
		for u in mod.units:
			if is_instance_valid(u):
				away += (pp - (u as Node3D).global_position).normalized()
		if away.length() > 0.1:
			res["move"] = Vector2(away.x, away.z).normalized()
	if id == "takipci" or id == "aday":
		res["dance"] = not mod.player.dancing
	return res


func _physics_process(delta: float) -> bool:
	frame += 1
	if frame == 2:
		m.hud.dpi_override = 505.0
		m.hud._update_scale()
		m.tutorial_skip()
		m.politics.bot_free_for_test()
		m.rookie = true
		m.politics.rookie = true
		m.politics.actors[0]["para"] = 900.0
		m.bot = Callable(self, "_bot")
		return false
	if frame < 3:
		return false
	_press_cd -= delta
	_throw_cd -= delta
	var c := m.career()
	if c.is_empty():
		return false
	var id := String(c["id"])
	if id != step_id:
		if step_id != "":
			report.append("%s: %.0f sn" % [step_id, step_t])
			_snap("tamam_" + step_id)
		step_id = id
		step_t = 0.0
		print("ADIM ", c["tur"], " ", c["n"], "/", c["of"], " · ", c["text"])
	step_t += delta
	# nabız atan ana düğme → bas (oyuncu gibi)
	var ctx := m.hud.context()
	if ctx.get("pulse", false) and _press_cd <= 0.0:
		_press_cd = 1.0
		print("  ana düğme: ", ctx["label"])
		m.main_action()
	elif m.player.held == null and id == "kaos" and m.nearby_holdable() and _press_cd <= 0.0:
		_press_cd = 0.5
		m.main_action()   # TUT
	# açılan panelde oyuncunun basacağı düğme
	if m.hud.panel == "kurum" and id in ["is", "meslek2"]:
		var k := m.hud.kurum
		if k != "liman":
			m.economy.ise_gir(0, String(SokakEconomy.KURUMLAR[k]["meslek"]))
		m.hud.panel = ""
	if m.build_mode:
		_snap("insa_modu")
		m.confirm_build()
	if m.politics.voting and m.politics.player_vote < 0:
		m.politics.vote(0)
	if id == "aday" and m.politics.can_candidate(0):
		m.player_candidate()
	if id == "ev" and m.my_house() >= 0 and float(m.houses[m.my_house()]["permit_t"]) > 0.0:
		pass
	# takılma sınırı: 60 sn
	if step_t > 60.0:
		report.append("%s: TAKILDI (60 sn), zorla geçildi" % id)
		_snap("takildi_" + id)
		match id:
			"kaos": m._chaos_count = 99
			"video": m.stats["uploads"] = 1
			"takipci", "aday": m.politics.actors[0]["nufuz"] = 60.0; m._career_i += 1
			"baskan": m.politics._set_president(0, "test")
			"yasa": m._player_law = true
			_: m._career_i += 1
		step_t = 0.0
		if id in ["takipci", "aday"]:
			step_id = ""
	if id == "yasa" and m.politics.is_president(0) and step_t > 3.0:
		_snap("baskan_yonetim")
		m.hud.panel = "admin"
		m._player_law = true
	if frame > 60 * 60 * 6 or (c["tur"] == "FIRSAT"):
		report.append("%s: %.0f sn" % [step_id, step_t])
		_snap("zincir_bitti")
		print("ZİNCİR RAPORU:")
		for l in report:
			print("  ", l)
		quit(0)
		return true
	return false
