class_name SokakBot
extends CharacterBody3D
## Bot "oyuncu" (Absürdiye vatandaşı-siyasetçi). Kişiliği: isyancı, siyasetçi veya polis.
## Kararları SokakPolitics verir (aday olma, darbe); burada yalnızca beden ve sokak davranışı.

enum S { ROAM, CHAOS, RALLY, POLICE, COUP, JAIL, DOWN, HUNT, ACT }

const MODELS := ["character-male-b", "character-male-c", "character-male-d", "character-male-e",
	"character-female-a", "character-female-c", "character-female-e"]
const TAUNTS := ["SEN KİMSİN YA?", "BU SOKAK BENİM!", "OYLARIN BENDE!", "BAŞKANLIK SANA FAZLA", "KAOS DA BENİM!", "ÇEKİL YOLUMDAN"]
const SLOGANS := ["OY VER!", "KARPUZ BEDAVA!", "DANS ÖZGÜRDÜR!", "BEN DE BAŞKAN OLURUM", "ZIPLAMAK HAKTIR!", "YAŞASIN KAOS!"]
const SPEED := 6.0
const GRAVITY := 22.0

var id := 1
var kind := "isyanci"
var mod: SokakModule
var state := S.ROAM
var target := Vector3.ZERO
var target_prop: SokakProp
var timer := 0.0
var model: Node3D
var anim: AnimationPlayer
var name_label: Label3D
var talk: Label3D
var crown: MeshInstance3D
var _cur := ""
var _stuck := 0.0
var _side := 0.0
var _side_dir := Vector3.ZERO
## A6.2 · D9: kaos yönetmeninin verdiği eylem ("devir", "fisek", "itis", "kovala") ve hedefi.
var act := ""
var act_hedef: Node3D
var act_poz := Vector3.ZERO
var kaos_t := -99.0         # son kaos anı (polis botu bunu kovalar)
const BAGIRMA := {"devir": ["DEVİRİN ŞUNU!", "ARABA DA KAOSA KATILSIN!"], "fisek": ["ŞENLİK VAR!", "GÖKYÜZÜ BİZİM!"],
	"itis": ["SEN KİMSİN?!", "MİTİNGİNİ BASTIK!", "BURASI BİZİM MEYDAN!"], "kovala": ["DUR! POLİS!", "KAÇMA!"]}
## B1: kukla = bu beden ağdan sürülür (insan oyuncu ya da istemcide host'un botu). Yapay zekâ çalışmaz.
var kukla := false
var kukla_poz := Vector3.ZERO
var kukla_yon := 0.0
var kukla_anim := "idle"
var _kukla_ilk := true


func setup(p_id: int, p_name: String, p_kind: String, p_mod: SokakModule) -> void:
	id = p_id
	kind = p_kind
	mod = p_mod
	model = SokakProp.model("res://assets/kenney3d/chars/%s.glb" % MODELS[(p_id - 1) % MODELS.size()]).instantiate()
	model.scale = Vector3.ONE * 2.55
	add_child(model)
	anim = SokakNpc.find_anim(model)
	SokakNpc.loop_anims(anim)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)
	collision_layer = 2
	collision_mask = 3
	name_label = _label(p_name.to_upper(), Vector3(0, 2.55, 0), 44, _kind_color())
	talk = _label("", Vector3(0, 3.1, 0), 52, Color(1, 1, 1))
	crown = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.34; cm.bottom_radius = 0.26; cm.height = 0.3
	crown.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.8, 0.15)
	mat.metallic = 0.6
	crown.material_override = mat
	crown.position = Vector3(0, 2.15, 0)
	add_child(crown)
	if kind == "polis":
		var hat := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.32; hm.bottom_radius = 0.36; hm.height = 0.2
		hat.mesh = hm
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Color(0.12, 0.16, 0.38)
		hat.material_override = m2
		hat.position = Vector3(0, 1.95, 0)
		add_child(hat)


func _kind_color() -> Color:
	match kind:
		"polis": return Color(0.55, 0.7, 1.0)
		"siyasetci": return Color(1.0, 0.85, 0.35)
	return Color(1.0, 0.55, 0.85)


func _label(text: String, pos: Vector3, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = SokakModule.FONT
	l.font_size = size
	l.outline_size = 12
	l.modulate = color
	l.pixel_size = 0.006
	l.visibility_range_end = 28.0   # A6 · Q2
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	add_child(l)
	return l


func say(text: String, t := 2.0) -> void:
	talk.text = text
	timer = maxf(timer, 0.0)
	get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(self) and talk.text == text: talk.text = "")


func bonk(from: Vector3, power: float) -> void:
	var d := global_position - from
	d.y = 0
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	velocity = d * power + Vector3.UP * power * 0.5
	if state != S.JAIL:
		state = S.DOWN
		timer = 2.5


func go_jail(cell: Vector3) -> void:
	state = S.JAIL
	global_position = cell + Vector3(randf_range(-1.2, 1.2), 0.3, randf_range(-1.2, 1.2))
	velocity = Vector3.ZERO
	say("AVUKATIMI İSTİYORUM", 3.0)


