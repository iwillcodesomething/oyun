extends SceneTree
## Görsel ve akış kontrolü: Kural Dışı 3D'yi botla oynatır, ekran görüntüsü alır, durumu yazar.
## xvfb-run -a godot --path game --resolution 720x1280 --script res://tests/shot_sokak.gd -- <klasör> [kare listesi]
var m: SokakModule
var r: RoundRunner
var frame := 0
var out := "/tmp"
var shots := [30, 240, 600, 1000, 1500, 2100]
var _grab_cd := 0
var _last_print := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1:
		shots = []
		for s in args[1].split(","): shots.append(int(s))
	root.size = Vector2i(720, 1280)
	r = RoundRunner.new()
	root.add_child(r)
	m = SokakModule.new()
	root.add_child(m)
	r.begin(m, 42, {})
	m.bot = _bot
	Engine.time_scale = 3.0
	Engine.max_physics_steps_per_frame = 12


func _bot(mod: SokakModule) -> Dictionary:
	var res := {"move": Vector2.ZERO}
	var p := mod.player
	if p == null or mod.time_left > 177.0:
		return res
	_grab_cd -= 1
	var pp := p.global_position
	var tgt := Vector3.ZERO
	if p.held == null:
		var best := 1e9
		for o in mod.props:
			var pr := o as SokakProp
			if pr.holdable and pr.kind == "karpuz" and pp.distance_to(pr.global_position) < best:
				best = pp.distance_to(pr.global_position); tgt = pr.global_position
		if best < 1.8 and _grab_cd <= 0:
			res["grab"] = true; _grab_cd = 20
	else:
		# en yakın zabıta, yoksa vatandaş
		var best2 := 1e9
		for u in mod.units:
			if u is SokakNpc and pp.distance_to(u.global_position) < best2:
				best2 = pp.distance_to(u.global_position); tgt = u.global_position
		if best2 > 1e8:
			for n in mod.npcs:
				if pp.distance_to(n.global_position) < best2:
					best2 = pp.distance_to(n.global_position); tgt = n.global_position
		if best2 < 7.0 and _grab_cd <= 0:
			res["grab"] = true; _grab_cd = 20
			var d0 := tgt - pp
			p.facing = Vector3(d0.x, 0, d0.z).normalized()
	var d := tgt - pp
	d.y = 0
	if d.length() > 1.0:
		res["move"] = Vector2(d.x, d.z).normalized()
	return res


func _process(_d: float) -> bool:
	frame += 1
	if frame == 25 and OS.get_cmdline_user_args().size() > 2 and OS.get_cmdline_user_args()[2] == "tank":
		m._t = 5.0
		m.heat = 90.0   # ★3: zabıta + polis + tank birlikte
		m.bot = Callable()
	var mode: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	if frame == 20 and mode == "admin":
		m.politics.president = 0
		m.hud._press("admin")
	if frame == 20 and mode == "vote":
		m.politics.actors[0]["nufuz"] = 75.0
		m.politics.register_candidate(0)
		m.politics.next_election = m.politics.elapsed + 1.0
	if frame == 20 and mode == "crowd":
		m.bot = Callable()
		var k := 0
		for n in m.npcs:
			if k < 9:
				(n as SokakNpc).follow(0, m.player, "Sen")
				k += 1
		m.politics.actors[0]["nufuz"] = 80.0
		m.player.global_position = Vector3(-11, 0.3, -9)
		m.player_coup()
	if frame == 20 and mode == "pov":
		m.bot = Callable()
		m.player.global_position = Vector3(6, 0.3, 4)
		m.cam_yaw = PI * 0.75
		m.toggle_pov()
	if frame == 20 and mode == "yikim":
		m.bot = Callable()
		var bp: Vector3 = m.buildings[0]["pos"]
		m.player.global_position = bp * 0.62 + Vector3(0, 0.3, 0)
		m._t = 5.0
		m.damage_building(0, 500.0, bp)
	if frame == 20 and mode == "drive":
		m.player.global_position = Vector3(4.5, 0.3, 15)
	if frame == 22 and mode == "drive":
		m.toggle_vehicle()
		m.bot = func(_mm): return {"move": Vector2(0.3, -1.0)}
	if frame == 20 and mode == "saray":
		m.player.global_position = Vector3(-10, 0.3, -9)
	if frame == 28 and mode == "tank":
		var k := 0
		for u in m.units:
			if u is SokakVehicle:
				u.global_position = m.player.global_position + Vector3(-7 + k * 13, 0.3, -6)
				k += 1
			else:
				u.global_position = m.player.global_position + Vector3(4 - k * 8, 0.3, 7)
	if frame - 1 in shots:
		root.get_texture().get_image().save_png("%s/sokak_%04d.png" % [out, frame - 1])
	if frame - _last_print >= 120:
		_last_print = frame
		print("f%d t=%.0f views=%d live=%d heat=%.0f stars=%d units=%d props=%d fps=%d" % [frame, m.time_left, m.views, m.live, m.heat, m.stars, m.units.size(), m.props.size(), Engine.get_frames_per_second()])
	return frame > shots[-1] + 2
