extends Node3D
## ÖFKE prototipi (atılabilir): tek mahallede yıkım, ateş, isyan kalabalığı, tırmanma, kıyamet.
## Ayarlar en üstte (prototype-fast: tek satırla yeniden ayar).

# --- Ayarlar ------------------------------------------------------------------------------------
const TUR_SN := 180.0
const SOKAKLAR := [-45.0, -15.0, 15.0, 45.0]
const YARI := 60.0
const INSAN_SAYISI := 55
const ARAC_SAYISI := 16
const TUP_SAYISI := 12
const ENKAZ_LIMIT := 170        # aktif enkaz gövdesi
const CESET_LIMIT := 24
const ATES_LIMIT := 18
const OYUNCU_HIZ := 8.0
const ESIK_ARANMA := [1.0, 4.0, 9.0, 15.0]   # polis, çevik kuvvet, tank, helikopter
const SARSINTI_MAX := 0.3

const SES := {
	"patlama": ["res://assets/sfx/explosionCrunch_000.ogg", "res://assets/sfx/explosionCrunch_002.ogg", "res://assets/sfx/lowFrequency_explosion_000.ogg"],
	"cam": ["res://assets/sfx/glass1.ogg", "res://assets/sfx/glass2.ogg", "res://assets/sfx/impactGlass_heavy_001.ogg"],
	"vur": ["res://assets/sfx/impactPunch_medium_000.ogg", "res://assets/sfx/impactSoft_heavy_002.ogg"],
	"metal": ["res://assets/sfx/impactMetal_002.ogg", "res://assets/sfx/metal1.ogg"],
	"firlat": ["res://assets/sfx/woosh.ogg"],
	"alarm": ["res://assets/sfx/alert.ogg"],
	"ciglik": [], "ates": [],    # yerel üretilen sesler varsa eklenir (assets/sfx/ciglik_*.ogg, ates_*.ogg)
}

# --- Durum ---------------------------------------------------------------------------------------
var dunya: Node3D
var oyuncu: CharacterBody3D
var oyuncu_model: Node3D
var oyuncu_anim: AnimationPlayer
var kamera: Camera3D
var hud: Control
var env: Environment
var binalar: Array = []
var insanlar: Array = []
var araclar: Array = []        # {rb, can, yanma, ates}
var tupler: Array = []
var enkaz: Array = []
var atesler: Array = []        # {node, pos, kalan, kaynak}
var cesetler: Array = []
var izler: Array = []
var isyancilar: Array = []
var polisler: Array = []
var tanklar: Array = []        # {node, can, ates_t}
var heliler: Array = []
var mermiler: Array = []       # {rb, tur, t}
var hasar := 0
var ofke := 0.0                # 0..1 → KIYAMET
var aranma := 0.0
var seviye := 0
var can := 100.0
var _can_t := 0.0
var gozalti := 0.0
var kalan := TUR_SN
var bitti := false
var joy := Vector2.ZERO
var tutulan: RigidBody3D
var _trauma := 0.0
var _t := 0.0
var _cd := {"vur": 0.0, "molotof": 0.0, "bomba": 0.0}
var _ses_havuz: Array = []
var _ses_cache := {}
var _yayilma_t := 0.0
var _mat_cache := {}
var istatistik := {"yikilan_bina": 0, "patlayan_arac": 0, "olen": 0, "isyanci": 0, "kiyamet": 0}
var son_olay := ""
var _son_olay_t := 0.0
var bot: Callable


func _ready() -> void:
	randomize()
	dunya = Node3D.new()
	add_child(dunya)
	_ortam()
	_harita()
	_oyuncu_kur()
	kamera = Camera3D.new()
	kamera.fov = 60.0
	kamera.far = 300.0
	dunya.add_child(kamera)
	kamera.current = true
	for i in INSAN_SAYISI:
		_insan_ekle(sokak_noktasi(Vector3.ZERO, 55.0))
	for i in 8:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		_ses_havuz.append(ap)
	for f in DirAccess.get_files_at("res://assets/sfx"):
		var ff := f.replace(".import", "")
		if ff.begins_with("ciglik_") and not SES["ciglik"].has("res://assets/sfx/" + ff):
			SES["ciglik"].append("res://assets/sfx/" + ff)
		if ff.begins_with("ates_") and not SES["ates"].has("res://assets/sfx/" + ff):
			SES["ates"].append("res://assets/sfx/" + ff)
		if ff.begins_with("patlama_") and not SES["patlama"].has("res://assets/sfx/" + ff):
			SES["patlama"].append("res://assets/sfx/" + ff)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = load("res://src/hud.gd").new()
	hud.ana = self
	layer.add_child(hud)


func _ortam() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.5, 0.75)
	sm.sky_horizon_color = Color(0.75, 0.75, 0.75)
	sm.ground_horizon_color = Color(0.6, 0.6, 0.6)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 160.0
	env.fog_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new()
	we.environment = env
	dunya.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	sun.name = "Gunes"
	dunya.add_child(sun)


## Cehennem: hasar arttıkça gök kızıl, sis turuncu, güneş kırmızı.
func _cehennem() -> void:
	var k := clampf(float(hasar) / 2500000.0, 0.0, 1.0)
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color(0.35, 0.5, 0.75).lerp(Color(0.25, 0.04, 0.02), k)
	sm.sky_horizon_color = Color(0.75, 0.75, 0.75).lerp(Color(0.7, 0.2, 0.05), k)
	env.fog_light_color = Color(0.7, 0.7, 0.72).lerp(Color(0.55, 0.18, 0.06), k)
	env.fog_depth_begin = lerpf(60.0, 40.0, k)
	env.ambient_light_color = Color(0.6, 0.6, 0.65).lerp(Color(0.85, 0.45, 0.3), k)
	var sun := dunya.get_node("Gunes") as DirectionalLight3D
	sun.light_color = Color(1, 0.97, 0.9).lerp(Color(1, 0.45, 0.2), k)


# --- Harita --------------------------------------------------------------------------------------
func _kutu(size: Vector3, pos: Vector3, c: Color, katman := 1) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = katman
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	sb.add_child(mi)
	sb.position = pos
	dunya.add_child(sb)
	return sb


func mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var key := "%s_%.1f" % [c.to_html(), emit]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mat_cache[key] = m
	return m