func _choose() -> void:
	var pol := mod.politics
	if pol.coup_actor == id:
		state = S.COUP
		say("SARAY BİZİM!", 2.5)
		return
	# A6.1 · S14: rakip bot sokakta oyuncunun peşine düşer (sabotaj)
	if pol.rakip == id and not pol.is_president(id) and pol.president != 0 and mod.player != null \
			and pol.actor(0)["jail"] <= 0.0 and not mod.in_house and randf() < 0.7:
		state = S.HUNT
		timer = 14.0
		return
	match kind:
		"polis":
			state = S.POLICE
			timer = 6.0
		"siyasetci":
			if randf() < 0.65:
				state = S.RALLY
				target = mod.statue_pos + Vector3(randf_range(-4, 4), 0, randf_range(4, 9))
				timer = randf_range(8.0, 14.0)
			else:
				_pick_chaos()
		_:
			if randf() < 0.75:
				_pick_chaos()
			else:
				state = S.ROAM
				target = Vector3(randf_range(-56, 56), 0, randf_range(-56, 56))
				timer = randf_range(4.0, 7.0)


func _pick_chaos() -> void:
	var best: SokakProp = null
	var bd := 1e9
	for p in mod.props:
		var pr := p as SokakProp
		if pr == null or not is_instance_valid(pr) or pr.is_car or pr.freeze:
			continue
		var d := pr.global_position.distance_to(global_position) + randf() * 12.0
		if d < bd:
			bd = d; best = pr
	if best:
		state = S.CHAOS
		target_prop = best
		timer = 9.0
	else:
		state = S.ROAM
		timer = 4.0


func _physics_process(delta: float) -> void:
	if mod == null or mod.politics == null:
		return
	if kukla:
		_kukla_kare(delta)
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var a := mod.politics.actor(id)
	crown.visible = mod.politics.is_president(id)
	name_label.modulate = _kind_color() if a["kayyum"] <= 0.0 else Color(0.6, 0.6, 0.6)
	if a["jail"] > 0.0 and state != S.JAIL:
		go_jail(mod.cell_pos)
	timer -= delta
	var want := Vector3.ZERO
	var face := Vector3.ZERO
	var an := "idle"
	match state:
		S.JAIL:
			an = "sit"
			if a["jail"] <= 0.0:
				state = S.ROAM
				global_position = mod.cell_pos + Vector3(0, 0.3, -4.0)
				say("ÖZGÜRÜM!", 2.0)
		S.DOWN:
			an = "die"
			if timer <= 0.0:
				_choose()
		S.ROAM:
			want = _toward(target) * SPEED * 0.5
			an = "walk"
			if timer <= 0.0 or global_position.distance_to(target) < 1.5:
				_choose()
		S.CHAOS:
			if target_prop == null or not is_instance_valid(target_prop):
				_choose()
			else:
				var d := target_prop.global_position - global_position
				d.y = 0
				if d.length() < 1.4:
					# Tekme: eşyayı uçur, olay olarak bildir
					target_prop.apply_central_impulse((d.normalized() * 9.0 + Vector3.UP * 4.0) * minf(target_prop.mass, 12.0))
					target_prop.touch(id)
					mod.bot_chaos(id, target_prop.global_position)
					if anim and anim.has_animation("attack-kick-right"):
						_cur = "attack-kick-right"
						anim.play("attack-kick-right", 0.1)
					if randf() < 0.3:
						say(SLOGANS[randi() % SLOGANS.size()], 1.6)
					_choose()
				else:
					want = d.normalized() * SPEED
					an = "sprint"
				if timer <= 0.0:
					_choose()
		S.RALLY:
			var d2 := target - global_position
			d2.y = 0
			if d2.length() > 1.2:
				want = d2.normalized() * SPEED * 0.7
				an = "walk"
			else:
				an = "emote-yes"
				face = Vector3(0, 0, 1)
				mod.politics.gain(id, delta * 0.22)
				if fmod(timer, 3.0) < delta:
					say(SLOGANS[randi() % SLOGANS.size()], 2.2)
			if timer <= 0.0:
				_choose()
		S.POLICE:
			# Yasa çiğneyen veya aranan oyuncuyu kovala
			var p := mod.player
			if p and (mod.stars > 0 or mod.law_breaking()) and mod.politics.actor(0)["jail"] <= 0.0:
				var d3 := p.global_position - global_position
				d3.y = 0
				want = d3.normalized() * SPEED * 0.85
				an = "sprint"
				if d3.length() < 1.3 and p.stunned <= 0.0:
					say("DUR! POLİS!", 1.5)
					mod.politics.gain(id, 4.0)
					mod.on_caught_by(self)
			else:
				want = _toward(mod.karakol_pos + Vector3(-6, 0, -8)) * SPEED * 0.4
				an = "walk"
			if timer <= 0.0:
				_choose()
		S.ACT:
			var hp := act_poz if act_hedef == null or not is_instance_valid(act_hedef) else act_hedef.global_position
			if act != "fisek" and (act_hedef == null or not is_instance_valid(act_hedef)):
				_choose()
			else:
				var d6 := hp - global_position
				d6.y = 0
				var yakin := 2.2 if act != "fisek" else 1.5
				if d6.length() < yakin:
					var ls: Array = BAGIRMA.get(act, [])
					if not ls.is_empty(): say(ls[randi() % ls.size()], 1.8)
					if anim and anim.has_animation("attack-kick-right"):
						_cur = "attack-kick-right"
						anim.play("attack-kick-right", 0.1)
					mod.bot_eylem(self, act, act_hedef, hp)
					if act != "kovala": kaos_t = mod._t
					act = ""
					_choose()
				else:
					want = d6.normalized() * SPEED * 1.1
					an = "sprint"
			if timer <= 0.0:
				act = ""
				_choose()
		S.HUNT:
			var pl := mod.player
			if pl == null or mod.in_house or pl.vehicle != null or mod.riding():
				_choose()
			else:
				var d5 := pl.global_position - global_position
				d5.y = 0
				if d5.length() > 60.0:
					# Uzaktaysa görüş dışından yakına gel (büyük şehir)
					global_position = SokakCity.sidewalk_near(mod.rng, pl.global_position, 22.0, 35.0) + Vector3(0, 0.3, 0)
				elif d5.length() < 1.5 and pl.stunned <= 0.0:
					pl.knock(global_position, 7.5, 0.7)
					say(TAUNTS[randi() % TAUNTS.size()], 2.0)
					mod.rakip_vurdu(id)
					if anim and anim.has_animation("attack-kick-right"):
						_cur = "attack-kick-right"
						anim.play("attack-kick-right", 0.1)
					state = S.ROAM
					target = global_position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
					timer = 7.0
				else:
					want = d5.normalized() * SPEED * 1.05
					an = "sprint"
			if timer <= 0.0:
				_choose()
		S.COUP:
			var d4 := mod.palace_pos - global_position
			d4.y = 0
			if d4.length() > 2.0:
				want = d4.normalized() * SPEED
				an = "sprint"
			else:
				an = "emote-yes"
			if mod.politics.coup_actor != id:
				_choose()
	# Takılınca yan adım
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
	if state == S.JAIL:
		want = Vector3.ZERO
	var hv := Vector3(velocity.x, 0, velocity.z)
	if state != S.DOWN:
		hv = hv.move_toward(want, 25.0 * delta)
	else:
		hv = hv.move_toward(Vector3.ZERO, 10.0 * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	if want.length() > 0.3:
		face = want
	if face.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(face.x, face.z), minf(1.0, delta * 8.0))
	if _cur != "attack-kick-right" or not anim.is_playing():
		if an != _cur and anim and anim.has_animation(an):
			_cur = an
			anim.play(an, 0.15)


