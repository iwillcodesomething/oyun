extends Node3D
## ODA prototipi (atılabilir): tek 3D oda, eklemli insanlar, makineler. Parmakla tut-sürükle-at.
## Ayarlar en üstte.

const ODA := Vector3(16, 6, 12)          # genişlik, yükseklik, derinlik
const EN_FAZLA_CANLI := 6
const PARCA_LIMIT := 120                  # sahnedeki toplam insan parçası (eski cesetler silinir)
const IZ_LIMIT := 80
const TUTMA_K := 900.0                    # yay
const TUTMA_C := 60.0                     # sönüm

const SES := {
	"ciglik": "ciglik_", "kemik": "kemik_", "ezilme": "ezilme_", "yumruk": "impactPunch_heavy_", "yumusak": "impactSoft_heavy_",
	"metal": "impactMetal_heavy_", "kirik": "impactMining_", "tahta": "impactWood_heavy_", "ates": "Fire",
	"testere": "testere", "elektrik": "elektrik", "hidrolik": "hidrolik",
}

var dunya: Node3D
var kamera: Camera3D
var hud: Control
var kisiler: Array = []
var izler: Array = []
var _ses_dosya := {}            # tür → [yol]
var _ses_cache := {}
var _ses_havuz: Array = []
var _mat_cache := {}
var _puf: Texture2D
var sayac := {"ezilen": 0, "kopan": 0, "yanan": 0, "olen": 0, "getirilen": 0}
var son_olay := ""
var son_olay_t := 0.0
var bot: Callable

# kamera
var _yaw := 0.0
var _mesafe := 11.5
var _dokunus := {}             # index → konum
var _iki_parmak := 0.0
# tutma
var tutulan: RigidBody3D
var _tut_idx := -1
var _tut_derinlik := 10.0
var _tut_hedef := Vector3.ZERO
var _tut_ofset := Vector3.ZERO

# makineler
var pres: AnimatableBody3D
var pres_durum := "ust"         # ust | iniyor | altta | cikiyor
var pres_y := 4.2
const PRES_X := -5.2
var testere: MeshInstance3D
var testere_alan: Area3D
var ogutucu_alan: Area3D
var elektrik_alan: Area3D
var elektrik_t := 0.0
var _kivilcim: CPUParticles3D
var ates_alan: Area3D
var civi_alan: Area3D
var top_alan: Area3D
var _top_namlu: Node3D


func _ready() -> void:
	randomize()
	dunya = Node3D.new()
	add_child(dunya)
	_ses_tara()
	_ortam()
	_oda()
	_makineler()
	kamera = Camera3D.new()
	kamera.fov = 58.0
	dunya.add_child(kamera)
	kamera.current = true
	for i in 8:
		var ap := AudioStreamPlayer3D.new()
		ap.unit_size = 8.0
		ap.max_db = 3.0
		dunya.add_child(ap)
		_ses_havuz.append(ap)
	for i in 4:
		getir(Vector3(randf_range(-3, 3), 0.05, randf_range(-1, 2)))
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = load("res://src/hud.gd").new()
	hud.ana = self
	layer.add_child(hud)


func _ses_tara() -> void:
	for tur in SES:
		_ses_dosya[tur] = []
	for f in DirAccess.get_files_at("res://assets/sfx"):
		var ff := f.replace(".import", "")
		if not ff.ends_with(".ogg"): continue
		for tur in SES:
			if ff.begins_with(SES[tur]) and not _ses_dosya[tur].has("res://assets/sfx/" + ff):
				_ses_dosya[tur].append("res://assets/sfx/" + ff)


func mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var key := "%s_%.1f" % [c.to_html(), emit]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mat_cache[key] = m
	return m