func _harita() -> void:
	_kutu(Vector3(200, 1, 200), Vector3(0, -0.5, 0), Color(0.42, 0.42, 0.44))
	for s in SOKAKLAR:
		var a := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(9, 0.02, 2 * YARI)
		a.mesh = am; a.material_override = mat(Color(0.2, 0.2, 0.22)); a.position = Vector3(s, 0.01, 0); dunya.add_child(a)
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(2 * YARI, 0.02, 9)
		b.mesh = bm; b.material_override = mat(Color(0.2, 0.2, 0.22)); b.position = Vector3(0, 0.012, s); dunya.add_child(b)
	for sgn in [-1.0, 1.0]:   # görünmez sınır
		var w1 := _kutu(Vector3(2, 20, 2 * YARI + 4), Vector3(sgn * (YARI + 1), 10, 0), Color(0, 0, 0, 0)); w1.get_child(1).visible = false
		var w2 := _kutu(Vector3(2 * YARI + 4, 20, 2), Vector3(0, 10, sgn * (YARI + 1)), Color(0, 0, 0, 0)); w2.get_child(1).visible = false
	var renkler := [Color(0.85, 0.75, 0.6), Color(0.75, 0.8, 0.85), Color(0.9, 0.85, 0.7), Color(0.8, 0.6, 0.55), Color(0.7, 0.78, 0.7)]
	for bx in [-30.0, 0.0, 30.0]:
		for bz in [-30.0, 0.0, 30.0]:
			if bx == 0.0 and bz == 0.0:
				# meydan: BANKA (hedef) + heykel
				var banka := Bina.new()
				dunya.add_child(banka)
				banka.kur(self, Vector3(0, 0, -6), 6, 3, 4, Color(0.92, 0.9, 0.82))
				banka.set_meta("ad", "BANKA")
				binalar.append(banka)
				_etiket("BANKA", Vector3(0, 12.5, -6), Color(1, 0.85, 0.3))
				var heykel := Bina.new()
				dunya.add_child(heykel)
				heykel.kur(self, Vector3(0, 0, 7), 1, 1, 3, Color(0.75, 0.72, 0.66))
				binalar.append(heykel)
				continue
			for k in 2:
				var off := Vector3(-5.5 if k == 0 else 5.5, 0, randf_range(-4, 4))
				var b := Bina.new()
				dunya.add_child(b)
				b.kur(self, Vector3(bx, 0, bz) + off, 3 + randi() % 2, 3 + randi() % 3, 3 + randi() % 4, renkler[randi() % renkler.size()])
				binalar.append(b)
	# park etmiş arabalar
	var modeller := ["sedan", "suv", "van", "taxi", "delivery"]
	for i in ARAC_SAYISI:
		var s: float = SOKAKLAR[randi() % SOKAKLAR.size()]
		var along := randf_range(-55, 55)
		var dikey := randi() % 2 == 0
		var p := Vector3(s + 3.2, 0.6, along) if dikey else Vector3(along, 0.6, s + 3.2)
		arac_ekle(modeller[randi() % modeller.size()], p, 0.0 if dikey else PI / 2)
	# gaz tüpleri (dükkân önleri)
	for i in TUP_SAYISI:
		var b2: Bina = binalar[randi() % binalar.size()]
		var p2 := bina_kenari(b2, b2.global_position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))) + Vector3(0, 0.6, 0)
		_tup_ekle(p2)
	for i in 3:
		var kp := sokak_noktasi(Vector3.ZERO, 40.0) + Vector3(0, 1.0, 0)
		for j in 4:
			var kr := _govde(Vector3(0.6, 0.6, 0.6), kp + Vector3(j * 0.4, j * 0.5, 0), Color(0.3, 0.6, 0.25), 8.0)
			kr.set_meta("karpuz", true)