func _toward(p: Vector3) -> Vector3:
	var d := p - global_position
	d.y = 0
	return d.normalized() if d.length() > 0.01 else Vector3.ZERO


func kukla_yap(acik: bool) -> void:
	kukla = acik
	_kukla_ilk = true
	velocity = Vector3.ZERO
	if not acik:
		state = S.ROAM
		timer = 0.5
		target = global_position


func kukla_hedef(p: Vector3, yaw: float, an: String) -> void:
	kukla_poz = p
	kukla_yon = yaw
	kukla_anim = an
	if _kukla_ilk:
		_kukla_ilk = false
		global_position = p


func _kukla_kare(delta: float) -> void:
	var a := mod.politics.actor(id)
	crown.visible = mod.politics.is_president(id)
	var ad := String(a["name"]).to_upper()
	if name_label.text != ad:
		name_label.text = ad
	name_label.modulate = Color(0.55, 1.0, 0.6) if not a["bot"] else (_kind_color() if a["kayyum"] <= 0.0 else Color(0.6, 0.6, 0.6))
	# Büyük sıçrama (ışınlanma, hapis) → anında; yoksa yumuşak izle
	if global_position.distance_to(kukla_poz) > 12.0:
		global_position = kukla_poz
	else:
		global_position = global_position.lerp(kukla_poz, minf(1.0, delta * 12.0))
	model.rotation.y = lerp_angle(model.rotation.y, kukla_yon, minf(1.0, delta * 12.0))
	if anim and kukla_anim != _cur and anim.has_animation(kukla_anim):
		_cur = kukla_anim
		anim.play(kukla_anim, 0.15)


## A6.2 · D9: kaos yönetmeni bu bota bir eylem verir.
func eylem_ver(ad: String, hedef: Node3D, poz := Vector3.ZERO) -> void:
	act = ad
	act_hedef = hedef
	act_poz = poz
	state = S.ACT
	timer = 9.0


func musait() -> bool:
	return not kukla and state in [S.ROAM, S.CHAOS, S.RALLY, S.POLICE] and mod.politics.actor(id)["jail"] <= 0.0