func _ortam() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.42, 0.4)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	dunya.add_child(we)
	# tavandan sarkan iki sert lamba
	for x in [-4.0, 4.0]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, ODA.y - 0.3, 0)
		l.rotation_degrees = Vector3(-90, 0, 0)
		l.light_energy = 6.0
		l.spot_range = 12.0
		l.spot_angle = 55.0
		l.light_color = Color(1, 0.92, 0.78)
		l.shadow_enabled = x < 0.0
		dunya.add_child(l)
		var lamba := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.1; cm.bottom_radius = 0.45; cm.height = 0.3
		lamba.mesh = cm
		lamba.material_override = mat(Color(1, 0.95, 0.8), 2.5)
		lamba.position = Vector3(x, ODA.y - 0.2, 0)
		lamba.visible = false   # yukarıdan bakan kamerada sahneyi kapatıyordu


func _kutu(size: Vector3, pos: Vector3, c: Color, katman := 1, gorunur := true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = katman
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	if gorunur:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = size
		mi.mesh = bm
		mi.material_override = mat(c)
		sb.add_child(mi)
	sb.position = pos
	dunya.add_child(sb)
	return sb


func _oda() -> void:
	var beton := Color(0.38, 0.37, 0.36)
	_kutu(Vector3(ODA.x, 0.4, ODA.z), Vector3(0, -0.2, 0), Color(0.3, 0.29, 0.28))       # zemin
	_kutu(Vector3(ODA.x, ODA.y, 0.4), Vector3(0, ODA.y / 2, -ODA.z / 2), beton)            # arka duvar
	_kutu(Vector3(0.4, ODA.y, ODA.z), Vector3(-ODA.x / 2, ODA.y / 2, 0), beton.darkened(0.1))
	_kutu(Vector3(0.4, ODA.y, ODA.z), Vector3(ODA.x / 2, ODA.y / 2, 0), beton.darkened(0.1))
	_kutu(Vector3(ODA.x, ODA.y, 0.4), Vector3(0, ODA.y / 2, ODA.z / 2), beton, 1, false)   # ön (görünmez)
	_kutu(Vector3(ODA.x, 0.4, ODA.z), Vector3(0, ODA.y + 0.2, 0), beton, 1, false)         # tavan (görünmez)
	# kapı (arka duvarda)
	var kapi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.6, 2.6, 0.1)
	kapi.mesh = bm
	kapi.material_override = mat(Color(0.25, 0.2, 0.15))
	kapi.position = Vector3(0, 1.3, -ODA.z / 2 + 0.25)
	dunya.add_child(kapi)
	# zemin süzgeci
	var suzgec := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.4; cm.bottom_radius = 0.4; cm.height = 0.02
	suzgec.mesh = cm
	suzgec.material_override = mat(Color(0.12, 0.12, 0.12))
	suzgec.position = Vector3(0, 0.01, 1.5)
	dunya.add_child(suzgec)


