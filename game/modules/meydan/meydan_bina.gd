class_name MeydanBina
extends Node3D
## A7-G · Yıkılabilir bina. Ön + iki yan cephe 1,5 m'lik panellerden (duvar / pencere / kepenk) kurulur.
## Sağlam paneller MultiMesh ile çizilir (ucuz). Vurulan panel önceden parçalanmış parçalara dönüşür
## (MeydanModule.parca_dok). Alttaki panel giderse üstteki desteksiz kalır ve sırayla düşer.
## Zemin sırasının çoğu giderse bina katlar ve çatıyla birlikte çöker.

const P := 1.5                 # panel kenarı (m)
const KALINLIK := 0.3
var ritim := 0                 # cephe pencere ritmi (pencere_mi)
var cati_tipi := -1            # -1 düz teras; 0/1/2 kiremit çatı biçimi
const BLOK_KARE := 12          # çöküşte bir karede kurulan en fazla blok
const PARCALI_SINIR := 8      # bir patlamada küçük parçalara ayrılan en fazla panel
const SIRA_KAT := 2            # kat başına panel sırası (kat yüksekliği 3 m)
const PANEL_PUAN := 15000
const PENCERE_PUAN := 5000
const COKUS_PUAN := 500000

var mod: Node
var ad := "BİNA"
var genis := 8                 # ön cephe panel sayısı
var derin := 6                 # yan cephe panel sayısı
var kat := 4
var renk := Color.WHITE
var duvar_doku := "painted_plaster_wall"
var kolon_sut: Array = []       # ön cephe zemin sırasındaki taşıyıcı kolon sütunları
var cokus_yonu := 0
var itme_yonu := 0              # komşunun enkazı çarparken: çökerse bu yöne devrilir (domino sürer)             # son çöküşün yönü (-1 sol, 0 ön, +1 sağ)
var hucre: Array = []          # {yan, sut, sira, tip, var, xf(yerel), canli, mm, cs}
var _mm := {}                  # "tip_var" → MultiMeshInstance3D
var _cam_mm: MultiMeshInstance3D
var _parcalanan := 0                   # çöküşte parçalarına ayrılan blok sayısı
const PARCALANAN_BLOK := 14
var _cerceve_mm: MultiMeshInstance3D   # pencere çerçevesi + denizlik (cam ile aynı sıra)
var _sus := {}                 # süs türü → MultiMeshInstance3D (kat bandı, balkon, tente, kaide)
var _govde: StaticBody3D
var cokuk := false
var _doseme: Array = []
var _cati: MeshInstance3D
var _arka: MeshInstance3D
var _korn: MeshInstance3D
var _cati_ek: Node3D            # çatı üstü ayrıntılar (çöküşte çatıyla düşer)
var _kirler: Array = []          # cephe kiri decal'ları (çöküşte silinir)
var _bekleyen: Array = []      # [zaman, hucre_idx, guc]
var _t := 0.0


func kur(p_mod: Node, p_ad: String, g: int, d: int, k: int, p_renk: Color, doku: String, tohum: int) -> void:
	mod = p_mod
	ad = p_ad
	genis = g
	derin = d
	kat = k
	renk = p_renk
	duvar_doku = doku
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	_govde = StaticBody3D.new()
	_govde.set_meta("bina", self)
	add_child(_govde)
	var W := genis * P
	var D := derin * P
	var satir := kat * SIRA_KAT
	# Cephe ritmi binadan binaya değişir (kopya cephe görünümü kırılsın): 0 tek-boş, 1 sık, 2 ikili-boşluk.
	ritim = posmod(hash(ad) + genis * 3 + kat, 3)
	kolon_sut = kolonlar(genis)
	# yan: 0 ön (+Z), 1 sol (-X), 2 sağ (+X). Panel yerel: X genişlik, Y yükseklik, Z kalınlık (dışa +Z)
	for yan in 3:
		var n := genis if yan == 0 else derin
		for sut in n:
			for sira in satir:
				var tip := "duvar"
				# Kat başına tek pencere sırası (3 m kat, üst panel): cephe 1,5 m'lik kule ızgarası gibi okunmasın.
				if sira >= 1 and sira % 2 == 1 and pencere_mi(ritim, sut, yan, n):
					tip = "pencere"
				var kolon: bool = sira == 0 and yan == 0 and sut in kolon_sut
				if sira == 0 and yan == 0 and sut % (2 if ritim == 1 else 3) == 1 and not kolon:
					tip = "kepenk"
				var x := -W / 2.0 + P * (sut + 0.5)
				var y := P * (sira + 0.5)
				var xf := Transform3D.IDENTITY
				match yan:
					0: xf = Transform3D(Basis.IDENTITY, Vector3(x, y, D / 2.0 - KALINLIK / 2.0))
					1: xf = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-W / 2.0 + KALINLIK / 2.0, y, D / 2.0 - P * (sut + 0.5)))
					2: xf = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(W / 2.0 - KALINLIK / 2.0, y, -D / 2.0 + P * (sut + 0.5)))
				hucre.append({"yan": yan, "sut": sut, "sira": sira, "tip": tip, "var": r.randi() % (2 if tip == "pencere" else 3),
					"xf": xf, "canli": true, "mm": -1, "cs": null, "kolon": kolon})
	_cizimleri_kur()
	_ic_kur(W, D, satir)


## Taşıyıcı kolonlar: ön cephe zemin sırasında köşeler dahil 2–4 sütun. Kolonun yarısı giderse bina
## kolonu kırılan yana devrilir (Yıkım İhalesi aşama 2: yönlü çöküş).
static func kolonlar(g: int) -> Array:
	var n := 2 if g <= 6 else (3 if g <= 9 else 4)
	if n % 2 == 1 and g % 2 == 0:
		n += 1   # çift genişlikte orta kolon olmaz: kolonlar ortaya göre simetrik kalsın
	var l: Array = []
	l.resize(n)
	for i in (n + 1) / 2:
		var p := int(floor(float(i) * (g - 1) / float(n - 1) + 0.5))
		l[i] = p
		l[n - 1 - i] = g - 1 - p   # ayna: dikine (ortadan) indirme iki yana eşit yük bırakır
	return l


