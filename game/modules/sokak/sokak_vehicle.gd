class_name SokakVehicle
extends CharacterBody3D
## Aranma araçları. ★2 polis arabası: hızlı ama geniş döner (matador gibi yana kaç).
## ★3 tank: yavaş, önüne çıkan her şeyi devirir, taretiyle karpuz topu atar.

signal caught_player(v: SokakVehicle)
signal fire(from: Vector3, dir: Vector3)
signal crushed(prop: SokakProp)
signal rammed(body: Node)   # tank binaya daldı

var kind := "polis"
var player: SokakPlayer
var speed := 9.0
var turn := 1.7
var yaw := 0.0
var leaving := false
var turret: Node3D
var _lights: Array = []
var _light_t := 0.0
var _fire_t := 3.0
var _stuck_t := 0.0
var _reverse_t := 0.0
var _cur_speed := 0.0
## Oyuncu sürüyor mu / park hâlinde mi (AI kapalı)
var driven := false
var parked := false
var drive_dir := Vector3.ZERO
var drive_mag := 0.0
var aim_dir := Vector3.ZERO      # sürülen tankta taretin bakacağı yön
var fire_cd := 0.0


func setup(p_kind: String, p_player: SokakPlayer) -> void:
	kind = p_kind
	player = p_player
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	if kind == "polis":
		var m: Node3D = SokakProp.model("res://assets/kenney3d/car/police.glb").instantiate()
		m.scale = Vector3.ONE * 1.5
		add_child(m)
		bx.size = Vector3(2.2, 1.6, 4.4)
		col.position = Vector3(0, 0.9, 0)
		speed = 9.5; turn = 1.8
		for i in 2:
			var l := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.45, 0.22, 0.3)
			l.mesh = lm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1, 0.1, 0.1) if i == 0 else Color(0.15, 0.3, 1)
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 3.0
			l.material_override = mat
			l.position = Vector3(-0.3 + i * 0.6, 1.85, 0)
			add_child(l)
			_lights.append(l)
	else:
		_build_tank()
		bx.size = Vector3(3.4, 1.8, 5.0)
		col.position = Vector3(0, 0.9, 0)
		speed = 3.8; turn = 1.1
	col.shape = bx
	add_child(col)
	collision_mask = 1   # insanlara takılmaz; devirme yakınlıkla yapılır


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_tank() -> void:
	var olive := Color(0.42, 0.5, 0.26)
	var dark := Color(0.2, 0.22, 0.2)
	var body := Node3D.new()
	add_child(body)
	_box(Vector3(3.0, 0.9, 4.8), Vector3(0, 0.95, 0), olive, body)
	_box(Vector3(0.7, 0.9, 5.2), Vector3(-1.55, 0.55, 0), dark, body)
	_box(Vector3(0.7, 0.9, 5.2), Vector3(1.55, 0.55, 0), dark, body)
	_box(Vector3(2.6, 0.25, 0.5), Vector3(0, 1.25, 2.35), Color(0.36, 0.43, 0.22), body)
	turret = Node3D.new()
	turret.position = Vector3(0, 1.75, -0.2)
	add_child(turret)
	_box(Vector3(2.0, 0.85, 2.3), Vector3.ZERO, Color(0.46, 0.55, 0.29), turret)
	var barrel := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.17; cm.bottom_radius = 0.2; cm.height = 3.0
	barrel.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.38, 0.2)
	barrel.material_override = mat
	barrel.rotation.x = PI / 2
	barrel.position = Vector3(0, 0.1, 2.3)
	turret.add_child(barrel)
	# Absürt ayrıntı: namlu ucunda kırmızı-beyaz parti bandı ve taretin üstünde karpuz
	_box(Vector3(0.5, 0.5, 0.12), Vector3(0, 0.1, 3.8), Color(0.95, 0.2, 0.2), turret)
	var mel: Node3D = SokakProp.model("res://assets/kenney3d/food/watermelon.glb").instantiate()
	mel.scale = Vector3.ONE * 1.6
	mel.position = Vector3(0.5, 0.42, -0.6)
	turret.add_child(mel)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	fire_cd = maxf(0.0, fire_cd - delta)
	if driven or parked:
		_manual(delta)
		return
	var to := Vector3.ZERO
	if leaving:
		to = (global_position - player.global_position) if player else global_position
	elif player:
		to = player.global_position - global_position
	to.y = 0
	var want_yaw := atan2(to.x, to.z)
	var dyaw := angle_difference(yaw, want_yaw)
	yaw += clampf(dyaw, -turn * delta, turn * delta)
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var target_speed := speed
	if kind == "polis" and absf(dyaw) > 1.2:
		target_speed = speed * 0.45   # sert virajda yavaşlar: yana kaçış şansı
	if _reverse_t > 0.0:
		_reverse_t -= delta
		target_speed = -speed * 0.5
	_cur_speed = move_toward(_cur_speed, target_speed, (14.0 if kind == "polis" else 5.0) * delta)
	velocity.x = fwd.x * _cur_speed
	velocity.z = fwd.z * _cur_speed
	rotation.y = yaw
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if kind == "tank" and o is StaticBody3D and (o as Node).has_meta("bina"):
			rammed.emit(o)
		if o is SokakProp:
			var p := o as SokakProp
			var push := fwd * absf(_cur_speed) * p.mass * (0.6 if kind == "polis" else 1.6)
			if kind == "tank":
				push += Vector3.UP * p.mass * 5.0
				p.apply_torque_impulse(fwd.cross(Vector3.UP) * -p.mass * 4.0)
				crushed.emit(p)
			p.apply_central_impulse(push * delta * 8.0)
	# Takılma: geri vites
	if absf(_cur_speed) > 1.0 and Vector3(get_real_velocity().x, 0, get_real_velocity().z).length() < 0.6:
		_stuck_t += delta
		if _stuck_t > 0.8:
			_reverse_t = 1.0
			_stuck_t = 0.0
	else:
		_stuck_t = 0.0
	if player and not leaving and player.stunned <= 0.0:
		var flat := player.global_position - global_position
		flat.y = 0
		var hit_r := 2.4 if kind == "polis" else 3.0
		if flat.length() < hit_r and absf(player.global_position.y - global_position.y) < 1.5:
			caught_player.emit(self)
	if leaving and player and global_position.distance_to(player.global_position) > 60.0:
		queue_free()
	# Siren ışıkları
	_light_t += delta
	for i in _lights.size():
		(_lights[i] as Node3D).visible = (int(_light_t * 6.0) % 2) == i
	# Tank taret ve atış
	if turret and player and not leaving:
		var tp := player.global_position - turret.global_position
		var local_yaw := atan2(tp.x, tp.z) - yaw
		turret.rotation.y = lerp_angle(turret.rotation.y, local_yaw, minf(1.0, delta * 2.5))
		_fire_t -= delta
		if _fire_t <= 0.0 and tp.length() < 34.0:
			_fire_t = 4.5
			var dir := Vector3(sin(yaw + turret.rotation.y), 0, cos(yaw + turret.rotation.y))
			fire.emit(turret.global_position + dir * 4.0 + Vector3.UP * 0.2, dir)