# --- Makineler ----------------------------------------------------------------------------------
func _alan(size: Vector3, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	a.add_child(cs)
	a.position = pos
	dunya.add_child(a)
	return a


func _etiket(t: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/Anton-Regular.ttf")
	l.font_size = 60
	l.outline_size = 14
	l.modulate = Color(0.95, 0.85, 0.6)
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	dunya.add_child(l)


func _makineler() -> void:
	var celik := Color(0.45, 0.47, 0.5)
	var sari := Color(0.85, 0.65, 0.1)
	# 1) Hidrolik pres (sol): taban + 4 kolon + iner-kalkar baskı plakası
	_kutu(Vector3(2.6, 0.25, 2.6), Vector3(PRES_X, 0.125, -2.5), celik.darkened(0.3))
	for dx in [-1.2, 1.2]:
		for dz in [-1.2, 1.2]:
			_kutu(Vector3(0.22, 5.2, 0.22), Vector3(PRES_X + dx, 2.6, -2.5 + dz), sari)
	_kutu(Vector3(2.9, 0.5, 2.9), Vector3(PRES_X, 5.3, -2.5), celik.darkened(0.2))
	pres = AnimatableBody3D.new()
	pres.collision_layer = 0   # görsel; ezme mantığı _physics_process'te
	var pcs := CollisionShape3D.new()
	var pbs := BoxShape3D.new(); pbs.size = Vector3(2.3, 0.5, 2.3)
	pcs.shape = pbs
	pres.add_child(pcs)
	var pmi := MeshInstance3D.new()
	var pbm := BoxMesh.new(); pbm.size = Vector3(2.3, 0.5, 2.3)
	pmi.mesh = pbm
	pmi.material_override = mat(celik)
	pres.add_child(pmi)
	pres.position = Vector3(PRES_X, pres_y, -2.5)
	dunya.add_child(pres)
	_etiket("HİDROLİK PRES", Vector3(PRES_X, 6.0, -2.5))
	# 2) Döner testere (sağ arka): masa + dönen disk
	_kutu(Vector3(2.2, 1.0, 1.2), Vector3(5.0, 0.5, -3.8), Color(0.35, 0.3, 0.25))
	testere = MeshInstance3D.new()
	var tm := CylinderMesh.new(); tm.top_radius = 0.75; tm.bottom_radius = 0.75; tm.height = 0.04; tm.radial_segments = 24
	testere.mesh = tm
	testere.material_override = mat(Color(0.8, 0.82, 0.85))
	testere.position = Vector3(5.0, 1.45, -3.8)
	testere.rotation_degrees = Vector3(0, 0, 90)
	dunya.add_child(testere)
	testere_alan = _alan(Vector3(0.25, 1.5, 1.5), Vector3(5.0, 1.45, -3.8))
	_etiket("TESTERE", Vector3(5.0, 2.6, -3.8))
	# 3) Öğütücü (sağ ön köşe): huni + içinde dönen merdaneler
	for k in 4:
		var a := k * PI / 2
		var w := _kutu(Vector3(2.0, 1.2, 0.15), Vector3(5.6, 0.6, 3.0) + Vector3(cos(a), 0, sin(a)) * 1.0, celik.darkened(0.15))
		w.rotation.y = a + PI / 2
	ogutucu_alan = _alan(Vector3(1.7, 0.8, 1.7), Vector3(5.6, 0.4, 3.0))
	_etiket("ÖĞÜTÜCÜ", Vector3(5.6, 2.0, 3.0))
	# 4) Elektrik sandalyesi (orta arka)
	var sandalye := Color(0.3, 0.2, 0.12)
	_kutu(Vector3(1.0, 0.5, 1.0), Vector3(-1.2, 0.25, -4.2), sandalye)
	_kutu(Vector3(1.0, 1.4, 0.15), Vector3(-1.2, 1.2, -4.65), sandalye)
	elektrik_alan = _alan(Vector3(1.8, 2.2, 1.8), Vector3(-1.2, 1.1, -4.0))
	_kivilcim = CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.12, 0.12)
	var km := StandardMaterial3D.new()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	km.albedo_color = Color(0.7, 0.85, 1.0)
	km.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = km
	_kivilcim.mesh = q
	_kivilcim.amount = 60
	_kivilcim.lifetime = 0.4
	_kivilcim.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_kivilcim.emission_box_extents = Vector3(0.6, 1.0, 0.6)
	_kivilcim.initial_velocity_min = 2.0
	_kivilcim.initial_velocity_max = 6.0
	_kivilcim.spread = 180.0
	_kivilcim.emitting = false
	_kivilcim.position = Vector3(-1.2, 1.1, -4.0)
	dunya.add_child(_kivilcim)
	_etiket("ELEKTRİK", Vector3(-1.2, 2.8, -4.2))
	# 5) Ateş çukuru (sol ön): çukur + sürekli alev
	for k in 4:
		var a2 := k * PI / 2
		var w2 := _kutu(Vector3(2.2, 0.5, 0.2), Vector3(-5.2, 0.25, 3.0) + Vector3(cos(a2), 0, sin(a2)) * 1.1, Color(0.3, 0.25, 0.22))
		w2.rotation.y = a2 + PI / 2
	var ates := ates_efekti(dunya, Vector3(-5.2, 0.1, 3.0), 1.8)
	ates.name = "Cukur"
	ates_alan = _alan(Vector3(2.0, 1.4, 2.0), Vector3(-5.2, 0.6, 3.0))
	var isik := OmniLight3D.new()
	isik.light_color = Color(1, 0.5, 0.15)
	isik.light_energy = 2.5
	isik.omni_range = 6.0
	isik.position = Vector3(-5.2, 1.2, 3.0)
	dunya.add_child(isik)
	_etiket("ATEŞ ÇUKURU", Vector3(-5.2, 2.4, 3.0))
	# 6) Çivili duvar (sağ duvar) + top (sol duvar, sağa nişanlı)
	for y in 6:
		for z in 9:
			var c := MeshInstance3D.new()
			var cn := CylinderMesh.new(); cn.top_radius = 0.0; cn.bottom_radius = 0.07; cn.height = 0.45; cn.radial_segments = 6
			c.mesh = cn
			c.material_override = mat(Color(0.6, 0.6, 0.62))
			c.position = Vector3(ODA.x / 2 - 0.42, 0.6 + y * 0.55, -1.5 + z * 0.45)
			c.rotation_degrees = Vector3(0, 0, 90)
			dunya.add_child(c)
	civi_alan = _alan(Vector3(0.7, 3.5, 4.2), Vector3(ODA.x / 2 - 0.55, 2.0, 0.3))
	_etiket("ÇİVİLİ DUVAR", Vector3(ODA.x / 2 - 0.6, 4.2, 0.3))
	_top_namlu = Node3D.new()
	var namlu := MeshInstance3D.new()
	var nm := CylinderMesh.new(); nm.top_radius = 0.45; nm.bottom_radius = 0.6; nm.height = 2.4
	namlu.mesh = nm
	namlu.material_override = mat(Color(0.15, 0.15, 0.17))
	namlu.rotation_degrees = Vector3(0, 0, -80)
	_top_namlu.add_child(namlu)
	_top_namlu.position = Vector3(-ODA.x / 2 + 1.6, 0.9, 0.3)
	dunya.add_child(_top_namlu)
	_kutu(Vector3(1.4, 0.6, 1.2), Vector3(-ODA.x / 2 + 1.4, 0.3, 0.3), Color(0.3, 0.22, 0.15))
	top_alan = _alan(Vector3(2.0, 2.4, 2.0), Vector3(-ODA.x / 2 + 2.4, 1.2, 0.3))
	_etiket("TOP", Vector3(-ODA.x / 2 + 1.6, 2.6, 0.3))


func makine(id: String) -> void:
	match id:
		"pres":
			if pres_durum == "ust":
				pres_durum = "iniyor"
				ses("hidrolik", pres.global_position)
		"elektrik":
			if elektrik_t <= 0.0:
				elektrik_t = 4.0
				_kivilcim.emitting = true
				ses("elektrik", _kivilcim.global_position)
		"top":
			_top_ates()
		"getir":
			getir(Vector3(0, 0.05, -ODA.z / 2 + 1.4))


func _alandaki_parcalar(a: Area3D) -> Array:
	return a.get_overlapping_bodies().filter(func(b): return b is RigidBody3D and b.has_meta("kisi"))


func _physics_process(delta: float) -> void:
	son_olay_t -= delta
	if bot.is_valid():
		bot.call(self)
	# temizlik
	kisiler = kisiler.filter(func(k): return is_instance_valid(k))
	# PRES
	match pres_durum:
		"iniyor":
			pres_y -= delta * 2.4
			if pres_y <= 0.55:
				pres_y = 0.55
				pres_durum = "altta"
				_pres_ez()
				get_tree().create_timer(1.2).timeout.connect(func(): pres_durum = "cikiyor")
		"cikiyor":
			pres_y += delta * 1.2
			if pres_y >= 4.2:
				pres_y = 4.2
				pres_durum = "ust"
	pres.position = Vector3(PRES_X, pres_y, -2.5)
	if pres_durum == "iniyor" or pres_durum == "altta":
		# plaka kimseyi yana itmez (çarpışması kapalı): altındakiler plakayla aşağı bastırılır, kaçamaz
		for p in _pres_alti():
			var rb := p as RigidBody3D
			var alt_yuz := pres_y - 0.25
			if rb.global_position.y > alt_yuz - 0.12:
				rb.global_position = Vector3(rb.global_position.x, maxf(0.32, alt_yuz - 0.12), rb.global_position.z)
				rb.linear_velocity = Vector3(rb.linear_velocity.x * 0.2, minf(rb.linear_velocity.y, 0.0), rb.linear_velocity.z * 0.2)
	# TESTERE (sürekli döner)
	testere.rotate_object_local(Vector3.UP, delta * 30.0)
	for p in _alandaki_parcalar(testere_alan):
		var k = p.get_meta("kisi")
		if is_instance_valid(k) and not p.has_meta("kesildi"):
			p.set_meta("kesildi", true)
			var n: int = k.kes(p)
			p.apply_central_impulse(Vector3(randf_range(-1, 1), 1.5, 1.2) * p.mass * 4.0)
			kan_fiskir(p, Vector3.ZERO)
			ses("testere", testere.global_position, 2.0)
			k.hasar(40.0, p.global_position, true)
			if n > 0: olay("TESTERE!")
	# ÖĞÜTÜCÜ
	for p in _alandaki_parcalar(ogutucu_alan):
		var k2 = p.get_meta("kisi")
		if is_instance_valid(k2):
			k2.kes(p)
			k2.hasar(60.0, p.global_position, true)
			kan(p.global_position + Vector3(0, 0.8, 0), 3.0)
			for i in 3: _iz(p.global_position * Vector3(1, 0, 1) + Vector3(randf_range(-1.5, 1.5), 0.012, randf_range(-1.5, 1.5)), randf_range(0.3, 0.6))
			ses("ezilme", p.global_position, 2.0)
			p.queue_free()
			sayac["kopan"] += 1
			olay("ÖĞÜTÜLDÜ!")
	# ELEKTRİK
	if elektrik_t > 0.0:
		elektrik_t -= delta
		for p in _alandaki_parcalar(elektrik_alan):
			var k3 = p.get_meta("kisi")
			if is_instance_valid(k3):
				p.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * p.mass * 0.9)
				p.apply_central_impulse(Vector3(randf_range(-1, 1), randf_range(0, 1.5), randf_range(-1, 1)) * p.mass * 0.6)
				k3.karar(delta * 0.08)
				k3.hasar(delta * 9.0, p.global_position)
		if elektrik_t <= 0.0:
			_kivilcim.emitting = false
	# ATEŞ ÇUKURU
	for p in _alandaki_parcalar(ates_alan):
		var k4 = p.get_meta("kisi")
		if is_instance_valid(k4):
			k4.karar(delta * 0.05)
			k4.hasar(delta * 5.0, p.global_position)
			if not p.has_meta("yaniyor"):
				p.set_meta("yaniyor", true)
				ates_efekti(p, Vector3.ZERO, 0.35)
				if not k4.has_meta("yandi"):
					k4.set_meta("yandi", true)
					sayac["yanan"] += 1
					olay("YANIYOR!")
	# ÇİVİLİ DUVAR: hızla gelen parça saplanır
	for p in _alandaki_parcalar(civi_alan):
		var rb2 := p as RigidBody3D
		if not rb2.has_meta("saplandi") and rb2.linear_velocity.length() > 5.0:
			rb2.set_meta("saplandi", true)
			var pin := PinJoint3D.new()
			dunya.add_child(pin)
			pin.global_position = rb2.global_position
			pin.node_a = pin.get_path_to(rb2)
			var k5 = rb2.get_meta("kisi")
			if is_instance_valid(k5):
				k5.hasar(45.0, rb2.global_position, true)
			kan_fiskir(rb2, Vector3.ZERO)
			ses("yumusak", rb2.global_position, 3.0)
			olay("SAPLANDI!")
	# TUTMA: yaylı kuvvet
	if tutulan and is_instance_valid(tutulan):
		var f := (_tut_hedef - (tutulan.global_transform * _tut_ofset)) * TUTMA_K - tutulan.linear_velocity * TUTMA_C
		tutulan.apply_force(f * tutulan.mass / 10.0, tutulan.global_transform.basis * _tut_ofset)
	# parça bütçesi: en eski ölüleri sil
	var toplam := 0
	for k6 in kisiler: toplam += (k6 as Kisi).parca_listesi().size()
	if toplam > PARCA_LIMIT:
		for k7 in kisiler:
			if (k7 as Kisi).olu:
				(k7 as Kisi).sil()
				break