## Kolon durumundan çöküş kararı: [çöksün mü, yön (-1 sol, 0 ön, +1 sağ)]. sutlar: kolon sütunları,
## canli: aynı sırayla canlı mı. Yarıdan fazlası kırıldıysa çöker; yön kırık kolonların ağırlık merkezi.
static func kolon_karari(sutlar: Array, canli: Array, g: int) -> Array:
	var olu := 0
	var agirlik := 0.0
	for i in sutlar.size():
		if not bool(canli[i]):
			olu += 1
			agirlik += float(sutlar[i]) - (g - 1) / 2.0
	# 2 kolonda biri yeter; 3'te 2, 4'te 3 kolon kırılmalı (ortadaki iki kolon tek atışla gitmesin)
	var gerek := 1 if sutlar.size() <= 2 else sutlar.size() / 2 + 1
	if olu < gerek:
		return [false, 0]
	var yon := 0
	if absf(agirlik) > (g - 1) * 0.25:
		yon = 1 if agirlik > 0.0 else -1
	return [true, yon]


## Pencere ritmi. 0: bir pencere bir duvar (eski); 1: her sütun pencere (yeni apartman); 2: iki pencere bir duvar.
## Yan cephelerde 0 ve 2 kaydırılır, köşe sütunları (2'de) dolu kalır.
static func pencere_mi(p_ritim: int, sut: int, yan: int, n: int) -> bool:
	match p_ritim:
		1:
			return sut > 0 and sut < n - 1 or n <= 2
		2:
			return posmod(sut + (0 if yan == 0 else 1), 3) != 0 and sut > 0 and sut < n - 1
		_:
			return sut % 2 == (1 if yan == 0 else 0)


func _panel_lib(h: Dictionary) -> Dictionary:
	var dosya := "panel_pencere_%d.glb" % h["var"] if h["tip"] == "pencere" else "panel_duvar_%d.glb" % h["var"]
	return MeydanVarlik.parcali(MeydanVarlik.FRAC + dosya)


func dis_mat() -> Material:
	return MeydanVarlik.mat(duvar_doku, 1.0 / P, true, renk)


## Düşen ve kırılan parçaların dış yüzü: toz ve isle kirlenmiş, koyulaşmış sıva.
func kirli_mat() -> Material:
	return MeydanVarlik.mat(duvar_doku, 1.0 / P, true, renk.darkened(0.32))


func ic_mat() -> Material:
	return MeydanVarlik.mat("brick_wall_001", 1.0 / P, true)


func _cizimleri_kur() -> void:
	var gruplar := {}
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		var key := "%s_%d" % ["pencere" if h["tip"] == "pencere" else "duvar", h["var"]]
		if not gruplar.has(key): gruplar[key] = []
		gruplar[key].append(i)
		# çarpışma: panel başına kutu
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(P, P, KALINLIK)
		cs.shape = bx
		cs.transform = h["xf"]
		_govde.add_child(cs)
		h["cs"] = cs
	for key in gruplar:
		var idx: Array = gruplar[key]
		var lib := _panel_lib(hucre[idx[0]])
		var mesh: ArrayMesh = (lib["butun"] as ArrayMesh).duplicate()
		mesh.surface_set_material(0, dis_mat())
		if mesh.get_surface_count() > 1:
			mesh.surface_set_material(1, ic_mat())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = idx.size()
		for j in idx.size():
			mm.set_instance_transform(j, hucre[idx[j]]["xf"])
			hucre[idx[j]]["mm"] = j
			hucre[idx[j]]["mmk"] = key
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		_mm[key] = mmi
	# Camlar ve kepenkler
	var cam_idx: Array = []
	for i in hucre.size():
		if hucre[i]["tip"] == "pencere": cam_idx.append(i)
	var cm := MultiMesh.new()
	cm.transform_format = MultiMesh.TRANSFORM_3D
	cm.use_colors = true
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.9)
	qm.material = MeydanVarlik.cam_mat()
	cm.mesh = qm
	cm.instance_count = cam_idx.size()
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.mesh = _cerceve_mesh()
	fm.instance_count = cam_idx.size()
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) + genis * 31 + kat
	for j in cam_idx.size():
		var h: Dictionary = hucre[cam_idx[j]]
		var xf: Transform3D = (h["xf"] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.02))
		cm.set_instance_transform(j, xf)
		fm.set_instance_transform(j, xf)
		# camın tonu pencereden pencereye değişir: perde, gölge, açık kanat
		var v := r.randf()
		# Gündüz dışarıdan bakınca pencere koyudur ve gökyüzünü yansıtır; arada perde ya da stor.
		var c := Color(0.08, 0.1, 0.12).lerp(Color(0.16, 0.18, 0.2), r.randf())
		if v < 0.22: c = Color(0.3, 0.25, 0.2).lerp(Color(0.42, 0.34, 0.27), r.randf())
		elif v < 0.34: c = Color(0.46, 0.46, 0.44)
		cm.set_instance_color(j, c)
		h["cam"] = j
	_cam_mm = MultiMeshInstance3D.new()
	_cam_mm.multimesh = cm
	add_child(_cam_mm)
	_cerceve_mm = MultiMeshInstance3D.new()
	_cerceve_mm.multimesh = fm
	add_child(_cerceve_mm)
	for i in hucre.size():
		var h2: Dictionary = hucre[i]
		if h2["tip"] == "kepenk":
			var k: Node3D = MeydanVarlik.sahne("rollershutter_door").instantiate()
			add_child(k)
			k.transform = (h2["xf"] as Transform3D) * Transform3D(Basis.IDENTITY.scaled(Vector3(0.55, 0.62, 0.6)), Vector3(0, -0.75, KALINLIK / 2.0 + 0.02))
			h2["kepenk"] = k
	_susleri_kur()


