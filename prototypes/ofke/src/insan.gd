class_name Insan
extends Node3D
## Sokaktaki insan. Normalde fizik gövdesi yok (ucuz); vurulunca / patlamada ragdoll gövdesine geçer.
## Durumlar: GEZ, PANIK, YANIYOR, ISYAN (oyuncuyu izler), SALDIRI (hedefe), POLIS, CEK (telefonla çeker), RAG, OLU.

enum D { GEZ, PANIK, YANIYOR, ISYAN, SALDIRI, POLIS, CEK, RAG, OLU }
const KARAKTERLER := ["male-a", "male-b", "male-c", "male-d", "female-a", "female-b", "female-c", "female-d"]
const OLCEK := 2.4

var ana: Node
var durum := D.GEZ
var rol := "sivil"             # sivil | polis | cevik
var can := 100.0
var hiz := 3.0
var hedef := Vector3.ZERO
var hedef_dugum: Node3D
var model: Node3D
var anim: AnimationPlayer
var _t := 0.0
var _anim_ad := ""
var _yanma_t := 0.0
var _ates: Node3D
var _rag: RigidBody3D
var _rag_t := 0.0
var _vur_cd := 0.0
var _cigl_cd := 0.0
var etiket: Label3D


func kur(p_ana: Node, pos: Vector3, p_rol := "sivil") -> void:
	ana = p_ana
	rol = p_rol
	position = pos
	var ad: String = KARAKTERLER[randi() % KARAKTERLER.size()]
	if rol != "sivil":
		ad = "male-c"
	model = load("res://assets/chars/character-%s.glb" % ad).instantiate()
	model.scale = Vector3.ONE * OLCEK
	add_child(model)
	for ap in model.find_children("*", "AnimationPlayer", true, false):
		anim = ap
		break
	if anim:
		for a in ["walk", "sprint", "idle"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if rol != "sivil":
		_boya(Color(0.15, 0.22, 0.5) if rol == "polis" else Color(0.12, 0.12, 0.14))
		durum = D.POLIS
		hiz = 5.2 if rol == "polis" else 4.4
		can = 120.0 if rol == "polis" else 200.0
		if rol == "cevik":
			var kalkan := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(1.2, 1.6, 0.12)
			kalkan.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.7, 0.8, 0.9, 0.6)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			kalkan.material_override = m
			kalkan.position = Vector3(0, 1.1, 0.6)
			add_child(kalkan)
	else:
		hiz = randf_range(2.2, 3.2)
		hedef = ana.sokak_noktasi(global_position, 25.0)


func _boya(c: Color) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		(mi as MeshInstance3D).material_override = m


func _oynat(a: String, hizli := 1.0) -> void:
	if anim == null or a == _anim_ad or not anim.has_animation(a):
		return
	_anim_ad = a
	anim.play(a, 0.15, hizli)


func canli_mi() -> bool:
	return durum != D.OLU and durum != D.RAG


# --- Kare -------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_t += delta
	# uzaktaki karakterin animasyonu durur (telefonda iskelet maliyeti)
	if anim and fmod(_t, 0.5) < delta:
		var uzak: bool = global_position.distance_to(ana.oyuncu.global_position) > 45.0
		anim.speed_scale = 0.0 if uzak else 1.0
	_vur_cd = maxf(0.0, _vur_cd - delta)
	_cigl_cd = maxf(0.0, _cigl_cd - delta)
	match durum:
		D.RAG:
			_rag_frame(delta)
			return
		D.OLU:
			return
		D.YANIYOR:
			_yanma_t -= delta
			if _cigl_cd <= 0.0:
				_cigl_cd = randf_range(0.8, 1.6)
				ana.ciglik(global_position)
			if fmod(_t, 1.2) < delta:
				hedef = global_position + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
			_yuru(hedef, 6.5, delta, "sprint")
			if _yanma_t <= 0.0:
				can = 0.0
				ragdoll(Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)) * 2.0, true)
			return
		D.PANIK:
			if _cigl_cd <= 0.0 and randf() < 0.3:
				_cigl_cd = randf_range(2.0, 4.0)
				ana.ciglik(global_position)
			if global_position.distance_to(hedef) < 1.5 or _t > 6.0:
				durum = D.GEZ
				hiz = randf_range(2.2, 3.2)
				hedef = ana.sokak_noktasi(global_position, 25.0)
			_yuru(hedef, 6.0, delta, "sprint")
		D.GEZ:
			if global_position.distance_to(hedef) < 1.2:
				hedef = ana.sokak_noktasi(global_position, 25.0)
			_yuru(hedef, hiz, delta, "walk")
		D.CEK:
			_oynat("holding-right")
			look_at(ana.oyuncu.global_position * Vector3(1, 0, 1) + Vector3(0, global_position.y, 0), Vector3.UP, true)
			if _t > 5.0:
				durum = D.GEZ
		D.ISYAN:
			var op: Vector3 = ana.oyuncu.global_position
			var arka := op + (global_position - op).normalized() * 3.5
			if global_position.distance_to(op) > 4.5:
				_yuru(arka, 6.8, delta, "sprint")
			else:
				_oynat("idle")
		D.SALDIRI:
			if hedef_dugum == null or not is_instance_valid(hedef_dugum) or (hedef_dugum is Insan and not (hedef_dugum as Insan).canli_mi()) or (hedef_dugum is Bina and (hedef_dugum as Bina).cokmus):
				durum = D.ISYAN
				return
			var hp := hedef_dugum.global_position
			var menzil := 1.6 if hedef_dugum is Insan else 6.0
			if hedef_dugum is Bina:
				hp = ana.bina_kenari(hedef_dugum, global_position)
				menzil = 2.0
			if global_position.distance_to(hp * Vector3(1, 0, 1)) > menzil:
				_yuru(hp, 6.5, delta, "sprint")
			elif _vur_cd <= 0.0:
				_vur_cd = randf_range(0.6, 1.1)
				_oynat("attack-melee-right")
				_anim_ad = ""
				ana.isyanci_vurdu(self, hedef_dugum)
		D.POLIS:
			var tgt: Node3D = hedef_dugum if hedef_dugum and is_instance_valid(hedef_dugum) else ana.oyuncu
			if tgt is Insan and not (tgt as Insan).canli_mi():
				hedef_dugum = null
				tgt = ana.oyuncu
			var d := global_position.distance_to(tgt.global_position * Vector3(1, 0, 1))
			if d > 1.7:
				_yuru(tgt.global_position, hiz, delta, "sprint")
			elif _vur_cd <= 0.0:
				_vur_cd = 1.0
				_oynat("attack-melee-left")
				_anim_ad = ""
				ana.polis_vurdu(self, tgt)