func _pres_alti() -> Array:
	var out: Array = []
	for k in kisiler:
		for p in (k as Kisi).parca_listesi():
			var rp := (p as Node3D).global_position
			if absf(rp.x - PRES_X) < 1.2 and absf(rp.z + 2.5) < 1.2 and rp.y < pres_y + 0.3:
				out.append(p)
	return out


func _pres_ez() -> void:
	var ezildi := false
	for p in _pres_alti():
		var k = (p as Node).get_meta("kisi")
		if is_instance_valid(k):
			k.ez(p)
			ezildi = true
			kan((p as Node3D).global_position + Vector3(0, 0.3, 0), 4.0)
			for i in 2:
				_iz(Vector3(PRES_X + randf_range(-1.8, 1.8), 0.27, -2.5 + randf_range(-1.8, 1.8)), randf_range(0.3, 0.8))
	ses("metal", pres.global_position, 3.0)
	if ezildi:
		ses("ezilme", pres.global_position, 4.0)
		sayac["ezilen"] += 1
		olay("EZİLDİ!")


func _top_ates() -> void:
	ses("metal", _top_namlu.global_position, 4.0)
	var ates_var := false
	for p in _alandaki_parcalar(top_alan):
		var rb := p as RigidBody3D
		rb.apply_central_impulse(Vector3(1, 0.35, 0).normalized() * rb.mass * 26.0)
		ates_var = true
	_patlama_efekti(_top_namlu.global_position + Vector3(1.2, 0.3, 0))
	if ates_var: olay("ATEŞLENDİ!")