## Cephe süsleri panele bağlıdır: panel kırılınca ya da bina çökünce onunla birlikte kaybolur.
##   bant: kat çizgisinde taş silme · balkon: döşeme + demir korkuluk · tente: kepenk üstü kumaş · kaide: zemin taşı
func _susleri_kur() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) * 7 + genis
	var balkon_sut := {}
	for sut in genis:
		if sut % 2 == 1 and r.randf() < 0.45:
			balkon_sut[sut] = true
	var liste := {"bant": [], "balkon": [], "tente": [], "kaide": [], "panjur": [], "klima": [], "kose": [], "cikma": [], "kolon": []}
	# Cumba (çıkma): bazı binalarda ön cephenin ortasında 2. kattan yukarı dışa taşan kapalı balkon.
	var cikma_sut := {}
	if kat >= 4 and genis >= 6 and ritim != 1 and not ad in ["BELEDİYE", "BEDESTEN"] and r.randf() < 0.6:   # pankart/saat önünü kapatmasın
		var orta := genis / 2
		for c in [orta - 1, orta]:
			cikma_sut[c] = true
	var renkler: Array = []
	var panjur_renk: Array = []
	var pr: Color = [Color(0.27, 0.42, 0.3), Color(0.45, 0.29, 0.17), Color(0.32, 0.4, 0.48), Color(0.62, 0.55, 0.42)][r.randi() % 4]
	var panjur_oran := r.randf_range(0.45, 0.8)
	var dis := KALINLIK / 2.0
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		var xf: Transform3D = h["xf"]
		var sira: int = h["sira"]
		h["sus"] = []
		if sira > 0 and sira % 2 == 0:
			liste["bant"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		if sira == 0:
			liste["kaide"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		var cumbada: bool = h["yan"] == 0 and cikma_sut.has(h["sut"]) and sira >= 3 and sira % 2 == 1
		if cumbada:
			liste["cikma"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])   # kat ortası
		if not cumbada and h["tip"] == "pencere" and h["yan"] == 0 and sira >= 3 and balkon_sut.has(h["sut"]):
			liste["balkon"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		if h["tip"] == "pencere" and not cumbada and r.randf() < panjur_oran:
			liste["panjur"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0 + 0.05, dis))])
			panjur_renk.append(pr.lerp(Color(0.8, 0.78, 0.72), r.randf() * 0.25).darkened(r.randf() * 0.15))
		if h["tip"] == "duvar" and sira >= 2 and r.randf() < 0.1:
			liste["klima"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(r.randf_range(-0.2, 0.2), -P / 2.0 + 0.05, dis))])
		var kose_x := 0.0
		if h["yan"] == 0 and h["sut"] == 0: kose_x = -1.0
		elif h["yan"] == 0 and h["sut"] == genis - 1: kose_x = 1.0
		elif h["yan"] == 1 and h["sut"] == 0: kose_x = 1.0
		elif h["yan"] == 2 and h["sut"] == derin - 1: kose_x = -1.0
		if kose_x != 0.0:
			liste["kose"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(kose_x * (P / 2.0 - 0.3), -P / 2.0, dis))])
		if h.get("kolon", false):
			liste["kolon"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		if h["tip"] == "kepenk":
			liste["tente"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, P / 2.0 - 0.1, dis))])
			renkler.append([Color(0.72, 0.16, 0.12), Color(0.16, 0.38, 0.22), Color(0.85, 0.62, 0.2), Color(0.18, 0.3, 0.55)][r.randi() % 4])
	for tur in liste:
		var l: Array = liste[tur]
		if l.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = tur == "tente" or tur == "panjur"
		mm.mesh = MeydanVarlik.ayrinti_mesh(tur) if tur in ["panjur", "klima", "kose", "kolon"] else MeydanVarlik.sus_mesh(tur, renk)
		mm.instance_count = l.size()
		for j in l.size():
			mm.set_instance_transform(j, l[j][1])
			if tur == "tente":
				mm.set_instance_color(j, renkler[j])
			elif tur == "panjur":
				mm.set_instance_color(j, panjur_renk[j])
			(hucre[l[j][0]]["sus"] as Array).append([tur, j])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if tur == "kolon":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # cepheye yapışık: gölgesi görünmez, çizim yükü olmasın
		add_child(mmi)
		_sus[tur] = mmi


func _sus_gizle(h: Dictionary) -> void:
	if not h.has("sus"):
		return
	var sifir := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for e in h["sus"]:
		(_sus[e[0]] as MultiMeshInstance3D).multimesh.set_instance_transform(int(e[1]), sifir)
	h["sus"] = []


func _cam_gizle(j: int) -> void:
	var sifir := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	_cam_mm.multimesh.set_instance_transform(j, sifir)
	_cerceve_mm.multimesh.set_instance_transform(j, sifir)


## Pencere çerçevesi (4 kayıt) + dışa taşan denizlik: tek mesh, MultiMesh ile çoğaltılır.
static var _cerceve: ArrayMesh
static func _cerceve_mesh() -> ArrayMesh:
	if _cerceve != null:
		return _cerceve
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parca := [
		[Vector3(0.94, 0.07, 0.07), Vector3(0, 0.485, 0.01)],     # üst kayıt
		[Vector3(0.94, 0.07, 0.07), Vector3(0, -0.485, 0.01)],    # alt kayıt
		[Vector3(0.07, 1.04, 0.07), Vector3(-0.435, 0, 0.01)],    # sol
		[Vector3(0.07, 1.04, 0.07), Vector3(0.435, 0, 0.01)],     # sağ
		[Vector3(0.04, 0.9, 0.05), Vector3(0, 0, 0.01)],          # orta kayıt
		[Vector3(1.12, 0.07, 0.3), Vector3(0, -0.56, 0.12)],      # denizlik
	]
	for p in parca:
		var b := BoxMesh.new()
		b.size = p[0]
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, p[1]))
	# Normaller ilkel kutu/silindirden gelir: generate_normals köşeleri yumuşatıp gölgeyi lekeli yapıyordu.
	_cerceve = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.88, 0.84)
	m.roughness = 0.55
	_cerceve.surface_set_material(0, m)
	return _cerceve


