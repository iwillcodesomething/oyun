class_name MeydanModule
extends RoundModule
## A7-G · Meydan: elle kurulmuş ~120×120 m tek meydan, yarı gerçekçi PBR, gerçek parçalara ayrılan yıkım.
## Çekirdek: tankla bina, heykel, araba ve tezgâh yıkmak. Siyaset yalnızca tabela/manşet mizahı.
## Kuzey = -Z. Bina cepheleri ±44 m çizgisinde, kaldırım 40–44, yol 32–40, meydan |x|,|z| < 32.

const SURE := 150
const AKTIF_MAX := 200          # aynı anda hareket eden parça sınırı (G9 parça bütçesi)
const TOPLAM_MAX := 1400        # sahnedeki toplam parça; aşılırsa en eski moloz silinir
const ARABA_PUAN := 120000
const HEYKEL_PUAN := 750000
const ESYA_PUAN := 2500
const MERMI_R := 4.5
const MERMI_GUC := 14.0
const CEPHE := 44.0

const SES := {
	"atis": ["shot_01", "shot_02"],
	"patlama": ["explosion"],
	"cokus": ["bfh1_rock_falling_01", "bfh1_rock_falling_02", "bfh1_rock_falling_03", "bfh1_rock_falling_04"],
	"tas": ["bfh1_rock_breaking_01", "bfh1_rock_breaking_02", "bfh1_rock_breaking_03", "bfh1_breaking_01", "bfh1_breaking_02"],
	"cam": ["bfh1_glass_breaking_01", "bfh1_glass_breaking_02", "bfh1_glass_breaking_03", "bfh1_glass_breaking_04", "bfh1_glass_breaking_05", "bfh1_glass_breaking_06"],
	"metal": ["bfh1_metal_hit_01", "bfh1_metal_hit_02", "bfh1_metal_hit_03", "bfh1_metal_falling_01", "bfh1_metal_falling_02"],
	"ahsap": ["bfh1_wood_breaking_01", "bfh1_wood_breaking_02", "bfh1_wood_breaking_03", "bfh1_wood_breaking_04"],
	"kalabalik": ["crowd_shouting"],
}

## Bina tabelaları ve çökünce çıkan manşetler (siyaset yalnız arka plan mizahı, G3).
const MANSET := {
	"BELEDİYE": "BELEDİYE KENTSEL DÖNÜŞÜME ERKEN BAŞLADI",
	"VERGİ DAİRESİ": "VERGİ DAİRESİ: BORCUNUZ SİLİNDİ",
	"BANKA": "BANKA FAİZ YERİNE MOLOZ VERİYOR",
	"NOTER": "NOTER YIKIMI ONAYLADI",
	"OTEL ABSÜRT": "OTEL ABSÜRT: TÜM ODALAR MANZARALI",
	"KIRAATHANE": "KIRAATHANEDE OKEY YARIDA KALDI",
	"TAPU": "TAPU KAYITLARI HAVADA",
	"PASAJ": "PASAJDA DEV İNDİRİM: BİNA DAHİL",
	"ECZANE": "NÖBETÇİ ECZANE NÖBETİ BIRAKTI",
	"POSTANE": "KARGONUZ DAĞITIMA ÇIKTI",
	"SİNEMA": "SİNEMADA SON SEANS",
	"HEYKEL": "EBEDİ BAŞKAN HEYKELİ GEÇİCİYMİŞ",
}

var world: Node3D
var sv: SubViewport
var svc: SubViewportContainer
var cam: Camera3D
var hud: MeydanHud
var tank: MeydanTank
var env: Environment
var gunes: DirectionalLight3D
var binalar: Array = []
var hedefler: Array = []        # {tip, govde: RigidBody3D, lib, puan, ad, r, ic}
var insanlar: Array = []
var puan := 0
var atis_sayisi := 0
var his_acik := false
var dusuk_grafik := false
var foto_xf := Transform3D()    # doluysa kamera sabit (görsel kapı betiği)
var foto_aktif := false
var stats := {"bina": 0, "araba": 0, "heykel": 0, "esya": 0, "dusen": 0}

var _built := false
var _ticks := 0
var _dur_ticks := SURE * 60
var _parca: Array = []          # [RigidBody3D, doğum zamanı]
var _mermiler: Array = []       # {n: Node3D, v: Vector3, t: float}
var _ses_havuz: Array = []
var _ses_i := 0
var _akis: Dictionary = {}
var _motor: AudioStreamPlayer3D
var _trauma := 0.0
var _cam_yaw := 0.0
var _zaman := 0.0
var _butce_t := 0.0
var _nisan_t := 0.0
var _ilk_cokus := false
var _kalabalik_caldi := false
var _rng := RandomNumberGenerator.new()
var _gecikmeli: Array = []      # [zaman, Callable]


func module_id() -> String:
	return "meydan"


func is_3d() -> bool:
	return true


func _on_start() -> void:
	_dur_ticks = int(rules.get(RULE_DURATION_SECONDS, SURE)) * 60
	_ticks = 0
	_rng.seed = 7
	if is_inside_tree() and not _built:
		_build()


func _ready() -> void:
	if not _built:
		_build()


func _on_step(_tick: int, _actions: int) -> void:
	_ticks += 1
	if _ticks >= _dur_ticks:
		finish()


func produce_score() -> Dictionary:
	var s := stats.duplicate()
	s["atis"] = atis_sayisi
	s["summary"] = "Hasar ₺%s\nYıkılan bina %d · Araba %d · Heykel %d · Atış %d" % [MeydanHud.para(puan), stats["bina"], stats["araba"], stats["heykel"], atis_sayisi]
	return {"score": puan, "stats": s}


func sure_metni() -> String:
	var k := maxi(0, (_dur_ticks - _ticks) / 60)
	return "%d:%02d" % [k / 60, k % 60]


func renderer_adi() -> String:
	return "%s · %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()]


# --- Kurulum ----------------------------------------------------------------------------------
func _build() -> void:
	_built = true
	svc = SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.size = get_viewport_rect().size
	add_child(svc)
	sv = SubViewport.new()
	sv.size = Vector2i(get_viewport_rect().size)
	sv.msaa_3d = Viewport.MSAA_2X
	sv.audio_listener_enable_3d = true
	sv.positional_shadow_atlas_size = 0
	svc.add_child(sv)
	get_viewport().size_changed.connect(func(): svc.size = get_viewport_rect().size)
	cam = Camera3D.new()
	cam.near = 0.2
	cam.far = 400.0
	sv.add_child(cam)
	cam.current = true
	_cevre()
	for k in SES:
		var liste: Array = []
		for ad in SES[k]:
			liste.append(load("res://assets/cc0/ses/%s.ogg" % ad))
		_akis[k] = liste
	for i in 16:
		var ap := AudioStreamPlayer3D.new()
		ap.unit_size = 18.0
		ap.max_distance = 260.0
		ap.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		sv.add_child(ap)
		_ses_havuz.append(ap)
	_dunya_kur()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = MeydanHud.new()
	hud.mod = self
	layer.add_child(hud)
	his_acik = bool(Save.setting("meydan_his", false))
	grafik_ayarla(bool(Save.setting("meydan_dusuk", false)), false)
	_kamera(1.0)


