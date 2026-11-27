class_name SokakPlayer
extends CharacterBody3D
## Oyuncu: joystick ile koş, zıpla, eşyayı kafanın üstüne kaldır, fırlat, dans et (ŞOV).
## Çarptığı hafif eşyaları iter (Goat Simulator hissi: her şey uçar).

signal threw(prop: SokakProp)
signal grabbed(prop: SokakProp)
signal jumped
signal landed(speed: float)
signal pushed(prop: SokakProp, speed: float)

const RUN := 8.0
const ACCEL := 40.0
const JUMP := 7.5
const GRAVITY := 22.0
const THROW_SPEED := 17.0
const THROW_UP := 5.5
const GRAB_RANGE := 2.4
const PUSH := 2.2
const CHAR_SCALE := 2.5

var move_input := Vector2.ZERO   # -1..1 (x sağ, y aşağı ekran)
var cam_yaw := 0.0               # kamera yönüne göre hareket
var held: SokakProp
var dancing := false
var stunned := 0.0
var facing := Vector3.FORWARD
## POV: kameranın baktığı yön (sıfır değilse fırlatma ve kaldırma buna göre)
var aim_dir := Vector3.ZERO
## Otomatik nişan: modül her kare öndeki en yakın hedefi verir (fırlatma ona gider)
var auto_target: Node3D
## Araçtayken sürülen araç (SokakProp araba veya SokakVehicle); null: yaya
var vehicle: Node3D
var model: Node3D
var anim: AnimationPlayer
var _cur_anim := ""
var _was_floor := true
var _fall_speed := 0.0
var _dance_t := 0.0


var model_path := "res://assets/kenney3d/chars/character-male-a.glb"   # A5.1: şöhret kostümü


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	col.shape = cap
	col.position.y = 0.85
	add_child(col)
	model = SokakProp.model(model_path).instantiate()
	model.scale = Vector3.ONE * CHAR_SCALE
	add_child(model)
	anim = SokakNpc.find_anim(model)
	SokakNpc.loop_anims(anim)
	floor_snap_length = 0.3
	collision_layer = 8   # katman 4: oyuncu
	collision_mask = 1    # yalnızca dünya ve eşya; insanların içinden geçer (A2.2 · X2)