# --- İnsan getir, olaylar -----------------------------------------------------------------------
func getir(pos: Vector3) -> void:
	var canli := kisiler.filter(func(k): return not (k as Kisi).olu).size()
	if canli >= EN_FAZLA_CANLI:
		olay("ODA DOLU · BİRİNİ BİTİR")
		return
	var k := Kisi.new()
	dunya.add_child(k)
	k.kur(self, pos)
	k.rotation.y = randf_range(-0.6, 0.6)
	kisiler.append(k)
	sayac["getirilen"] += 1


func oldu(_k: Kisi) -> void:
	sayac["olen"] += 1


func uzuv_koptu(_k: Kisi, yer: Vector3, _parca: Variant, ad: String) -> void:
	sayac["kopan"] += 1
	ses("kemik", yer, 2.0)
	ses("yumusak", yer, 0.0)
	kan(yer, 2.5)
	olay("BAŞ KOPTU!" if ad == "boyun" else "UZUV KOPTU!")


func olay(t: String) -> void:
	son_olay = t
	son_olay_t = 1.6


# --- Kan ve efektler ----------------------------------------------------------------------------
func puf() -> Texture2D:
	if _puf: return _puf
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.45, Color(1, 1, 1, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64; t.height = 64
	_puf = t
	return t


func _parcacik(parent: Node, pos: Vector3, renk: Color, adet: int, hiz: float, boy: float, omur: float, tek: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(boy, boy)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = renk
	m.albedo_texture = puf()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	p.amount = adet
	p.lifetime = omur
	p.one_shot = tek
	p.explosiveness = 1.0 if tek else 0.0
	p.spread = 60.0
	p.direction = Vector3.UP
	p.initial_velocity_min = hiz * 0.5
	p.initial_velocity_max = hiz
	p.gravity = Vector3(0, -12, 0)
	parent.add_child(p)
	if parent == dunya: p.global_position = pos
	else: p.position = pos
	p.emitting = true
	return p


func kan(pos: Vector3, siddet: float) -> void:
	var p := _parcacik(dunya, pos, Color(0.5, 0.0, 0.0, 0.95), int(clampf(12 + siddet * 10, 12, 60)), 3.0 + siddet, 0.12, 0.9, true)
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)
	for i in int(clampf(1 + siddet, 1, 4)):
		_iz(Vector3(pos.x + randf_range(-0.8, 0.8), 0.012, pos.z + randf_range(-0.8, 0.8)), randf_range(0.15, 0.45) * (0.7 + siddet * 0.2))


## Kopan uçtan 2,5 sn fışkıran kan.
func kan_fiskir(parca: RigidBody3D, yerel: Vector3) -> void:
	var p := _parcacik(parca, yerel, Color(0.55, 0.0, 0.0, 0.95), 26, 3.5, 0.09, 0.6, false)
	get_tree().create_timer(2.5).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)
	get_tree().create_timer(3.5).timeout.connect(func(): if is_instance_valid(p): p.queue_free())
	for i in 3:
		get_tree().create_timer(0.5 + i * 0.6).timeout.connect(func():
			if is_instance_valid(parca): _iz(Vector3(parca.global_position.x, 0.012, parca.global_position.z) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), randf_range(0.15, 0.35)))