func _cevre() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/cc0/hdri/palermo_square_2k.hdr")
	pm.energy_multiplier = 1.0
	sky.sky_material = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, PI, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.8, 0.84)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.04
	we.environment = env
	sv.add_child(we)
	# HDRI güneşi: Blender'da yükseklik ~37°; gökyüzü 180° döndürüldü → güneş güney-batıdan, kamera arkasından.
	gunes = DirectionalLight3D.new()
	var sun_dir := Vector3(-0.359, 0.598, 0.716).normalized()
	gunes.light_color = Color(1.0, 0.95, 0.86)
	gunes.light_energy = 1.6
	gunes.shadow_enabled = true
	gunes.shadow_bias = 0.04
	gunes.shadow_normal_bias = 1.2
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gunes.directional_shadow_max_distance = 95.0
	gunes.directional_shadow_split_1 = 0.25
	gunes.light_angular_distance = 0.6
	sv.add_child(gunes)
	gunes.look_at_from_position(sun_dir * 10.0, Vector3.ZERO, Vector3.UP)


func _dunya_kur() -> void:
	world = Node3D.new()
	sv.add_child(world)
	binalar.clear()
	hedefler.clear()
	insanlar.clear()
	_parca.clear()
	_mermiler.clear()
	_zemin()
	_binalar()
	_meydan_esyalari()
	tank = MeydanTank.new()
	world.add_child(tank)
	tank.kur(self)
	tank.global_position = Vector3(0, 0.1, 6)
	_cam_yaw = 0.0
	for i in 16:
		var ins := MeydanInsan.new()
		world.add_child(ins)
		ins.kur(self, 100 + i)
		ins.global_position = Vector3(_rng.randf_range(-28, 28), 0, _rng.randf_range(-28, 26))
		if ins.global_position.distance_to(tank.global_position) < 8.0:
			ins.global_position.x += 12.0
		insanlar.append(ins)
	_motor = AudioStreamPlayer3D.new()
	var ms: AudioStream = load("res://assets/cc0/ses/machine_01.ogg")
	if ms is AudioStreamOggVorbis:
		(ms as AudioStreamOggVorbis).loop = true
	_motor.stream = ms
	_motor.volume_db = -14.0
	_motor.unit_size = 12.0
	tank.add_child(_motor)
	_motor.play()


func yeniden_kur() -> void:
	if world:
		world.queue_free()
	_dunya_kur()
	_ilk_cokus = false
	_kamera(1.0)