func _etiket(t: String, pos: Vector3, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/Anton-Regular.ttf")
	l.font_size = 110
	l.outline_size = 24
	l.modulate = c
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	dunya.add_child(l)
	return l


func _govde(size: Vector3, pos: Vector3, c: Color, kutle: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	rb.mass = kutle
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	rb.add_child(mi)
	dunya.add_child(rb)
	rb.global_position = pos
	return rb


func arac_ekle(model: String, pos: Vector3, yaw: float) -> Dictionary:
	var rb := RigidBody3D.new()
	rb.collision_layer = 16
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	rb.mass = 900.0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(2.1, 1.5, 4.3)
	cs.shape = bs
	cs.position = Vector3(0, 0.8, 0)
	rb.add_child(cs)
	var m: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	m.scale = Vector3.ONE * 1.5
	rb.add_child(m)
	dunya.add_child(rb)
	rb.global_position = pos
	rb.rotation.y = yaw
	rb.contact_monitor = true
	rb.max_contacts_reported = 2
	var a := {"rb": rb, "can": 100.0, "yanma": 0.0, "ates": null}
	rb.body_entered.connect(func(_b): _carpisma(rb, a))
	araclar.append(a)
	return a


func _tup_ekle(pos: Vector3) -> void:
	var rb := RigidBody3D.new()
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	rb.mass = 25.0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new(); cy.radius = 0.35; cy.height = 1.2
	cs.shape = cy
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.35; cm.bottom_radius = 0.35; cm.height = 1.2
	mi.mesh = cm
	mi.material_override = mat(Color(0.85, 0.12, 0.1))
	rb.add_child(mi)
	dunya.add_child(rb)
	rb.global_position = pos
	rb.set_meta("tup", true)
	rb.contact_monitor = true
	rb.max_contacts_reported = 2
	rb.body_entered.connect(func(_b):
		if rb.linear_velocity.length() > 7.0: tup_patlat(rb))
	tupler.append(rb)


func _insan_ekle(pos: Vector3, rol := "sivil") -> Insan:
	var n := Insan.new()
	dunya.add_child(n)
	n.kur(self, pos, rol)
	insanlar.append(n)
	if rol != "sivil":
		polisler.append(n)
	return n


# --- Yardımcılar (insan.gd kullanır) -------------------------------------------------------------
func sokak_noktasi(etraf: Vector3, r: float) -> Vector3:
	for k in 10:
		var s: float = SOKAKLAR[randi() % SOKAKLAR.size()]
		var along := clampf(etraf.z + randf_range(-r, r), -YARI + 2, YARI - 2) if randi() % 2 == 0 else clampf(etraf.x + randf_range(-r, r), -YARI + 2, YARI - 2)
		var p := Vector3(s + randf_range(-3.5, 3.5), 0, along) if randi() % 2 == 0 else Vector3(along, 0, s + randf_range(-3.5, 3.5))
		if p.distance_to(etraf) <= r * 1.5 + 10.0:
			return p
	return Vector3(SOKAKLAR[1], 0, 0)


## Yürüyen insan bina tabanına girmesin: girecekse eksenlerden birinde kay.
func engel_kay(eski: Vector3, yeni: Vector3) -> Vector3:
	if not _bina_icinde(yeni):
		return yeni.clamp(Vector3(-YARI + 1, 0, -YARI + 1), Vector3(YARI - 1, 0, YARI - 1))
	var a := Vector3(yeni.x, 0, eski.z)
	if not _bina_icinde(a):
		return a
	var b := Vector3(eski.x, 0, yeni.z)
	if not _bina_icinde(b):
		return b
	return eski


func _bina_icinde(p: Vector3) -> bool:
	for b in binalar:
		var bb := b as Bina
		if bb.cokmus:
			continue
		var l := bb.to_local(p)
		if absf(l.x) < bb.nx * Bina.P * 0.5 + 0.4 and absf(l.z) < bb.nz * Bina.P * 0.5 + 0.4 and bb.parca_sayisi() > bb.nx * bb.nz:
			return true
	return false


func bina_kenari(b: Node3D, from: Vector3) -> Vector3:
	var bb := b as Bina
	var l := bb.to_local(from)
	var hx := bb.nx * Bina.P * 0.5 + 0.6
	var hz := bb.nz * Bina.P * 0.5 + 0.6
	return bb.to_global(Vector3(clampf(l.x, -hx, hx), 0, clampf(l.z, -hz, hz)))


# --- Kare ---------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_t += delta
	if bitti:
		return
	kalan -= delta
	if kalan <= 0.0:
		bitti = true
		hud.tur_sonu()
		return
	for k in _cd: _cd[k] = maxf(0.0, _cd[k] - delta)
	_son_olay_t -= delta
	insanlar = insanlar.filter(func(n): return is_instance_valid(n))
	isyancilar = isyancilar.filter(func(n): return is_instance_valid(n) and (n as Insan).canli_mi())
	polisler = polisler.filter(func(n): return is_instance_valid(n) and (n as Insan).canli_mi())
	if bot.is_valid():
		var b: Dictionary = bot.call(self)
		joy = b.get("joy", Vector2.ZERO)
		for e in b.get("eylem", []):
			eylem(e)
	_oyuncu_frame(delta)
	_yangin_frame(delta)
	_arac_frame(delta)
	_aranma_frame(delta)
	_tank_heli_frame(delta)
	_mermi_frame(delta)
	# nüfus: ölen/kaçanlar yerine kenardan yeni insanlar
	var sivil := insanlar.filter(func(n): return (n as Insan).rol == "sivil" and (n as Insan).canli_mi()).size()
	if sivil < INSAN_SAYISI and fmod(_t, 0.7) < delta:
		_insan_ekle(sokak_noktasi(oyuncu.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 40.0, 10.0))
	if fmod(_t, 1.0) < delta:
		_cehennem()


func _process(delta: float) -> void:
	if oyuncu == null:
		return
	_trauma = maxf(0.0, _trauma - delta * 1.8)
	var hedef := oyuncu.global_position + Vector3(0, 14.0, 11.0)
	kamera.global_position = kamera.global_position.lerp(hedef, minf(1.0, delta * 5.0))
	kamera.look_at(oyuncu.global_position + Vector3(0, 1.5, -3.0), Vector3.UP)
	var s := _trauma * _trauma
	kamera.h_offset = sin(_t * 41.0) * 0.5 * s
	kamera.v_offset = cos(_t * 47.0) * 0.4 * s


func sars(miktar: float) -> void:
	_trauma = minf(SARSINTI_MAX, _trauma + miktar)


func olay(t: String) -> void:
	son_olay = t
	_son_olay_t = 2.0


# --- Oyuncu -------------------------------------------------------------------------------------
func _oyuncu_kur() -> void:
	oyuncu = CharacterBody3D.new()
	oyuncu.collision_layer = 8
	oyuncu.collision_mask = 1 | 16
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.45; cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	oyuncu.add_child(cs)
	oyuncu_model = load("res://assets/chars/character-male-d.glb").instantiate()
	oyuncu_model.scale = Vector3.ONE * Insan.OLCEK
	oyuncu.add_child(oyuncu_model)
	for ap in oyuncu_model.find_children("*", "AnimationPlayer", true, false):
		oyuncu_anim = ap
	for a in ["walk", "sprint", "idle"]:
		if oyuncu_anim and oyuncu_anim.has_animation(a):
			oyuncu_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	# kırmızı bandana: kim olduğun belli olsun
	var band := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.9, 0.18, 0.9)
	band.mesh = bm
	band.material_override = mat(Color(0.9, 0.08, 0.1))
	band.position = Vector3(0, 2.25, 0)
	oyuncu.add_child(band)
	dunya.add_child(oyuncu)
	oyuncu.global_position = Vector3(SOKAKLAR[1], 0.2, 10)


func _oyuncu_anim(a: String) -> void:
	if oyuncu_anim and oyuncu_anim.has_animation(a) and oyuncu_anim.current_animation != a:
		oyuncu_anim.play(a, 0.12)


func _oyuncu_frame(delta: float) -> void:
	if gozalti > 0.0:
		gozalti -= delta
		if gozalti <= 0.0:
			can = 100.0
			aranma *= 0.4
			oyuncu.global_position = sokak_noktasi(Vector3.ZERO, 50.0) + Vector3(0, 0.3, 0)
			oyuncu.visible = true
		return
	var mv := Vector3(joy.x, 0, joy.y)
	if mv.length() > 1.0: mv = mv.normalized()
	var v := mv * OYUNCU_HIZ
	oyuncu.velocity.x = v.x
	oyuncu.velocity.z = v.z
	oyuncu.velocity.y = 0.0 if oyuncu.is_on_floor() else oyuncu.velocity.y - 25.0 * delta
	oyuncu.move_and_slide()
	if absf(oyuncu.global_position.x) > YARI or absf(oyuncu.global_position.z) > YARI or oyuncu.global_position.y < -2.0 or oyuncu.global_position.y > 30.0:
		oyuncu.global_position = sokak_noktasi(Vector3.ZERO, 30.0) + Vector3(0, 0.3, 0)
		oyuncu.velocity = Vector3.ZERO
	if mv.length() > 0.1:
		oyuncu_model.rotation.y = lerp_angle(oyuncu_model.rotation.y, atan2(mv.x, mv.z), minf(1.0, delta * 12.0))
		if oyuncu_anim and not oyuncu_anim.current_animation.begins_with("attack"):
			_oyuncu_anim("sprint")
	elif oyuncu_anim and (oyuncu_anim.current_animation in ["sprint", "walk"] or not oyuncu_anim.is_playing()):
		_oyuncu_anim("idle")
	# tutulan eşya başın üstünde
	if tutulan and is_instance_valid(tutulan):
		tutulan.global_position = oyuncu.global_position + Vector3(0, 3.4, 0)
	# can yenilenir
	_can_t -= delta
	if _can_t <= 0.0:
		can = minf(100.0, can + delta * 6.0)


func ileri() -> Vector3:
	return Vector3(sin(oyuncu_model.rotation.y), 0, cos(oyuncu_model.rotation.y))


func oyuncu_hasar(miktar: float, itme: Vector3) -> void:
	if gozalti > 0.0 or bitti:
		return
	can -= miktar
	_can_t = 3.0
	oyuncu.velocity += itme
	kan(oyuncu.global_position + Vector3(0, 1.4, 0), 0.4)
	if can <= 0.0:
		gozalti = 3.5
		oyuncu.visible = false
		olay("GÖZALTI! 3 SN SONRA YİNE SOKAKTASIN")
		if tutulan: _birak()


# --- Eylemler -----------------------------------------------------------------------------------
func eylem(id: String) -> void:
	if gozalti > 0.0 or bitti:
		return
	match id:
		"vur": _vur()
		"firlat": _firlat()
		"molotof": _atis("molotof")
		"bomba": _atis("bomba")
		"saldir": saldir()
		"kiyamet": kiyamet()


func _vur() -> void:
	if _cd["vur"] > 0.0:
		return
	_cd["vur"] = 0.35
	if oyuncu_anim:
		oyuncu_anim.play("attack-melee-right" if randf() < 0.5 else "attack-kick-right", 0.05, 1.6)
	var op := oyuncu.global_position
	var f := ileri()
	var vurdu := false
	for n in insanlar:
		if not is_instance_valid(n): continue
		var nn := n as Insan
		if not nn.canli_mi(): continue
		var d := nn.global_position - op
		if d.length() < 2.6 and d.normalized().dot(f) > 0.2:
			nn.darbe(55.0, (d.normalized() + Vector3.UP * 0.4) * 6.0)
			vurdu = true
			_ses("vur")
	for a in araclar:
		var rb: RigidBody3D = a["rb"]
		if is_instance_valid(rb) and rb.global_position.distance_to(op) < 3.6:
			rb.apply_central_impulse((rb.global_position - op).normalized() * 6000.0 + Vector3.UP * 3000.0)
			a["can"] -= 15.0
			_ses("metal")
			vurdu = true
			hasar_ekle(800, rb.global_position)
	for rb2 in tupler:
		if is_instance_valid(rb2) and (rb2 as Node3D).global_position.distance_to(op) < 2.5:
			tup_patlat(rb2)
	for b in binalar:
		var bb := b as Bina
		if not bb.cokmus and bina_kenari(bb, op).distance_to(op) < 1.6:
			var n := bb.hasar(op + f * 1.5 + Vector3(0, 1.3, 0), 1.7, 5.0)
			if n > 0:
				vurdu = true
				_ses("cam")
	if vurdu:
		sars(0.08)
		ofke = minf(1.0, ofke + 0.01)


func _firlat() -> void:
	if tutulan and is_instance_valid(tutulan):
		var f := ileri()
		_ses("firlat")
		var rb := tutulan
		_birak()
		rb.apply_central_impulse((f * 26.0 + Vector3.UP * 7.0) * rb.mass)
		rb.set_meta("firlatildi", _t)
		return
	# en yakın eşyayı (araba dahil) kaldır: Goat Simulator kuvveti
	var op := oyuncu.global_position
	var best: RigidBody3D = null
	var bd := 4.0
	var adaylar: Array = []
	for a in araclar: adaylar.append(a["rb"])
	adaylar.append_array(tupler)
	adaylar.append_array(enkaz)
	for rb in adaylar:
		if is_instance_valid(rb) and not (rb as RigidBody3D).freeze:
			var d := (rb as Node3D).global_position.distance_to(op)
			if d < bd:
				bd = d
				best = rb
	if best:
		tutulan = best
		best.freeze = true
		best.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		best.collision_mask = 1
		_oyuncu_anim("holding-both")


func _birak() -> void:
	if tutulan and is_instance_valid(tutulan):
		tutulan.freeze = false
		tutulan.collision_mask = 1 | 2 | 4 | 8 | 16
		tutulan.sleeping = false
	tutulan = null


func _carpisma(rb: RigidBody3D, a: Dictionary) -> void:
	if not rb.has_meta("firlatildi") or _t - float(rb.get_meta("firlatildi")) > 3.0:
		return
	if rb.linear_velocity.length() < 6.0:
		return
	rb.remove_meta("firlatildi")
	a["can"] -= 60.0
	_ezme(rb.global_position, 4.5, 1.0)
	_ses("metal")
	sars(0.15)


## Fırlatılan ağır şey çarptı: çevredeki insanlar uçar, bina parçalanır.
func _ezme(pos: Vector3, r: float, guc: float) -> void:
	for n in insanlar:
		if not is_instance_valid(n): continue
		var nn := n as Insan
		if nn.canli_mi() and nn.global_position.distance_to(pos) < r:
			nn.darbe(80.0 * guc, ((nn.global_position - pos).normalized() + Vector3.UP * 0.6) * 9.0 * guc)
	for b in binalar:
		var bb := b as Bina
		if not bb.cokmus and bina_kenari(bb, pos).distance_to(pos) < r * 0.6:
			bb.hasar(pos, r * 0.5, 6.0 * guc)
	hasar_ekle(int(3000 * guc), pos)


func _atis(tur: String) -> void:
	if _cd[tur] > 0.0:
		return
	_cd[tur] = 0.7 if tur == "molotof" else 1.1
	var op := oyuncu.global_position + Vector3(0, 2.0, 0) + ileri() * 0.8
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1 | 2 | 4 | 16
	rb.mass = 1.0
	rb.contact_monitor = true
	rb.max_contacts_reported = 1
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new(); sp.radius = 0.25
	cs.shape = sp
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.25; sm.height = 0.5
	mi.mesh = sm
	mi.material_override = mat(Color(1, 0.5, 0.1), 2.0) if tur == "molotof" else mat(Color(0.15, 0.15, 0.15))
	rb.add_child(mi)
	dunya.add_child(rb)
	rb.global_position = op
	rb.linear_velocity = ileri() * 16.0 + Vector3.UP * 7.5
	var m := {"rb": rb, "tur": tur, "t": 0.0}
	rb.body_entered.connect(func(_b): m["t"] = 99.0)
	mermiler.append(m)
	_ses("firlat")
	if oyuncu_anim:
		oyuncu_anim.play("holding-right-shoot", 0.05)


func _mermi_frame(delta: float) -> void:
	for i in range(mermiler.size() - 1, -1, -1):
		var m: Dictionary = mermiler[i]
		var rb: RigidBody3D = m["rb"]
		m["t"] = float(m["t"]) + delta
		if not is_instance_valid(rb):
			mermiler.remove_at(i)
			continue
		var limit := 1.4 if m["tur"] == "bomba" else 3.0
		if float(m["t"]) >= limit or rb.global_position.y < 0.3:
			var p := rb.global_position
			rb.queue_free()
			mermiler.remove_at(i)
			match String(m["tur"]):
				"molotof": molotof_patla(p)
				"bomba": patlama(p, 6.5, 1.0)
				"top": patlama(p, 5.5, 0.9)      # tank mermisi
				"roket": patlama(p, 4.5, 0.8)    # helikopter roketi


# --- Patlama, ateş, kan --------------------------------------------------------------------------
func patlama(pos: Vector3, r: float, guc: float) -> void:
	_ses("patlama")
	sars(0.12 + 0.18 * guc)
	_patlama_efekti(pos, r)
	# fizik gövdeleri
	var space := dunya.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new(); sp.radius = r
	q.shape = sp
	q.transform = Transform3D(Basis.IDENTITY, pos)
	q.collision_mask = 2 | 4 | 16
	for hit in space.intersect_shape(q, 64):
		var c: Object = hit["collider"]
		if c is RigidBody3D and not (c as RigidBody3D).freeze:
			var rb := c as RigidBody3D
			var d := rb.global_position - pos
			rb.apply_central_impulse((d.normalized() + Vector3.UP * 0.8) * rb.mass * 14.0 * guc * clampf(1.0 - d.length() / r, 0.2, 1.0))
	# insanlar
	for n in insanlar:
		if not is_instance_valid(n): continue
		var nn := n as Insan
		if not is_instance_valid(nn) or not nn.canli_mi(): continue
		var d2 := nn.global_position.distance_to(pos)
		if d2 < r:
			nn.ragdoll(((nn.global_position - pos).normalized() + Vector3.UP) * 10.0 * guc, d2 < r * 0.6)
			if d2 < r * 0.8 and randf() < 0.5: nn.tutustur()
		elif d2 < 30.0:
			nn.tehlike(pos, guc)
	# oyuncu (kendi bombası az, tank çok)
	var dp := oyuncu.global_position.distance_to(pos)
	if dp < r:
		oyuncu_hasar(18.0 * guc, (oyuncu.global_position - pos).normalized() * 8.0)
	# binalar
	for b in binalar:
		var bb := b as Bina
		if not bb.cokmus and bina_kenari(bb, pos).distance_to(pos) < r:
			bb.hasar(pos, r * 0.6, 8.0 * guc)
			if randf() < 0.6: bb.tutustur(0.3)
	# araçlar ve tüpler zincirleme
	for a in araclar:
		var rb2: RigidBody3D = a["rb"]
		if is_instance_valid(rb2) and rb2.global_position.distance_to(pos) < r:
			a["can"] -= 70.0 * guc
	for t in tupler.duplicate():
		if is_instance_valid(t) and (t as Node3D).global_position.distance_to(pos) < r:
			get_tree().create_timer(randf_range(0.1, 0.35)).timeout.connect(func(): tup_patlat(t))
	ates_yak(pos, 7.0)
	for h in heliler:
		if is_instance_valid(h["node"]) and (h["node"] as Node3D).global_position.distance_to(pos) < r + 3.0:
			h["can"] -= 80.0 * guc
	for tk in tanklar:
		if is_instance_valid(tk["node"]) and (tk["node"] as Node3D).global_position.distance_to(pos) < r:
			tk["can"] -= 60.0 * guc
	hasar_ekle(int(20000 * guc), pos)
	ofke = minf(1.0, ofke + 0.05 * guc)


func tup_patlat(t: Variant) -> void:
	if not is_instance_valid(t) or not tupler.has(t):
		return
	tupler.erase(t)
	var p := (t as Node3D).global_position
	(t as Node).queue_free()
	olay("TÜP PATLADI!")
	patlama(p, 6.0, 1.0)


func molotof_patla(pos: Vector3) -> void:
	_ses("cam")
	ates_yak(pos, 10.0)
	for n in insanlar:
		if not is_instance_valid(n): continue
		var nn := n as Insan
		if nn.canli_mi() and nn.global_position.distance_to(pos) < 3.5:
			nn.tutustur()
		elif nn.canli_mi() and nn.global_position.distance_to(pos) < 20.0:
			nn.tehlike(pos, 0.6)
	for b in binalar:
		var bb := b as Bina
		if not bb.cokmus and bina_kenari(bb, pos).distance_to(pos) < 4.0:
			bb.tutustur(0.35)
	for a in araclar:
		if is_instance_valid(a["rb"]) and (a["rb"] as Node3D).global_position.distance_to(pos) < 4.0:
			_arac_tutustur(a)
	hasar_ekle(4000, pos)
	ofke = minf(1.0, ofke + 0.03)


## Yerde yanan ateş (kaynak): çevreye yayılır.
func ates_yak(pos: Vector3, sure: float) -> void:
	if atesler.size() >= ATES_LIMIT:
		var eski: Dictionary = atesler.pop_front()
		if is_instance_valid(eski["node"]): (eski["node"] as Node).queue_free()
	var n := ates_efekti(dunya, pos * Vector3(1, 0, 1) + Vector3(0, 0.3, 0), 1.0)
	atesler.append({"node": n, "pos": pos, "kalan": sure})


var _puf: Texture2D


## Yumuşak yuvarlak parçacık dokusu (radyal gradyan): kare kutu yerine alev/duman topu.
func puf() -> Texture2D:
	if _puf:
		return _puf
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.45, Color(1, 1, 1, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_puf = t
	return t


func ates_efekti(parent: Node, offset: Vector3, olcek: float) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = offset
	var f := CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.9, 0.9) * olcek
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_texture = puf()
	q.material = fm
	f.mesh = q
	f.amount = 22
	f.lifetime = 0.7
	f.direction = Vector3.UP
	f.spread = 18.0
	f.initial_velocity_min = 2.0 * olcek
	f.initial_velocity_max = 4.0 * olcek
	f.gravity = Vector3(0, 2, 0)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.6 * olcek
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.3, 1.0))
	g.set_color(1, Color(0.9, 0.15, 0.02, 0.0))
	f.color_ramp = g
	root.add_child(f)
	var s := CPUParticles3D.new()
	var q2 := QuadMesh.new(); q2.size = Vector2(1.6, 1.6) * olcek
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = puf()
	q2.material = sm
	s.mesh = q2
	s.amount = 10
	s.lifetime = 3.0
	s.direction = Vector3.UP
	s.spread = 10.0
	s.initial_velocity_min = 2.5
	s.initial_velocity_max = 4.0
	s.gravity = Vector3(0.6, 0.8, 0)
	s.scale_amount_min = 1.0
	s.scale_amount_max = 2.6
	var g2 := Gradient.new()
	g2.set_color(0, Color(0.2, 0.18, 0.16, 0.7))
	g2.set_color(1, Color(0.1, 0.1, 0.1, 0.0))
	s.color_ramp = g2
	s.position = Vector3(0, 1.0 * olcek, 0)
	root.add_child(s)
	if SES["ates"].size() > 0 and randf() < 0.5:
		var ap := AudioStreamPlayer3D.new()
		var st: AudioStream = load(SES["ates"][randi() % SES["ates"].size()])
		if st is AudioStreamOggVorbis: (st as AudioStreamOggVorbis).loop = true
		ap.stream = st
		ap.unit_size = 6.0
		ap.volume_db = -6.0
		ap.autoplay = true
		root.add_child(ap)
	return root


