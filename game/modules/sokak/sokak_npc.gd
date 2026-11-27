class_name SokakNpc
extends CharacterBody3D
## Yaya: vatandaş (kaosu telefonla çeker) veya zabıta (oyuncuyu kovalar).
## Basit durum makinesi; navigasyon ağı yok (açık sokak, düz çizgi + kayma).

signal caught_player(npc: SokakNpc)

enum S { WALK, FILM, FLEE, DOWN, CHASE, LEAVE }

const CITIZEN_MODELS := ["character-female-a", "character-female-b", "character-female-c", "character-female-d",
	"character-female-e", "character-female-f", "character-male-b", "character-male-c", "character-male-d", "character-male-e"]
const WALK_SPEED := 1.6
const FLEE_SPEED := 6.0
const ZABITA_SPEED := 5.0
const GRAVITY := 22.0

var role := "vatandas"   # "vatandas" | "zabita"
var chase_target: Node3D   # null: oyuncuyu kovalar; dolu: darbeci botu kovalar
var state := S.WALK
var target := Vector3.ZERO
var timer := 0.0
var player: SokakPlayer
var bounds := Rect2(-30, -30, 60, 60)
var model: Node3D
var anim: AnimationPlayer
var phone: MeshInstance3D
var rec: Label3D
var _cur := ""
var filming_weight := 0.0   # 0..1, izlenmeye katkı (kamera kaldırma animasyonu)
var _stuck := 0.0
var _side := 0.0          # takılınca yan adım süresi
var _side_dir := Vector3.ZERO


static func find_anim(root: Node) -> AnimationPlayer:
	var list := root.find_children("*", "AnimationPlayer", true, false)
	return list[0] if list.size() > 0 else null


static func loop_anims(ap: AnimationPlayer) -> void:
	if ap == null:
		return
	for n in ["idle", "walk", "sprint", "holding-both", "holding-right", "emote-yes", "interact-right", "fall"]:
		if ap.has_animation(n):
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR


func setup(p_role: String, p_player: SokakPlayer, rng: RandomNumberGenerator) -> void:
	role = p_role
	player = p_player
	var name_: String = "character-male-f" if role == "zabita" else CITIZEN_MODELS[rng.randi() % CITIZEN_MODELS.size()]
	model = SokakProp.model("res://assets/kenney3d/chars/%s.glb" % name_).instantiate()
	model.scale = Vector3.ONE * (2.75 if role == "zabita" else 2.4)
	add_child(model)
	anim = find_anim(model)
	loop_anims(anim)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)
	if role == "zabita":
		# Lacivert kasket ve kırmızı bant: uzaktan okunur
		var hat := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32; cm.bottom_radius = 0.36; cm.height = 0.22
		hat.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.16, 0.38)
		hat.material_override = mat
		hat.position = Vector3(0, 1.98, 0)
		add_child(hat)
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.37; bm.bottom_radius = 0.37; bm.height = 0.06
		band.mesh = bm
		var mat2 := StandardMaterial3D.new()
		mat2.albedo_color = Color(0.85, 0.15, 0.12)
		band.material_override = mat2
		band.position = Vector3(0, 1.9, 0)
		add_child(band)
		state = S.CHASE
	else:
		phone = MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.12, 0.22, 0.03)
		phone.mesh = pm
		var mat3 := StandardMaterial3D.new()
		mat3.albedo_color = Color(0.08, 0.08, 0.1)
		phone.material_override = mat3
		phone.position = Vector3(0.0, 1.55, 0.35)
		phone.visible = false
		add_child(phone)
		rec = Label3D.new()
		rec.text = "● REC"
		rec.modulate = Color(1, 0.2, 0.2)
		rec.outline_size = 10
		rec.font_size = 64
		rec.pixel_size = 0.006
		rec.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rec.no_depth_test = true
		rec.position = Vector3(0, 2.35, 0)
		rec.visible = false
		add_child(rec)
		_pick_target(rng)


func _pick_target(rng: RandomNumberGenerator) -> void:
	# Kaldırımlar: yolların iki yanı (|x| veya |z| 5..11 bandı)
	var side := rng.randi() % 4
	var along := rng.randf_range(-26, 26)
	var off := rng.randf_range(5.5, 10.5) * (1 if rng.randi() % 2 == 0 else -1)
	target = Vector3(along, 0, off) if side < 2 else Vector3(off, 0, along)
	timer = rng.randf_range(4.0, 9.0)