# --- Zemin --------------------------------------------------------------------------------------
func _duz(boyut: Vector2, merkez: Vector3, malz: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = boyut
	m.mesh = p
	m.material_override = malz
	m.position = merkez
	world.add_child(m)
	return m


func _kutu_mesh(boyut: Vector3, merkez: Vector3, malz: Material, ebeveyn: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boyut
	m.mesh = b
	m.material_override = malz
	m.position = merkez
	(ebeveyn if ebeveyn else world).add_child(m)
	return m


func _zemin() -> void:
	# Tek çarpışma: düz zemin (bordürler görsel; tank takılmasın).
	var zb := StaticBody3D.new()
	var zs := CollisionShape3D.new()
	var wb := WorldBoundaryShape3D.new()
	zs.shape = wb
	zb.add_child(zs)
	world.add_child(zb)
	_duz(Vector2(260, 260), Vector3.ZERO, MeydanVarlik.mat("asphalt_02", 260.0 / 3.5))
	_duz(Vector2(64, 64), Vector3(0, 0.012, 0), MeydanVarlik.mat("cobblestone_floor_04", 64.0 / 2.2))
	var kal := MeydanVarlik.mat("rectangular_paving", 1.0 / 2.0, true)
	var bord := MeydanVarlik.mat("concrete_floor_painted", 1.0 / 1.2, true, Color(0.82, 0.8, 0.76))
	# Kaldırımlar (40–44 arası, cephe önü) ve bordürler
	for yon in 4:
		var rot := Basis(Vector3.UP, yon * PI / 2.0)
		var uz := 96.0 if yon % 2 == 0 else 80.0
		_kutu_mesh(Vector3(uz, 0.14, 4.0), rot * Vector3(0, 0.07, -42.0), kal).basis = rot
		_kutu_mesh(Vector3(80.25, 0.16, 0.25), rot * Vector3(0, 0.08, -40.0), bord).basis = rot
		_kutu_mesh(Vector3(64.5, 0.1, 0.3), rot * Vector3(0, 0.05, -32.1), bord).basis = rot
	# Yol çizgileri (kesikli beyaz) ve yaya geçidi
	var boya := StandardMaterial3D.new()
	boya.albedo_color = Color(0.86, 0.85, 0.8)
	boya.roughness = 0.8
	for yon in 4:
		var rot := Basis(Vector3.UP, yon * PI / 2.0)
		for i in 12:
			var x := -33.0 + i * 6.0
			_kutu_mesh(Vector3(2.6, 0.02, 0.16), rot * Vector3(x, 0.012, -36.0), boya).basis = rot
	for i in 7:
		_kutu_mesh(Vector3(0.55, 0.02, 7.0), Vector3(-3.3 + i * 1.1, 0.013, 36.0), boya)
	# Rögar kapakları
	for p in [Vector3(-18, 0, -36), Vector3(14, 0, 36.5), Vector3(36, 0, 6), Vector3(-36.4, 0, -12)]:
		var r: Node3D = MeydanVarlik.secili("water_manhole_cover")["dugum"]
		world.add_child(r)
		r.position = p + Vector3(0, 0.01, 0)
	# Parçacık çarpışması: zemin (cam kırığı, moloz tanecikleri yere düşer)
	var pc := GPUParticlesCollisionBox3D.new()
	pc.size = Vector3(260, 2, 260)
	pc.position = Vector3(0, -1.0, 0)
	world.add_child(pc)


# --- Binalar ------------------------------------------------------------------------------------
func _binalar() -> void:
	# [ad, yön (0 kuzey, 1 doğu, 2 güney, 3 batı), cephe boyunca konum, genişlik, derinlik, kat, renk, doku]
	var liste := [
		["VERGİ DAİRESİ", 0, -25.5, 8, 6, 3, Color(0.86, 0.8, 0.68), "painted_plaster_wall"],
		["BELEDİYE", 0, 0.0, 12, 6, 4, Color(0.95, 0.88, 0.74), "plastered_stone_wall"],
		["BANKA", 0, 25.5, 8, 6, 4, Color(0.78, 0.82, 0.86), "grey_plaster"],
		["NOTER", 1, -26.0, 8, 6, 3, Color(0.93, 0.76, 0.6), "painted_plaster_wall"],
		["OTEL ABSÜRT", 1, 0.0, 10, 6, 4, Color(0.9, 0.9, 0.86), "grey_plaster"],
		["KIRAATHANE", 1, 26.0, 8, 6, 2, Color(1.0, 1.0, 1.0), "brick_wall_001"],
		["TAPU", 3, 26.0, 8, 6, 3, Color(0.88, 0.84, 0.74), "plastered_stone_wall"],
		["PASAJ", 3, 0.0, 10, 6, 3, Color(0.86, 0.7, 0.62), "painted_plaster_wall"],
		["ECZANE", 3, -26.0, 8, 6, 3, Color(0.8, 0.86, 0.8), "grey_plaster"],
		["POSTANE", 2, -25.5, 8, 6, 3, Color(0.92, 0.82, 0.62), "painted_plaster_wall"],
		["SİNEMA", 2, 25.5, 8, 6, 3, Color(0.82, 0.74, 0.72), "plastered_stone_wall"],
	]
	var i := 0
	for b in liste:
		var bina := MeydanBina.new()
		world.add_child(bina)
		var yon: int = b[1]
		var D: float = int(b[4]) * MeydanBina.P
		var rot := Basis(Vector3.UP, [0.0, -PI / 2.0, PI, PI / 2.0][yon])
		# yerel +Z cephe; kuzey sırası +Z'ye (meydana) bakar
		var yerel := Vector3(float(b[2]), 0, -(CEPHE + D / 2.0))
		bina.transform = Transform3D(rot, Basis(Vector3.UP, [0.0, -PI / 2.0, PI, PI / 2.0][yon]) * yerel)
		bina.kur(self, String(b[0]), int(b[3]), int(b[4]), int(b[5]), b[6], String(b[7]), 11 + i * 7)
		_tabela(bina)
		binalar.append(bina)
		i += 1


func _tabela(b: MeydanBina) -> void:
	var W := b.genis * MeydanBina.P
	var D := b.derin * MeydanBina.P
	var levha := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(minf(W - 1.0, b.ad.length() * 0.62 + 1.2), 0.75, 0.08)
	levha.mesh = lb
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.12, 0.14, 0.17) if b.ad != "BELEDİYE" else Color(0.55, 0.08, 0.08)
	lm.roughness = 0.5
	lm.metallic = 0.3
	levha.material_override = lm
	levha.position = Vector3(0, 3.35, D / 2.0 + 0.12)
	b.add_child(levha)
	var y := Label3D.new()
	y.text = b.ad
	y.font = preload("res://assets/fonts/Anton-Regular.ttf")
	y.font_size = 96
	y.pixel_size = 0.0052
	y.modulate = Color(0.97, 0.95, 0.88)
	y.outline_size = 0
	y.position = Vector3(0, 0, 0.05)
	y.shaded = false
	levha.add_child(y)
	b.ekler.append(levha)
	if b.ad == "BELEDİYE":
		# Pankart: kırmızı bez + yazı (mizah, G3)
		var bez := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(9.0, 1.3)
		bez.mesh = q
		var bm := MeydanVarlik.mat("fabric_pattern_05", 1.0, false, Color(0.75, 0.12, 0.1))
		bez.material_override = bm
		bez.position = Vector3(0, 8.9, D / 2.0 + 0.2)
		b.add_child(bez)
		var py := Label3D.new()
		py.text = "KENTSEL DÖNÜŞÜM 2047'DE BAŞLAYACAKTIR"
		py.font = preload("res://assets/fonts/Anton-Regular.ttf")
		py.font_size = 64
		py.pixel_size = 0.0046
		py.modulate = Color(1, 0.97, 0.9)
		py.position = Vector3(0, 0, 0.02)
		bez.add_child(py)
		b.ekler.append(bez)


# --- Meydan eşyaları ----------------------------------------------------------------------------
## Fizik eşyası: başta donuk (ucuz); patlama ya da tank çözer.
func _esya(model: String, adlar: Array, pos: Vector3, yaw: float, kutle: float, olcek := 1.0, ses_tip := "metal") -> RigidBody3D:
	var s := MeydanVarlik.secili(model, adlar, olcek)
	var rb := _govde_yap(s["dugum"], s["aabb"], kutle)
	world.add_child(rb)
	rb.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	rb.set_meta("ses", ses_tip)
	return rb


func _govde_yap(dugum: Node3D, ab: AABB, kutle: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.add_child(dugum)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = ab.size.max(Vector3.ONE * 0.06)
	cs.shape = bx
	cs.position = ab.get_center()
	rb.add_child(cs)
	rb.mass = kutle
	rb.collision_layer = 4
	rb.collision_mask = 1 | 2 | 4
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = ab.get_center()
	rb.add_to_group("meydan_esya")
	return rb


func _kutu_esya(boyut: Vector3, malz: Material, xf: Transform3D, kutle: float, ses_tip := "ahsap") -> RigidBody3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boyut
	m.mesh = b
	m.material_override = malz
	var rb := _govde_yap(m, AABB(-boyut / 2.0, boyut), kutle)
	rb.center_of_mass = Vector3.ZERO
	world.add_child(rb)
	rb.global_transform = xf
	rb.set_meta("ses", ses_tip)
	return rb


func _meydan_esyalari() -> void:
	# Heykel (kaide + parçalanabilir at heykeli), plaket
	var kaide_mat := MeydanVarlik.mat("plastered_stone_wall", 0.6, true, Color(0.9, 0.88, 0.82))
	var hp := Vector3(-13, 0, -10)
	var kb := StaticBody3D.new()
	world.add_child(kb)
	kb.position = hp
	_kutu_mesh(Vector3(4.6, 0.4, 3.4), Vector3(0, 0.2, 0), kaide_mat, kb)
	_kutu_mesh(Vector3(3.8, 1.6, 2.6), Vector3(0, 1.2, 0), kaide_mat, kb)
	var kcs := CollisionShape3D.new()
	var kbx := BoxShape3D.new()
	kbx.size = Vector3(4.6, 2.0, 3.4)
	kcs.shape = kbx
	kcs.position = Vector3(0, 1.0, 0)
	kb.add_child(kcs)
	var pl := Label3D.new()
	pl.text = "EBEDİ BAŞKAN\n(GEÇİCİ)"
	pl.font = preload("res://assets/fonts/Anton-Regular.ttf")
	pl.font_size = 64
	pl.pixel_size = 0.004
	pl.modulate = Color(0.72, 0.55, 0.25)
	pl.position = Vector3(0, 1.25, 1.32)
	kb.add_child(pl)
	_hedef("heykel", "res://assets/cc0/frac/heykel_butun.glb", "res://assets/cc0/frac/heykel_kirik.glb", 1.7,
		hp + Vector3(0, 2.0, 0), PI * 0.15, 6000.0, HEYKEL_PUAN, "HEYKEL", MeydanVarlik.mat("plastered_stone_wall", 0.8, true, Color(0.5, 0.45, 0.38)))
	# Arabalar: yol kenarına park
	var araba_ic := MeydanVarlik.mat("green_metal_rust", 1.2, true, Color(0.45, 0.45, 0.47))
	for a in [[Vector3(-22, 0, -38.6), PI / 2.0], [Vector3(-12, 0, -38.6), PI / 2.0], [Vector3(14, 0, -38.6), -PI / 2.0],
			[Vector3(38.6, 0, -14), 0.0], [Vector3(38.6, 0, 12), PI], [Vector3(-38.6, 0, 16), 0.0],
			[Vector3(-38.6, 0, -6), PI], [Vector3(8, 0, 38.6), PI / 2.0], [Vector3(29, 0, 29), PI * 0.25]]:
		_hedef("araba", "res://assets/cc0/frac/araba_butun.glb", "res://assets/cc0/frac/araba_kirik.glb", 1.0,
			a[0], a[1], 1200.0, ARABA_PUAN, "", araba_ic)
	# Pazar tezgâhları (doğu yarısı)
	var t := 0
	for p in [Vector3(14, 0, -14), Vector3(20, 0, -14), Vector3(14, 0, -6), Vector3(20, 0, -6), Vector3(14, 0, 2)]:
		_tezgah(p, PI if t % 2 == 1 else 0.0, t)
		t += 1
	# Sokak lambaları (kaldırım kenarı) ve banklar
	for yon in 4:
		var rot := Basis(Vector3.UP, yon * PI / 2.0)
		for i in 7:
			var x := -36.0 + i * 12.0
			_esya("street_lamp_01", [], rot * Vector3(x, 0.14, -40.6), yon * PI / 2.0, 180.0, 1.15)
	for b in [[Vector3(-6, 0, -26), 0.0], [Vector3(6, 0, -26), 0.0], [Vector3(-26, 0, 4), PI / 2.0], [Vector3(-26, 0, 12), PI / 2.0],
			[Vector3(-4, 0, 26), PI], [Vector3(4, 0, 26), PI]]:
		_esya("painted_wooden_bench", [], b[0], b[1], 40.0, 1.0, "ahsap")
	for p in [Vector3(-9, 0, -26), Vector3(9, 0, -26), Vector3(-26, 0, 0), Vector3(-26, 0, 16), Vector3(26, 0, 20), Vector3(-30, 0, -30), Vector3(30, 0, -30)]:
		_esya("potted_plant_01", [], p, 0.0, 60.0, 1.3, "tas")
	for p in [Vector3(-26, 0, -26), Vector3(10, 0, 26), Vector3(26, 0, 26), Vector3(-29, 0, 28)]:
		_esya("planter_box_01", [], p, 0.0, 80.0, 2.2, "tas")
	for p in [Vector3(-7.5, 0, -27), Vector3(7.5, 0, 25), Vector3(-26, 0, 8), Vector3(27, 0, -20)]:
		_esya("metal_trash_can", ["metal_trash_can", "metal_trash_can_handle_left", "metal_trash_can_handle_right"], p, 0.0, 25.0)
	for p in [Vector3(-4, 0, -40.4), Vector3(22, 0, -40.4), Vector3(40.4, 0, 20), Vector3(-40.4, 0, -20)]:
		_esya("fire_hydrant", ["fire_hydrant", "fire_hydrant_cap_01", "fire_hydrant_cap_02", "fire_hydrant_cap_03", "fire_hydrant_chain"], p, 0.0, 60.0)
	for p in [Vector3(9.5, 0, -41.4), Vector3(41.4, 0, -4), Vector3(-41.4, 0, 9)]:
		_esya("utility_box_01", [], p, 0.0, 70.0, 1.1)
	# Belediye önü beton bariyerler
	for i in 5:
		_esya("concrete_road_barrier", [], Vector3(-8.0 + i * 4.0, 0, -33.5), 0.0, 900.0, 1.2, "tas")
	# Kıraathane önü masalar
	for i in 3:
		_esya("outdoor_table_chair_set_01", [], Vector3(40.8, 0.14, 21.0 + i * 2.4), PI / 2.0, 30.0, 1.0, "ahsap")
	# Fıçılar, çöp torbaları, sandıklar
	for p in [Vector3(-30, 0, -22), Vector3(-29.2, 0, -21.4), Vector3(30, 0, 8)]:
		_esya("barrel_03", [], p, 0.0, 70.0)
	for p in [Vector3(-27, 0, -27.5), Vector3(-27.6, 0, -26.8), Vector3(28, 0, -27.2)]:
		_esya("trashbag", [], p, _rng.randf() * TAU, 8.0, 1.0, "ahsap")


## Parçalanabilir hedef (heykel, araba): bütün model donuk RigidBody; vurulunca kırık kütüphanesi saçılır.
func _hedef(tip: String, butun: String, kirik: String, olcek: float, pos: Vector3, yaw: float, kutle: float, p: int, ad: String, ic: Material) -> void:
	var kok: Node3D = MeydanVarlik.glb(butun).instantiate()
	var lib := MeydanVarlik.parcali(kirik, olcek)
	var ab: AABB = MeydanVarlik.parcali(butun, olcek)["aabb"]
	kok.scale = Vector3.ONE * olcek
	var rb := _govde_yap(kok, ab, kutle)
	rb.remove_from_group("meydan_esya")
	world.add_child(rb)
	# Taban yere, yatay merkez pos'a
	var merkez := Vector3(ab.get_center().x, ab.position.y, ab.get_center().z)
	var bas := Basis(Vector3.UP, yaw)
	rb.global_transform = Transform3D(bas, pos - bas * merkez)
	var h := {"tip": tip, "govde": rb, "lib": lib, "puan": p, "ad": ad, "r": ab.size.length() * 0.45, "ic": ic, "canli": true}
	rb.set_meta("hedef", h)
	hedefler.append(h)


## Tezgâh: tahta tezgâh (tek tek tahtalar), tente, direkler, kasalar, meyve ve bir propan tüpü.
func _tezgah(p: Vector3, yaw: float, i: int) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var tahta := MeydanVarlik.mat("brown_planks_05", 1.0 / 1.6, true)
	var cizgili := MeydanVarlik.mat("fabric_pattern_05", 0.5, true, [Color(0.85, 0.2, 0.15), Color(0.2, 0.45, 0.75), Color(0.9, 0.7, 0.2)][i % 3])
	var xf := func(v: Vector3, r := Basis.IDENTITY) -> Transform3D: return Transform3D(bas * r, p + bas * v)
	for k in 5:   # üst tahtalar
		_kutu_esya(Vector3(2.4, 0.06, 0.17), tahta, xf.call(Vector3(0, 0.93, -0.36 + k * 0.18)), 6.0)
	for k in 5:   # ön kaplama
		_kutu_esya(Vector3(0.47, 0.86, 0.05), tahta, xf.call(Vector3(-0.96 + k * 0.48, 0.45, 0.44)), 5.0)
	for sx in [-1.12, 1.12]:
		for sz in [-0.4, 0.4]:
			_kutu_esya(Vector3(0.08, 0.9, 0.08), tahta, xf.call(Vector3(sx, 0.45, sz)), 3.0)
		_kutu_esya(Vector3(0.07, 2.4, 0.07), tahta, xf.call(Vector3(sx, 1.2, -0.75)), 4.0)
		_kutu_esya(Vector3(0.07, 2.0, 0.07), tahta, xf.call(Vector3(sx, 1.0, 1.05)), 4.0)
	_kutu_esya(Vector3(2.7, 0.04, 2.0), cizgili, xf.call(Vector3(0, 2.25, 0.15), Basis(Vector3.RIGHT, 0.2)), 8.0, "ahsap")
	for k in 2:
		var kasa := _esya("wooden_crate_01", [], p + bas * Vector3(-0.55 + k * 1.1, 0.96, 0), yaw, 6.0, 1.0, "ahsap")
		kasa.set_meta("tezgah", true)
		if k == 0:
			_esya("bananas", ["bananas_bunch"], p + bas * Vector3(-0.6, 1.3, 0), yaw, 1.0, 1.6, "ahsap")
		else:
			for e in 4:
				_esya("food_apple_01", [], p + bas * Vector3(0.35 + (e % 2) * 0.22, 1.3, -0.08 + (e / 2) * 0.18), 0.0, 0.4, 1.5, "ahsap")
	for k in 2:
		_esya("plastic_crate_01", [], p + bas * Vector3(-0.8 + k * 0.5, 0, -1.2), yaw, 3.0, 1.2, "metal")
	var tup := _esya("propane_tank", [], p + bas * Vector3(1.5, 0, -0.6), 0.0, 20.0, 1.2)
	tup.set_meta("tup", true)


# --- Döngü --------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if world == null or tank == null:
		return
	_zaman += delta
	# Joystick → kamera yönüne göre dünya yönü
	var j: Vector2 = hud.joy if hud else Vector2.ZERO
	var ileri := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
	var sag := Vector3(cos(_cam_yaw), 0, -sin(_cam_yaw))
	tank.hedef_yon = sag * j.x + ileri * -j.y
	_nisan_t -= delta
	if _nisan_t <= 0.0:
		_nisan_t = 0.15
		tank.nisan = _nisan_sec()
	if _motor:
		var hiz := Vector2(tank.velocity.x, tank.velocity.z).length()
		_motor.pitch_scale = 0.8 + hiz / MeydanTank.HIZ * 0.5
		_motor.volume_db = -16.0 + hiz / MeydanTank.HIZ * 6.0
	_kamera(delta)
	var kalan: Array = []
	for g in _gecikmeli:
		if _zaman >= float(g[0]):
			(g[1] as Callable).call()
		else:
			kalan.append(g)
	_gecikmeli = kalan
	_butce_t -= delta
	if _butce_t <= 0.0:
		_butce_t = 0.3
		_butce()


func _kamera(delta: float) -> void:
	if cam == null or tank == null:
		return
	var v := get_viewport_rect().size
	cam.keep_aspect = Camera3D.KEEP_WIDTH if v.y > v.x else Camera3D.KEEP_HEIGHT
	cam.fov = 74.0 if v.y > v.x else 58.0
	if foto_aktif:
		cam.global_transform = foto_xf
		return
	_cam_yaw = lerp_angle(_cam_yaw, tank.rotation.y, minf(1.0, delta * 2.2))
	var bas := Basis(Vector3.UP, _cam_yaw)
	var hedef := tank.global_position + bas * Vector3(0, 9.5, 15.5)
	cam.global_position = cam.global_position.lerp(hedef, minf(1.0, delta * 6.0)) if delta < 0.5 else hedef
	cam.look_at(tank.global_position + bas * Vector3(0, 3.2, -16.0), Vector3.UP)
	_trauma = maxf(0.0, _trauma - delta * 1.6)
	if his_acik and _trauma > 0.0:
		var s := _trauma * _trauma
		cam.rotation += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1) * 0.5) * 0.03 * s