func _patlama_efekti(pos: Vector3, r: float) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(1.8, 1.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = puf()
	q.material = m
	p.mesh = q
	p.one_shot = true
	p.emitting = true
	p.amount = 40
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = r * 1.5
	p.initial_velocity_max = r * 3.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = minf(2.4, r * 0.3)   # kameranın önünü kapatmasın
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.95, 0.6, 1))
	g.add_point(0.3, Color(1, 0.45, 0.05, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.15, 0.12, 0.1, 0))
	p.color_ramp = g
	dunya.add_child(p)
	p.global_position = pos + Vector3(0, 0.5, 0)
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.6, 0.2)
	l.light_energy = 6.0
	l.omni_range = r * 3.0
	dunya.add_child(l)
	l.global_position = pos + Vector3(0, 2, 0)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func kan(pos: Vector3, siddet: float) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.55, 0.02, 0.02)
	q.material = m
	p.mesh = q
	p.one_shot = true
	p.emitting = true
	p.amount = int(clampf(10 + siddet * 4.0, 10, 40))
	p.lifetime = 0.8
	p.explosiveness = 1.0
	p.spread = 70.0
	p.direction = Vector3.UP
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0 + siddet
	p.gravity = Vector3(0, -14, 0)
	dunya.add_child(p)
	p.global_position = pos
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	# yere sıçrayan iz
	_iz(pos * Vector3(1, 0, 1) + Vector3(randf_range(-0.6, 0.6), 0.03, randf_range(-0.6, 0.6)), randf_range(0.4, 0.9))


