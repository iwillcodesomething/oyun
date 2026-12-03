class_name MeydanTank
extends CharacterBody3D
## A7-G · Oyuncunun tankı (OpenGameArt Panzer III, CC0; amblemsiz, boyalı metal PBR).
## Joystick yönüne döner ve ilerler; taret hedefe kendiliğinden döner; ATEŞ mermi atar.

const HIZ := 9.0
const DONUS := 2.2              # rad/sn
const OLCEK := 2.9              # model 2 m → ~5,8 m
const DOLUM := 0.55             # atış arası (sn)
const MERMI_HIZ := 90.0

var mod: Node
var govde: Node3D
var taret: Node3D
var namlu_ucu: Node3D
var hedef_yon := Vector3.ZERO   # joystick (dünya)
var nisan := Vector3.INF        # taretin bakacağı dünya noktası
var _dolum := 0.0
var _taret_yaw := 0.0
var _geri_tepme := 0.0


func kur(p_mod: Node) -> void:
	mod = p_mod
	var model: Node3D = MeydanVarlik.glb(MeydanVarlik.FRAC + "tank.glb").instantiate()
	model.scale = Vector3.ONE * OLCEK
	add_child(model)
	var boya := MeydanVarlik.mat("green_metal_rust", 0.9, true, Color(0.72, 0.74, 0.62))
	for n in model.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = boya
	# Plane_000: taret (küçük), Plane_004: gövde
	taret = model.get_node_or_null("Plane_000")
	govde = model
	namlu_ucu = Node3D.new()
	add_child(namlu_ucu)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.0, 2.0, 5.6)
	cs.shape = bx
	cs.position = Vector3(0, 1.0, 0)
	add_child(cs)
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.5


func _physics_process(delta: float) -> void:
	if mod == null:
		return
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	var ileri := -global_transform.basis.z
	var hv := Vector3.ZERO
	if hedef_yon.length() > 0.15:
		var istenen := atan2(-hedef_yon.x, -hedef_yon.z)
		rotation.y = rotate_toward(rotation.y, istenen, DONUS * delta)
		var hiza := maxf(0.0, ileri.dot(hedef_yon.normalized()))
		hv = ileri * HIZ * minf(1.0, hedef_yon.length()) * (0.25 + 0.75 * hiza)
	var mevcut := Vector3(velocity.x, 0, velocity.z)
	mevcut = mevcut.move_toward(hv, 14.0 * delta)
	velocity.x = mevcut.x
	velocity.z = mevcut.z
	move_and_slide()
	# Çarpışmalar: eşyayı it, hızlıyken duvar panelini kır
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is RigidBody3D:
			var rb := o as RigidBody3D
			if rb.freeze: rb.freeze = false
			rb.apply_central_impulse(mevcut.normalized() * rb.mass * 3.0 + Vector3.UP * rb.mass * 0.8)
			mod.carpti(rb)
		elif o is StaticBody3D and (o as Node).has_meta("bina") and mevcut.length() > 4.0:
			((o as Node).get_meta("bina") as MeydanBina).vur(c.get_position() + Vector3(0, 0.6, 0), 1.3, 6.0)
	# Taret nişanı
	_dolum = maxf(0.0, _dolum - delta)
	_geri_tepme = maxf(0.0, _geri_tepme - delta * 3.0)
	if taret:
		var hedef_yaw := 0.0
		if nisan != Vector3.INF:
			var yerel := global_transform.affine_inverse() * nisan
			hedef_yaw = atan2(-yerel.x, -yerel.z)
		_taret_yaw = rotate_toward(_taret_yaw, hedef_yaw, 3.5 * delta)
		taret.rotation.y = _taret_yaw
	var tyon := (global_transform.basis * Basis(Vector3.UP, _taret_yaw)) * Vector3(0, 0, -1)
	namlu_ucu.global_position = global_position + Vector3(0, 2.15, 0) + tyon * 4.2
	if govde:
		govde.position = Vector3(0, 0, _geri_tepme * 0.25)


func hazir() -> bool:
	return _dolum <= 0.0


## Mermi: namludan nişan yönüne. Döner: atış yapıldı mı.
func ates() -> bool:
	if _dolum > 0.0:
		return false
	_dolum = DOLUM
	_geri_tepme = 1.0
	var bas := namlu_ucu.global_position
	var yon := (nisan - bas).normalized() if nisan != Vector3.INF else (namlu_ucu.global_position - (global_position + Vector3(0, 2.15, 0))).normalized()
	mod.mermi_at(bas, yon * MERMI_HIZ, self)
	return true