## Kaos gördü: telefonu çıkar.
func notice(at: Vector3, big: bool) -> void:
	if role != "vatandas" or state == S.DOWN:
		return
	if big and global_position.distance_to(at) < 7.0:
		state = S.FLEE
		timer = 2.5
		target = global_position + (global_position - at).normalized() * 10.0
		return
	if state != S.FLEE:
		state = S.FILM
		timer = randf_range(5.0, 8.0)


## Fırlatılan eşya veya patlama çarptı.
func bonk(from: Vector3, power: float) -> void:
	var d := global_position - from
	d.y = 0
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	velocity = d * power + Vector3.UP * power * 0.5
	state = S.DOWN
	timer = 2.8 if role == "vatandas" else 3.2


func dismiss() -> void:
	if role == "zabita":
		state = S.LEAVE
		# en yakın yol ucuna yürü (binaların içinden değil)
		var p := global_position
		target = Vector3(0, 0, 40.0 * signf(p.z)) if absf(p.x) < absf(p.z) else Vector3(40.0 * signf(p.x), 0, 0)
		get_tree().create_timer(8.0).timeout.connect(func(): if is_instance_valid(self): queue_free())


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var hv := Vector3(velocity.x, 0, velocity.z)
	var want := Vector3.ZERO
	var face := Vector3.ZERO
	timer -= delta
	var a := "idle"
	match state:
		S.WALK:
			var d := target - global_position
			d.y = 0
			if d.length() < 0.8 or timer <= 0.0:
				var r := RandomNumberGenerator.new()
				r.seed = hash(get_instance_id() + Time.get_ticks_msec())
				_pick_target(r)
			else:
				want = d.normalized() * WALK_SPEED
				a = "walk"
		S.FILM:
			if player:
				face = player.global_position - global_position
			a = "interact-right"
			if timer <= 0.0:
				state = S.WALK
		S.FLEE:
			var d2 := target - global_position
			d2.y = 0
			want = d2.normalized() * FLEE_SPEED
			a = "sprint"
			if timer <= 0.0:
				state = S.FILM
				timer = 5.0
		S.DOWN:
			a = "die"
			hv = hv.move_toward(Vector3.ZERO, 12.0 * delta) if is_on_floor() else hv
			if timer <= 0.0:
				state = S.CHASE if role == "zabita" else S.FILM
				timer = 5.0
		S.CHASE:
			if chase_target != null and not is_instance_valid(chase_target):
				chase_target = null
				dismiss()
			var tgt: Node3D = chase_target if chase_target != null else player
			if tgt:
				var d3 := tgt.global_position - global_position
				d3.y = 0
				want = d3.normalized() * (ZABITA_SPEED * 1.3 if chase_target else ZABITA_SPEED)
				a = "sprint"
				var tgt_ok := chase_target != null or player.stunned <= 0.0
				if d3.length() < 1.25 and tgt_ok and absf(tgt.global_position.y - global_position.y) < 1.2:
					caught_player.emit(self)
		S.LEAVE:
			var d4 := target - global_position
			d4.y = 0
			want = d4.normalized() * 4.0
			a = "walk"
			if d4.length() < 2.0 or global_position.length() > 38.0:
				queue_free()
	# Engel: istenen yönde ilerleyemiyorsa kısa bir süre yana adım at (duvara toslamayı önler)
	if _side > 0.0:
		_side -= delta
		want = _side_dir * maxf(want.length(), 2.5)
	elif want.length() > 1.0 and Vector3(get_real_velocity().x, 0, get_real_velocity().z).length() < want.length() * 0.25:
		_stuck += delta
		if _stuck > 0.35:
			_stuck = 0.0
			_side = 0.7
			_side_dir = want.normalized().rotated(Vector3.UP, PI / 2 * (1 if randf() < 0.5 else -1))
	else:
		_stuck = 0.0
	if state != S.DOWN:
		hv = hv.move_toward(want, 25.0 * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	if want.length() > 0.3:
		face = want
	if face.length() > 0.1 and model:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(face.x, face.z), minf(1.0, delta * 8.0))
	filming_weight = move_toward(filming_weight, 1.0 if state == S.FILM else 0.0, delta * 2.0)
	if phone:
		phone.visible = state == S.FILM
		phone.rotation.y = model.rotation.y
		phone.position = Vector3(sin(model.rotation.y), 0, cos(model.rotation.y)) * 0.42 + Vector3(0, 1.5, 0)
		rec.visible = state == S.FILM and fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.4
	if a != _cur and anim and anim.has_animation(a):
		_cur = a
		anim.play(a, 0.15)