func kan_golu(pos: Vector3) -> void:
	_iz(pos * Vector3(1, 0, 1) + Vector3(0, 0.025, 0), randf_range(1.2, 1.8))


func _iz(pos: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = 0.01; cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat(Color(0.42, 0.02, 0.02))
	dunya.add_child(mi)
	mi.global_position = pos
	izler.append(mi)
	if izler.size() > 60:
		(izler.pop_front() as Node).queue_free()


func ciglik(pos: Vector3) -> void:
	if SES["ciglik"].is_empty() or pos.distance_to(oyuncu.global_position) > 35.0:
		return
	_ses("ciglik", -4.0)


func ceset_ekle(n: Insan) -> void:
	istatistik["olen"] += 1
	cesetler.append(n)
	if cesetler.size() > CESET_LIMIT:
		var e: Variant = cesetler.pop_front()
		if is_instance_valid(e): (e as Insan).cesedi_sil()


func ragdoll_sayaci(_rb: RigidBody3D) -> void:
	pass


# --- Enkaz --------------------------------------------------------------------------------------
func enkaz_olustur(pos: Vector3, size: Vector3, c: Color, itme: Vector3) -> void:
	var rb := _govde(size, pos, c, 120.0)
	rb.apply_central_impulse(itme * 120.0)
	rb.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 200.0)
	enkaz.append(rb)
	while enkaz.size() > ENKAZ_LIMIT:
		var e: RigidBody3D = enkaz.pop_front()
		if is_instance_valid(e): e.queue_free()
	# düşen parça altındaki insanları ezer
	for n in insanlar:
		if not is_instance_valid(n): continue
		var nn := n as Insan
		if nn.canli_mi() and Vector2(nn.global_position.x, nn.global_position.z).distance_to(Vector2(pos.x, pos.z)) < 2.0 and pos.y < 12.0:
			nn.darbe(70.0, Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)) * 4.0)