## Tank önündeki en uygun hedef: kamera yönüne açısı + uzaklık. Bina için en yakın sağlam panel.
func _nisan_sec() -> Vector3:
	var bas := tank.global_position + Vector3(0, 2.0, 0)
	var ileri := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
	var en := Vector3.INF
	var en_s := 1e9
	var adaylar: Array = []
	for b in binalar:
		var bb := b as MeydanBina
		if not bb.cokuk:
			adaylar.append(bb.nisan_noktasi(bas))
	for h in hedefler:
		if h["canli"]:
			adaylar.append((h["govde"] as RigidBody3D).global_transform * (h["govde"] as RigidBody3D).center_of_mass)
	for p in adaylar:
		var pp := p as Vector3
		if pp == Vector3.INF:
			continue
		var d := pp - bas
		var yatay := Vector3(d.x, 0, d.z)
		var mesafe := yatay.length()
		if mesafe < 4.0 or mesafe > 95.0:
			continue
		var aci := rad_to_deg(ileri.angle_to(yatay.normalized()))
		if aci > 40.0:
			continue
		var s := aci * 1.6 + mesafe * 0.35
		if s < en_s:
			en_s = s
			en = pp
	return en


func _physics_process(delta: float) -> void:
	if _mermiler.is_empty() or world == null:
		return
	var space := world.get_world_3d().direct_space_state
	var kalan: Array = []
	for m in _mermiler:
		var n := m["n"] as Node3D
		var v: Vector3 = m["v"]
		v.y -= 4.0 * delta
		var a := n.global_position
		var b := a + v * delta
		var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 4)
		q.exclude = [tank.get_rid()]
		var hit := space.intersect_ray(q)
		m["t"] = float(m["t"]) + delta
		if not hit.is_empty() or float(m["t"]) > 1.6 or b.y < 0.0:
			var p: Vector3 = hit["position"] if not hit.is_empty() else b
			n.queue_free()
			patlama(p, MERMI_R, MERMI_GUC)
			continue
		m["v"] = v
		n.global_position = b
		n.look_at(b + v, Vector3.UP)
		kalan.append(m)
	_mermiler = kalan


