extends SceneTree
## Ölçüm: oyuncu kalabalığın içinden takılmadan geçiyor mu, araba duvara çarpınca kayıyor mu?
## godot --headless --path game --script res://tests/olc_takilma.gd
var m: SokakModule
var frame := 0
var start := Vector3.ZERO
var phase := 0
var shell_pos := Vector3.ZERO
var shell: Node3D


func _initialize() -> void:
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 7, {})


func _physics_process(_d: float) -> bool:
	frame += 1
	if frame == 5:
		m.tutorial_skip()
		m.politics.bot_free_for_test()
		# 12 takipçi + oyuncunun önüne 6 vatandaş diz
		var k := 0
		for n in m.npcs:
			if k < 12:
				(n as SokakNpc).follow(0, m.player, "Sen")
			elif k < 18:
				(n as SokakNpc).global_position = Vector3(-6 + (k - 12) * 0.9, 0.2, 2.0)
			k += 1
		m.player.global_position = Vector3(-4, 0.3, 8)
		start = m.player.global_position
		m.bot = func(_mm): return {"move": Vector2(0, -1)}   # kuzeye, kalabalığın içinden
	if frame == 125:
		var dist := m.player.global_position.distance_to(start)
		print("YAYA: 2 sn'de %.1f m (beklenen ~%.1f) → %s" % [dist, SokakPlayer.RUN * 2.0 * 0.9, "TAKILMADI" if dist > SokakPlayer.RUN * 2.0 * 0.75 else "TAKILDI"])
		# Arabaya bin, binaya çapraz sür
		m.player.global_position = Vector3(4.5, 0.3, 15)
		m.toggle_vehicle()
		start = m.player.global_position
		m.bot = func(_mm): return {"move": Vector2(1, -0.35).normalized()}
	if frame > 125 and frame % 30 == 0 and m.player.vehicle is RigidBody3D:
		var car := m.player.vehicle as RigidBody3D
		var cols := []
		for b in car.get_colliding_bodies(): cols.append(b.name if not b.has_meta("bina") else "bina")
		print("  f%d poz=(%.1f, %.1f) hız=%.1f yukarı=%.2f çarpan=%s" % [frame, car.global_position.x, car.global_position.z, car.linear_velocity.length(), car.global_transform.basis.y.y, str(cols)])
	if frame == 125 + 300:
		var p := m.player.global_position
		print("ARABA: 5 sn'de %.1f m yol aldı (konum %.1f, %.1f) · araçta=%s" % [p.distance_to(start), p.x, p.z, str(m.player.vehicle != null)])
		m.toggle_vehicle()
		m.bot = func(_mm): return {"move": Vector2.ZERO}
		m.politics.president = 0
		m._spawn_president_tank()
		var tk: SokakVehicle = m.rides[-1]
		tk.global_position = Vector3(0, 0.3, 0)
		m.player.global_position = Vector3(1.5, 0.3, 1.5)
		m.toggle_vehicle()
	if frame == 125 + 330:
		var tk2 := m.player.vehicle as SokakVehicle
		m._fire_target = Vector3(12, 0.3, -9)
		tk2.aim_dir = Vector3(12, 0, -9).normalized()
		tk2.turret.rotation.y = atan2(tk2.aim_dir.x, tk2.aim_dir.z) - tk2.yaw
		print("TANK ateş: %s" % str(tk2.fire_now()))
	if frame == 125 + 332:
		var best: Node3D = null
		for c in m.world.get_children():
			if c is SokakProp and (c as SokakProp).kind == "karpuz" and c.global_position.distance_to(Vector3(0, 1.5, 0)) < 7.0 and (c as SokakProp).linear_velocity.length() > 10.0:
				best = c
		shell = best
	if frame > 125 + 332 and shell != null and is_instance_valid(shell):
		shell_pos = shell.global_position
	if frame == 125 + 480:
		print("TANK: top son görülen konum (%.1f, %.1f, %.1f) · hedef (12, 0, -9) · sapma %.1f m" % [shell_pos.x, shell_pos.y, shell_pos.z, Vector2(shell_pos.x - 12, shell_pos.z + 9).length()])
		quit(0)
	return false