func _yuru(to: Vector3, h: float, delta: float, a: String) -> void:
	var d := Vector3(to.x - global_position.x, 0, to.z - global_position.z)
	if d.length() < 0.3:
		_oynat("idle")
		return
	var step := d.normalized() * h * delta
	var yeni := global_position + step
	yeni = ana.engel_kay(global_position, yeni)
	global_position = Vector3(yeni.x, 0.0, yeni.z)
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 10.0))
	_oynat(a, 1.0)


# --- Tepkiler --------------------------------------------------------------------------------
## Tehlike gördü: kaç (ya da çek, ya da isyana katıl).
func tehlike(kaynak: Vector3, siddet: float) -> void:
	if not canli_mi() or durum == D.YANIYOR or durum == D.ISYAN or durum == D.SALDIRI or rol != "sivil":
		return
	var r := randf()
	if r < 0.12 and siddet < 0.8:
		durum = D.CEK
		_t = 0.0
		return
	if r < 0.12 + ana.isyan_olasiligi():
		ana.isyana_katil(self)
		return
	durum = D.PANIK
	_t = 0.0
	var kac := (global_position - kaynak)
	kac.y = 0
	kac = kac.normalized() if kac.length() > 0.1 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	hedef = ana.sokak_noktasi(global_position + kac * 18.0, 6.0)
	if _cigl_cd <= 0.0:
		_cigl_cd = randf_range(1.0, 2.5)
		ana.ciglik(global_position)


func tutustur() -> void:
	if not canli_mi() or durum == D.YANIYOR:
		return
	durum = D.YANIYOR
	_yanma_t = randf_range(4.0, 6.5)
	_ates = ana.ates_efekti(self, Vector3(0, 1.4, 0), 0.6)
	ana.ciglik(global_position)
	_boya(Color(0.25, 0.18, 0.12))


## Vurulma / patlama: ragdoll gövdesine geç, uç, yere düş.
func ragdoll(itme: Vector3, olumcul := false) -> void:
	if durum == D.OLU:
		return
	if olumcul:
		can = 0.0
	if _rag:
		_rag.apply_central_impulse(itme * 60.0)
		return
	durum = D.RAG
	_rag_t = 0.0
	_rag = RigidBody3D.new()
	_rag.collision_layer = 4
	_rag.collision_mask = 1 | 2 | 4
	_rag.mass = 70.0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.45; cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	_rag.add_child(cs)
	ana.dunya.add_child(_rag)
	_rag.global_transform = global_transform
	_rag.global_position += Vector3(0, 0.15, 0)
	model.reparent(_rag, true)
	if anim and anim.has_animation("fall"):
		anim.play("fall")
	_rag.apply_central_impulse(itme * 70.0)
	_rag.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * 90.0)
	ana.kan(global_position + Vector3(0, 1.2, 0), itme.length())
	ana.ragdoll_sayaci(_rag)


func _rag_frame(delta: float) -> void:
	_rag_t += delta
	if _rag == null or not is_instance_valid(_rag):
		queue_free()
		return
	global_position = _rag.global_position * Vector3(1, 0, 1)
	if _rag_t > 2.5 and _rag.linear_velocity.length() < 0.6:
		if can <= 0.0:
			durum = D.OLU
			_rag.freeze = true
			ana.kan_golu(_rag.global_position)
			ana.ceset_ekle(self)
		else:
			# ayağa kalk, kaç
			var pos := _rag.global_position
			model.reparent(self, false)
			model.position = Vector3.ZERO
			model.rotation = Vector3.ZERO
			_rag.queue_free()
			_rag = null
			global_position = Vector3(pos.x, 0, pos.z)
			durum = D.PANIK if rol == "sivil" else D.POLIS
			_t = 0.0
			_anim_ad = ""
			hedef = ana.sokak_noktasi(global_position, 20.0)


## Hasar al (yumruk, polis copu, isyancı).
func darbe(miktar: float, itme: Vector3) -> void:
	can -= miktar
	if can <= 0.0 or itme.length() > 2.5:
		ragdoll(itme, can <= 0.0)
	elif rol == "sivil":
		tehlike(global_position - itme, 0.5)
		ana.kan(global_position + Vector3(0, 1.2, 0), 0.4)


func cesedi_sil() -> void:
	if _rag and is_instance_valid(_rag):
		_rag.queue_free()
	queue_free()