## Oyuncu kontrolü (veya park): joystick yönüne dön, ileri/geri.
func _manual(delta: float) -> void:
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var target_speed := 0.0
	if driven and drive_mag > 0.1:
		var ang := fwd.signed_angle_to(drive_dir, Vector3.UP)
		var reverse := absf(ang) > 2.3
		if reverse:
			ang = (-fwd).signed_angle_to(drive_dir, Vector3.UP)
		yaw += clampf(ang, -turn * 1.3 * delta, turn * 1.3 * delta) * (-1.0 if reverse else 1.0)
		target_speed = speed * (1.25 if kind == "polis" else 1.4) * drive_mag * (-0.5 if reverse else 1.0)
	_cur_speed = move_toward(_cur_speed, target_speed, (16.0 if kind == "polis" else 6.0) * delta)
	fwd = Vector3(sin(yaw), 0, cos(yaw))
	velocity.x = fwd.x * _cur_speed
	velocity.z = fwd.z * _cur_speed
	rotation.y = yaw
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if kind == "tank" and o is StaticBody3D and (o as Node).has_meta("bina") and absf(_cur_speed) > 1.0:
			rammed.emit(o)
		if o is SokakProp:
			var p := o as SokakProp
			var push := fwd * absf(_cur_speed) * p.mass * (0.6 if kind == "polis" else 1.6)
			if kind == "tank":
				push += Vector3.UP * p.mass * 5.0
				crushed.emit(p)
			p.apply_central_impulse(push * delta * 8.0)
	_light_t += delta
	for i in _lights.size():
		(_lights[i] as Node3D).visible = driven and (int(_light_t * 6.0) % 2) == i
	if turret and driven and aim_dir != Vector3.ZERO:
		var local_yaw := atan2(aim_dir.x, aim_dir.z) - yaw
		turret.rotation.y = lerp_angle(turret.rotation.y, local_yaw, minf(1.0, delta * 6.0))


func current_speed() -> float:
	return _cur_speed


## Sürülen tank: ana düğme ATEŞ.
func fire_now() -> bool:
	if turret == null or fire_cd > 0.0:
		return false
	fire_cd = 1.2
	var dir := Vector3(sin(yaw + turret.rotation.y), 0, cos(yaw + turret.rotation.y))
	fire.emit(turret.global_position + dir * 4.0 + Vector3.UP * 0.2, dir)
	return true