func hasar_ekle(miktar: int, pos: Vector3) -> void:
	hasar += miktar
	aranma += miktar / 25000.0
	ofke = minf(1.0, ofke + miktar / 400000.0)
	# yakındaki kalabalık görür
	if miktar >= 1500 and randf() < 0.4:
		for n in insanlar:
			if not is_instance_valid(n): continue
			var nn := n as Insan
			if nn.durum == Insan.D.GEZ and nn.global_position.distance_to(pos) < 18.0:
				nn.tehlike(pos, 0.5)


func bina_coktu(b: Bina) -> void:
	istatistik["yikilan_bina"] += 1
	hasar_ekle(150000, b.global_position)
	olay("%s ÇÖKTÜ!" % String(b.get_meta("ad", "BİNA")))
	sars(0.25)
	ofke = minf(1.0, ofke + 0.15)


func yangin_bina_basladi(b: Bina) -> void:
	var n := ates_efekti(b, Vector3(0, b.ny * Bina.P * 0.6, 0), 2.2)
	b.set_meta("ates", n)
	olay("BİNA YANIYOR!")


# --- Yangın yayılması ---------------------------------------------------------------------------
func _yangin_frame(delta: float) -> void:
	for i in range(atesler.size() - 1, -1, -1):
		atesler[i]["kalan"] = float(atesler[i]["kalan"]) - delta
		if float(atesler[i]["kalan"]) <= 0.0:
			if is_instance_valid(atesler[i]["node"]): (atesler[i]["node"] as Node).queue_free()
			atesler.remove_at(i)
	_yayilma_t -= delta
	if _yayilma_t > 0.0:
		return
	_yayilma_t = 1.0
	var kaynaklar: Array = []
	for f in atesler: kaynaklar.append([f["pos"], 3.5])
	for b in binalar:
		var bb := b as Bina
		if bb.yanma > 0.0 and not bb.cokmus:
			kaynaklar.append([bb.global_position, bb.nx * Bina.P * 0.5 + 5.0])
			hasar_ekle(int(2500 * bb.yanma), bb.global_position)
	for a in araclar:
		if float(a["yanma"]) > 0.0 and is_instance_valid(a["rb"]): kaynaklar.append([(a["rb"] as Node3D).global_position, 4.0])
	for k in kaynaklar:
		var p: Vector3 = k[0]
		var r: float = k[1]
		for b in binalar:
			var bb := b as Bina
			if not bb.cokmus and bb.yanma <= 0.0 and bina_kenari(bb, p).distance_to(p) < r and randf() < 0.25:
				bb.tutustur(0.2)
		for a in araclar:
			if float(a["yanma"]) <= 0.0 and is_instance_valid(a["rb"]) and (a["rb"] as Node3D).global_position.distance_to(p) < r and randf() < 0.3:
				_arac_tutustur(a)
		for n in insanlar:
			if not is_instance_valid(n): continue
			var nn := n as Insan
			if nn.canli_mi() and nn.global_position.distance_to(p) < minf(r, 2.5) and randf() < 0.35:
				nn.tutustur()


# --- Araçlar ------------------------------------------------------------------------------------
func _arac_tutustur(a: Dictionary) -> void:
	if float(a["yanma"]) > 0.0 or not is_instance_valid(a["rb"]):
		return
	a["yanma"] = 0.01
	a["ates"] = ates_efekti(a["rb"], Vector3(0, 1.4, 0), 0.9)


func _arac_frame(delta: float) -> void:
	for i in range(araclar.size() - 1, -1, -1):
		var a: Dictionary = araclar[i]
		var rb: RigidBody3D = a["rb"]
		if not is_instance_valid(rb):
			araclar.remove_at(i)
			continue
		if float(a["can"]) <= 60.0 and float(a["yanma"]) <= 0.0:
			_arac_tutustur(a)
		if float(a["yanma"]) > 0.0:
			a["yanma"] = float(a["yanma"]) + delta
			if float(a["yanma"]) > 4.5 or float(a["can"]) <= 0.0:
				var p := rb.global_position
				araclar.remove_at(i)
				if rb == tutulan: _birak()
				istatistik["patlayan_arac"] += 1
				olay("ARABA PATLADI!")
				# yanmış iskelet kalır
				var m := rb.get_child(1) as Node3D
				for mi in m.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).material_override = mat(Color(0.12, 0.1, 0.09))
				rb.apply_central_impulse(Vector3.UP * rb.mass * 9.0)
				rb.apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * rb.mass * 6.0)
				if a["ates"] and is_instance_valid(a["ates"]):
					get_tree().create_timer(6.0).timeout.connect((a["ates"] as Node).queue_free)
				patlama(p, 7.5, 1.2)
				enkaz.append(rb)