# --- HUD / tank geri çağrıları ------------------------------------------------------------------
func ates_bas() -> void:
	if tank and tank.ates():
		atis_sayisi += 1
		ses("atis", tank.namlu_ucu.global_position, 2.0)
		_namlu_alevi(tank.namlu_ucu.global_position)


func mermi_at(bas: Vector3, hiz: Vector3, _sahip: Node) -> void:
	var n := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.09
	c.height = 1.6
	n.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.5)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.3)
	m.emission_energy_multiplier = 6.0
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.rotation_degrees.x = 90
	var kap := Node3D.new()
	kap.add_child(n)
	n.rotation = Vector3(-PI / 2.0, 0, 0)
	world.add_child(kap)
	kap.global_position = bas
	_mermiler.append({"n": kap, "v": hiz, "t": 0.0})


func puan_ekle(n: int, _p: Vector3) -> void:
	puan += n


func mansette(ad: String) -> void:
	stats["bina"] += 1
	if hud:
		hud.manset(MANSET.get(ad, ad + " YERLE BİR"))


func insan_dustu(_i: Node) -> void:
	stats["dusen"] += 1


## Tank bir eşyaya çarptı: hızlıysa araba/heykel parçalanır.
func carpti(rb: RigidBody3D) -> void:
	if rb.has_meta("hedef") and Vector2(tank.velocity.x, tank.velocity.z).length() > 5.0:
		_parcala(rb.get_meta("hedef"), tank.global_position, 8.0)
	elif not rb.has_meta("vuruldu"):
		rb.set_meta("vuruldu", true)
		puan += ESYA_PUAN
		ses(String(rb.get_meta("ses", "metal")), rb.global_position, -4.0)