func _iz(pos: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = 0.008; cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = mat(Color(0.35, 0.01, 0.01))
	dunya.add_child(mi)
	mi.global_position = pos
	izler.append(mi)
	if izler.size() > IZ_LIMIT:
		(izler.pop_front() as Node).queue_free()


func ates_efekti(parent: Node, offset: Vector3, olcek: float) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = offset
	var f := _parcacik(root, Vector3.ZERO, Color(1, 0.55, 0.15, 0.9), 24, 3.0 * olcek, 0.7 * olcek, 0.7, false)
	f.gravity = Vector3(0, 3, 0)
	f.spread = 15.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.5 * olcek
	(f.mesh.surface_get_material(0) as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.9, 0.4))
	g.set_color(1, Color(0.9, 0.15, 0.0, 0.0))
	f.color_ramp = g
	var s := _parcacik(root, Vector3(0, 0.8 * olcek, 0), Color(0.15, 0.13, 0.12, 0.5), 8, 1.5, 1.4 * olcek, 2.5, false)
	s.gravity = Vector3(0, 0.8, 0)
	s.spread = 12.0
	return root


func _patlama_efekti(pos: Vector3) -> void:
	var p := _parcacik(dunya, pos, Color(1, 0.7, 0.3, 0.9), 30, 6.0, 0.6, 0.5, true)
	(p.mesh.surface_get_material(0) as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func ses(tur: String, pos: Vector3, db := 0.0) -> void:
	var L: Array = _ses_dosya.get(tur, [])
	if L.is_empty():
		return
	var path: String = L[randi() % L.size()]
	if not _ses_cache.has(path):
		_ses_cache[path] = load(path)
	for ap in _ses_havuz:
		var a := ap as AudioStreamPlayer3D
		if not a.playing:
			a.stream = _ses_cache[path]
			a.global_position = pos
			a.volume_db = db
			a.pitch_scale = randf_range(0.9, 1.1)
			a.play()
			return


# --- Kamera ve dokunma --------------------------------------------------------------------------
func _process(_delta: float) -> void:
	# dikeyde yatay görüş sabit: odanın tamamı (16 m) kadraja girsin
	var dikey := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	kamera.keep_aspect = Camera3D.KEEP_WIDTH if dikey else Camera3D.KEEP_HEIGHT
	kamera.fov = 68.0 if dikey else 58.0
	var hedef := Vector3(0, 0.6, 0.0)
	var yaw := _yaw + (PI / 2 if dikey else 0.0)   # dikeyde odanın uzun kenarı ekranın dikeyine
	var pos := hedef + Vector3(sin(yaw), 0, cos(yaw)) * _mesafe * (0.55 if dikey else 1.0) + Vector3(0, _mesafe * (1.25 if dikey else 0.62), 0)
	kamera.global_position = pos
	kamera.look_at(hedef, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_dokunus[e.index] = e.position
			if _dokunus.size() == 1:
				_tut_basla(e.index, e.position)
			else:
				_birak()
				_iki_parmak = _iki_dist()
		else:
			_dokunus.erase(e.index)
			if e.index == _tut_idx:
				_birak()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		var onceki: Vector2 = _dokunus.get(d.index, d.position)
		_dokunus[d.index] = d.position
		if d.index == _tut_idx and tutulan:
			_tut_hedef_guncelle(d.position)
		elif _dokunus.size() >= 2:
			_yaw -= (d.position.x - onceki.x) * 0.004
			var yeni := _iki_dist()
			if _iki_parmak > 0.0:
				_mesafe = clampf(_mesafe * _iki_parmak / maxf(yeni, 1.0), 8.0, 22.0)
			_iki_parmak = yeni
		elif tutulan == null:
			_yaw -= (d.position.x - onceki.x) * 0.004


func _iki_dist() -> float:
	var v := _dokunus.values()
	return (v[0] as Vector2).distance_to(v[1]) if v.size() >= 2 else 0.0


func _tut_basla(idx: int, ekran: Vector2) -> void:
	var from := kamera.project_ray_origin(ekran)
	var dir := kamera.project_ray_normal(ekran)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 60.0)
	q.collision_mask = 2
	var hit := dunya.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not (hit["collider"] is RigidBody3D):
		return
	tutulan = hit["collider"]
	_tut_idx = idx
	_tut_ofset = tutulan.to_local(hit["position"])
	_tut_derinlik = from.distance_to(hit["position"])
	_tut_hedef = hit["position"] + Vector3(0, 0.6, 0)
	var k = tutulan.get_meta("kisi")
	if is_instance_valid(k): k.tutuluyor = true
	ses("yumusak", hit["position"], -6.0)


func _tut_hedef_guncelle(ekran: Vector2) -> void:
	var from := kamera.project_ray_origin(ekran)
	var dir := kamera.project_ray_normal(ekran)
	var p := from + dir * _tut_derinlik
	_tut_hedef = Vector3(clampf(p.x, -ODA.x / 2 + 0.6, ODA.x / 2 - 0.6), clampf(p.y, 0.3, ODA.y - 0.5), clampf(p.z, -ODA.z / 2 + 0.6, ODA.z / 2 - 0.6))


func _birak() -> void:
	if tutulan and is_instance_valid(tutulan):
		var k = tutulan.get_meta("kisi")
		if is_instance_valid(k): k.tutuluyor = false
	tutulan = null
	_tut_idx = -1


## Bot/test için: bir parçayı dünyadaki bir noktaya taşıyıp fırlat.
func tut_ve_at(parca: RigidBody3D, hedef: Vector3, hiz: Vector3) -> void:
	parca.global_position = hedef
	parca.linear_velocity = hiz
