extends SceneTree
## Telefon doğrulaması: rehberi baştan sona oynayan bot; her adımda ekran görüntüsü.
## xvfb-run -a godot --path game --resolution 1080x2340 --script res://tests/shot_rehber.gd -- <klasör> [dpi]
var m: SokakModule
var r: RoundRunner
var frame := 0
var out := "/tmp"
var last_step := -2
var shots := 0
var _cd := 0
var done_frame := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	r = RoundRunner.new()
	root.add_child(r)
	m = SokakModule.new()
	root.add_child(m)
	r.begin(m, 42, {})
	Engine.time_scale = 2.0
	Engine.max_physics_steps_per_frame = 10


func _bot(mod: SokakModule) -> Dictionary:
	var res := {"move": Vector2.ZERO}
	var st := mod.tutorial_step()
	if st.is_empty():
		return res
	_cd -= 1
	var p := mod.player
	var obj := mod.objective()
	match int(st["n"]):
		1: res["move"] = Vector2(0.4, -1.0).normalized()
		2, 4:
			if not obj.is_empty():
				var d: Vector3 = obj["pos"] - p.global_position
				d.y = 0
				if d.length() > 1.6:
					res["move"] = Vector2(d.x, d.z).normalized()
				elif _cd <= 0:
					_cd = 20
					mod.hud._press("main")
		3:
			if _cd <= 0:
				_cd = 20
				mod.hud._press("main")
		5:
			var tgt := Vector3(2.0, 0, -30.0) if p.global_position.z > -20.0 else Vector3(30.0, 0, -2.0)
			var d5 := tgt - p.global_position
			res["move"] = Vector2(d5.x, d5.z).normalized()
		6:
			if _cd <= 0:
				_cd = 20
				mod.hud._press("ride")
	return res


func _snap(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _process(_d: float) -> bool:
	frame += 1
	if frame == 2:
		var args := OS.get_cmdline_user_args()
		m.hud.dpi_override = float(args[1]) if args.size() > 1 else 505.0
		m.hud._update_scale()
		m.tutorial_restart()
		m.bot = _bot
	var st := m.tutorial_step()
	var n: int = -1 if st.is_empty() else int(st["n"])
	if frame > 8 and n != last_step:
		last_step = n
		_snap("adim%d" % n if n > 0 else "bitti")
		if n < 0 and done_frame < 0:
			done_frame = frame
	if frame % 60 == 0:
		print("f%d adim=%d arac=%s elde=%s" % [frame, n, str(m.player.vehicle != null), str(m.player.held != null)])
	if done_frame > 0 and frame == done_frame + 6:
		_snap("kart")
		if OS.get_cmdline_user_args().size() < 3:
			return true
		m.hud.panel = ""
		m.politics.bot_free_for_test()
		m.politics.actors[0]["nufuz"] = 85.0
		m.politics.coup_actor = -1
		m.player.global_position = m.palace_pos + Vector3(14, 0.3, 14)
		m.player_coup()
	if done_frame > 0 and frame == done_frame + 14:
		_snap("darbe1")
		m.player.global_position = m.palace_pos + Vector3(0, 0.3, 0)
	if done_frame > 0 and frame == done_frame + 40:
		_snap("darbe2")
		return true
	return frame > 2600