func grafik_ayarla(dusuk: bool, kaydet := true) -> void:
	dusuk_grafik = dusuk
	if gunes:
		gunes.shadow_enabled = not dusuk
	if sv:
		sv.scaling_3d_scale = 0.72 if dusuk else 1.0
		sv.msaa_3d = Viewport.MSAA_DISABLED if dusuk else Viewport.MSAA_2X
	if env:
		env.glow_enabled = not dusuk
		env.fog_enabled = not dusuk
	if kaydet:
		Save.set_setting("meydan_dusuk", dusuk)


# --- Yıkım --------------------------------------------------------------------------------------
func patlama(p: Vector3, r: float, guc: float) -> void:
	var ilk := not _ilk_cokus and atis_sayisi >= 1
	if ilk:
		r *= 1.6
	_trauma = minf(1.0, _trauma + 0.6)
	var kazanc := 0
	var en_yakin: MeydanBina = null
	var en_d := 1e9
	for b in binalar:
		var bb := b as MeydanBina
		var d := _bina_mesafe(bb, p)
		if d < r + 2.0:
			kazanc += bb.vur(p, r, guc)
			if d < en_d:
				en_d = d
				en_yakin = bb
	# İlk vuruş: hedeflenen bina gösterişli biçimde çöker (G11)
	if ilk and en_yakin != null and en_d < 6.0:
		_ilk_cokus = true
		kazanc += en_yakin.cok()
	puan += kazanc
	for h in hedefler.duplicate():
		if not h["canli"]:
			continue
		var rb := h["govde"] as RigidBody3D
		var c := rb.global_transform * rb.center_of_mass
		if c.distance_to(p) < r + float(h["r"]):
			_parcala(h, p, guc)
			if ilk: _ilk_cokus = true
	var tuplar: Array = []
	for e in get_tree().get_nodes_in_group("meydan_esya"):
		var rb := e as RigidBody3D
		if rb == null or not rb.is_inside_tree():
			continue
		var d := rb.global_position.distance_to(p)
		if d < r * 2.4:
			_itki(rb, p, guc * (1.0 - d / (r * 2.4)) + 2.0)
			if not rb.has_meta("vuruldu"):
				rb.set_meta("vuruldu", true)
				puan += ESYA_PUAN
				stats["esya"] += 1
			if rb.has_meta("tup") and d < r * 1.3:
				tuplar.append(rb)
	for pr in _parca:
		var rb := pr[0] as RigidBody3D
		if is_instance_valid(rb) and rb.global_position.distance_to(p) < r * 1.6:
			_itki(rb, p, guc * 0.6)
	for ins in insanlar:
		(ins as MeydanInsan).patlama(p, r * 1.4)
	for t in tuplar:
		var tp := (t as RigidBody3D).global_position
		t.remove_meta("tup")
		_gecikmeli.append([_zaman + 0.25 + randf() * 0.2, func():
			if is_instance_valid(t):
				(t as Node).queue_free()
			patlama(tp + Vector3(0, 0.4, 0), 3.6, 11.0)])
	_patlama_efekt(p, r)
	ses("patlama", p, 4.0)
	ses("tas", p, 0.0)
	if not _kalabalik_caldi:
		_kalabalik_caldi = true
		ses("kalabalik", Vector3(0, 1, 0), -6.0)


func _bina_mesafe(b: MeydanBina, p: Vector3) -> float:
	var yerel := b.global_transform.affine_inverse() * p
	var W := b.genis * MeydanBina.P / 2.0
	var D := b.derin * MeydanBina.P / 2.0
	var H := b.kat * MeydanBina.SIRA_KAT * MeydanBina.P
	var q := Vector3(clampf(yerel.x, -W, W), clampf(yerel.y, 0.0, H), clampf(yerel.z, -D, D))
	return q.distance_to(yerel)


func _itki(rb: RigidBody3D, p: Vector3, guc: float) -> void:
	if rb.freeze:
		rb.freeze = false
	var c := rb.global_transform * rb.center_of_mass
	var yon := (c - p)
	yon.y = maxf(yon.y, 0.0)
	yon = (yon.normalized() + Vector3.UP * 0.5).normalized()
	var hiz := guc * (0.7 + randf() * 0.5)
	rb.linear_velocity += yon * hiz
	rb.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * hiz * 0.4
	rb.sleeping = false


func _parcala(h: Dictionary, kaynak: Vector3, guc: float) -> void:
	if not h["canli"]:
		return
	h["canli"] = false
	var rb := h["govde"] as RigidBody3D
	var xf := rb.global_transform
	rb.queue_free()
	hedefler.erase(h)
	parca_dok(h["lib"], xf, null, h["ic"], kaynak, guc * 0.8)
	puan += int(h["puan"])
	var c := xf * (h["lib"]["aabb"] as AABB).get_center()
	if h["tip"] == "araba":
		stats["araba"] += 1
		ses("metal", c, 2.0)
		ses("cam", c, -2.0)
		cam_kir(c + Vector3(0, 0.5, 0))
		_ates(c + Vector3(0, 0.3, 0), 1.2, 7.0)
	else:
		stats["heykel"] += 1
		ses("tas", c, 4.0)
		ses("cokus", c, 2.0)
		toz_bulutu(c, 6.0)
		if hud: hud.manset(MANSET["HEYKEL"])