func _ic_kur(W: float, D: float, satir: int) -> void:
	# Katlar arası döşemeler (beton), arka duvar ve kiremit çatı
	for k in range(1, kat + 1):
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(W - 0.1, 0.25, D - 0.1)
		m.mesh = b
		m.material_override = MeydanVarlik.mat("concrete_floor_painted", 0.4, true)
		m.position = Vector3(0, k * P * SIRA_KAT - 0.125, 0)
		if k == kat:
			m.mesh = b
		add_child(m)
		_doseme.append(m)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(W - 0.1, 0.25, D - 0.1)
	cs.shape = bx
	cs.position = Vector3(0, satir * P - 0.125, 0)
	_govde.add_child(cs)
	_arka = MeshInstance3D.new()
	var ab := BoxMesh.new()
	ab.size = Vector3(W, satir * P, KALINLIK)
	_arka.mesh = ab
	_arka.material_override = MeydanVarlik.mat(duvar_doku, 1.0 / P, true, renk.darkened(0.15))
	_arka.position = Vector3(0, satir * P / 2.0, -D / 2.0 + KALINLIK / 2.0)
	add_child(_arka)
	var acs := CollisionShape3D.new()
	var abx := BoxShape3D.new()
	abx.size = ab.size
	acs.shape = abx
	acs.position = _arka.position
	_govde.add_child(acs)
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) + 5
	var duz := ad != "BELEDİYE" and r.randf() < 0.5
	_cati = MeshInstance3D.new()
	if duz:
		# Düz teras çatı: korkuluk duvarı, güneş enerjili su ısıtıcıları, çanak anten, TV anteni
		var tb := BoxMesh.new()
		tb.size = Vector3(W, 0.2, D)
		_cati.mesh = tb
		_cati.material_override = MeydanVarlik.mat("concrete_floor_painted", 0.35, true, Color(0.62, 0.6, 0.56))
		_cati.position = Vector3(0, satir * P + 0.1, 0)
	else:
		# Kiremit çatı silueti binadan binaya değişir: 0 alın cepheye bakan beşik, 1 sırtı caddeye paralel beşik, 2 kırma (dört etek).
		cati_tipi = 0 if ad == "BELEDİYE" else posmod(hash(ad + "çatı"), 3)
		match cati_tipi:
			1:
				var cb := PrismMesh.new()
				cb.size = Vector3(D + 0.6, 2.2, W + 0.6)
				_cati.mesh = cb
				_cati.rotation.y = PI / 2.0
			2:
				_cati.mesh = MeydanVarlik.kirma_cati(W + 0.6, D + 0.6, 2.2)
			_:
				var cb := PrismMesh.new()
				cb.size = Vector3(W + 0.6, 2.2, D + 0.6)
				_cati.mesh = cb
		_cati.material_override = MeydanVarlik.mat("clay_roof_tiles", 0.5, true)
		_cati.position = Vector3(0, satir * P + 1.1, 0)
	add_child(_cati)
	_cati_ek = Node3D.new()
	_cati_ek.position = Vector3(0, satir * P, 0)
	add_child(_cati_ek)
	_cati_ayrinti(duz, W, D, r)
	_kir_kur(W, D, satir)
	# Saçak (ön cephe üstü taş korniş)
	var kr := MeshInstance3D.new()
	var kb := BoxMesh.new()
	kb.size = Vector3(W + 0.4, 0.35, 0.5)
	kr.mesh = kb
	kr.material_override = MeydanVarlik.mat("plastered_stone_wall", 0.6, true, Color(0.92, 0.9, 0.85))
	kr.position = Vector3(0, satir * P + 0.1, D / 2.0)
	add_child(kr)
	_korn = kr


func _cati_ayrinti(duz: bool, W: float, D: float, r: RandomNumberGenerator) -> void:
	var dis := dis_mat()
	var beyaz := StandardMaterial3D.new()
	beyaz.albedo_color = Color(0.85, 0.85, 0.82)
	beyaz.roughness = 0.4
	beyaz.metallic = 0.3
	var panel := StandardMaterial3D.new()
	panel.albedo_color = Color(0.08, 0.12, 0.2)
	panel.metallic = 0.7
	panel.roughness = 0.18
	var demir := StandardMaterial3D.new()
	demir.albedo_color = Color(0.22, 0.22, 0.22)
	demir.metallic = 0.8
	demir.roughness = 0.5
	if duz:
		for k in [[Vector3(W, 0.9, 0.2), Vector3(0, 0.45, D / 2.0 - 0.1)], [Vector3(W, 0.9, 0.2), Vector3(0, 0.45, -D / 2.0 + 0.1)],
				[Vector3(0.2, 0.9, D), Vector3(-W / 2.0 + 0.1, 0.45, 0)], [Vector3(0.2, 0.9, D), Vector3(W / 2.0 - 0.1, 0.45, 0)]]:
			_cati_kutu(k[0], k[1], dis)
		_cati_kutu(Vector3(W + 0.3, 0.12, 0.35), Vector3(0, 0.95, D / 2.0 - 0.05), MeydanVarlik.mat("plastered_stone_wall", 0.6, true, Color(0.9, 0.86, 0.8)))
		var n := 2 + r.randi() % 3
		for i in n:
			var x := -W / 2.0 + 1.6 + (W - 3.2) * (float(i) + 0.5) / n
			var z := r.randf_range(-D / 2.0 + 1.6, D / 2.0 - 2.4)
			var kok := Node3D.new()
			kok.position = Vector3(x, 0.2, z)
			kok.rotation.y = PI + r.randf_range(-0.2, 0.2)
			_cati_ek.add_child(kok)
			var pmi := _cati_kutu(Vector3(1.0, 0.06, 1.9), Vector3(0, 0.75, 0), panel, kok)
			pmi.rotation.x = deg_to_rad(38)
			var t := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.26; cm.bottom_radius = 0.26; cm.height = 1.15
			t.mesh = cm
			t.material_override = beyaz
			t.rotation.z = PI / 2.0
			t.position = Vector3(0, 1.45, -0.62)
			kok.add_child(t)
			_cati_kutu(Vector3(0.04, 1.4, 0.04), Vector3(-0.45, 0.7, -0.6), demir, kok)
			_cati_kutu(Vector3(0.04, 1.4, 0.04), Vector3(0.45, 0.7, -0.6), demir, kok)
	else:
		for i in 1 + r.randi() % 2:
			_cati_kutu(Vector3(0.6, 1.8, 0.6), Vector3(r.randf_range(-W / 2.0 + 1.0, W / 2.0 - 1.0), 1.6, r.randf_range(-D / 4.0, D / 4.0)),
				MeydanVarlik.mat("brick_wall_001", 1.2, true))
	# Çanak anten ve TV anteni
	var ca := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.45; cc.bottom_radius = 0.2; cc.height = 0.18
	ca.mesh = cc
	ca.material_override = beyaz
	ca.position = Vector3(r.randf_range(-W / 3.0, W / 3.0), (1.3 if duz else 2.0), D / 2.0 - 1.0)
	ca.rotation = Vector3(deg_to_rad(-60), r.randf_range(-0.6, 0.6), 0)
	_cati_ek.add_child(ca)
	var ax := r.randf_range(-W / 3.0, W / 3.0)
	_cati_kutu(Vector3(0.04, 2.6, 0.04), Vector3(ax, (1.3 if duz else 2.0) + 1.3, -0.5), demir)
	for j in 3:
		_cati_kutu(Vector3(0.9 - j * 0.2, 0.03, 0.03), Vector3(ax, (1.3 if duz else 2.0) + 2.1 + j * 0.25, -0.5), demir)
	if ad == "BELEDİYE":
		_saat_kulesi(W, D)