# --- İsyan kalabalığı ---------------------------------------------------------------------------
func isyan_olasiligi() -> float:
	return 0.04 + ofke * 0.18 + minf(0.15, float(hasar) / 6000000.0)


func isyana_katil(n: Insan) -> void:
	if isyancilar.size() >= 40 or not n.canli_mi():
		return
	n.durum = Insan.D.ISYAN
	isyancilar.append(n)
	istatistik["isyanci"] += 1
	var band := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.38, 0.08, 0.38)
	band.mesh = bm
	band.material_override = mat(Color(0.9, 0.08, 0.1))
	band.position = Vector3(0, 0.95, 0)
	n.model.add_child(band)


## SALDIR: kalabalık önündeki hedefe (polis > tank > araba > bina) koşar.
func saldir() -> void:
	if isyancilar.is_empty():
		olay("YANINDA KİMSE YOK · KAOS ÇIKAR, KATILSINLAR")
		return
	var op := oyuncu.global_position + ileri() * 8.0
	var hedefler: Array = []
	for p in polisler: hedefler.append(p)
	for t in tanklar: if is_instance_valid(t["node"]): hedefler.append(t["node"])
	var en: Node3D = null
	var bd := 40.0
	for h in hedefler:
		var d := (h as Node3D).global_position.distance_to(op)
		if d < bd: bd = d; en = h
	if en == null:
		bd = 60.0
		for b in binalar:
			var bb := b as Bina
			if bb.cokmus: continue
			var d2 := bina_kenari(bb, op).distance_to(op)
			if d2 < bd: bd = d2; en = bb
	if en == null:
		return
	for n in isyancilar:
		if not is_instance_valid(n): continue
		(n as Insan).durum = Insan.D.SALDIRI
		(n as Insan).hedef_dugum = en
	olay("SALDIRIN! (%d KİŞİ)" % isyancilar.size())


func isyanci_vurdu(n: Insan, h: Node3D) -> void:
	if h is Insan:
		(h as Insan).darbe(40.0, ((h.global_position - n.global_position).normalized() + Vector3.UP * 0.3) * 4.0)
		_ses("vur", -6.0)
	elif h is Bina:
		if (h as Bina).hasar(n.global_position + Vector3(0, 1.3, 0) + (h.global_position - n.global_position).normalized() * 1.2, 1.4, 4.0) > 0:
			_ses("cam", -8.0)
		if randf() < 0.05: (h as Bina).tutustur(0.25)
	else:
		for tk in tanklar:
			if tk["node"] == h: tk["can"] -= 6.0


func polis_vurdu(p: Insan, h: Node3D) -> void:
	if h == oyuncu:
		oyuncu_hasar(9.0 if p.rol == "polis" else 14.0, (oyuncu.global_position - p.global_position).normalized() * 5.0)
		_ses("vur", -4.0)
	elif h is Insan:
		(h as Insan).darbe(45.0, ((h.global_position - p.global_position).normalized() + Vector3.UP * 0.3) * 4.0)


# --- Tırmanma (GTA): polis → çevik kuvvet → tank → helikopter ------------------------------------
func _aranma_frame(delta: float) -> void:
	aranma = maxf(0.0, aranma - delta * 0.05)
	var yeni := 0
	for i in ESIK_ARANMA.size():
		if aranma >= float(ESIK_ARANMA[i]): yeni = i + 1
	if yeni > seviye:
		seviye = yeni
		_ses("alarm")
		match seviye:
			1:
				olay("POLİS GELİYOR")
				for i in 4: _insan_ekle(_kenar(), "polis")
			2:
				olay("ÇEVİK KUVVET!")
				for i in 6: _insan_ekle(_kenar(), "cevik")
			3:
				olay("TANK GELDİ!")
				_tank_ekle()
			4:
				olay("ORDU HELİKOPTERİ!")
				_heli_ekle()
	elif yeni < seviye:
		seviye = yeni
	# polisler isyancılarla da dövüşür
	if fmod(_t, 2.0) < delta:
		for p in polisler:
			if not is_instance_valid(p): continue
			var pp := p as Insan
			if pp.hedef_dugum == null and not isyancilar.is_empty() and randf() < 0.4:
				pp.hedef_dugum = isyancilar[randi() % isyancilar.size()]
		if seviye >= 1 and polisler.size() < 3 + seviye * 2:
			_insan_ekle(_kenar(), "polis" if seviye < 2 else "cevik")


func _kenar() -> Vector3:
	var op := oyuncu.global_position
	var en := Vector3.ZERO
	var bd := -1.0
	for s in SOKAKLAR:
		for p in [Vector3(s, 0, -YARI + 3), Vector3(s, 0, YARI - 3), Vector3(-YARI + 3, 0, s), Vector3(YARI - 3, 0, s)]:
			var d: float = (p as Vector3).distance_to(op)
			if d > 25.0 and (bd < 0.0 or d < bd):
				bd = d; en = p
	return en