## Önceden parçalanmış kütüphaneden parçaları dünyaya döker. dis/ic null ise parçanın kendi malzemesi.
func parca_dok(lib: Dictionary, dunya: Transform3D, dis: Material, ic: Material, kaynak: Vector3, guc: float) -> void:
	var parcalar: Array = lib["parcalar"]
	var n := parcalar.size()
	var aktif := _aktif_sayisi()
	if aktif > AKTIF_MAX * 0.75:
		n = mini(n, 3)
	elif aktif > AKTIF_MAX * 0.5:
		n = mini(n, 5)
	for i in n:
		var pr: Dictionary = parcalar[i]
		var rb := RigidBody3D.new()
		var mi := MeshInstance3D.new()
		var mesh: ArrayMesh = pr["mesh"]
		mi.mesh = mesh
		for s in mesh.get_surface_count():
			var sm := mesh.surface_get_material(s)
			var is_ic := sm != null and sm.resource_name == "ic"
			if is_ic and ic != null:
				mi.set_surface_override_material(s, ic)
			elif not is_ic and dis != null:
				mi.set_surface_override_material(s, dis)
		if dusuk_grafik:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = pr["sekil"]
		rb.add_child(cs)
		rb.mass = float(pr["kutle"])
		rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		rb.center_of_mass = pr["merkez"]
		rb.collision_layer = 4
		rb.collision_mask = 1 | 2 | 4
		rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		rb.can_sleep = true
		rb.linear_damp = 0.05
		rb.angular_damp = 0.4
		world.add_child(rb)
		rb.global_transform = dunya
		var c := dunya * (pr["merkez"] as Vector3)
		var yon := (c - kaynak)
		yon = (yon.normalized() + Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.6), randf_range(-0.3, 0.3))).normalized()
		rb.linear_velocity = yon * guc * randf_range(0.45, 1.1)
		rb.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * guc * 0.35
		_parca.append([rb, _zaman])
	_toz(dunya.origin, 1.0)
	if _parca.size() > TOPLAM_MAX:
		var fazla := _parca.size() - TOPLAM_MAX
		for k in fazla:
			var eski := _parca[k][0] as RigidBody3D
			if is_instance_valid(eski):
				eski.queue_free()
		_parca = _parca.slice(fazla)


func _aktif_sayisi() -> int:
	var n := 0
	for pr in _parca:
		var rb := pr[0] as RigidBody3D
		if is_instance_valid(rb) and not rb.freeze:
			n += 1
	return n


## Parça bütçesi: duran parçalar dondurulur (statik, ucuz); aktif sayı sınırı aşılırsa en eskiler dondurulur.
func _butce() -> void:
	var aktif: Array = []
	var temiz: Array = []
	for pr in _parca:
		var rb := pr[0] as RigidBody3D
		if not is_instance_valid(rb):
			continue
		if rb.global_position.y < -8.0:
			rb.queue_free()
			continue
		temiz.append(pr)
		if rb.freeze:
			continue
		var yas := _zaman - float(pr[1])
		if yas > 1.2 and (rb.sleeping or (rb.linear_velocity.length() < 0.25 and rb.angular_velocity.length() < 0.4) or yas > 9.0):
			rb.freeze = true
		else:
			aktif.append(rb)
	_parca = temiz
	var fazla := aktif.size() - AKTIF_MAX
	for i in maxi(0, fazla):
		(aktif[i] as RigidBody3D).freeze = true


func cam_kir(p: Vector3) -> void:
	_kiriklar(p, 26, Color(0.75, 0.85, 0.9, 0.85), 0.09, 5.0, true)
	ses("cam", p, -3.0)


func serbest_birak(n: Node3D, kaynak: Vector3, guc: float, kutle: float) -> void:
	if not is_instance_valid(n):
		return
	var xf := n.global_transform
	var ab := AABB(Vector3(-0.6, 0, -0.1), Vector3(1.2, 1.45, 0.2))
	n.get_parent().remove_child(n)
	var rb := RigidBody3D.new()
	rb.add_child(n)
	n.transform = Transform3D(xf.basis, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = ab.size
	cs.shape = bx
	cs.position = ab.get_center()
	rb.add_child(cs)
	rb.mass = kutle
	rb.collision_layer = 4
	rb.collision_mask = 1 | 2 | 4
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	world.add_child(rb)
	rb.global_position = xf.origin
	_itki(rb, kaynak, guc)
	_parca.append([rb, _zaman])
	ses("metal", xf.origin, -2.0)


## Döşeme/çatı/levha: gecikmeyle yerçekimi gibi hızlanarak düşer, hafif yatar; yere değince toz.
func dosemeyi_dusur(m: Node3D, gecikme: float) -> void:
	if not is_instance_valid(m):
		return
	var y0 := m.global_position.y
	var hedef_y := 0.25 + randf() * 0.6
	var sure := sqrt(2.0 * maxf(0.5, y0 - hedef_y) / 9.8)
	var tw := m.create_tween()
	tw.tween_interval(gecikme)
	tw.tween_property(m, "global_position:y", hedef_y, sure).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "rotation", m.rotation + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), sure)
	tw.tween_callback(func():
		_toz(Vector3(m.global_position.x, 0.5, m.global_position.z), 2.5)
		ses("cokus", m.global_position, 0.0))


## Yüksek duvar: yerin içine çöker (toz bulutu arkasında).
func duvari_cokert(m: Node3D, gecikme: float, yukseklik: float) -> void:
	if not is_instance_valid(m):
		return
	var tw := m.create_tween()
	tw.tween_interval(gecikme)
	tw.tween_property(m, "position:y", m.position.y - yukseklik, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): m.visible = false)


func ses(tip: String, p: Vector3, db := 0.0) -> void:
	if not _akis.has(tip) or _ses_havuz.is_empty():
		return
	var liste: Array = _akis[tip]
	var ap := _ses_havuz[_ses_i] as AudioStreamPlayer3D
	_ses_i = (_ses_i + 1) % _ses_havuz.size()
	ap.stream = liste[randi() % liste.size()]
	ap.global_position = p
	ap.volume_db = db
	ap.pitch_scale = randf_range(0.9, 1.08)
	ap.play()


# --- Parçacıklar --------------------------------------------------------------------------------
func _parcacik(p: Vector3, miktar: int, omur: float, malz: Material, mesh: Mesh, pm: ParticleProcessMaterial) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.one_shot = true
	g.explosiveness = 0.92
	g.amount = maxi(2, int(miktar * (0.5 if dusuk_grafik else 1.0)))
	g.lifetime = omur
	g.process_material = pm
	g.draw_pass_1 = mesh
	g.material_override = malz
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 50, 60))
	world.add_child(g)
	g.global_position = p
	g.emitting = true
	get_tree().create_timer(omur + 0.5, false).timeout.connect(g.queue_free)
	return g