func _cati_kutu(boyut: Vector3, konum: Vector3, m: Material, ebeveyn: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boyut
	mi.mesh = b
	mi.material_override = m
	mi.position = konum
	(ebeveyn if ebeveyn != null else _cati_ek).add_child(mi)
	return mi


## Belediye saat kulesi: taş gövde, dört yüzde saat kadranı, piramit külah.
func _saat_kulesi(W: float, D: float) -> void:
	var tas := MeydanVarlik.mat("plastered_stone_wall", 0.7, true, Color(0.95, 0.92, 0.85))
	var z := D / 2.0 - 2.2
	_cati_kutu(Vector3(3.4, 6.0, 3.4), Vector3(0, 3.0, z), tas)
	_cati_kutu(Vector3(3.8, 0.35, 3.8), Vector3(0, 6.1, z), tas)
	_cati_kutu(Vector3(3.8, 0.5, 3.8), Vector3(0, 0.25, z), tas)
	var kadran := StandardMaterial3D.new()
	kadran.albedo_color = Color(0.96, 0.94, 0.86)
	kadran.emission_enabled = true
	kadran.emission = Color(1.0, 0.85, 0.6)
	kadran.emission_energy_multiplier = 0.25
	var ibre := StandardMaterial3D.new()
	ibre.albedo_color = Color(0.08, 0.08, 0.08)
	for k in 4:
		var a := k * PI / 2.0
		var kok := Node3D.new()
		kok.position = Vector3(0, 4.3, z)
		kok.rotation.y = a
		_cati_ek.add_child(kok)
		var d := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.05; cm.bottom_radius = 1.05; cm.height = 0.08; cm.radial_segments = 24
		d.mesh = cm
		d.material_override = kadran
		d.rotation.x = PI / 2.0
		d.position = Vector3(0, 0, 1.72)
		kok.add_child(d)
		_cati_kutu(Vector3(0.08, 0.75, 0.04), Vector3(0, 0.3, 1.78), ibre, kok)
		var y2 := _cati_kutu(Vector3(0.07, 0.95, 0.04), Vector3(0.3, 0.12, 1.78), ibre, kok)
		y2.rotation.z = deg_to_rad(-70)
	var kulah := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.0; km.bottom_radius = 2.6; km.height = 3.2; km.radial_segments = 4
	kulah.mesh = km
	kulah.material_override = MeydanVarlik.mat("clay_roof_tiles", 0.6, true, Color(0.55, 0.4, 0.35))
	kulah.rotation.y = PI / 4.0
	kulah.position = Vector3(0, 7.9, z)
	_cati_ek.add_child(kulah)


## Cephe kiri: ön ve iki yan cepheye birer decal (altta toprak, saçak altında is, akıntı çizgileri).
func _kir_kur(W: float, D: float, satir: int) -> void:
	var H := satir * P
	for yan in 3:
		var dc := Decal.new()
		dc.texture_albedo = MeydanVarlik.kir_doku()
		dc.albedo_mix = 1.0
		dc.normal_fade = 0.4
		dc.upper_fade = 0.05
		dc.lower_fade = 0.05
		var en := W if yan == 0 else D
		dc.size = Vector3(en + 0.2, 1.4, H + 0.6)
		var dis_yon := Vector3(0, 0, 1) if yan == 0 else (Vector3(-1, 0, 0) if yan == 1 else Vector3(1, 0, 0))
		var merkez := Vector3(0, H / 2.0 + 0.3, D / 2.0) if yan == 0 else Vector3(dis_yon.x * W / 2.0, H / 2.0 + 0.3, 0)
		# Decal yerel -Y yönünde yansıtır: -Y duvara (içe) bakar, yerel Z dünyada aşağıyı gösterir.
		var by := dis_yon
		var bz := Vector3.DOWN
		var bx := by.cross(bz)
		dc.transform = Transform3D(Basis(bx, by, bz), merkez)
		add_child(dc)
		_kirler.append(dc)


## Dünya noktasında patlama: yarıçaptaki paneller kırılır. Döner: kazanılan puan.
func vur(nokta: Vector3, yaricap: float, guc: float) -> int:
	if cokuk:
		return 0
	var puan := 0
	var yerel := global_transform.affine_inverse() * nokta
	var adaylar: Array = []
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		if not h["canli"]:
			continue
		var d := (h["xf"] as Transform3D).origin.distance_to(yerel)
		if d < yaricap:
			adaylar.append([d, i])
	# Takılma olmasın: en yakın PARCALI_SINIR panel küçük parçalara ayrılır (her biri ~10 fizik gövdesi),
	# kalanlar tek blok olarak düşer. Önceden geniş patlamada tek karede 250+ gövde kuruluyordu (~60 ms).
	adaylar.sort_custom(func(a, c): return a[0] < c[0])
	for k in adaylar.size():
		var d: float = adaylar[k][0]
		puan += _kir(int(adaylar[k][1]), nokta, guc * (1.0 - d / yaricap * 0.6), k < PARCALI_SINIR)
	puan += _destek_kontrol()
	return puan


func _kir(i: int, kaynak: Vector3, guc: float, parcali := true) -> int:
	var h: Dictionary = hucre[i]
	if not h["canli"]:
		return 0
	h["canli"] = false
	var mmi: MultiMeshInstance3D = _mm[h["mmk"]]
	mmi.multimesh.set_instance_transform(int(h["mm"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	(h["cs"] as CollisionShape3D).set_deferred("disabled", true)
	var dunya: Transform3D = global_transform * (h["xf"] as Transform3D)
	var puan := PANEL_PUAN
	if h.get("kolon", false) and not cokuk and mod.has_method("kolon_kirildi"):
		mod.kolon_kirildi(dunya.origin)
	_sus_gizle(h)
	if h.has("cam"):
		_cam_gizle(int(h["cam"]))
		mod.cam_kir(dunya.origin + dunya.basis.z * 0.2)
		puan += PENCERE_PUAN
	if h.has("kepenk") and is_instance_valid(h["kepenk"]):
		mod.serbest_birak(h["kepenk"], kaynak, guc * 0.5, 40.0)
		h.erase("kepenk")
	if parcali:
		mod.parca_dok(_panel_lib(h), dunya, dis_mat(), ic_mat(), kaynak, guc)
	else:
		_blok_dusur([i], kaynak, false)   # sınırın ötesi: sonradan da parçalanmaz, çöküşün parçalanma payını yemez
	return puan


## Altı boşalan paneller sırayla düşer (0,07 sn arayla). Zemin sırası %35'in altına inerse bina çöker.
func _destek_kontrol() -> int:
	var puan := 0
	var dusen: Array = []
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		if not h["canli"] or h["sira"] == 0:
			continue
		var alt := _bul(h["yan"], h["sut"], h["sira"] - 1)
		if alt >= 0 and not hucre[alt]["canli"]:
			dusen.append(i)
	for i in dusen:
		var h: Dictionary = hucre[i]
		_bekleyen.append([_t + 0.07 * h["sira"], i, 2.0])
		h["bekliyor"] = true
	# Çöküş kararı: önce taşıyıcı kolonlar (yönlü), sonra ön cephe zemin sırası (öne)
	var zemin := 0
	var canli := 0
	var kc: Array = []
	var olu_x := 0.0
	for h2 in hucre:
		if h2["yan"] == 0 and h2["sira"] == 0:
			zemin += 1
			if h2["canli"]: canli += 1
			else: olu_x += float(h2["sut"]) - (genis - 1) / 2.0
			if h2.get("kolon", false):
				kc.append(h2["canli"])
	if cokuk:
		return puan
	# Zemin sırası büyük ölçüde boşaldıysa bina dikine iner (ortadan yıkım), kolon durumu ne olursa olsun.
	var karar := kolon_karari(kolon_sut, kc, genis)
	if zemin > 0 and float(canli) / zemin < 0.35 and itme_yonu == 0:
		puan += cok(false, 0)
	elif bool(karar[0]):
		puan += cok(false, itme_yonu if itme_yonu != 0 else int(karar[1]))
	elif zemin > 0 and float(canli) / zemin < 0.35:
		puan += cok(false, itme_yonu)
	return puan


func _bul(yan: int, sut: int, sira: int) -> int:
	var n := genis if yan == 0 else derin
	var satir := kat * SIRA_KAT
	if sut < 0 or sut >= n or sira < 0 or sira >= satir:
		return -1
	var taban := 0
	if yan >= 1: taban += genis * satir
	if yan >= 2: taban += derin * satir
	return taban + sut * satir + sira


## Bina çöker: kalan paneller 2×2'lik büyük bloklar halinde fiziğe geçer (parça bütçesini korur),
## alttan yukarı sırayla bırakılır; döşemeler, çatı, arka duvar ve tabelalar düşer, toz bulutu kalkar.
func cok(sessiz := false, yon := 0) -> int:
	if cokuk:
		return 0
	cokuk = true
	cokus_yonu = yon
	_bekleyen.clear()
	var gruplar := {}
	var adet := 0
	var camlar: Array = []
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		if not h["canli"]:
			continue
		h["canli"] = false
		adet += 1
		# Panel burada gizlenmez: bloğu kurulduğu karede gizlenir (yoksa üst sıralar birkaç kare boş görünür).
		if h.has("cam"):
			camlar.append(i)
		# Bloklar sütun çiftine göre yarım sıra kaydırılır: kenarlar düz ızgara değil, tuğla örgüsü gibi kırılır.
		var kay := (int(h["sut"]) / 2) % 2
		var key := "%d_%d_%d" % [h["yan"], int(h["sut"]) / 2, (int(h["sira"]) + kay) / 2]
		if not gruplar.has(key): gruplar[key] = []
		gruplar[key].append(i)
	for c in _govde.get_children():
		(c as CollisionShape3D).set_deferred("disabled", true)
	var on := global_transform * Vector3(0, 2.0, derin * P / 2.0 + 4.0)
	if yon != 0:
		on = global_transform * Vector3(yon * (genis * P / 2.0 + 6.0), 2.0, 0.0)
	_bloklari_dusur(gruplar.values(), on)
	if yon != 0 and is_inside_tree() and mod.has_method("enkaz_komsuya"):
		# Devrilen bina yanındakine çarpar: komşu hasar alır (domino ya da ceza).
		var bid := get_instance_id()
		get_tree().create_timer(0.7, false).timeout.connect(func():
			var ben := instance_from_id(bid)
			if ben != null and is_instance_valid(ben):
				mod.enkaz_komsuya(ben, yon))
	camlar.shuffle()
	for j in mini(8, camlar.size()):
		var dx: Transform3D = global_transform * (hucre[camlar[j]]["xf"] as Transform3D)
		mod.cam_kir(dx.origin + dx.basis.z * 0.3)
	for d in _doseme:
		var m := d as MeshInstance3D
		mod.dosemeyi_dusur(m, 0.25 + m.position.y * 0.03)
	mod.dosemeyi_dusur(_cati, 0.12 + _cati.position.y * 0.012)
	mod.dosemeyi_dusur(_cati_ek, 0.12 + _cati_ek.position.y * 0.012)
	for dc in _kirler:
		(dc as Node).queue_free()
	_kirler.clear()
	mod.dosemeyi_dusur(_arka, 0.35)
	mod.dosemeyi_dusur(_korn, 0.3)
	for c in get_children():
		if c is Label3D or (c is MeshInstance3D and c.mesh is QuadMesh):
			mod.dosemeyi_dusur(c, 0.2 + randf() * 0.2)
	var W := genis * P
	for k in 2:
		mod.toz_bulutu(global_transform * Vector3(-W * 0.25 + k * W * 0.5, 1.0, derin * P / 2.0 + 1.5), W * 0.5)
	mod.toz_bulutu(global_transform * Vector3(0, kat * P * SIRA_KAT * 0.5, derin * P / 2.0), W * 0.45, 2.2)
	if is_inside_tree():
		var dalga_yer := global_transform * Vector3(0, 0.6, derin * P / 2.0 + 1.0)
		var dalga_yon := global_basis
		get_tree().create_timer(0.6, false).timeout.connect(func(): mod.toz_dalgasi_yonlu(dalga_yer, W, dalga_yon))
	mod.ses("cokus", global_position, 6.0)
	if not sessiz:
		mod.mansette(ad)
	if is_inside_tree():
		get_tree().create_timer(1.2).timeout.connect(_enkaz_kur)
	return COKUS_PUAN + adet * 2000


## Çöküşten sonra bina tabanında kalan moloz yığını: toz bulutunun içinden yerden yükselir.
## İki MultiMesh (dış sıva + iç tuğla) ve döşeme parçaları; ön tarafa doğru yola taşar.
func _enkaz_kur() -> void:
	var W := genis * P
	var D := derin * P
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) + 991
	var kok := Node3D.new()
	kok.position = Vector3(0, -3.6, 0)
	add_child(kok)
	var malzeme := [dis_mat(), ic_mat(), MeydanVarlik.mat("concrete_floor_painted", 0.4, true)]
	var sayi := [130, 150, 40]
	for m in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		bm.material = malzeme[m]
		mm.mesh = bm
		mm.instance_count = sayi[m]
		for j in sayi[m]:
			var x := r.randf_range(-W / 2.0 - 1.0, W / 2.0 + 1.0)
			var z := r.randf_range(-D / 2.0 + 0.5, D / 2.0 + 3.5)
			var nx := x / (W / 2.0 + 1.0)
			var nz := (z - 0.8) / (D / 2.0 + 2.7)
			var tepe := maxf(0.15, 4.6 * (1.0 - clampf(nx * nx + nz * nz, 0.0, 1.0)))
			var boyut := Vector3(r.randf_range(0.4, 1.7), r.randf_range(0.15, 0.6), r.randf_range(0.4, 1.5))
			if m == 2:
				boyut = Vector3(r.randf_range(1.5, 3.2), 0.22, r.randf_range(1.2, 2.6))
			var b := Basis.from_euler(Vector3(r.randf_range(-0.6, 0.6), r.randf() * TAU, r.randf_range(-0.6, 0.6)))
			mm.set_instance_transform(j, Transform3D(b * Basis.from_scale(boyut), Vector3(x, r.randf() * tepe, z)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		kok.add_child(mmi)
	# Yığından fırlamış inşaat demirleri
	var dm := MultiMesh.new()
	dm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025; cm.bottom_radius = 0.025; cm.height = 1.0; cm.radial_segments = 5; cm.rings = 1
	var demir := StandardMaterial3D.new()
	demir.albedo_color = Color(0.28, 0.17, 0.12)
	demir.roughness = 0.8
	demir.metallic = 0.5
	cm.material = demir
	dm.mesh = cm
	dm.instance_count = 36
	for j in 36:
		var x := r.randf_range(-W / 2.0, W / 2.0)
		var z := r.randf_range(-D / 2.0 + 1.0, D / 2.0 + 2.0)
		var nx := x / (W / 2.0 + 1.0)
		var nz := (z - 0.8) / (D / 2.0 + 2.7)
		var tepe := maxf(0.3, 4.6 * (1.0 - clampf(nx * nx + nz * nz, 0.0, 1.0)))
		var b := Basis.from_euler(Vector3(r.randf_range(-0.9, 0.9), r.randf() * TAU, r.randf_range(-0.9, 0.9)))
		dm.set_instance_transform(j, Transform3D(b * Basis.from_scale(Vector3(1, r.randf_range(1.2, 2.8), 1)), Vector3(x, tepe * 0.8, z)))
	var dmi := MultiMeshInstance3D.new()
	dmi.multimesh = dm
	kok.add_child(dmi)
	var tw := create_tween()
	tw.tween_property(kok, "position:y", 0.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Köşe çöküşü: noktanın yarıçapındaki paneller ve aynı sütunlarda üstlerinde kalanlar desteksiz kalır,
## 2×2 bloklar halinde düşer (parçalara bölünmez: parça bütçesini doldurmaz). Döner: puan.
func kose_cok(nokta: Vector3, yaricap: float) -> int:
	if cokuk:
		return 0
	var yerel := global_transform.affine_inverse() * nokta
	var taban := {}   # "yan_sut" → en alçak kırılan sıra
	for h in hucre:
		if h["canli"] and (h["xf"] as Transform3D).origin.distance_to(yerel) < yaricap:
			var k := "%d_%d" % [h["yan"], h["sut"]]
			taban[k] = mini(int(taban.get(k, 99)), int(h["sira"]))
	if taban.is_empty():
		return 0
	var gruplar := {}
	var adet := 0
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		var k := "%d_%d" % [h["yan"], h["sut"]]
		if not h["canli"] or not taban.has(k) or int(h["sira"]) < int(taban[k]):
			continue
		h["canli"] = false
		adet += 1
		(_mm[h["mmk"]] as MultiMeshInstance3D).multimesh.set_instance_transform(int(h["mm"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		(h["cs"] as CollisionShape3D).set_deferred("disabled", true)
		_sus_gizle(h)
		if h.has("cam"):
			_cam_gizle(int(h["cam"]))
		var g := "%d_%d_%d" % [h["yan"], int(h["sut"]) / 2, int(h["sira"]) / 2]
		if not gruplar.has(g): gruplar[g] = []
		gruplar[g].append(i)
	for g in gruplar:
		_blok_dusur(gruplar[g], nokta)
	mod.toz_bulutu(nokta + Vector3(0, -nokta.y + 1.0, 0), 5.0)
	mod.ses("cokus", nokta, 0.0)
	return adet * PANEL_PUAN


## 2×2 panelden oluşan bir blok: tek RigidBody3D, panel başına bir mesh, tek kutu çarpışma.
## Çöküş blokları kare başına BLOK_KARE adet kurulur: 60 bloğu tek karede kurmak ~22 ms takılma yapıyordu.
## Alt sıradakiler önce (önce onlar düşer), gecikmeleri zaten sıraya göre. Kuyruk binanın kendi
## _process'inde işlenir: bina silinirse (YENİDEN KUR, mekân) kuyruk da onunla gider.
var _blok_kuyrugu: Array = []
var _blok_on := Vector3.ZERO


func _bloklari_dusur(gruplar_: Array, on: Vector3) -> void:
	gruplar_.sort_custom(func(a, c): return int(hucre[a[0]]["sira"]) < int(hucre[c[0]]["sira"]))
	_blok_kuyrugu = gruplar_
	_blok_on = on
	_kuyrugu_isle()


func _kuyrugu_isle() -> void:
	for k in mini(BLOK_KARE, _blok_kuyrugu.size()):
		var g: Array = _blok_kuyrugu.pop_front()
		_grup_gizle(g)
		_blok_dusur(g, _blok_on)


func _grup_gizle(g: Array) -> void:
	for i in g:
		var h: Dictionary = hucre[i]
		(_mm[h["mmk"]] as MultiMeshInstance3D).multimesh.set_instance_transform(int(h["mm"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		_sus_gizle(h)
		if h.has("cam"):
			_cam_gizle(int(h["cam"]))


func _blok_dusur(idx: Array, kaynak: Vector3, parcalanabilir := true) -> void:
	var b0: Basis = (hucre[idx[0]]["xf"] as Transform3D).basis
	var merkez := Vector3.ZERO
	for i in idx:
		merkez += (hucre[i]["xf"] as Transform3D).origin
	merkez /= float(idx.size())
	var rb := RigidBody3D.new()
	rb.collision_layer = 4
	rb.collision_mask = 1 | 2 | 4   # enkaz tanka çarpar (tank onu iter), tank enkaza çarpmaz
	var en_min := Vector2(1e9, 1e9)
	var en_max := Vector2(-1e9, -1e9)
	var sira_min := 99
	var yereller: Array = []
	var parcalanacak := false
	if parcalanabilir and int(hucre[idx[0]]["yan"]) == 0 and _parcalanan < PARCALANAN_BLOK and randf() < 0.7:
		parcalanacak = true
		_parcalanan += 1
	for i in idx:
		var h: Dictionary = hucre[i]
		var yerel: Vector3 = b0.inverse() * ((h["xf"] as Transform3D).origin - merkez)
		yereller.append(yerel)
		var mi := MeshInstance3D.new()
		mi.mesh = (_mm[h["mmk"]] as MultiMeshInstance3D).multimesh.mesh
		mi.set_surface_override_material(0, kirli_mat())   # yüzey 0 dış sıva, 1 iç tuğla
		mi.position = yerel
		rb.add_child(mi)
		en_min = en_min.min(Vector2(yerel.x, yerel.y))
		en_max = en_max.max(Vector2(yerel.x, yerel.y))
		sira_min = mini(sira_min, int(h["sira"]))
		if h.has("kepenk") and is_instance_valid(h["kepenk"]):
			mod.serbest_birak(h["kepenk"], kaynak, 3.0, 40.0)
			h.erase("kepenk")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	# Köşelerde ön/yan paneller üst üste biner: genişlik kalınlık kadar daraltılır.
	bx.size = Vector3(en_max.x - en_min.x + P - 2.0 * KALINLIK - 0.05, en_max.y - en_min.y + P - 0.04, KALINLIK)
	cs.shape = bx
	cs.position = Vector3((en_min.x + en_max.x) / 2.0, (en_min.y + en_max.y) / 2.0, 0)
	rb.add_child(cs)
	rb.mass = 180.0 * idx.size()
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	rb.freeze = true
	mod.world.add_child(rb)
	rb.global_transform = Transform3D(global_basis * b0, global_transform * merkez)
	var dis: Vector3 = rb.global_basis.z
	var gecikme := 0.05 + sira_min * 0.035 + randf() * 0.06
	var yakin := clampf(1.0 - rb.global_position.distance_to(kaynak) / 18.0, 0.0, 1.0)
	var yon_ := cokus_yonu if cokuk else 0
	var yan_eks: Vector3 = global_basis.x
	var yukseklik := merkez.y
	# Gövde kimlikle yakalanır: dünya yeniden kurulursa (YENİDEN KUR, mekân) silinmiş nesne yakalanmış olmaz.
	var rb_id := rb.get_instance_id()
	mod.get_tree().create_timer(gecikme, false).timeout.connect(func():
		var g := instance_from_id(rb_id) as RigidBody3D
		if g == null or not is_instance_valid(g):
			return
		g.freeze = false
		# Kontrollü yıkım gibi: cephe büyük ölçüde dikine çöker, bloklar az döner ve tozun içine gömülür.
		g.linear_velocity = dis * randf_range(0.3, 1.2 + 5.0 * yakin) + Vector3(0, -5.5 + 4.0 * yakin, 0)
		g.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.7
		if yon_ != 0:
			# Yönlü çöküş: üst bloklar devrilme yönüne savrulur (yükseldikçe daha çok), az da döner
			g.linear_velocity += yan_eks * yon_ * (1.5 + yukseklik * 0.45) * randf_range(0.8, 1.2)
			g.angular_velocity += dis * -yon_ * 0.6
		# Ön cephe bloklarının bir kısmı düşerken düzensiz beton parçalarına ayrılır: düz levha gibi inmez.
		if parcalanacak:
			mod.get_tree().create_timer(randf_range(0.1, 0.32), false).timeout.connect(_blok_parcala.bind(g, idx, yereller, kaynak)))
	mod.parca_ekle(rb)


## Düşmekte olan bloğu kendi panellerinin önceden kırılmış parçalarıyla değiştirir.
func _blok_parcala(rb_v: Variant, idx: Array, yereller: Array, kaynak: Vector3) -> void:
	# Blok parça bütçesi yüzünden önceden silinmiş olabilir: tip dönüşümünden önce denetlenir.
	if not is_instance_valid(rb_v):
		return
	var rb := rb_v as RigidBody3D
	var xf := rb.global_transform
	var hiz := rb.linear_velocity
	for k in idx.size():
		var h: Dictionary = hucre[idx[k]]
		mod.parca_dok(_panel_lib(h), xf * Transform3D(Basis.IDENTITY, yereller[k]), kirli_mat(), ic_mat(), xf.origin - hiz.normalized() * 2.0, 2.5)
	rb.queue_free()


func _process(delta: float) -> void:
	_t += delta
	if not _blok_kuyrugu.is_empty():
		_kuyrugu_isle()
	if _bekleyen.is_empty():
		return
	var kalan: Array = []
	var puan := 0
	for b in _bekleyen:
		if _t >= float(b[0]):
			var i: int = b[1]
			var h: Dictionary = hucre[i]
			if h["canli"]:
				var dunya: Transform3D = global_transform * (h["xf"] as Transform3D)
				puan += _kir(i, dunya.origin + dunya.basis.z * 0.8 + Vector3(0, 0.6, 0), float(b[2]))
		else:
			kalan.append(b)
	_bekleyen = kalan
	if puan > 0:
		mod.puan_ekle(puan + _destek_kontrol(), Vector3.INF)


func kolon_canli_mi(sut: int) -> bool:
	for h in hucre:
		if h["yan"] == 0 and h["sira"] == 0 and h["sut"] == sut:
			return h["canli"]
	return false


func canli_oran() -> float:
	var c := 0
	for h in hucre:
		if h["canli"]: c += 1
	return float(c) / maxf(1.0, hucre.size())


## Nişan için: canlı ön/yan panel merkezlerinden biri (dünya).
func nisan_noktasi(den: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := 1e9
	for h in hucre:
		if not h["canli"]:
			continue
		var p: Vector3 = global_transform * (h["xf"] as Transform3D).origin
		var d := p.distance_to(den) + float(h["sira"]) * 1.5
		if d < bd:
			bd = d; best = p
	return best