var frozen := false   # evin içinde: yerinde dur


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	if vehicle != null:
		if not is_instance_valid(vehicle):
			vehicle = null
		else:
			global_position = vehicle.global_position + Vector3(0, 0.4, 0)
			velocity = Vector3.ZERO
			return
	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= GRAVITY * delta
		_fall_speed = maxf(_fall_speed, -velocity.y)
	elif not _was_floor:
		landed.emit(_fall_speed)
		_fall_speed = 0.0
	_was_floor = on_floor
	var want := Vector3.ZERO
	if stunned > 0.0:
		stunned -= delta
	else:
		var mi := move_input.limit_length(1.0)
		want = Vector3(mi.x, 0, mi.y).rotated(Vector3.UP, cam_yaw) * RUN
	var hv := Vector3(velocity.x, 0, velocity.z)
	var acc := ACCEL if on_floor else ACCEL * 0.35
	hv = hv.move_toward(want, acc * delta)
	# A5.1: joystick itilince dans biter (dans eden oyuncu "takıldım" sanıyordu)
	if dancing and move_input.length() > 0.35:
		dancing = false
	if dancing and stunned <= 0.0:
		hv = hv.move_toward(Vector3.ZERO, ACCEL * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	# Çarpılan hafif eşyaları it
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is SokakProp and o != held:
			var p := o as SokakProp
			var n := -c.get_normal()
			n.y = maxf(n.y, 0.15)
			var spd := hv.length()
			if spd > 1.5 and p.mass < 50.0:
				p.apply_central_impulse(n.normalized() * spd * PUSH * minf(p.mass, 10.0) * 0.35)
				pushed.emit(p, spd)
	if aim_dir != Vector3.ZERO:
		var flat := Vector3(aim_dir.x, 0, aim_dir.z)
		if flat.length() > 0.01:
			facing = flat.normalized()
	elif hv.length() > 0.5:
		facing = hv.normalized()
	if model:
		var target_yaw := atan2(facing.x, facing.z)
		if dancing:
			_dance_t += delta
			model.rotation.y += delta * 9.0
		else:
			model.rotation.y = lerp_angle(model.rotation.y, target_yaw, minf(1.0, delta * 14.0))
	if held and aim_dir != Vector3.ZERO:
		# POV: eşya gözün önünde, aşağıda
		var front := global_position + Vector3(0, 1.25, 0) + facing * 1.1
		held.global_transform = Transform3D(Basis(Vector3.UP, model.rotation.y), front)
		held.linear_velocity = Vector3.ZERO
	elif held:
		var top := global_position + Vector3(0, 1.75 + held.height() * 0.5 * 0.2 + 0.25, 0)
		held.global_transform = Transform3D(Basis(Vector3.UP, model.rotation.y), top)
		held.linear_velocity = Vector3.ZERO
	_animate(on_floor, hv.length())


func _animate(on_floor: bool, spd: float) -> void:
	var a := "idle"
	if stunned > 0.0:
		a = "die"
	elif dancing:
		a = "emote-yes"
	elif not on_floor:
		a = "jump" if velocity.y > 0.0 else "fall"
	elif held:
		a = "holding-both" if spd < 0.5 else "sprint"
	elif spd > 4.0:
		a = "sprint"
	elif spd > 0.5:
		a = "walk"
	if a != _cur_anim and anim and anim.has_animation(a):
		_cur_anim = a
		anim.play(a, 0.12)


func try_jump() -> void:
	if is_on_floor() and stunned <= 0.0:
		velocity.y = JUMP
		dancing = false
		jumped.emit()


## TUT/AT düğmesi: elinde eşya varsa fırlat, yoksa en yakın eşyayı kaldır.
func grab_or_throw(props: Array) -> void:
	if stunned > 0.0:
		return
	dancing = false
	if held:
		var p := held
		held = null
		p.freeze = false
		p.collision_layer = 1
		p.global_position += facing * 0.6
		var throw_v := facing * THROW_SPEED + Vector3.UP * THROW_UP
		if auto_target != null and is_instance_valid(auto_target) and aim_dir == Vector3.ZERO:
			# Balistik: hedefin göğsüne düşecek şekilde
			var to := auto_target.global_position + Vector3(0, 1.0, 0) - p.global_position
			var flat := Vector3(to.x, 0, to.z)
			var spd := THROW_SPEED
			var tt := maxf(0.15, flat.length() / spd)
			var g := 9.8
			throw_v = flat.normalized() * spd + Vector3.UP * ((to.y + 0.5 * g * tt * tt) / tt)
			facing = flat.normalized()
		elif aim_dir != Vector3.ZERO:
			throw_v = aim_dir.normalized() * THROW_SPEED * 1.15 + Vector3.UP * 2.5   # POV: baktığın yere
		p.linear_velocity = throw_v + Vector3(velocity.x, 0, velocity.z) * 0.5
		p.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 10.0
		add_collision_exception_with(p)
		get_tree().create_timer(0.35).timeout.connect(func():
			if is_instance_valid(p): remove_collision_exception_with(p))
		threw.emit(p)
		return
	var best: SokakProp = null
	var best_d := GRAB_RANGE
	for o in props:
		var p := o as SokakProp
		if p == null or not is_instance_valid(p) or not p.holdable:
			continue
		var d := (p.global_position - global_position)
		d.y = 0.0
		var dist := d.length()
		# öndekine öncelik
		if dist > 0.01:
			dist -= maxf(0.0, d.normalized().dot(facing)) * 0.6
		if dist < best_d:
			best_d = dist
			best = p
	if best:
		held = best
		best.freeze = true
		best.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		best.collision_layer = 0
		grabbed.emit(best)


func toggle_dance() -> void:
	if stunned > 0.0 or held:
		return
	dancing = not dancing
	_dance_t = 0.0


func knock(from: Vector3, power: float, stun_time: float) -> void:
	var d := global_position - from
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3.BACK
	velocity = d * power + Vector3.UP * power * 0.6
	stunned = stun_time
	dancing = false
	if held:
		var p := held
		held = null
		p.freeze = false
		p.collision_layer = 1
		p.linear_velocity = Vector3.UP * 3.0



func enter(v: Node3D) -> void:
	vehicle = v
	dancing = false
	if held:
		var p := held
		held = null
		p.freeze = false
		p.collision_layer = 1
	collision_layer = 0
	collision_mask = 0
	model.visible = false


func exit_vehicle() -> Vector3:
	var v := vehicle
	vehicle = null
	collision_layer = 8
	collision_mask = 1
	model.visible = true
	if v and is_instance_valid(v):
		var side := v.global_transform.basis.x.normalized()
		global_position = v.global_position + side * 2.8 + Vector3(0, 0.5, 0)
	return global_position