func _billboard(renk: Color, katki: bool, isik := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = MeydanVarlik.duman()
	m.albedo_color = renk
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if katki else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if katki:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if isik > 0.0:
		m.emission_enabled = true
		m.emission = renk
		m.emission_energy_multiplier = isik
	m.disable_receive_shadows = true
	return m


func _quad(s: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	return q


func _patlama_efekt(p: Vector3, r: float) -> void:
	# Ateş topu
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(0, 2.5, 0)
	pm.damping_min = 4.0
	pm.damping_max = 7.0
	pm.scale_min = 1.6
	pm.scale_max = 3.2
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4)); sc.add_point(Vector2(0.25, 1.0)); sc.add_point(Vector2(1, 0.6))
	pm.scale_curve = _ct(sc)
	pm.color_ramp = _gt([Color(1, 0.95, 0.7, 1), Color(1, 0.55, 0.15, 0.9), Color(0.5, 0.15, 0.05, 0.0)])
	_parcacik(p, 22, 0.75, _billboard(Color(1, 0.6, 0.25), true, 2.0), _quad(1.0), pm)
	# Duman
	var dm := ParticleProcessMaterial.new()
	dm.direction = Vector3.UP
	dm.spread = 60.0
	dm.initial_velocity_min = 1.5
	dm.initial_velocity_max = 4.5
	dm.gravity = Vector3(0.4, 1.2, 0)
	dm.damping_min = 1.0
	dm.damping_max = 2.0
	dm.scale_min = 2.5
	dm.scale_max = 4.5
	var dsc := Curve.new()
	dsc.add_point(Vector2(0, 0.5)); dsc.add_point(Vector2(1, 1.6))
	dm.scale_curve = _ct(dsc)
	dm.color_ramp = _gt([Color(0.2, 0.18, 0.16, 0.0), Color(0.22, 0.2, 0.18, 0.85), Color(0.45, 0.42, 0.38, 0.0)])
	_parcacik(p + Vector3(0, 0.5, 0), 18, 4.5, _billboard(Color(1, 1, 1), false), _quad(1.0), dm)
	# Kıvılcımlar
	var km := ParticleProcessMaterial.new()
	km.direction = Vector3.UP
	km.spread = 85.0
	km.initial_velocity_min = 8.0
	km.initial_velocity_max = 22.0
	km.gravity = Vector3(0, -14, 0)
	km.scale_min = 0.6
	km.scale_max = 1.0
	km.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
	km.collision_bounce = 0.3
	km.collision_friction = 0.4
	var km_m := StandardMaterial3D.new()
	km_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km_m.albedo_color = Color(1, 0.75, 0.35)
	km_m.emission_enabled = true
	km_m.emission = Color(1, 0.6, 0.2)
	km_m.emission_energy_multiplier = 5.0
	km_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var kq := QuadMesh.new()
	kq.size = Vector2(0.07, 0.07)
	_parcacik(p, 50, 1.4, km_m, kq, km)
	# Moloz tanecikleri
	_kiriklar(p, 30, Color(0.55, 0.5, 0.45, 1), 0.16, 9.0, false)
	# Işık parlaması (nokta ışığı; tam ekran flaş değil)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.7, 0.35)
	l.light_energy = 9.0
	l.omni_range = r * 4.0
	l.shadow_enabled = false
	world.add_child(l)
	l.global_position = p + Vector3(0, 1.0, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)
	# Yanık izi
	var dc := Decal.new()
	dc.size = Vector3(r * 1.6, 2.0, r * 1.6)
	dc.texture_albedo = MeydanVarlik.duman()
	dc.modulate = Color(0.05, 0.04, 0.035, 0.85)
	world.add_child(dc)
	dc.global_position = Vector3(p.x, maxf(0.0, p.y - 0.5), p.z)
	_ates(p, 0.6, 2.5)


func _kiriklar(p: Vector3, n: int, renk: Color, boy: float, hiz: float, cam_mi: bool) -> void:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 75.0
	pm.initial_velocity_min = hiz * 0.4
	pm.initial_velocity_max = hiz
	pm.gravity = Vector3(0, -12, 0)
	pm.angular_velocity_min = -400
	pm.angular_velocity_max = 400
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
	pm.collision_bounce = 0.25
	pm.collision_friction = 0.6
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	if cam_mi:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic = 0.8
		m.roughness = 0.05
	else:
		m.albedo_texture = load(MeydanVarlik.TEX + "plastered_stone_wall/plastered_stone_wall_diff_1k.jpg")
		m.roughness = 0.9
	var b := BoxMesh.new()
	b.size = Vector3(boy, boy * (0.15 if cam_mi else 0.7), boy * 0.8)
	_parcacik(p, n, 2.6, m, b, pm)


func toz_bulutu(p: Vector3, boyut: float) -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(boyut * 0.5, 1.0, boyut * 0.4)
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0.3, 0.6, 0)
	pm.damping_min = 0.6
	pm.damping_max = 1.4
	pm.scale_min = 4.0
	pm.scale_max = 8.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4)); sc.add_point(Vector2(1, 1.8))
	pm.scale_curve = _ct(sc)
	pm.color_ramp = _gt([Color(0.62, 0.58, 0.52, 0.0), Color(0.62, 0.58, 0.52, 0.9), Color(0.7, 0.67, 0.62, 0.0)])
	var g := _parcacik(p, 46, 7.0, _billboard(Color(1, 1, 1), false), _quad(1.0), pm)
	g.explosiveness = 0.55


func _toz(p: Vector3, olcek: float) -> void:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 90.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0, 0.3, 0)
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	pm.scale_min = 1.2 * olcek
	pm.scale_max = 2.4 * olcek
	pm.color_ramp = _gt([Color(0.62, 0.58, 0.52, 0.0), Color(0.6, 0.56, 0.5, 0.7), Color(0.68, 0.65, 0.6, 0.0)])
	_parcacik(p, 6, 2.5, _billboard(Color(1, 1, 1), false), _quad(1.0), pm)


func _ates(p: Vector3, olcek: float, sure: float) -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6 * olcek
	pm.direction = Vector3.UP
	pm.spread = 15.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0, 2.0, 0)
	pm.scale_min = 0.8 * olcek
	pm.scale_max = 1.6 * olcek
	pm.color_ramp = _gt([Color(1, 0.85, 0.5, 0.0), Color(1, 0.55, 0.15, 0.9), Color(0.25, 0.08, 0.02, 0.0)])
	var g := _parcacik(p, 30, 0.9, _billboard(Color(1, 0.6, 0.25), true, 1.5), _quad(1.0), pm)
	g.one_shot = false
	g.explosiveness = 0.0
	get_tree().create_timer(sure, false).timeout.connect(func(): if is_instance_valid(g): g.emitting = false)


func _namlu_alevi(p: Vector3) -> void:
	var pm := ParticleProcessMaterial.new()
	pm.spread = 30.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3.ZERO
	pm.damping_min = 8.0
	pm.damping_max = 10.0
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	pm.color_ramp = _gt([Color(1, 0.9, 0.6, 1), Color(1, 0.5, 0.1, 0.6), Color(0.3, 0.3, 0.3, 0.0)])
	_parcacik(p, 10, 0.3, _billboard(Color(1, 0.7, 0.3), true, 2.0), _quad(1.0), pm)


func _gt(renkler: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray(renkler)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _ct(c: Curve) -> CurveTexture:
	var t := CurveTexture.new()
	t.curve = c
	return t


## Android geri tuşu: menüyü aç/kapat.
func geri() -> void:
	if hud:
		hud.menu_acik = not hud.menu_acik