func _tank_ekle() -> void:
	var n := Node3D.new()
	var g := Color(0.3, 0.36, 0.22)
	for part in [[Vector3(3.2, 1.3, 5.2), Vector3(0, 0.9, 0)], [Vector3(2.2, 0.9, 2.4), Vector3(0, 1.9, 0)], [Vector3(0.35, 0.35, 3.2), Vector3(0, 1.95, 2.2)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = part[0]
		mi.mesh = bm
		mi.material_override = mat(g)
		mi.position = part[1]
		n.add_child(mi)
	dunya.add_child(n)
	n.global_position = _kenar()
	tanklar.append({"node": n, "can": 300.0, "ates_t": 3.0})


func _heli_ekle() -> void:
	var n := Node3D.new()
	var c := Color(0.25, 0.3, 0.2)
	for part in [[Vector3(2.0, 1.8, 5.0), Vector3.ZERO], [Vector3(0.5, 0.5, 4.0), Vector3(0, 0.4, -4.0)], [Vector3(9.0, 0.08, 0.4), Vector3(0, 1.1, 0)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = part[0]
		mi.mesh = bm
		mi.material_override = mat(c)
		mi.position = part[1]
		n.add_child(mi)
	dunya.add_child(n)
	n.global_position = _kenar() + Vector3(0, 18, 0)
	heliler.append({"node": n, "can": 220.0, "ates_t": 3.0, "aci": randf() * TAU})


func _tank_heli_frame(delta: float) -> void:
	var op := oyuncu.global_position
	for i in range(tanklar.size() - 1, -1, -1):
		var t: Dictionary = tanklar[i]
		var n: Node3D = t["node"]
		if not is_instance_valid(n):
			tanklar.remove_at(i); continue
		if float(t["can"]) <= 0.0:
			tanklar.remove_at(i)
			olay("TANK PATLADI!")
			patlama(n.global_position, 8.0, 1.4)
			for mi in n.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).material_override = mat(Color(0.1, 0.1, 0.1))
			ates_yak(n.global_position, 15.0)
			continue
		var d := op - n.global_position
		d.y = 0
		if d.length() > 16.0:
			var yeni := engel_kay(n.global_position, n.global_position + d.normalized() * 3.5 * delta)
			# tank binaların içinden ezerek geçer: önündeki parçaları yıkar
			if yeni == n.global_position:
				for b in binalar:
					var bb := b as Bina
					if not bb.cokmus and bina_kenari(bb, n.global_position).distance_to(n.global_position) < 4.0:
						bb.hasar(n.global_position + d.normalized() * 3.0 + Vector3(0, 1.5, 0), 2.5, 5.0)
				yeni = n.global_position + d.normalized() * 2.0 * delta
			n.global_position = yeni
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 2.0))
		for hn in insanlar:
			if not is_instance_valid(hn): continue
			var hh := hn as Insan
			if hh.canli_mi() and hh.global_position.distance_to(n.global_position) < 2.6:
				hh.darbe(200.0, d.normalized() * 3.0)
		t["ates_t"] = float(t["ates_t"]) - delta
		if float(t["ates_t"]) <= 0.0 and d.length() < 45.0:
			t["ates_t"] = 3.2
			_dusman_atis(n.global_position + Vector3(0, 2.2, 0), op + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), "top")
	for i in range(heliler.size() - 1, -1, -1):
		var h: Dictionary = heliler[i]
		var n2: Node3D = h["node"]
		if not is_instance_valid(n2):
			heliler.remove_at(i); continue
		if float(h["can"]) <= 0.0:
			heliler.remove_at(i)
			olay("HELİKOPTER DÜŞÜYOR!")
			var tw := create_tween()
			tw.tween_property(n2, "global_position", n2.global_position * Vector3(1, 0, 1) + Vector3(randf_range(-6, 6), 0.5, randf_range(-6, 6)), 1.6).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				patlama(n2.global_position, 9.0, 1.5)
				ates_yak(n2.global_position, 15.0)
				n2.queue_free())
			continue
		h["aci"] = float(h["aci"]) + delta * 0.4
		var hedef := op + Vector3(cos(h["aci"]) * 16.0, 18.0, sin(h["aci"]) * 16.0)
		n2.global_position = n2.global_position.lerp(hedef, minf(1.0, delta * 0.8))
		n2.look_at(op + Vector3(0, 18, 0), Vector3.UP)
		h["ates_t"] = float(h["ates_t"]) - delta
		if float(h["ates_t"]) <= 0.0:
			h["ates_t"] = 2.4
			_dusman_atis(n2.global_position + Vector3(0, -1.5, 0), op + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), "roket")
		# oyuncunun fırlattığı şey helikoptere çarparsa
		for rb in enkaz + tupler:
			if is_instance_valid(rb) and (rb as Node3D).global_position.distance_to(n2.global_position) < 3.5 and (rb as RigidBody3D).linear_velocity.length() > 8.0:
				h["can"] -= 70.0


func _dusman_atis(from: Vector3, to: Vector3, tur: String) -> void:
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1 | 2 | 8 | 16
	rb.mass = 5.0
	rb.contact_monitor = true
	rb.max_contacts_reported = 1
	rb.gravity_scale = 0.0 if tur == "roket" else 1.0
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new(); sp.radius = 0.3
	cs.shape = sp
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.3; sm.height = 0.6
	mi.mesh = sm
	mi.material_override = mat(Color(1, 0.7, 0.2), 3.0)
	rb.add_child(mi)
	dunya.add_child(rb)
	rb.global_position = from
	var d := to - from
	if tur == "roket":
		rb.linear_velocity = d.normalized() * 28.0
	else:
		var flat := Vector3(d.x, 0, d.z)
		var tsure := flat.length() / 22.0
		rb.linear_velocity = flat.normalized() * 22.0 + Vector3.UP * (-d.y / maxf(tsure, 0.1) + 0.5 * 9.8 * tsure)
	var m := {"rb": rb, "tur": tur, "t": 0.0}
	rb.body_entered.connect(func(_b): m["t"] = 99.0)
	mermiler.append(m)


# --- KIYAMET ------------------------------------------------------------------------------------
func kiyamet() -> void:
	if ofke < 1.0:
		return
	ofke = 0.0
	istatistik["kiyamet"] += 1
	var tur: String = ["meteor", "deprem", "ates_yagmuru"][randi() % 3]
	var op := oyuncu.global_position
	match tur:
		"meteor":
			olay("KIYAMET: METEOR YAĞMURU!")
			for i in 6:
				var p := op + Vector3(randf_range(-28, 28), 0, randf_range(-28, 28))
				if p.distance_to(op) < 8.0: p += (p - op).normalized() * 10.0
				get_tree().create_timer(0.4 + i * 0.45).timeout.connect(func(): _meteor(p))
		"deprem":
			olay("KIYAMET: DEPREM!")
			sars(SARSINTI_MAX)
			for b in binalar:
				var bb := b as Bina
				if bb.cokmus: continue
				for k in 4:
					bb.hasar(bb.global_position + Vector3(randf_range(-4, 4), randf_range(0, bb.ny * Bina.P * 0.5), randf_range(-4, 4)), 2.2, 6.0)
			for n in insanlar:
				if not is_instance_valid(n): continue
				var nn := n as Insan
				if nn.canli_mi() and randf() < 0.6: nn.ragdoll(Vector3(randf_range(-1, 1), 0.6, randf_range(-1, 1)) * 4.0, false)
		"ates_yagmuru":
			olay("KIYAMET: ATEŞ YAĞMURU!")
			for i in 14:
				var p2 := op + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))
				get_tree().create_timer(0.2 + i * 0.2).timeout.connect(func(): molotof_patla(p2))


func _meteor(p: Vector3) -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 1.6; sm.height = 3.2
	m.mesh = sm
	m.material_override = mat(Color(1, 0.4, 0.1), 4.0)
	dunya.add_child(m)
	m.global_position = p + Vector3(12, 60, -12)
	var f := ates_efekti(m, Vector3.ZERO, 2.0)
	var tw := create_tween()
	tw.tween_property(m, "global_position", p, 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		patlama(p, 10.0, 1.6)
		ates_yak(p, 14.0)
		m.queue_free())


# --- Ses ----------------------------------------------------------------------------------------
func _ses(tur: String, db := 0.0) -> void:
	var L: Array = SES.get(tur, [])
	if L.is_empty():
		return
	var path: String = L[randi() % L.size()]
	if not _ses_cache.has(path):
		_ses_cache[path] = load(path)
	for ap in _ses_havuz:
		var a := ap as AudioStreamPlayer
		if not a.playing:
			a.stream = _ses_cache[path]
			a.volume_db = db
			a.pitch_scale = randf_range(0.88, 1.12)
			a.play()
			return


func ofke_bosaldi() -> int:
	return clampi(int(float(hasar) / 40000.0), 0, 100)
